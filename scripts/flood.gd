extends RefCounted
# Quarter-second structural loads and a short, directional discharge. All
# water stays on the authoritative depth grid, including water in a surge.
const W=preload("res://scripts/water.gd")
const F=preload("res://scripts/forest.gd")
const LIMIT=37
const DURABILITY=26
enum {PATCH=21,REBUILD,LEVEE}

static func valid(s):
	if not s.get("surges",{}) is Dictionary: return false
	for c in s.get("surges",{}):
		var wave=s.surges[c]
		if not c is Vector2i or not W.inside(c) or not wave is Dictionary: return false
		if not s.has("water") or wave.get("dir") not in W.SIDE: return false
		if not wave.get("born") is float or not wave.get("reach") is int or wave.reach<0 or wave.reach>6: return false
		if not wave.get("power") is int or wave.power<8 or wave.power>24: return false
	for camp in s.get("camps",[]):
		if not camp.has("guard"): continue
		var g=camp.guard
		if not g is Dictionary or not g.get("until") is float or not g.get("saved") is int: return false
		if not g.get("focus") is Vector2i or not W.inside(g.focus): return false
		if not g.get("damage") is Dictionary or not g.get("plan") is Array or not g.get("banks") is Array: return false
		if g.plan.size()+g.banks.size()>3: return false
		for c in g.damage.keys()+g.plan+g.banks:
			if not c is Vector2i or not W.inside(c): return false
	return true

static func open(r,c):
	return W.inside(c) and (not r.map.blocked.has(c) or W.kind(r.state,c)==6)

static func pressure(r,c):
	var best=0
	var dir=Vector2i.ZERO
	for v in W.SIDE:
		if not open(r,c+v) or not open(r,c-v): continue
		var diff=W.depth(r.state,c-v)-W.depth(r.state,c+v)
		if diff>best:
			best=diff
			dir=v
	return [best,dir]

static func guard(camp):
	if not camp.has("guard"):
		camp.guard={"until":0.,"saved":0,"damage":{},"banks":[],"plan":[],"focus":camp.at}
	return camp.guard

static func nearest(s,c):
	var best=65
	var team=-1
	for k in s.camps.size():
		var camp=s.camps[k]
		if camp.get("works",{}).get("pond",{}).get("dam")==c: return k
		var distance=camp.at.distance_squared_to(c)
		if distance<best:
			best=distance
			team=k
	return team

static func alarm(r,k,c):
	var s=r.state
	var g=guard(s.camps[k])
	if g.until<=s.time:
		r.ecology.news(r,r.Life.Settlement.NAMES[k]+" / EVACUATE")
		g.focus=c
	g.until=s.time+7.

static func exposed(s,c):
	return W.depth(s,c)>=W.DEEP and not W.cut(s,c) and not s.water.get("beds",{}).has(c)

static func inspect(r,c):
	var s=r.state
	var load=pressure(r,c)
	var hp=s.builds[c][1]
	# Hairline damage persists after the river recedes. A badly cracked
	# wall can fail under a smaller differential than an intact wall.
	var excess=load[0]-(LIMIT if hp>13 else 26)
	if excess<=0 and hp>=DURABILITY: return
	var k=nearest(s,c)
	if k>=0:
		var g=guard(s.camps[k])
		g.damage[c]=true
		if load[0]>=LIMIT: g.focus=c
	if excess<=0: return
	var loss=1+int(excess/18)
	if hp==DURABILITY: r.ecology.news(r,"DAM UNDER PRESSURE")
	r.hit_build(c,loss)
	if W.kind(s,c)==7: return
	if not s.has("surges"): s.surges={}
	s.surges[c]={"dir":load[1],"born":s.time,"reach":0,"power":mini(24,8+int(load[0]/5))}
	r.ecology.news(r,"DAM BREACH / FLASH FLOOD")
	r.cue("metal",r.map.pos(c),.46)
	if k>=0:
		var g=guard(s.camps[k])
		g.focus=c
		g.damage[c]=true
		alarm(r,k,c)

# Transfer the crest forward one cell at a time. A new obstacle anywhere
# along the path arrests it. The regular solver spreads the wake laterally.
static func surge(r,c,wave):
	var s=r.state
	var v=wave.dir
	var from=c-v
	if not open(r,from) or wave.reach>=6: return false
	# Only the leading edge strikes a building. Intact banks stop it.
	for i in range(wave.reach):
		if not open(r,c+v*i): return false
	var front=c+v*wave.reach
	if wave.reach>0 and W.depth(s,from)>0:
		r.Current.impact(r,front,mini(wave.power,W.depth(s,from))*2)
	if not open(r,front): return false
	var to=front
	var depth=s.water.depth
	var available=mini(W.depth(s,from),255-W.depth(s,to))
	var amount=mini(available,wave.power-wave.reach)
	if amount<=0: return false
	depth[W.index(from)]-=amount
	depth[W.index(to)]+=amount
	s.water.flow[W.index(to)]=W.SIDE.find(v)+1
	wave.reach+=1
	return true

