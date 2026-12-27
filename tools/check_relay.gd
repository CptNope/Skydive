extends SceneTree
const R=preload("res://scripts/run.gd")
const Supply=R.Supply
const W=R.Water
const SOURCE=Vector2i(18,21)
const FIRE=Vector2i(26,21)
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func fixture(type,count=3):
	var r=R.new(47310,false)
	r.join(1)
	var s=r.state
	for key in ["mobs","life","loot","plots"]: s[key].clear()
	for cell in s.cisterns.keys(): r.structure(cell,-1)
	s.players[1].shield=999.
	r.ecology.minds.clear()
	r.ecology.raid=999.
	r.ecology.population=999.
	r.timer=999.
	s.job_at=[999.,999.,999.]
	s.case_at=999.
	for y in range(17,24):
		for x in range(16,30):
			var c=Vector2i(x,y)
			r.map.objects.erase(c)
			r.map.blocked.erase(c)
			r.map.graph.set_point_solid(c,false)
			r.map.terrain[c]=1
	s.camps[0].at=FIRE+Vector2i.DOWN*2
	r.structure(FIRE,0)
	s.builds[FIRE].append_array([0,2])
	if type in [11,12]:
		r.structure(SOURCE,type)
		s.cisterns[SOURCE]=1
	else:
		W.ensure(s)
		if type==6: r.structure(SOURCE,6)
		s.water.depth[W.index(SOURCE)]=6
	for j in count:
		r.ecology.add(r,0,r.map.pos(SOURCE+Vector2i(1+j*2,0)))
	check(r.Fire.ignite(r,FIRE,0),"Ignition")
	return r

