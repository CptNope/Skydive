extends SceneTree
const Run=preload("res://scripts/run.gd")
const Camp=preload("res://scripts/settlement.gd")
const F=preload("res://scripts/forest.gd")
const Fire=preload("res://scripts/wildfire.gd")
var errors=0

func check(ok,why):
	if not ok:
		errors+=1
		push_error(why)

func setup():
	var r=Run.new(47310)
	r.join(1)
	var s=r.state
	s.life.clear()
	s.loot.clear()
	s.mobs.clear()
	r.ecology.minds.clear()
	r.ecology.population=999.
	r.ecology.raid=999.
	r.timer=999.
	s.job_at=[999.,999.,999.]
	s.case_at=999.
	s.players[1].shield=999.
	s.players[1].pos=F.BASE
	return r

func burn(r,cell):
	check(Fire.ignite(r,cell,0),"Ignition "+str(cell))
	for i in 37:
		r.state.time+=.25
		Fire.advance(r,r.Front.read(r.state),.25)

func animals():
	for species in [3,4]:
		var r=setup()
		var s=r.state
		var origin=s.camps[0].at
		var c=origin+Vector2i.RIGHT
		s.time=70.
		s.players[1].pos=r.map.pos(c)+Vector2(27.,0)
		var animal=r.ecology.add(r,species,r.map.pos(c))
		r.structure(c+Vector2i.RIGHT,1)
		r.map.terrain[origin]=0
		Fire.ignite(r,origin,0)
		var start=animal.pos
		for j in 9:
			s.time+=.1
			r.ecology.update(r,.1)
			if j==0: check(animal.gait==2 and animal.has("fleeing"),"Not fleeing "+str(species))
			check(not s.fires.has(r.map.cell(animal.pos)) and r.map.open(animal.pos),"Escaped through fire or wall")
		check(start.distance_to(animal.pos)>40.,"Failed to run around wall "+str(animal.pos))
		s.fires.clear()
		r.ecology.update(r,.1)
		check(not animal.has("fleeing"),"Did not settle")

