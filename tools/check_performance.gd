extends SceneTree
const Mode=preload("res://scripts/performance_mode.gd")
var errors=0
var g

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func _initialize():
	var mode=Mode.new()
	mode.sample(.016,0,true,true)
	check(mode.level==2,"Mobile starts in Fast")
	for i in 700: mode.sample(1./60.,0,true,true)
	check(mode.level==1,"Stable mobile can recover to Balanced")
	mode=Mode.new()
	for i in 63: mode.sample(1./30.,0,false,true)
	check(mode.level==1,"Slow desktop drops one tier")
	for i in 100: mode.sample(.05,0,false,false)
	check(mode.level==1,"Menus do not affect quality")
	for i in 100: mode.sample(.05,1,true,true)
	check(mode.level==0,"Manual High stays locked")
	g=load("res://Main.tscn").instantiate()
	root.add_child.call_deferred(g)
	game.call_deferred()

func game():
	g.page("menu")
	g.roll_seed=47310
	g.start_run("SOLO")
	g.page("play")
	g.view_mode=2
	g.set_physics_process(false)
	g.set_process(false)
	var w=g.world3d
	var marker
	for level in [0,2,1,0]:
		g.prefs.quality=level+1
		g._process(1./60.)
		await process_frame
		check(w.size==Mode.SIZES[level],"Scene resolution")
		check(g.lighting.size==Vector2i.ONE*[784,392,245][level],"Light map resolution")
		var at=w.screen_point(w.point(g.state.players[1].pos+g.look*90.,.6))
		if marker==null: marker=at
		check(absf(at.x-320.)<1. and marker.distance_to(at)<1.,"Aim stays centered")
	var base=g.district_texture()
	check(base==g.district_texture() and base.get_size()==Vector2(69,69),"Minimap reuses the road layer")
	var dry=g.Forest.CENTER
	var water=g.state.water.depth
	var original=water.duplicate()
	water.fill(0)
	w.surface_step=-1
	w.water_planes(g,dry)
	var count=w.water_batch.visible_instance_count
	water[g.Water.index(dry)]=32
	g.state.time+=.25
	w.water_planes(g,dry)
	check(w.water_batch.visible_instance_count==count+1,"New flood tile joins water batch")
	water[g.Water.index(dry)]=0
	g.state.time+=.25
	w.water_planes(g,dry)
	check(w.water_batch.visible_instance_count==count,"Drained water leaves the batch")
	g.state.water.depth=original
	var c=w.trees.keys()[0]
	var other=w.trees.keys()[1]
	var before=w.points[other]
	g.map.destroy(c)
	g._process(1./60.)
	check(not w.points.has(c) and w.points[other]==before,"Harvest updates just the affected scenery")
	check(w.props.size()==w.points.size() and c not in w.visible_cells,"Culling list follows terrain changes")
	g.reset_net()
	g.page("menu")
	g.roll_seed=47311
	g.start_run("SOLO")
	check(g.district_texture()!=base,"A new map replaces the road layer")
	g.reset_net()
	g.page("menu")
	g.mixer.silence()
	await create_timer(.30).timeout
	print("Performance failures ",errors)
	quit(1 if errors else 0)
