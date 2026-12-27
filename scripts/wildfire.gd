extends RefCounted
# Only the host steps fire. Each burning cell stores its fuel, elapsed quarter
# seconds, heat remaining and spread budget. The ash grid never blocks a path.
const Recovery=preload("res://scripts/restoration.gd")
const W=preload("res://scripts/water.gd")
const Front=preload("res://scripts/front.gd")
const LIMIT=48
const HZ=4
const GRASS=1
const TREE=2
const HOUSE=3
const TIMBER=4
const HEAT=24
const LIFE=[0,13,20,36,32]
const REACH=8

static func valid(s):
	if s.has("recovery") and not Recovery.valid(s.recovery): return false
	if not s.has("fires"): return not s.has("ash")
	if not s.fires is Dictionary or s.fires.size()>LIMIT: return false
	if not s.get("ash") is PackedByteArray or s.ash.size()!=W.SIZE: return false
	for c in s.fires:
		var b=s.fires[c]
		if not c is Vector2i or not W.inside(c) or not b is PackedInt32Array or b.size()!=4: return false
		if b[0]<1 or b[0]>TIMBER or b[1]<0 or b[1]>=LIFE[b[0]]: return false
		if b[2]<1 or b[2]>HEAT or b[3]<0 or b[3]>REACH: return false
	return true

static func charred(s,c):
	return s.has("ash") and W.inside(c) and s.ash[W.index(c)]!=0

static func root(map,c):
	var owner=map.owners.get(c,c)
	return owner if map.objects.get(owner)=="hut" else c

static func fuel(r,c):
	var s=r.state
	var map=r.map
	if not W.inside(c) or r.Truck.occupies(s,c): return 0
	var k=W.kind(s,c)
	# A bridge carries a wooden deck above the water. Stone, earthworks,
	# bare trenches and contained campfires stop fire.
	if k==9: return TIMBER
	if W.wet(s,c): return 0
	if k>=0: return TIMBER if k in [0,2,3,5,10,12] else 0
	var prop=map.objects.get(c,"")
	if prop=="hut": return HOUSE
	if prop.begins_with("fir"): return TREE
	if not prop.is_empty(): return 0
	if s.plots.has(c): return GRASS
	if charred(s,c) or map.scars.has(c) or map.terrain.get(c,5)>2: return 0
	return GRASS

static func ignite(r,c,budget=REACH):
	var s=r.state
	c=root(r.map,c)
	if s.has("fires") and (s.fires.has(c) or s.fires.size()>=LIMIT): return false
	var kind=fuel(r,c)
	if kind==0: return false
	if not s.has("fires"):
		s.fires={}
		s.ash=PackedByteArray()
		s.ash.resize(W.SIZE)
	s.fires[c]=PackedInt32Array([kind,0,HEAT,budget])
	return true

static func douse(r,pos,radius):
	var s=r.state
	if not s.has("fires"): return 0
	var count=0
	for c in s.fires.keys():
		var center=r.map.pos(c)
		var v=(pos-center).abs()
		if s.fires[c][0]==HOUSE:
			v=((pos-center+Vector2(0,16)).abs()-Vector2(32,16)).max(Vector2.ZERO)
		if v.length()<=radius:
			s.fires.erase(c)
			count+=1
	return count

# Frost stops at the first active fire along the actual shot. Other elements
# interact with the contact point, never with a target behind the first wall.
static func shot(r,origin,end,element):
	var s=r.state
	if element==1 and s.has("fires") and not s.fires.is_empty():
		var dir=origin.direction_to(end)
		for i in range(0,ceili(origin.distance_to(end)),6):
			var at=origin+dir*i
			if s.fires.has(root(r.map,r.map.cell(at))):
				douse(r,at,49.)
				return
		douse(r,end,49.)
	elif element in [2,3,5]:
		var c=root(r.map,r.map.cell(end))
		if element==3 and fuel(r,c) not in [TREE,TIMBER,HOUSE]: return
		ignite(r,c,REACH if element==2 else 5)

