extends RefCounted
const Fleet=preload("res://scripts/fleet.gd")
const Evacuation=preload("res://scripts/evacuation.gd")
const Field=preload("res://scripts/fieldwork.gd")
const Action=preload("res://scripts/action_clock.gd")
const Settlement=preload("res://scripts/settlement.gd")
const Scavenge=preload("res://scripts/scavenge.gd")
const Standing=preload("res://scripts/standing.gd")
const F = preload("res://scripts/forest.gd")
const NAMES = ["WARDEN","GROWER","RAIDER","DEER","BOAR","SENTRY"]
const COLORS = ["6ee4f3","abe973","ff714f","f7b584","b28a87","ffca68"]
# Raiders and boars leave newcomers alone this long, unless attacked first.
const TRUCE = 60.
var brigade=preload("res://scripts/brigade.gd").new()
var minds = {}
var next_id = 0
var clock = 0.0
var population = 0.0
var raid = 20.0

func add(r,kind,pos,life=-1.):
	next_id+=1
	var a = {"pos":pos,"kind":kind,"hp":[14.,10.,8.,3.,5.,10.][kind],"left":false,"hit":0.0}
	if kind<3: r.Salvage.issue(r.state,a,-next_id,kind)
	r.state.life[next_id] = a
	minds[next_id] = {"home":pos,"target":pos,"plan":0.0,"fire":r.rng.randf(),"life":life,"route":[],"work":3.}
	return a

func populate(r):
	for i in 3:
		for j in 3:
			var home = r.map.sites[1+2*i]+Vector2i(j-1,1)
			add(r,i,r.map.pos(home))
	add(r,0,F.BASE+Vector2(93,-36))
	add(r,1,F.BASE+Vector2(-96,-32))
	for i in 16:
		add(r,3+i%2,wild(r))

func wild(r):
	for i in 40:
		var c = Vector2i(r.rng.randi_range(2,46),r.rng.randi_range(2,46))
		if not r.map.blocked.has(c): return r.map.pos(c)
	return r.SPAWN

# True while this raider or boar still lets players be.
func patient(s,k,b):
	return k in [2,4] and s.time<TRUCE and not b.get("angry",false)

# Attacking one ends the truce with every other of its kind close by.
func provoke(s,id):
	var a=s.life[id]
	for other in s.life:
		if s.life[other].kind==a.kind and s.life[other].pos.distance_to(a.pos)<200.: minds[other].angry=true

func hit(r,id,damage,p=null):
	if not r.state.life.has(id): return
	var a = r.state.life[id]
	a.hp-=damage*r.Salvage.reduction(a,a.kind<3)
	if a.kind in [3,4]:
		a.hit_at=r.state.time
		r.cue("deer" if a.kind==3 else "grunt",a.pos,.85)
	a.hit=0.17
	if p!=null and r.state.time<TRUCE: provoke(r.state,id)
	if p!=null and a.kind<3: Standing.struck(r,a.kind,a.hp<=0)
	if a.hp>0: return
	var c = r.map.cell(a.pos)
	if a.kind<5: Action.drop(r.state,a,"life")
	else: r.Breaks.emit(r.state,a.pos,"sentry")
	if a.kind<3: r.Salvage.drop(r.state,a,-id,a.kind)
	if p!=null:
		r.Gear.xp(p,6)
		r.Contracts.hunted(r,a.kind)
		if a.kind in [3,4]:
			p.bag[2]+=4 if p.trait==4 else 2
			r.message(p,"GAME MEAT RECOVERED")
		elif a.kind==2:
			p.bag[0]+=2
			r.message(p,"+2 SCRAP / Z TO SEARCH")
	elif not r.state.loot.has(c) and a.kind!=5:
		r.state.loot[c]=[1,5,4,6,6][a.kind]
	r.state.life.erase(id)
	minds.erase(id)

func news(r,msg):
	r.state.feed.push_front("%02d:%02d  "%[int(r.state.time/60),int(r.state.time)%60]+msg)
	if r.state.feed.size()>6: r.state.feed.pop_back()

func route(r,a,brain,dest):
	brain.route = Array(r.map.graph.get_point_path(r.map.cell(a.pos),r.map.cell(dest)))
	brain.plan = r.rng.randf_range(3.,7.)