func fire_drill(type,count):
	var r=fixture(type,count)
	var hands=[]
	var saved
	var s=r.state
	for step in 65:
		# Isolate withdrawal from replenishment, evaporation and flux.
		s.time+=.1
		r.ecology.update(r,.1)
		var buckets=0
		for id in s.life:
			var a=s.life[id]
			if a.get("pail",false):
				buckets+=1
				if id not in hands: hands.append(id)
			if a.has("handoff"):
				var receiver=s.life[a.handoff]
				check(receiver.pos.distance_to(a.pos)<=36. and a.get("pail",false) and not receiver.get("pail",false),"Invalid handoff")
				if saved==null:
					saved=R.new(1)
					check(saved.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Could not load handoff")
			if a.has("splash"): check(a.get("pail",false),"Dry throw")
		check(buckets<=1,"Duplicated water")
		if s.fires.is_empty(): break
	check(s.fires.is_empty() and hands.size()==count,"Relay "+str([type,count,hands]))
	if type in [11,12]: check(s.cisterns[SOURCE]==0,"Did not draw reserve")
	else: check(W.depth(s,SOURCE)==3,"Did not remove exactly three depth units")
	if count>1:
		check(saved!=null,"No handoff")
		if saved!=null:
			for i in 55:
				saved.state.time+=.1
				saved.ecology.update(saved,.1)
				if saved.state.fires.is_empty(): break
			check(saved.state.fires.is_empty(),"Interrupted relay did not resume")
			check(saved.state.get("cisterns",{}).get(SOURCE,0)==0 and W.depth(saved.state,SOURCE)==W.depth(s,SOURCE),"Second withdrawal after loading")
	print("Source ",type," hands ",hands," elapsed ",snapped(s.time,.1))

func drought():
	var r=fixture(12)
	var s=r.state
	s.cisterns[SOURCE]=0
	for i in 22: r.tick(.1)
	check(s.fires.has(FIRE) and not s.has("spray"),"Free water")
	r.sky={"rain":1.}
	s.time=4.
	Supply.update(r,.1)
	check(s.cisterns[SOURCE]==1,"No rain capture")
	r.sky={"rain":0.}
	r.structure(SOURCE,11)
	check(s.cisterns[SOURCE]==0,"Rebuilding gave free water")
	s.time=12.
	Supply.update(r,.1)
	check(s.cisterns[SOURCE]==1,"Dry well never recovered")
	for i in 56: r.tick(.1)
	check(not s.fires.has(FIRE) and s.cisterns[SOURCE]==0,"Failed to resume after drought")
	var invalid=bytes_to_var(var_to_bytes(r.pack()))
	invalid[1].cisterns[SOURCE]=99
	check(not R.new(1).unpack(invalid),"Overflow in save")
	r.hit_build(SOURCE,100)
	check(not s.cisterns.has(SOURCE),"Destroyed well still has water")

func interrupted():
	var r=fixture(11)
	var s=r.state
	r.tick(.1)
	r.structure(SOURCE,-1)
	for j in 20: r.tick(.1)
	check(s.fires.has(FIRE) and not s.has("spray"),"Filled from destroyed well")
	r=fixture(11)
	s=r.state
	for i in 7: r.tick(.1)
	var ids=s.life.keys()
	r.ecology.hit(r,ids[1],999.)
	for i in 38: r.tick(.1)
	check(s.fires.is_empty() and s.cisterns[SOURCE]==0,"Failed to reroute a carried bucket")

func sources():
	for world_seed in [47310,99,1,31337,98263]:
		var r=R.new(world_seed)
		var s=r.state
		check(s.cisterns.size()==6,"Missing camp fixtures")
		check(s.has("water") and s.water.beds.size()>=6,"No natural source")
		if not s.has("water"): continue
		var cells=s.water.beds.keys()
		check(W.depth(s,cells[0])>0 and W.source(s,cells.back())==1,"Dry lake or missing spring")
		check(Supply.draw(s,cells[0]) and W.depth(s,cells[0])==11,"Lake not drawable")
		s.time=.125
		r.hydrology.advance(s,r.map,.125)
		check(s.water.flow.count(0)<W.SIZE,"No stream flow")
		r.join(1)
		var p=s.players[1]
		p.bag=[20,0,0,0,0,20,20]
		for type in [11,12]:
			var c=r.map.cell(p.pos)+Vector2i(type-11,1)
			s.loot.erase(c)
			p.action=0.
			r.build(1,c,type,false)
			check(W.kind(s,c)==type and s.cisterns.get(c,-1)==0,"Construction")
		check(p.bag==[17,0,0,0,0,14,15],"Supply recipe cost")

func pipeline():
	var r=fixture(11)
	var s=r.state
	var other=FIRE+Vector2i(0,2)
	r.structure(other,0)
	r.Fire.ignite(r,other,0)
	s.cisterns[SOURCE]=3
	var peak=0
	for i in 68:
		r.tick(.1)
		peak=maxi(peak,s.life.values().filter(func(a):return a.get("pail",false)).size())
		if s.fires.is_empty(): break
	check(peak==2 and s.fires.is_empty() and s.cisterns[SOURCE]==1 and s.builds.has(FIRE) and s.builds.has(other),"Two-bucket pipeline "+str([peak,s.cisterns,s.fires]))
	print("Concurrent buckets ",peak," remaining ",s.cisterns[SOURCE])

func danger():
	var r=fixture(11)
	var s=r.state
	var worker=s.life.values()[1]
	var burning=r.map.cell(worker.pos)
	r.Fire.ignite(r,burning,0)
	r.tick(.1)
	check(not worker.has("responding"),"Trapped worker stalled the line")
	check(s.life.values().any(func(a):return a.has("responding")),"No safe crew left")
	# An isolated source cannot be tapped through masonry.
	r=fixture(11)
	s=r.state
	s.life.values()[0].pos=r.map.pos(SOURCE+Vector2i(2,0))
	for v in W.SIDE: r.structure(SOURCE+v,1)
	for i in 10: r.tick(.1)
	check(s.cisterns[SOURCE]==1 and s.fires.has(FIRE),"Filled through a wall")
	r.structure(SOURCE+Vector2i.RIGHT,-1)
	for i in 56:
		r.tick(.1)
		if s.fires.is_empty(): break
	check(s.cisterns[SOURCE]==0 and s.fires.is_empty() and s.builds.has(FIRE) and not s.get("spray",[]).is_empty(),"No response after opening a route")

func _initialize():
	danger()
	pipeline()
	sources()
	for type in [-1,6,11,12]: fire_drill(type,3)
	fire_drill(11,1)
	drought()
	interrupted()
	print("Relay failures ",errors)
	quit(int(errors>0))
