extends SceneTree
const R=preload("res://scripts/run.gd")
const Supply=R.Supply
const W=R.Water
const I=R.Life.Settlement.Irrigation
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func district(r,river=true):
	var s=r.state
	for key in ["mobs","life","loot","plots"]: s[key].clear()
	for cell in s.cisterns.keys(): r.structure(cell,-1)
	s.erase("water")
	for p in s.players.values():
		p.shield=999.
		p.pos=r.map.pos(Vector2i(18,25))
	r.ecology.minds.clear()
	r.ecology.raid=999.
	r.ecology.population=999.
	r.timer=999.
	s.job_at=[999.,999.,999.]
	s.case_at=999.
	for y in range(14,28):
		for x in range(11,32):
			var c=Vector2i(x,y)
			r.map.objects.erase(c)
			r.map.owners.erase(c)
			r.map.blocked.erase(c)
			r.map.graph.set_point_solid(c,false)
			r.map.terrain[c]=3 if x==22 else 1
	var camp=s.camps[0]
	camp.at=Vector2i(16,21)
	camp.stock=Vector3i(36,36,17)
	camp.craft_at=999.
	for i in camp.layout.size():
		var c=camp.at+camp.layout[i]
		r.structure(c,3 if i<2 else 1)
		s.builds[c].append_array([0,mini(i,3)])
	R.Life.Settlement.recount(r,0)
	for x in range(-1,2):
		r.ecology.add(r,0,r.map.pos(camp.at+Vector2i(x,1)))
	if river:
		W.ensure(s)
		s.water.beds={}
		for y in range(18,25):
			var c=Vector2i(28,y)
			s.water.beds[c]=true
			s.water.depth[W.index(c)]=20
		s.water.springs[Vector2i(28,20)]=1
	return camp

func river_farm():
	var r=R.new(47310,false)
	r.join(1)
	var camp=district(r)
	var s=r.state
	var work={}
	var saved=false
	var wall=Vector2i(24,21)
	r.structure(wall,7)
	s.plots[Vector2i(25,20)]=[1,999.,false]
	for frame in 1800:
		r.tick(.1)
		for a in s.life.values():
			if a.has("labor"): work[a.labor[0]]=true
		if not saved and camp.has("works") and camp.works.steps>1:
			var copy=R.new(1)
			check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Could not resume canal")
			check(copy.state.camps==s.camps and copy.state.water==s.water,"Canal save")
			check(copy.ecology.minds==r.ecology.minds,"Worker save")
			for step in 15: copy.tick(.1)
			copy.state.camps[0].works.route.append(Vector2i(-1,0))
			check(not R.Vault.valid(copy.pack()),"Damaged canal plan accepted")
			saved=true
	check(saved,"No canal construction")
	if not camp.has("works"): return
	var f=camp.works
	check(W.kind(s,f.well)==11 and W.kind(s,f.barrel)==12 and camp.stock.z+s.water.get("controls",{}).size()==14,"Unpaid waterworks")
	check(W.kind(s,wall)==7 and s.plots.has(Vector2i(25,20)),"Dam or crops lost")
	check(f.harvests>0 and s.food>2 and I.REAP in work,"No farm harvest")
	check(f.route.size()==1 and W.depth(s,f.sump)>5 and W.moisture(s,f.plot)==1,"River never reached farm")
	check(s.water.get("lined",{}).keys().any(func(c): return c.x==22 and W.kind(s,c)==9 and not r.map.blocked.has(c)),"Lost road crossing")
	# Empty the network and isolate the spring from rain and bucket jobs.
	s.water.depth.fill(0)
	for tick in 520: r.hydrology.step(s,r.map,tick)
	check(W.depth(s,f.sump)>5,"No flow from spring")
	var block=Vector2i(23,21)
	check(W.kind(s,block)==6,"Missing cut")
	r.structure(block,7)
	s.water.depth.fill(0)
	for tick in 520: r.hydrology.step(s,r.map,tick)
	check(W.depth(s,f.sump)==0 and W.depth(s,f.tip)>0,"Dam leaked")
	r.structure(block,6)
	for tick in 520: r.hydrology.step(s,r.map,tick)
	check(Supply.available(s,f.sump),"No fire supply after opening dam")
	print("River reached ",f.harvests," harvests via ",f.steps," canal tiles")


func dry_farm():
	var r=R.new(47310,false)
	r.join(1)
	var camp=district(r,false)
	var s=r.state
	var poured=false
	for frame in 950:
		r.tick(.1)
		if not camp.has("works"): continue
		var f=camp.works
		if f.water_at>s.time and not poured:
			poured=true
			check(s.cisterns[f.well]>=I.RESERVE and W.depth(s,f.sump)==Supply.SCOOP,"Unpaid bucket")
	check(poured,"No local watering")
	if not camp.has("works"): return
	var f=camp.works
	s.cisterns[f.well]=I.RESERVE
	s.cisterns[f.barrel]=I.RESERVE
	check(I.tap(s,f)==null,"Irrigation spent the fire reserve")
	s.cisterns[f.barrel]+=1
	check(I.tap(s,f)==f.barrel,"Rain barrel ignored")
	# Isolate a fire drill from weather, replenishment and ambient fires.
	s.water.depth.fill(0)
	s.cisterns[f.barrel]=0
	s.fires={}
	var post=camp.at+Vector2i.DOWN
	r.structure(post,0)
	s.builds[post].append_array([0,2])
	check(r.Fire.ignite(r,post,0),"Test fire failed")
	for step in 240:
		s.time+=.1
		r.ecology.update(r,.1)
		if s.fires.is_empty(): break
	check(s.fires.is_empty() and s.cisterns[f.well]<I.RESERVE,"Crew did not fight fire with the new well")

func _initialize():
	river_farm()
	dry_farm()
	print("Irrigation failures ",errors)
	quit(1 if errors else 0)
