extends SceneTree
const Run=preload("res://scripts/run.gd")
const Action=preload("res://scripts/action_clock.gd")
const Field=preload("res://scripts/fieldwork.gd")
const Wild=preload("res://scripts/wildlife.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Motion=preload("res://scripts/motion.gd")
const Hands=preload("res://scripts/action_hands.gd")
var errors=0

func check(value,note):
	if not value:
		errors+=1
		push_error(note)

func task(a,now,kind):
	return (Action.frame(a,"players",now,false,1)-Field.FIRST)==kind*8

func _initialize():
	var run=Run.new(47310)
	run.join(1)
	var s=run.state
	var p=s.players[1]
	s.life.clear()
	s.loot.clear()
	run.ecology.minds.clear()
	run.ecology.population=100.
	var c=run.map.cell(p.pos)
	p.bag=[0,0,0,0,0,0,0]
	run.craft(p,0)
	check(not p.has("act"),"Rejected recipe started a cue")
	p.bag=[90,90,90,90,90,90,90]
	run.craft(p,0)
	check(task(p,s.time,Field.FORGE),"Craft")
	run.craft(p,10)
	check(task(p,s.time,Field.SOW),"Plant")
	s.time+=30.
	run.interact(p,.01)
	check(task(p,s.time,Field.REAP),"Harvest")
	s.loot[c]=1
	run.interact(p,.01)
	check(task(p,s.time,Field.LOOT),"Pickup")
	p.erase("act")
	var items=run.Salvage.roll(s.seed,3,3,1)
	s.drops[99]=[p.pos,3,items,0.]
	check(not run.Salvage.collect(run,1,99,-1,PackedByteArray()) and not p.has("act"),"Stale loot")
	check(run.Salvage.collect(run,1,99,-1,items) and task(p,s.time,Field.LOOT),"Salvage")
	run.build(1,c,3,false)
	check(task(p,s.time,Field.BUILD),"Construction")
	var resources={}
	for cell in run.map.objects:
		var key=run.map.objects[cell]
		if not (key.begins_with("fir") or key=="rock"): continue
		if s.loot.has(cell) or s.builds.has(cell): continue
		var clip=Field.MINE if key=="rock" else Field.CHOP
		if resources.has(clip): continue
		run.strike_cell(cell,1,true,p)
		check(task(p,s.time,clip),"Tool "+key)
		resources[clip]=true
	check(resources.size()==2,"Both resources available")
	var npc=run.ecology.add(run,1,p.pos+Vector2.RIGHT*65)
	for j in Field.JOBS.size():
		npc.labor=[j,s.time,2.]
		check(Action.frame(npc,"life",s.time,false,1)==Field.FIRST+Field.JOBS[j]*8,"Crew job %d"%j)
	npc.erase("labor")
	npc.searching=s.time+.7
	check(Field.job(npc,s.time+.4,false)==100,"Bag search")
	npc.erase("searching")
	for j in 2:
		npc.cargo=Vector3i(5,0,1) if j==0 else Vector3i(0,5,3)
		check(Field.job(npc,0.,true)==104+j*8,"Hauling")
	for k in [3,4]:
		var animal=run.ecology.add(run,k,p.pos+Vector2.RIGHT*40)
		var id=run.ecology.next_id
		run.ecology.minds[id].angry=true
		run.ecology.clock=0.
		run.ecology.update(run,.1)
		check(animal.gait==(2 if k==3 else 3),"Animal response")
		check(Wild.frame(animal,s.time,id)==32 and Wild.frame(animal,s.time+.45,id)>=40,"Alert and rush")
		run.ecology.hit(run,id,.1)
		check(Wild.frame(animal,s.time,id)==48,"Flinch")
		var bags=s.drops.size()
		run.ecology.hit(run,id,50.,p)
		check(s.drops.size()==bags and s.falls[-1].kind==k and Wild.frame(s.falls[-1],s.time+.7,id)==63,"Wildlife fall")
		var sheet=Wild.SHEETS[k-3].get_image()
		for row in 24:
			var cells={}
			for i in 8:
				var frame=sheet.get_region(Rect2i(i*128,row*112,128,112))
				check(not frame.is_invisible(),"Empty wildlife frame")
				cells[hash(frame.get_data())]=true
			check(cells.size()==8,"Repeated wildlife frame")
	var sprites=Sprites.new()
	sprites.setup()
	var motion=Motion.new(sprites)
	var hands=Hands.new()
	for f in range(Field.FIRST,Field.FIRST+Field.COUNT):
		for view in 3:
			check(not motion.texture(p,"players",view,f).get_image().is_invisible(),"Missing outfit")
			check(not motion.texture(npc,"life",view,f).get_image().is_invisible(),"Missing crew")
		if f<104: check(not hands.frame(p,f,sprites.forge).get_image().is_invisible(),"Missing tool")
	print("Fieldwork failures ",errors)
	quit(int(errors>0))
