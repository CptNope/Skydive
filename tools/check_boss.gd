extends SceneTree
# Cinderhorn's three attacks. Simulation only, no player saves or ports.
const Run=preload("res://scripts/run.gd")
const B=preload("res://scripts/beacon.gd")
const Vault=preload("res://scripts/vault.gd")
const Display=preload("res://scripts/display.gd")
const STEP=1./60.
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

# An empty clearing with Cinderhorn in it and nothing else alive.
func scene(gap=100.,players=1):
	var r=Run.new(47310)
	for i in players: r.join(i+1)
	var s=r.state
	for group in ["life","mobs","loot","drops"]: s[group].clear()
	r.ecology.minds.clear()
	r.ecology.population=99999.
	r.ecology.raid=99999.
	r.timer=99999.
	s.job_at=[99999.,99999.,99999.]
	s.case_at=99999.
	r.map.blocked.clear()
	for x in range(1,48):
		for y in range(1,48): r.map.graph.set_point_solid(Vector2i(x,y),false)
	var fire=r.map.cell(Run.SPAWN)+Vector2i(0,9)
	r.structure(fire,4)
	s.event={"cell":fire,"wave":3,"when":0.,"boss":-1,"expires":9999.,"windup":0.,"next":9999.,"target":Vector2.ZERO}
	r.undead(s.players[1].pos-Vector2(gap,0),2,true)
	var a=s.mobs[r.serial]
	a.boss=true
	a.hp=9999.
	a.max_hp=9999.
	s.event.boss=r.serial
	return [r,s.players[1],a]

func begin(q,kind):
	var s=q[0].state
	B.prepare(q[0],s.event,q[2],q[1])
	for i in 200:
		if B.attack(s.event)==kind: return true
		s.event.windup=0.
		B.prepare(q[0],s.event,q[2],q[1])
	check(false,"Never used attack %d"%kind)
	return false

func finish(q,motion=Vector2.ZERO,flags=0,seconds=2.6):
	for i in int(seconds/STEP):
		q[0].controls[1]=[motion,Vector2.RIGHT,flags if i==0 else 0]
		q[0].tick(STEP)

func attacks():
	for kind in 3:
		var name=["Slam","Charge","Breath"][kind]
		var q=scene()
		if not begin(q,kind): continue
		var e=q[0].state.event
		check(B.danger(q[0].map,e,q[1].pos),name+" does not threaten its own target")
		var stood=q[2].pos
		var wait=B.WINDUP[kind]
		check(wait>=1.3,"%s gives only %.1f seconds"%[name,wait])
		for i in int(wait/STEP)-2: q[0].tick(STEP)
		check(q[2].pos==stood and q[1].hp==100,name+" moved or landed early")
		finish(q,Vector2.ZERO,0,1.2)
		check(q[1].hp==100-B.DAMAGE[kind],"%s dealt %d"%[name,100-q[1].hp])
		# Walking the right way is always enough, from the worst place to stand.
		q=scene(140. if kind==B.BREATH else 100.)
		if not begin(q,kind): continue
		q[2].hp=9999.
		q[0].state.mobs[q[0].state.event.boss].hit=99.
		finish(q,[Vector2.RIGHT,Vector2.DOWN,Vector2.DOWN][kind],0,B.WINDUP[kind]+.7)
		check(q[1].hp==100,"%s cannot be walked out of: lost %d"%[name,100-q[1].hp])
		# A dodge through the moment it lands works as well.
		q=scene()
		if not begin(q,kind): continue
		var land=B.WINDUP[kind]+(.10 if kind==B.CHARGE else 0.)
		for i in int((land-.1)/STEP): q[0].tick(STEP)
		q[0].controls[1]=[Vector2.DOWN,Vector2.RIGHT,512]
		q[0].tick(STEP)
		q[0].controls[1]=Run.IDLE
		for i in 25: q[0].tick(STEP)
		check(q[1].hp==100,name+" went through a dodge")

func shapes():
	# He stops short of anything solid instead of running through it.
	var q=scene(200.)
	var wall=q[0].map.cell(q[2].pos+Vector2(130,0))
	q[0].structure(wall,1)
	q[0].map.blocked[wall]=true
	var e=q[0].state.event
	B.prepare(q[0],e,q[2],q[1])
	e.attack=B.CHARGE
	e.windup=q[0].state.time+.1
	check(e.reach<130.,"The lane runs through a wall")
	check(not B.danger(q[0].map,e,q[1].pos),"The lane reaches past the wall")
	finish(q,Vector2.ZERO,0,.8)
	check(q[0].map.open(q[2].pos) and q[2].pos.x<q[0].map.pos(wall).x,"Cinderhorn ended inside a wall")
	check(q[1].hp==100,"The charge went through a wall")
	# Cover stops the fire.
	q=scene(120.)
	wall=q[0].map.cell(q[2].pos+Vector2(64,0))
	q[0].structure(wall,1)
	q[0].map.blocked[wall]=true
	e=q[0].state.event
	B.prepare(q[0],e,q[2],q[1])
	e.attack=B.BREATH
	check(not B.danger(q[0].map,e,q[1].pos),"Fire burns through a wall")
	check(B.danger(q[0].map,e,e.from+Vector2(30,0)) and not B.danger(q[0].map,e,e.from-Vector2(40,0)),"The cone points the wrong way")
	# Everyone in the way is hit once, and nobody else.
	q=scene(100.,3)
	if begin(q,B.CHARGE):
		q[0].state.players[2].pos=q[1].pos+Vector2(60,10)
		q[0].state.players[3].pos=q[1].pos+Vector2(0,70)
		finish(q)
		check(range(1,4).map(func(i):return q[0].state.players[i].hp)==[76,76,100],"The charge hit %s"%[range(1,4).map(func(i):return q[0].state.players[i].hp)])