static func advance(r,dt):
	var s=r.state
	if not s.has("water") or floori((s.time-dt)*4.+.00001)==floori(s.time*4.+.00001): return
	for c in s.builds.keys():
		if W.kind(s,c)==7: inspect(r,c)
	if s.has("surges"):
		for c in s.surges.keys():
			if not surge(r,c,s.surges[c]): s.surges.erase(c)
		if s.surges.is_empty(): s.erase("surges")
	for k in s.camps.size():
		var camp=s.camps[k]
		for y in range(-3,4):
			var found=false
			for x in range(-3,4):
				var c=camp.at+Vector2i(x,y)
				if exposed(s,c):
					alarm(r,k,c)
					found=true
					break
			if found: break

static func bank_site(r,c):
	var farm=r.Life.Settlement.Irrigation
	return farm.vacant(r,c) and not r.occupied(c) and not farm.crossing(r,c)

# A transverse line on the threatened side of the camp. Leave space
# for roads, farm works, buildings and the last walkable exit.
static func plan(r,camp):
	var g=camp.guard
	var delta=g.focus-camp.at
	var axis=Vector2i(signi(delta.x),0) if absi(delta.x)>absi(delta.y) else Vector2i(0,signi(delta.y))
	if axis==Vector2i.ZERO: return
	var side=Vector2i(axis.y,-axis.x)
	for radius in [3,4,2]:
		for offset in [0,1,-1,2,-2]:
			if g.banks.size()+g.plan.size()>=3: return
			var c=camp.at+axis*radius+side*offset
			if c!=g.focus and not g.damage.has(c) and bank_site(r,c): g.plan.append(c)

static func rebuildable(r,c):
	var s=r.state
	if s.get("surges",{}).has(c) or s.get("fires",{}).has(c) or r.occupied(c): return false
	if pressure(r,c)[0]>=LIMIT: return false
	if W.kind(s,c)==6: return W.source(s,c)==0 and not r.Truck.occupies(s,c)
	return bank_site(r,c)

static func choose(r,a,b,claimed):
	var s=r.state
	var camp=s.camps[a.kind]
	if not camp.has("guard") or camp.stock.y<1: return false
	var g=camp.guard
	var jobs=r.Life.Settlement
	for c in g.damage.keys():
		var kind=W.kind(s,c)
		if kind not in [-1,6,7] or (kind==7 and s.builds[c][1]>=DURABILITY):
			g.damage.erase(c)
			continue
		if claimed.has(c): continue
		if kind==7:
			if jobs.assign(r,a,b,PATCH,c): return true
		elif camp.stock.y>=2 and rebuildable(r,c):
			if jobs.assign(r,a,b,REBUILD,c): return true
	for c in g.banks.duplicate():
		if W.kind(s,c)!=7 and not g.damage.has(c): g.banks.erase(c)
	if camp.stock.y<2 or g.banks.size()>=3: return false
	if g.plan.is_empty() and s.time>=g.get("survey",0.):
		g.survey=s.time+20.
		plan(r,camp)
	for c in g.plan.duplicate():
		if claimed.has(c): continue
		if not bank_site(r,c):
			g.plan.erase(c)
			continue
		if jobs.assign(r,a,b,LEVEE,c): return true
	return false

static func finish(r,a,j):
	var s=r.state
	var camp=s.camps[a.kind]
	var g=camp.guard
	var c=j.cell
	var price=1 if j.kind==PATCH else 2
	if camp.stock.y<price: return
	match j.kind:
		PATCH:
			if W.kind(s,c)!=7 or s.builds[c][1]>=DURABILITY or not g.damage.has(c): return
			s.builds[c][1]=DURABILITY
		REBUILD:
			if not g.damage.has(c) or not rebuildable(r,c): return
			r.structure(c,7)
		LEVEE:
			if not c in g.plan or not bank_site(r,c): return
			r.structure(c,7)
			g.plan.erase(c)
			g.banks.append(c)
	g.damage.erase(c)
	camp.stock.y-=price
	r.cue("metal",a.pos)
