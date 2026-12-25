extends SceneTree
# The first minute. Simulation only, no player saves or ports.
const Run=preload("res://scripts/run.gd")
const Life=preload("res://scripts/life.gd")
const STEP=.05
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

# One player and one neighbor in an empty clearing.
func scene(kind,gap):
	var r=Run.new(47310)
	r.join(1)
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
	r.ecology.add(r,kind,s.players[1].pos+Vector2(gap,0))
	return [r,s.players[1],r.ecology.next_id]

# Lowest health while the player stands still for a while.
func stand(q,seconds):
	var low=q[1].hp
	for i in int(seconds/STEP):
		q[0].tick(STEP)
		low=mini(low,q[1].hp)
	return low

func arrivals():
	var early=0
	var late=0
	for n in 12:
		var r=Run.new(900+n*41)
		r.join(1)
		r.ecology.raid=99999.
		var p=r.state.players[1]
		var seen={}
		while r.state.time<120.:
			# Only the arrivals matter here.
			p.hp=100
			r.tick(STEP)
			for id in r.state.mobs:
				if seen.has(id): continue
				seen[id]=true
				var t=r.state.time
				var kind=r.state.mobs[id].kind
				check(t>=Run.QUIET,"A zombie came %.1f seconds in"%t)
				check(kind!=1 or t>40.,"A runner came %.1f seconds in"%t)
				check(kind!=2 or t>70.,"A brute came %.1f seconds in"%t)
				if t<60.: early+=1
				else: late+=1
	check(early>=12*8 and early<=12*22,"The first minute brought %d zombies in 12 runs"%early)
	check(late>early*1.8,"The second minute was no busier: %d then %d"%[early,late])

func truce():
	for kind in [2,4]:
		var who="raider" if kind==2 else "boar"
		var q=scene(kind,50.)
		check(stand(q,12.)==100,"A %s attacked a newcomer first"%who)
		q=scene(kind,50.)
		q[0].state.time=Life.TRUCE
		check(stand(q,12.)<100,"The %s truce never ended"%who)
		q=scene(kind,50.)
		q[0].ecology.hit(q[0],q[2],.5,q[1])
		check(stand(q,12.)<100,"A wounded %s did not fight back"%who)
		q=scene(kind,50.)
		q[0].ecology.add(q[0],kind,q[1].pos+Vector2(90,0))
		var friend=q[0].ecology.next_id
		q[0].ecology.add(q[0],kind,q[1].pos+Vector2(400,0))
		var stranger=q[0].ecology.next_id
		q[0].ecology.hit(q[0],q[2],99.,q[1])
		check(q[0].ecology.minds[friend].get("angry",false),"A %s ignored an attack on its neighbor"%who)
		check(not q[0].ecology.minds[stranger].get("angry",false),"A %s far away joined in"%who)
		# Damage from zombies or other camps is not the player's doing.
		q=scene(kind,50.)
		q[0].ecology.hit(q[0],q[2],.5)
		check(not q[0].ecology.minds[q[2]].get("angry",false),"A %s blamed the player for someone else"%who)

# How many of 200 fallen zombies leave ammunition.
func rounds(clip,reserve,time):
	var q=scene(3,900.)
	var r=q[0]
	var s=r.state
	s.time=time
	q[1].clip=clip
	q[1].reserve=reserve
	var found=0
	for i in 200:
		s.loot.clear()
		r.undead(q[1].pos+Vector2(60,0),0)
		r.zap(r.serial,99.,q[1])
		if 1 in s.loot.values(): found+=1
	return found

func supply():
	var low=rounds(4,0,30.)
	var stocked=rounds(16,80,30.)
	var later=rounds(4,0,Run.SUPPLY)
	check(low>=75 and low<=125,"%d of 200 left rounds for an empty gun"%low)
	check(stocked<35,"%d of 200 left rounds for a full pack"%stocked)
	check(later<35,"%d of 200 still left rounds after the opening"%later)

func _initialize():
	arrivals()
	truce()
	supply()
	print("Start failures ",errors)
	quit(1 if errors else 0)
