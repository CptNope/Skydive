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
	var c=w.trees.keys()[0]
	var other=w.trees.keys()[1]
	var before=w.points[other]
	g.map.destroy(c)
	g._process(1./60.)
	check(not w.points.has(c) and w.points[other]==before,"Harvest updates just the affected scenery")
	g.reset_net()
	g.page("menu")
	print("Performance failures ",errors)
	quit(1 if errors else 0)
