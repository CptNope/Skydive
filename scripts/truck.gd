extends RefCounted
# The other way out. An old truck stands somewhere in the outer forest. It needs
# scrap and three cans of fuel, and each camp has one. Then somebody has to stay
# with it while the engine warms up. The host runs everything.
const F=preload("res://scripts/forest.gd")
const Standing=preload("res://scripts/standing.gd")
const SCRAP=12        # Scrap to get it running.
const PRICE=8         # Scrap for a can from a camp that has nothing against you.
const THEFT=-25
const WARM=30.
const WAIT=12.        # Once someone is aboard and the engine is ready.
const HEALTH=100.
const PATCH=10.       # Health for one scrap while it runs.
const STALL=4         # Scrap that has to be replaced after it breaks down.
const REACH=52.
const GUARD=120.      # Warms up only while somebody stands this close.
const ABOARD=64.
const SPOT=330.       # Close enough to notice it.
const RUMOR=150.      # Everyone has heard of it by now.
const COLOR=Color("75e3e5")
const FUEL=Color("ff945f")

# Older hosts and districts without room for it have no truck.
static func of(s):
	return s.get("truck",{})

static func running(s):
	return of(s).get("run",-1.)>=0.

static func middle(t):
	return Vector2(t.at)*32.+Vector2(32,16)

static func begun(t):
	return t.fuel+t.parts>0 or t.run>=0.

static func fixed(t):
	return t.parts>=SCRAP and t.fuel>=3

