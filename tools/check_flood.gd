extends "res://tools/check_irrigation.gd"
const Flood=R.Flood
const DAM=Vector2i(21,21)
const HEAD=Vector2i(22,21)
func breach_setup(r):
	var camp=district(r,false)
	var s=r.state
	W.ensure(s)
	r.structure(DAM,6)
	r.structure(DAM,7,7)
	for x in range(22,26):
		var c=Vector2i(x,21)
		r.structure(c,6)
		s.water.depth[W.index(c)]=65
	s.water.springs[HEAD]=2
	for i in 3:
		var a=s.life.values()[i]
		a.pos=r.map.pos(camp.at+Vector2i([0,1,3][i],0))
	return camp

func amount(s):
	var total=0
	for value in s.water.depth: total+=value
	return total

func hydraulics():
	var r=R.new(47310,false)
	r.join(1)
	var camp=breach_setup(r)
	var s=r.state
	s.water.springs.clear()
	s.water.depth.fill(0)
	s.water.depth[W.index(HEAD)]=70
	s.water.depth[W.index(DAM+Vector2i.LEFT)]=70
	for i in 10: Flood.inspect(r,DAM)
	check(s.builds[DAM][1]==7,"Equal levels damaged the bank")
	s.water.depth[W.index(DAM+Vector2i.LEFT)]=0
	r.structure(DAM,7)
	for i in 5: Flood.inspect(r,DAM)
	check(W.kind(s,DAM)==7 and s.builds[DAM][1]<26,"No progressive cracking")
	for i in 25:
		if W.kind(s,DAM)!=7: break
		Flood.inspect(r,DAM)
	check(W.kind(s,DAM)==6 and s.has("surges"),"Sustained head left dam intact")
	if not s.has("surges"): return
	var wave=s.surges[DAM]
	check(wave.dir==Vector2i.LEFT,"Backwards breach")
	var bank=DAM+Vector2i.LEFT*2
	r.structure(bank,7)
	var total=amount(s)
	for i in 5: Flood.surge(r,DAM,wave)
	check(amount(s)==total,"Created discharge water")
	check(W.depth(s,bank+Vector2i.RIGHT)>0 and W.depth(s,bank+Vector2i.LEFT)==0,"Levee failed to stop wave")
	camp.stock=Vector3i.ZERO
	Flood.finish(r,s.life.values()[0],{"kind":Flood.REBUILD,"cell":DAM})
	check(W.kind(s,DAM)==6,"Rebuilt without supplies")

func evacuation():
	var r=R.new(47310,false)
	r.join(1)
	var camp=breach_setup(r)
	var s=r.state
	var jobs={}
	var roles={}
	var max_depth=0
	var saved=false
	var wave_saved=false
	var victim=s.life.values()[2]
	for frame in 950:
		r.tick(.1)
		# Stop the incoming flood and let the flooded district drain.
		if frame==26: s.water.springs.clear()
		max_depth=maxi(max_depth,W.depth(s,camp.at))
		if not wave_saved and s.has("surges"):
			var copy=R.new(1)
			check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Breach save failed")
			check(copy.state.surges==s.surges,"Lost wave front")
			copy.state.surges[DAM].dir=Vector2i.ZERO
			check(not R.Vault.valid(copy.pack()),"Invalid surge direction accepted")
			wave_saved=true
		for id in s.life:
			var a=s.life[id]
			if a.has("labor"): jobs[a.labor[0]]=true
			if a.has("flood"): roles[a.flood]=true
			if not a.has("tow"): continue
			check(a.pos.distance_to(s.life[a.tow].pos)<27.,"Escort left the victim behind")
			if not saved:
				var copy=R.new(1)
				check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Rescue save failed")
				check(copy.state.life==s.life and copy.ecology.minds==r.ecology.minds,"Lost rescue in progress")
				check(copy.state.camps==s.camps,"Lost flood response plan")
				saved=true
	check(saved and wave_saved and max_depth>=W.DEEP,"No flooding or rescue")
	for task in ["STRANDED","RESCUING","ESCORTING","EVACUATING","SHELTERED"]:
		check(roles.has(task),"Missing "+task)
	check(camp.has("guard"),"No emergency response")
	if not camp.has("guard"): return
	check(camp.guard.saved==1 and not victim.has("flood"),"Rescue did not end")
	check(camp.guard.banks.size()==3 and camp.guard.banks.all(func(c):return W.kind(s,c)==7 and r.map.terrain[c]!=3),"No levee")
	check(jobs.has(Flood.LEVEE) and jobs.has(Flood.REBUILD) and jobs.has(Flood.PATCH),"Missing construction or repair")
	check(W.kind(s,DAM)==7 and s.builds[DAM][1]==26 and camp.guard.damage.is_empty(),"Incomplete dam recovery")
	# A second pressure pulse must stop at the actual NPC-built wall.
	s.water.depth.fill(0)
	s.water.depth[W.index(HEAD)]=80
	r.structure(DAM,7,1)
	Flood.inspect(r,DAM)
	if s.has("surges"):
		for i in 6: Flood.surge(r,DAM,s.surges[DAM])
		check(W.depth(s,DAM+Vector2i.LEFT)>0 and W.depth(s,camp.at)==0,"Second surge crossed the levee")
	else: check(false,"Second breach missing")
	print("Peak depth ",max_depth," rescues ",camp.guard.saved," levees ",camp.guard.banks.size())

func lost_helper():
	var r=R.new(47310,false)
	r.join(1)
	var camp=breach_setup(r)
	var s=r.state
	var victim=s.life.values()[2]
	var lost=false
	for frame in 175:
		r.tick(.1)
		if frame==26: s.water.springs.clear()
		if not lost and victim.has("tow"):
			r.ecology.hit(r,victim.tow,999.)
			lost=true
	check(lost and camp.guard.saved==1 and not victim.has("tow"),"No replacement for lost escort")

func _initialize():
	hydraulics()
	evacuation()
	lost_helper()
	print("Flood failures ",errors)
	quit(1 if errors else 0)