func breath_range():
	var q=scene(B.FLAME)
	var event=q[0].state.event
	event.seen=[B.SLAM,B.CHARGE]
	B.prepare(q[0],event,q[2],q[1])
	check(B.attack(event)==B.BREATH and B.danger(q[0].map,event,q[1].pos),"Breath missing at cone edge")
	q[1].pos.x+=1.
	check(not B.danger(q[0].map,event,q[1].pos),"Breath past cone edge")
	B.prepare(q[0],event,q[2],q[1])
	check(B.attack(event)!=B.BREATH,"Breath selected out of range")

func order():
	var q=scene(110.)
	var e=q[0].state.event
	var used=[]
	for i in 60:
		q[2].pos=q[1].pos-Vector2([110.,240.,40.][i%3] if i>2 else 110.,0)
		B.prepare(q[0],e,q[2],q[1])
		used.append(B.attack(e))
		e.windup=0.
	check(used.slice(0,3)==[0,1,2],"The first three were %s"%[used.slice(0,3)])
	for k in 3: check(used.count(k)>=8,"Attack %d was used %d times in 60"%[k,used.count(k)])
	for i in range(1,used.size()): check(used[i]!=used[i-1],"The same attack twice in a row")

func saves():
	for moment in ["warning","running"]:
		var q=scene()
		if not begin(q,B.CHARGE): return
		if moment=="running":
			while q[0].state.event.rush.is_empty(): q[0].tick(STEP)
			for i in 5: q[0].tick(STEP)
		var data=bytes_to_var(var_to_bytes(q[0].pack()))
		check(Vault.valid(data) and data[1].event==q[0].state.event,"Changed in the save while "+moment)
		var other=Run.new(1)
		check(other.unpack(data),"Did not load while "+moment)
		for i in 180: other.tick(STEP)
		check(other.state.event.is_empty() or other.state.event.get("rush",{}).is_empty(),"Stuck after loading while "+moment)
	# A fight saved before the new attacks existed.
	var q=scene()
	var e=q[0].state.event
	e.windup=q[0].state.time+.5
	e.target=q[1].pos
	finish(q,Vector2.ZERO,0,.8)
	check(q[1].hp==72,"An older fight lost its slam")

# Whole fights against a survivor who circles and never misses. One of them fires
# all the time, which is the fastest a fight can go. The other fires half the time.
func fights():
	for run in [[47310,1.],[99,1.],[31337,1.],[47310,.5],[99,.5],[31337,.5]]:
		var world_seed=run[0]
		var r=Run.new(world_seed)
		r.join(1)
		var s=r.state
		var p=s.players[1]
		var fire=null
		for step in [Vector2i(0,1),Vector2i(1,0),Vector2i(-1,0),Vector2i(1,1),Vector2i(-1,1)]:
			var c=r.map.cell(p.pos)+step
			if fire==null and not r.map.blocked.has(c) and not s.loot.has(c): fire=c
		r.structure(fire,4,24)
		B.start(r,p)
		check(not s.event.is_empty(),"The fire did not start a defense")
		var seen={}
		var clock=0.
		while not s.event.is_empty() and clock<130.:
			clock+=.05
			p.hp=100
			p.shield=1.
			p.reserve=200
			if s.builds.has(fire): s.builds[fire][1]=24
			var foe=s.mobs.get(s.event.boss)
			var aim=Vector2.RIGHT if foe==null else p.pos.direction_to(foe.pos)
			r.controls[1]=[Vector2.from_angle(clock),aim,1 if fmod(clock,1.)<run[1] else 0]
			r.tick(.05)
			if s.event.is_empty(): break
			if s.event.windup>0: seen[B.attack(s.event)]=true
			if s.mobs.has(s.event.boss): check(Rect2(16,16,1536,1536).has_point(s.mobs[s.event.boss].pos),"Cinderhorn left the map")
		check(s.event.is_empty() and seen.size()>=(2 if run[1]==1. else 3),"World %d: ended %s, attacks %s"%[world_seed,s.event.is_empty(),seen.keys()])
		check(s.wins==1,"World %d was lost"%world_seed)
		print("World %d, firing %d%% of the time: %.0f seconds, attacks seen %s"%[world_seed,100*run[1],clock,seen.keys()])

func _initialize():
	attacks()
	shapes()
	breath_range()
	order()
	saves()
	fights()
	for text in B.WARN+["YOU ARE CLEAR"]:
		check(text.length()<=18,"Too wide: "+text)
		for l in text: check(l in Display.CHARS,"No letter "+l)
	print("Boss failures ",errors)
	quit(1 if errors else 0)