# Runs saved before there was a truck get one as well, clear of anything built.
static func init(r):
	var s=r.state
	if s.has("truck"):
		r.map.park(s)
		return
	s.truck={}
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([s.seed,"truck"])
	var all=[]
	for x in range(4,F.N-5):
		for y in range(4,F.N-5): all.append(Vector2i(x,y))
	for i in range(all.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var c=all[i]
		all[i]=all[j]
		all[j]=c
	for at in all:
		if at.distance_to(F.CENTER)<16. or r.map.sites.any(func(c):return c.distance_to(at)<7.) or not fits(r,at): continue
		s.truck={"at":at,"fuel":0,"parts":0,"cans":[],"run":-1.,"wait":WAIT,"hp":HEALTH,"seen":false}
		r.map.park(s)
		if reachable(r,at): break
		s.truck={}
		r.map.park(s)
	if s.truck.is_empty(): return
	for k in 3: s.truck.cans.append(shelf(r,k,rng))

static func vacant(r,c):
	var s=r.state
	if not r.map.terrain.has(c) or r.map.blocked.has(c) or s.builds.has(c) or s.plots.has(c) or s.loot.has(c): return false
	for bag in s.drops.values():
		if r.map.cell(bag[0])==c: return false
	return true

# Two cells for the truck and a clear row in front of it.
static func fits(r,at):
	for x in 2:
		for y in 2:
			if not vacant(r,at+Vector2i(x,y)): return false
	for x in 2:
		for a in r.state.players.values()+r.state.life.values()+r.state.mobs.values():
			if a.pos.distance_to(r.map.pos(at+Vector2i(x,0)))<34.: return false
	return true

# The truck must not close a gap between trees.
static func reachable(r,at):
	var home=r.map.cell(F.BASE+Vector2(0,50))
	for x in range(-1,3):
		for y in range(-1,2):
			var c=at+Vector2i(x,y)
			if r.map.blocked.has(c) or not r.map.terrain.has(c): continue
			if r.map.graph.get_point_path(home,c).is_empty(): return false
	return true

# A spot by the cabin that the camp will not build on.
static func shelf(r,k,rng):
	var camp=r.state.camps[k]
	var home=r.map.cell(F.BASE+Vector2(0,50))
	var spots=[]
	for x in range(-3,4):
		for y in range(-3,5):
			var off=Vector2i(x,y)
			if maxi(absi(x),absi(y))<2 or off in camp.layout or not vacant(r,camp.at+off): continue
			if not r.map.graph.get_point_path(home,camp.at+off).is_empty(): spots.append(camp.at+off)
	return spots[rng.randi_range(0,spots.size()-1)] if not spots.is_empty() else camp.at+Vector2i(0,3)

static func occupies(s,c):
	var t=of(s)
	return not t.is_empty() and (c==t.at or c==t.at+Vector2i.RIGHT or c in t.cans)

# Which camp's can is within reach, or -1.
static func can_near(s,pos):
	var t=of(s)
	if t.is_empty(): return -1
	for k in 3:
		if t.cans[k]!=null and pos.distance_to(Vector2(t.cans[k])*32.+Vector2(16,16))<=36.: return k
	return -1

# 0 given, 1 sold, 2 taken.
static func deal(s,p,k):
	if Standing.of(s,k)>=Standing.FRIENDLY: return 0
	return 1 if not Standing.hostile(s,k) and p.bag[0]>=PRICE else 2

static func near(s,pos,reach=REACH):
	var t=of(s)
	return not t.is_empty() and pos.distance_to(middle(t))<=reach

static func crew(s,reach):
	return s.players.values().filter(func(p):return p.hp>0 and near(s,p.pos,reach))

# Same order here and in use(), so the words match what happens.
static func prompt(s,p):
	var t=of(s)
	var k=can_near(s,p.pos)
	if k>=0: return ["[E] TAKE FUEL / A GIFT","[E] BUY FUEL / %d SCRAP"%PRICE,"[E] STEAL FUEL / -TRUST"][deal(s,p,k)]
	if not near(s,p.pos): return ""
	if t.run>=0.:
		if t.hp<HEALTH and p.bag[0]>0: return "[E] PATCH THE TRUCK / 1 SCRAP"
		return "STAY CLOSE / %dS"%ceili(t.run) if t.run>0. else "WAITING FOR THE OTHERS"
	if t.parts<SCRAP: return "[E] FIX THE TRUCK / %d SCRAP"%mini(p.bag[0],SCRAP-t.parts) if p.bag[0]>0 else "NEEDS %d MORE SCRAP"%(SCRAP-t.parts)
	if t.fuel<3: return "NEEDS FUEL / THE CAMPS HAVE SOME"
	return "[E] START THE TRUCK"

# Returns true when E did something here.
static func use(r,p):
	var s=r.state
	var t=of(s)
	var k=can_near(s,p.pos)
	if k>=0:
		take(r,p,k)
		return true
	if not near(s,p.pos): return false
	# One press does one thing. Holding E must not also start the engine.
	if p.get("grip",false): return true
	if t.run>=0.:
		if t.hp<HEALTH and p.bag[0]>0:
			p.grip=true
			p.bag[0]-=1
			t.hp=minf(HEALTH,t.hp+PATCH)
			r.cue("metal",middle(t),1.1)
		return true
	p.grip=true
	if t.parts<SCRAP:
		var count=mini(p.bag[0],SCRAP-t.parts)
		if count<1:
			r.message(p,"NEEDS %d MORE SCRAP"%(SCRAP-t.parts))
			return true
		p.bag[0]-=count
		t.parts+=count
		t.seen=true
		r.Gear.xp(p,4)
		r.cue("metal",middle(t),.8)
		r.message(p,"TRUCK FIXED" if t.parts==SCRAP else "TRUCK / %d OF %d SCRAP"%[t.parts,SCRAP])
	elif t.fuel<3: r.message(p,"FUEL %d OF 3 / TRY THE CAMPS"%t.fuel)
	elif s.hold>=0.: r.message(p,"RESCUE ALREADY CALLED")
	elif not s.event.is_empty(): r.message(p,"FINISH THE BEACON DEFENSE")
	else:
		t.run=WARM
		t.wait=WAIT
		t.hp=HEALTH
		r.cue("engine",middle(t),.8)
		r.Beacon.announce(r,"ENGINE STARTED / GUARD THE TRUCK")
	return true

static func take(r,p,k):
	var s=r.state
	var t=of(s)
	var how=deal(s,p,k)
	t.cans[k]=null
	t.fuel+=1
	t.seen=true
	r.Gear.xp(p,4)
	r.cue("metal",p.pos,1.3)
	match how:
		0: r.message(p,"FUEL %d OF 3 / A GIFT"%t.fuel)
		1:
			p.bag[0]-=PRICE
			Standing.traded(r,k)
			r.message(p,"FUEL %d OF 3 / BOUGHT"%t.fuel)
		2:
			r.message(p,"FUEL %d OF 3 / STOLEN"%t.fuel)
			Standing.change(r,k,THEFT)

static func hurt(r,amount):
	var s=r.state
	var t=s.truck
	t.hp-=amount
	r.cue("metal",middle(t),.6)
	if t.hp>0.: return
	t.run=-1.
	t.parts=SCRAP-STALL
	t.hp=HEALTH
	r.cue("thunder",middle(t),1.4)
	r.Beacon.announce(r,"THE ENGINE DIED / %d SCRAP TO FIX"%STALL)

static func tick(r,dt):
	var s=r.state
	var t=of(s)
	if t.is_empty(): return
	for id in s.players:
		if s.players[id].has("grip") and not (r.controls.get(id,r.IDLE)[2]&8): s.players[id].erase("grip")
	if not t.seen and (s.time>=RUMOR or not crew(s,SPOT).is_empty()):
		t.seen=true
		r.Beacon.announce(r,"AN OLD TRUCK / IT MIGHT STILL RUN" if s.time<RUMOR else "WORD OF AN OLD TRUCK / SEE YOUR MAP")
	if t.run<0.: return
	if floori(s.time/.85)!=floori((s.time-dt)/.85): r.cue("engine",middle(t),1. if t.run>0. else 1.2)
	if t.run>0.:
		if crew(s,GUARD).is_empty(): return
		t.run=maxf(0.,t.run-dt)
		if t.run==0.: r.Beacon.announce(r,"READY TO GO / GET IN THE TRUCK")
		return
	var aboard=crew(s,ABOARD).size()
	if aboard==0: return
	t.wait=maxf(0.,t.wait-dt)
	if t.wait==0. or aboard==s.players.values().filter(func(p):return p.hp>0).size(): s.result="DROVE OUT"

# The goal at the top of the screen, or "" to show the usual one.
static func words(s,p,short=false):
	var t=of(s)
	if t.is_empty(): return ""
	if t.run>0.:
		if crew(s,GUARD).is_empty(): return "GO TO THE TRUCK"
		return "ENGINE  %02dS"%ceili(t.run) if short else "GUARD THE TRUCK  %02dS"%ceili(t.run)
	if t.run==0.: return "GET IN  %02dS"%ceili(t.wait)
	if s.hold>=0. or not (begun(t) or near(s,p.pos,SPOT)): return ""
	# With both plans under way, they take turns.
	var turn=int(s.time/3.)
	if s.cells>0 and not near(s,p.pos,SPOT) and turn%2: return ""
	if fixed(t): return "START THE TRUCK"
	if short: return "TRUCK FUEL %d/3"%t.fuel if turn%4<2 else "TRUCK FIX %d/%d"%[t.parts,SCRAP]
	return "TRUCK  FUEL %d/3  FIX %d/%d"%[t.fuel,t.parts,SCRAP]
