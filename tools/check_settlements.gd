extends SceneTree
# Simulation-only checks. No player saves, external services or ports.
const Run=preload("res://scripts/run.gd")
const Camp=preload("res://scripts/settlement.gd")
const AI=preload("res://scripts/scavenge.gd")
const Gear=preload("res://scripts/gear.gd")
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func roundtrip(r):
	var path="user://camp-check-%d-%d.tmp"%[OS.get_process_id(),Time.get_ticks_usec()]
	var loaded=Run.new(1)
	check(r.save_run(path) and loaded.read_run(path),"Could not load camp save")
	Run.Vault.erase(path)
	return loaded

func simulation():
	var r=Run.new(47310)
	r.join(1)
	var s=r.state
	s.players[1].shield=500.
	var stages=[0,0,0]
	var carried=false
	var working=false
	var initial=r.map.objects.size()
	# Five minutes. Camps usually finish building in under four.
	for frame in 3000:
		r.tick(.1)
		for k in 3:
			var camp=s.camps[k]
			stages[k]|=1<<camp.stage
			check(Camp.enough(camp.stock,Vector3i.ZERO),"Negative stock")
		if not carried or not working:
			for a in s.life.values():
				if a.has("cargo"): carried=true
				if a.has("labor"): working=true
		if frame==105:
			var copy=roundtrip(r)
			check(s.camps==copy.state.camps and s.life==copy.state.life,"Lost stock or workers")
			check(copy.ecology.minds==r.ecology.minds,"Lost active jobs")
			for i in 20: copy.tick(.1)
	check(carried and working and r.map.objects.size()<initial,"No physical harvest and hauling")
	check(stages==[15,15,15],"Missed a stage in the reference district")
	var loaded=roundtrip(r)
	for k in 3:
		var camp=s.camps[k]
		check(camp.hauls>0 and camp.made>0 and camp.built==10,"Missing deliveries, crafts or buildings")
		for i in 6:
			var c=camp.at+camp.layout[i]
			check(Camp.own(s,c,k) and loaded.state.builds[c]==s.builds[c],"Building ownership")
			check(loaded.map.blocked.has(c)==(i>=2),"Restored collision")
		print(Camp.NAMES[k]," deliveries ",camp.hauls," crafts ",camp.made," stage ",camp.stage)
	for c in r.map.targets:
		check(not r.map.graph.get_point_path(r.map.cell(r.SPAWN),c).is_empty(),"Blocked fuse route")
	var first=s.camps[0]
	var bench=first.at+first.layout[0]
	r.hit_build(bench,100)
	check(first.stage==0 and first.built==9,"Workshop loss not reflected")
	for i in 600:
		if first.stage==3: break
		r.tick(.1)
	check(first.stage==3,"Crew failed to rebuild")
	check(var_to_bytes(r.Salvage.snapshot(s)).size()<131072,"Oversized network snapshot")
	print("Checked growth, carrying, route safety, damage, rebuilding and saves")

func transactions():
	var r=Run.new(47310)
	r.join(1)
	var s=r.state
	s.erase("camps")
	r=roundtrip(r)
	s=r.state
	check(s.camps.size()==3,"Legacy world missing camps")
	var a=s.life[1]
	var camp=s.camps[0]
	var first=camp.at+camp.layout[0]
	r.structure(first,3)
	var second=camp.at+Camp.SPARES[0]
	s.loot[second]=0
	var third=camp.at+Camp.SPARES[1]
	s.drops[999]=[r.map.pos(third),3,a.kit]
	var tile=Camp.plan(r,0)[0]
	check(tile not in [first,second,third],"Covered construction, fuse or bag")
	check(not Camp.place(r,a,tile,0),"Building without stock")
	camp.stock=Vector3i(10,10,10)
	check(Camp.place(r,a,tile,0) and camp.stock==Vector3i(6,10,9),"Workshop cost")
	check(s.builds[first].size()==2 and s.loot[second]==0 and s.drops.has(999),"Changed protected tile")
	a.kit=PackedByteArray([5,0,0,0,0,1,8,0,0,0,0,1])
	a.pos=r.map.pos(tile+Vector2i.DOWN)
	for slot in 5:
		s.time+=20.
		var g=[7 if slot==0 else 8+3*(slot-1),4,2,3,4,20]
		var old=AI.slots(a.kit)[slot]
		var before=camp.stock
		check(Camp.craft(r,a,tile,g),"Craft failed")
		check(camp.stock==before-Camp.RECIPES[slot],"Wrong recipe cost")
		check(AI.slots(a.kit)[slot]==g,"Crafted piece missing")
		if not old.is_empty(): check(s.drops[r.serial][2]==PackedByteArray(old),"Displaced gear lost")
		s.time+=20.
		check(not Camp.craft(r,a,tile,g),"Equal item consumed materials")
	var kit=a.kit.duplicate()
	r.ecology.hit(r,1,1000.)
	check(s.drops[-1][2]==kit,"Crafted outfit changed on death")
	print("Checked legacy data, protected sites, budgets and five recoverable equipment slots")

func _initialize():
	transactions()
	simulation()
	print("Settlement failures ",errors)
	quit(1 if errors else 0)
