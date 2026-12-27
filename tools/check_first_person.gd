extends SceneTree
const Hands=preload("res://scripts/action_hands.gd")
const Motion=preload("res://scripts/motion.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Run=preload("res://scripts/run.gd")
const Season=preload("res://scripts/season.gd")
var errors=0

func check(ok,msg):
	if not ok:
		push_error(msg)
		errors+=1

func _initialize():
	var r=Run.new(47310)
	r.join(1)
	var p=r.state.players[1]
	var sprites=Sprites.new()
	sprites.setup()
	var hands=Hands.new()
	var stills={}
	for gun in 8:
		for mod in 8:
			p.gun=[gun,0,1,mod,2,1]
			var idle=hands.frame(p,0,sprites.forge).get_image()
			check(idle.get_size()==Vector2i(320,180),"Grid")
			for f in [0,10,18]:
				var im=hands.frame(p,f,sprites.forge).get_image()
				check(im.get_region(Rect2i(155,85,11,11)).is_invisible(),"Reticle obstructed %d mod %d frame %d"%[gun,mod,f])
			var sig=hash(idle.get_data())
			check(not stills.has(sig),"Duplicate gun %d mod %d"%[gun,mod])
			stills[sig]=true
			for f in [21,24,28,31]:
				check(hash(hands.frame(p,f,sprites.forge).get_image().get_data())!=sig,"Static action")
	print("Distinct first-person builds ",stills.size())
	p.gun=[0,0,0,0,0,1]
	var base=hands.frame(p,0,sprites.forge)
	for f in 120:
		var im=hands.frame(p,f,sprites.forge).get_image()
		if f<46 or f>=48: check(not im.is_invisible(),"Missing frame "+str(f))
	check(hands.frame(p,0,sprites.forge)==base,"Failed to cache unchanged frame")
	for i in [1,2,4]:
		p.gun[i]=2
		check(hash(hands.frame(p,0,sprites.forge).get_image().get_data())!=hash(base.get_image().get_data()),"Missing finish "+str(i))
		p.gun[i]=0
	p.worn[0]=[9,2,3,4,3,1]
	check(hash(hands.frame(p,0,sprites.forge).get_image().get_data())!=hash(base.get_image().get_data()),"Missing armor")
	var m=Motion.new(sprites)
	for kind in 4:
		r.undead(p.pos+Vector2.RIGHT*100,mini(kind,2),kind==3)
		var z=r.state.mobs[r.serial]
		if kind==3: z.boss=true
		for view in 3:
			for f in [0,8,20,29,36,44]:
				var world=m.texture(z,"mobs",view,f)
				var close=m.texture(z,"mobs",view,f,true)
				check(world!=close and close.get_size()==world.get_size()*2,"First-person grid")
	var season=Season.new()
	for n in 16:
		season.wind=n
		for k in 3:
			check(season.grass(Vector2i.ZERO,k,true).get_size()==Vector2(96,48),"Meadow")
			check(season.grass(Vector2i.ZERO,k).get_size()==Vector2(36,20),"World grass")
	print("First person failures ",errors)
	quit(int(errors>0))
