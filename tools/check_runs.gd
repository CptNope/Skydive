extends SceneTree
# Can every generated district be won? Prints each seed that cannot.
# Optional arguments after --: number of seeds, first seed.
const Run=preload("res://scripts/run.gd")
const Forest=preload("res://scripts/forest.gd")
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func problems(map):
	var found=[]
	var start=map.cell(Run.SPAWN)
	if map.targets.size()!=3: found.append("%d fuse sites"%map.targets.size())
	for c in map.targets:
		if map.supplies.get(c,-1)!=0: found.append("no fuse at %s"%c)
		if map.graph.get_point_path(start,c).is_empty(): found.append("no route to fuse %s"%c)
	return found

# Walk with ordinary controls. The survivor is shielded, never moved by the test.
func walk(r,goal,near):
	var p=r.state.players[1]
	var route=[]
	for i in 3600:
		p.shield=900.
		p.hp=100
		if p.pos.distance_to(goal)<near: return true
		if i%10==0: route=Array(r.map.graph.get_point_path(r.map.cell(p.pos),r.map.cell(goal)))
		while route.size()>1 and p.pos.distance_to(route[0])<7: route.pop_front()
		if route.is_empty(): return false
		r.controls[1]=[p.pos.direction_to(route[0]),Vector2.RIGHT,2]
		r.tick(.05)
	return false

func hold_e(r,done):
	for i in 200:
		if done.call(): return true
		r.state.players[1].shield=900.
		r.controls[1]=[Vector2.ZERO,Vector2.RIGHT,8]
		r.tick(.05)
	return done.call()

func rescue(world_seed):
	var r=Run.new(world_seed)
	r.join(1)
	for i in 3:
		if not walk(r,r.map.pos(r.map.targets[i]),14.): return "could not walk to fuse %d"%(i+1)
		if not hold_e(r,func():return r.state.cells==i+1): return "could not take fuse %d"%(i+1)
	if not walk(r,Run.SPAWN,14.): return "could not return to the radio"
	if not hold_e(r,func():return r.state.hold>=0.): return "radio did not start"
	# Zero on the clock is not enough. Someone has to stand in the ring.
	if not walk(r,r.map.pos(r.map.targets[0]),14.): return "could not leave the ring"
	while r.state.hold>0.:
		r.state.players[1].shield=900.
		r.controls[1]=Run.IDLE
		r.tick(.05)
	if r.state.result!="": return "ended outside the ring"
	walk(r,Run.SPAWN,14.)
	return "" if r.state.result=="EXTRACTED" else "result was '%s'"%r.state.result

func _initialize():
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if args.size()>0 else 200
	var first=int(args[1]) if args.size()>1 else 10000
	for world_seed in [47310]+range(first,first+count):
		var map=Forest.new(world_seed)
		for text in problems(map): check(false,"Seed %d: %s"%[world_seed,text])
	# Prove that the detector notices a sealed cabin.
	var sealed=Forest.new(47310)
	for x in range(-1,2):
		for y in range(-1,2):
			if x or y: sealed.graph.set_point_solid(sealed.targets[0]+Vector2i(x,y))
	check(problems(sealed).size()==1,"Did not detect a sealed fuse")
	print("Checked %d districts for reachable fuses"%(count+1))
	for world_seed in [47310,first,first+1]:
		var text=rescue(world_seed)
		check(text=="","Seed %d: %s"%[world_seed,text])
		if text=="": print("Extracted on seed ",world_seed)
	print("Run failures ",errors)
	quit(1 if errors else 0)