static func contacts(r):
	var s=r.state
	for p in s.players.values():
		if s.fires.has(r.map.cell(p.pos)): r.hurt(p,7)
	for id in s.mobs.keys():
		var z=s.mobs[id]
		if s.fires.has(r.map.cell(z.pos)): z.burn=maxf(z.burn,1.2)
	for id in s.life.keys():
		if s.fires.has(r.map.cell(s.life[id].pos)): r.ecology.hit(r,id,1.35)

static func consume(r,c,b):
	var s=r.state
	var final=b[1]>=LIFE[b[0]]
	if b[1]%HZ==0 or final:
		if b[0]!=GRASS or b[1]>=8: Recovery.remember(r,c,b[0])
		match b[0]:
			TREE,HOUSE:
				var free=not s.loot.has(c)
				r.strike_cell(c,2 if b[0]==HOUSE else 1)
				if b[0]==HOUSE and free and s.loot.get(c)==3:
					# Leave the cabin salvage outside its six-cell foundation.
					for offset in [Vector2i.DOWN,Vector2i(-1,1),Vector2i(1,1),Vector2i(0,2)]:
						if not r.Life.Settlement.clear_site(r,c+offset): continue
						s.loot[c+offset]=s.loot[c]
						s.loot.erase(c)
						break
			TIMBER: r.hit_build(c,5)
		if s.plots.has(c) and b[1]>=8:
			r.Breaks.emit(s,r.map.pos(c),r.Breaks.plant(s.plots[c],s.time,false))
			s.plots.erase(c)
	if final or fuel(r,c)!=b[0]:
		s.ash[W.index(c)]=255
		if b[0]==HOUSE:
			for q in r.map.owners:
				if r.map.owners[q]==c: s.ash[W.index(q)]=255
		s.fires.erase(c)

static func spread(r,c,b,weather):
	# Wind is signed along the map's east-west axis. Crossing the wind
	# costs extra fuel and going against it requires a long-lived source.
	if b[3]<=0 or weather.rain>.3 or weather.snow>.46 or weather.pack>.5 or weather.melt>.5: return
	var sites=[c]
	if b[0]==HOUSE:
		for q in r.map.owners:
			if q!=c and r.map.owners[q]==c: sites.append(q)
	for from in sites:
		for v in W.SIDE:
			var dot=v.x*weather.wind
			var next=from+v
			var roll=posmod(hash(Vector3i(next.x,next.y,r.state.seed)),5)
			var cost=1 if dot>.04 else (2 if dot>=-.04 else 4)
			var delay=3 if cost==1 else (6+roll if cost==2 else 14+roll)
			if b[1]!=delay or cost>b[3]: continue
			if cost==4 and absf(weather.wind)>.55: continue
			if cost==2 and roll==4: continue
			ignite(r,next,b[3]-cost)

static func step(r,w,tick):
	var s=r.state
	var cooling=ceili(maxf(w.rain*4.,maxf(w.snow*3.,w.melt*2.)))
	# Iterate a snapshot. New tiles cannot advance again this tick.
	for c in s.fires.keys():
		var b=s.fires[c]
		if fuel(r,c)!=b[0]:
			s.fires.erase(c)
			continue
		b[1]+=1
		b[2]=mini(HEAT,b[2]+(1 if cooling==0 else -cooling))
		if b[2]<=0:
			s.fires.erase(c)
			continue
		spread(r,c,b,w)
		consume(r,c,b)
	if tick%HZ==0 and not s.fires.is_empty(): contacts(r)

static func advance(r,w,dt):
	var s=r.state
	if not s.has("fires") or s.fires.is_empty(): return
	var before=floori((s.time-dt)*HZ+.000001)
	var now=floori(s.time*HZ+.000001)
	for tick in range(before+1,now+1): step(r,w,tick)