func defend():
	for k in 3:
		var r=setup()
		var s=r.state
		var camp=s.camps[k]
		var c=camp.at+camp.layout[0]
		var a=r.ecology.add(r,k,r.map.pos(camp.at))
		var b=r.ecology.minds[r.ecology.next_id]
		a.cargo=Vector3i(5,0,1)
		b.job={"kind":2}
		a.labor=[2,0.,1.]
		r.structure(c,3)
		s.builds[c].append_array([k,0])
		check(Fire.ignite(r,c,0),"Workbench")
		r.tick(.1)
		check(not a.has("splash") and a.responding==c and not b.has("job") and a.has("cargo"),"Job interrupt "+str(k))
		for i in 28:
			if a.has("splash"): break
			r.tick(.1)
		check(a.has("splash") and a.get("pail",false),"Throw without water")
		var loaded=Run.new(1)
		check(loaded.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Response save")
		for j in 12:
			r.tick(.1)
			loaded.tick(.1)
		check(s.fires.is_empty() and loaded.state.fires.is_empty() and s.has("spray"),"No water impact "+str(k))
		check(Camp.own(s,c,k) and s.builds[c][1]>0,"Bench lost")
		check(not a.has("responding"),"Responder stuck")

func recover():
	var r=setup()
	var s=r.state
	var camp=s.camps[0]
	var hut=camp.at+Vector2i.UP
	var bench=camp.at+camp.layout[0]
	var wall=camp.at+camp.layout[2]
	var bed=camp.at+Vector2i(0,2)
	var guest=F.new(s.seed)
	camp.stock=Vector3i(0,12,12)
	for spec in [[bench,3,0],[wall,0,2],[bed,5,-1]]:
		r.structure(spec[0],spec[1])
		if spec[2]>=0: s.builds[spec[0]].append_array([0,spec[2]])
		else: s.plots[bed]=[1,50.,false,10.]
		Fire.ignite(r,spec[0],0)
	burn(r,hut)
	check(s.recovery.size()==4 and not s.builds.has(bench),"Lost burn records "+str(s.recovery))
	guest.apply_changes(s)
	check(not guest.blocked.has(hut),"Cabin still blocks guest")
	check(not r.Salvage.snapshot(s).has("recovery"),"Host ledger in packets")
	var restored=Run.new(12)
	check(restored.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Recovery save")
	r=restored
	s=r.state
	camp=s.camps[0]
	for i in 3: r.ecology.add(r,0,r.map.pos(camp.at+Vector2i(i-1,0)))
	for j in 1800:
		r.tick(.1)
		if s.recovery.is_empty(): break
	guest.apply_changes(r.Salvage.snapshot(s))
	check(s.recovery.is_empty() and camp.get("recovered",0)==4,"Pending "+str(s.recovery)+" stock "+str(camp.stock))
	check(camp.hauls>=3,"No supply runs")
	check(Camp.own(s,bench,0) and Camp.own(s,wall,0),"Ownership lost")
	check(s.plots.has(bed) and s.plots[bed][0]==1,"Lost plant")
	check(r.map.objects.get(hut)=="hut" and guest.objects.get(hut)=="hut","Lost cabin")
	for q in guest.owners:
		if guest.owners[q]==hut: check(guest.blocked.has(q) and guest.graph.is_point_solid(q) and not guest.scars.has(q),"Guest footprint")
	check(not s.broken[r.Water.index(hut)],"Ruin persisted")
	print("Stock runs ",camp.hauls," sites ",camp.get("recovered",0))

func protect():
	var r=setup()
	var s=r.state
	var camp=s.camps[1]
	var c=camp.at+Vector2i(-1,1)
	camp.stock=Vector3i(20,10,5)
	r.structure(c,0)
	burn(r,c)
	var a=r.ecology.add(r,1,r.map.pos(camp.at))
	var job={"kind":7,"cell":c,"data":0}
	for check_type in 4:
		if check_type==0: s.drops[21]=[r.map.pos(c),0,[],0.]
		if check_type==1: s.players[1].pos=r.map.pos(c)
		if check_type==2: s.loot[c]=0
		if check_type==3: r.structure(c,1)
		Camp.Recovery.finish(r,a,job)
		check(camp.stock==Vector3i(20,10,5) and r.Water.kind(s,c)==(1 if check_type==3 else -1),"Protected site "+str(check_type))
		s.drops.clear()
		s.players[1].pos=F.BASE
		s.loot.erase(c)

func relocate():
	var r=setup()
	var s=r.state
	var camp=s.camps[0]
	var c=camp.at+camp.layout[0]
	camp.stock=Vector3i(16,8,6)
	r.structure(c,3)
	s.builds[c].append_array([0,0])
	burn(r,c)
	s.drops[21]=[r.map.pos(c),0,[],0.]
	Camp.plan(r,0)
	check(c==camp.at+camp.layout[0],"Relocated too early")
	s.time+=21.
	Camp.plan(r,0)
	var spare=camp.at+camp.layout[0]
	check(c!=spare and s.recovery.has(spare) and not s.recovery.has(c),"No spare site")
	var a=r.ecology.add(r,0,r.map.pos(camp.at))
	Camp.Recovery.finish(r,a,{"kind":7,"cell":spare,"data":3})
	check(Camp.own(s,spare,0) and s.drops.has(21) and not s.builds.has(c),"Camp overwrote a bag")
	check(camp.stock==Vector3i(12,8,5),"Relocation cost")

func pair():
	var r=setup()
	var s=r.state
	var home=s.camps[0].at
	var crew=[]
	for x in [-1,1]:
		var c=home+Vector2i(x,1)
		r.structure(c,3)
		s.builds[c].append_array([0,0 if x<0 else 1])
		Fire.ignite(r,c,0)
		crew.append(r.ecology.add(r,0,r.map.pos(home)))
	r.tick(.1)
	check(crew[0].get("responding")==home+Vector2i(-1,1) and crew[1].get("responding")==home+Vector2i(1,1),"Duplicate target")
	for i in 30: r.tick(.1)
	check(s.fires.is_empty() and s.cisterns[home+Vector2i.LEFT]==4,"Missing coordinated throws")

func channels():
	for kind in [2,9,10]:
		var r=setup()
		var s=r.state
		var camp=s.camps[0]
		var c=camp.at+Vector2i(0,2)
		camp.stock=Vector3i(15,10,10)
		r.Water.ensure(s)
		r.structure(c,6)
		r.structure(c,kind)
		if kind==9: s.water.depth[r.Water.index(c)]=12
		burn(r,c)
		check(r.Water.kind(s,c)==6 and s.recovery[c].type==kind,"Lost channel "+str(kind))
		var a=r.ecology.add(r,0,r.map.pos(camp.at))
		Camp.Recovery.finish(r,a,{"kind":7,"cell":c,"data":kind})
		check(r.Water.kind(s,c)==kind and r.Water.cut(s,c) and not s.recovery.has(c),"Lost crossing "+str(kind))
		check(r.map.blocked.has(c)==(kind==2),"Gate collision")
		if kind==9: check(r.Water.depth(s,c)==12,"Bridge drained the channel")

func _initialize():
	channels()
	pair()
	relocate()
	animals()
	defend()
	recover()
	protect()
	print("Brigade failures ",errors)
	quit(1 if errors else 0)