func update(r,dt):
	clock-=dt
	if clock>0: return
	var step=0.10
	clock=step-0.001
	population-=step
	raid-=step
	var s = r.state
	Standing.update(r)
	r.Contracts.update(r)
	r.Cases.update(r)
	if population<=0:
		population=8
		var counts=[0,0,0,0,0,0]
		for a in s.life.values(): counts[a.kind]+=1
		for k in 5:
			if counts[k]<[4,4,4,8,8][k]:
				add(r,k,r.map.pos(r.map.sites[1+2*k]+Vector2i.DOWN) if k<3 else wild(r))
	if raid<=0:
		raid=r.rng.randf_range(22,37)
		var site = r.rng.randi_range(0,2)
		var point = r.map.pos(r.map.sites[1+site*2])
		for j in 4:
			var at = point+Vector2.from_angle(j*PI/2)*140
			if r.map.open(at) and s.mobs.size()<52: r.undead(at,j%3)
		news(r,["WARDENS UNDER SIEGE","FARM UNDER SIEGE","RAIDER CAMP OVERRUN"][site])
	if s.has("spray"):
		while not s.spray.is_empty() and s.time-s.spray[0][1]>.68: s.spray.pop_front()
	Fleet.update(r,step)
	Evacuation.prepare(r)
	brigade.prepare(r)
	for id in s.life.keys():
		if not s.life.has(id): continue
		var a=s.life[id]
		var k=a.kind
		var b=minds[id]
		a.hit=maxf(0,a.hit-step)
		b.fire-=step
		b.plan-=step
		b.work-=step
		if k==5:
			b.life-=step
			if b.life<=0:
				minds.erase(id)
				s.life.erase(id)
				continue
		var dir=Vector2.ZERO
		var speed=[32,22,37,34,30,0][k]*r.Water.pace(s,r.map.cell(a.pos))
		if k<3:
			a.running=false
			speed*=1.+.005*r.Salvage.perk(a,4)
			if a.has("upgrade") and s.time>=a.upgrade[0]+Scavenge.SHOW: a.erase("upgrade")
		if Evacuation.act(r,id,a,b,step):
			if a.has("sailor") and b.fire<=0:
				var deck=s.camps[k].craft
				if deck.has("invader"):
					var attacker=r.Hull.captain(s,deck.invader)
					if attacker!=null:
						Action.mark(a,s.time,34,.42,Vector2.RIGHT)
						if deck.invader>0: r.hurt(attacker,9)
						else: hit(r,s.camps[-deck.invader-1].craft.trip.pilot,1.7)
						b.fire=1.6
					continue
				if not Standing.hostile(s,k) or deck.get("raid",1)<0: continue
				for captain in s.players.values():
					if not r.Helm.aboard(captain) or captain.hp<=0: continue
					var range_px=a.pos.distance_to(captain.pos)
					if range_px>173. or r.map.trace(a.pos,a.pos.direction_to(captain.pos),range_px,s.builds)<range_px: continue
					var weapon=r.Salvage.item(a.kit,0)
					a.firing=a.pos.direction_to(captain.pos)
					a.left=a.firing.x<0
					a.until=s.time+.32
					Action.mark(a,s.time,20,.26,a.firing)
					s.shots.append([a.pos,captain.pos,s.time,r.Gear.TINT[weapon[2]]])
					r.cue("gun",a.pos,weapon[0])
					r.hurt(captain,roundi(8*Scavenge.power(weapon)),weapon[2])
					b.fire=1.5*Scavenge.interval(weapon)
					break
			continue
		if brigade.respond(r,id,a,b,speed,step): continue
		var best=235. if k==5 else 173.
		var target=null
		var group=""
		var key=0
		for z in s.mobs:
			var d=a.pos.distance_to(s.mobs[z].pos)
			if d<best:
				best=d
				target=s.mobs[z]
				group="z"
				key=z
		if k in [0,1,2,5]:
			for other in s.life:
				var npc=s.life[other]
				if not Standing.foes(s,k,npc.kind): continue
				var d=a.pos.distance_to(npc.pos)
				if d<best:
					best=d
					target=npc
					group="npc"
					key=other
		if k in [3,4] or (Standing.hostile(s,k) and not patient(s,k,b)):
			for p in s.players.values():
				var d=a.pos.distance_to(p.pos)
				if d<best and p.hp>0:
					best=d
					target=p
					group="player"
		if k==1 and b.work<=0 and not b.has("job"):
			b.work=8.
			var c=r.map.cell(a.pos)
			for plant in s.plots:
				if Settlement.Irrigation.reserved(s.camps[1],plant): continue
				var crop=s.plots[plant]
				if crop[2] and s.time>=crop[1] and r.map.pos(plant).distance_to(a.pos)<110:
					c=plant
					break
			if Settlement.Irrigation.reserved(s.camps[1],c): pass
			elif s.plots.has(c) and s.plots[c][2] and s.time>=s.plots[c][1]:
				s.plots.erase(c)
				Field.start(a,s.time,Field.REAP,r.map.pos(c))
				s.food+=1
				news(r,"GROWERS STORED A HARVEST")
			elif not s.loot.has(c) and not s.builds.has(c) and not s.plots.has(c) and s.plots.size()<45 and not (c-s.camps[1].at in s.camps[1].layout):
				s.plots[c]=[0,s.time+16,true]
				Field.start(a,s.time,Field.SOW,r.map.pos(c))
		if k in [3,4]: a.gait=0
		if target!=null and k in [3,4] and best<112:
			if not b.get("alarmed",false): a.alert_at=s.time
			b.alarmed=true
			a.gait=2
			if b.fire<=0:
				r.cue("flee" if k==3 else "boar",a.pos)
				b.fire=5.5
			dir=target.pos.direction_to(a.pos)
			if k==4 and best<68 and not (group=="player" and patient(s,k,b)):
				dir=-dir
				a.gait=3
				if best<18 and group=="player": r.hurt(target,8)
			speed=78*r.Water.pace(s,r.map.cell(a.pos))
		elif target!=null and k not in [3,4] and r.map.trace(a.pos,a.pos.direction_to(target.pos),best,s.builds if r.Helm.aboard(target) else null)>=best:
			if b.has("hunt"): Scavenge.stop(a,b)
			if b.has("job"): Settlement.cancel(a,b)
			a.left=target.pos.x<a.pos.x
			if b.fire<=0:
				b.fire=[1.0,2.2,1.5,0.,0.,0.38][k]
				var tint=COLORS[k]
				var power=1.
				if k<3:
					var gun=r.Salvage.item(a.kit,0)
					tint=r.Gear.TINT[gun[2]]
					b.fire*=Scavenge.interval(gun)*(1.-.005*r.Salvage.perk(a,3))
					power=Scavenge.power(gun)
					a.firing=a.pos.direction_to(target.pos)
					a.until=s.time+.32
					if best<26:
						Action.mark(a,s.time,34,.40,a.firing)
						r.cue("swing",a.pos)
					else:
						Action.mark(a,s.time,20,.26,a.firing)
						b.rounds=b.get("rounds",0)+1
						if b.rounds>=3:
							b.rounds=0
							a.mag=[s.time+.27,clampf(b.fire-.3,.15,.90)]
						r.Fire.shot(r,a.pos,target.pos,gun[2])
						r.cue("gun",a.pos,gun[0])
				else: r.cue("npc",a.pos,1.38)
				if k==5 or best>=26: s.shots.append([a.pos,target.pos,s.time,tint])
				if group=="z": r.zap(key,1.6*power,null)
				if group=="npc": hit(r,key,1.4*power)
				if group=="player": r.hurt(target,roundi(8*power),r.Salvage.item(a.kit,0)[2] if k<3 else 0)
			if best<54: dir=target.pos.direction_to(a.pos)
		elif k!=5:
			if k in [3,4]:
				b.alarmed=false
				# Briefly stop and forage between routes.
				if b.route.is_empty() and not b.has("graze_until"):
					b.graze_until=s.time+1.6+float(id%4)*.35
				if s.time<b.get("graze_until",0.): continue
				b.erase("graze_until")
			if k<3:
				if s.time<b.get("pause_until",0.): continue
				var call=Standing.rally(r,k)
				var prey=Standing.quarry(s,a.pos) if b.get("vendetta",0.)>s.time and Standing.hostile(s,k) else null
				if call!=null or prey!=null:
					# Drop everyday work, but keep any cargo for later.
					if b.has("job"): Settlement.cancel(a,b)
					if b.has("hunt"): Scavenge.stop(a,b)
					var dest=prey.pos if prey!=null else call
					if a.pos.distance_to(dest)>(60. if prey!=null else 74.):
						if b.plan<=0 or not b.get("called",false):
							route(r,a,b,dest)
							b.plan=1.6
							b.called=true
						while b.route.size()>0 and a.pos.distance_to(b.route[0])<6: b.route.pop_front()
						if b.route.size()>0:
							dir=a.pos.direction_to(b.route[0])
							a.left=dir.x<0
							a.running=true
							a.pos=r.map.slide(a.pos,dir*speed*1.7*step)
					continue
				b.erase("called")
				var crew=b.home.distance_to(r.map.pos(s.camps[k].at))<84.
				if crew and (b.has("job") or a.has("cargo") or (not b.has("hunt") and Settlement.urgent(s,k))):
					if Settlement.work(r,a,b,speed,step): continue
				if Scavenge.act(r,a,b,id,speed,step): continue
				if crew and Settlement.work(r,a,b,speed,step): continue
			if b.plan<=0:
				var dest=b.home+Vector2.from_angle(r.rng.randf()*TAU)*r.rng.randf_range(32,155)
				if k==0 and r.rng.randf()<0.4: dest=r.SPAWN
				if k==2:
					var distance=INF
					for c in s.loot:
						if s.loot[c] not in [1,3,4]: continue
						var d=r.map.pos(c).distance_to(a.pos)
						if d<distance:
							dest=r.map.pos(c)
							distance=d
				if k in [3,4]: dest=wild(r)
				if not r.map.open(dest): dest=b.home
				route(r,a,b,dest)
			if k==2:
				var cell=r.map.cell(a.pos)
				if s.loot.get(cell,-1) in [1,3,4]:
					s.loot.erase(cell)
					Field.start(a,s.time,Field.LOOT,r.map.pos(cell))
					s.stolen+=1
					a.hp+=2
					news(r,"RAIDERS SEIZED A CACHE")
					b.plan=0
			if b.route.size()>0:
				dir=a.pos.direction_to(b.route[0])
				if a.pos.distance_to(b.route[0])<6: b.route.pop_front()
		if dir!=Vector2.ZERO:
			if k in [3,4]:
				a.heading=dir
				if a.gait==0: a.gait=1
			a.left=dir.x<0
			a.pos=r.map.slide(a.pos,dir*speed*step)
