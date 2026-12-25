extends SceneTree
# New-player tips, tested on the real game. Uses its own save folder.
const Vault=preload("res://scripts/vault.gd")
const Guide=preload("res://scripts/guide.gd")
var errors=0
var g
var p

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func wait(seconds,step=.1):
	for i in ceili(seconds/step): g.guide.tick(step,g)

# A still world, so each step below is the only thing that changes.
func fresh():
	g.reset_net()
	g.guide=Guide.new()
	g.roll_seed=47310
	g.start_run("SOLO")
	p=g.state.players[1]
	g.state.life.clear()
	g.state.mobs.clear()

func zombie(at):
	g.run.undead(p.pos+at,0)

func _initialize():
	Vault.root="user://guide-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	DirAccess.remove_absolute(Vault.root+"guide.cfg")
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	for tip in Guide.TIPS:
		check(tip[1].length()<=48,"Too wide: "+tip[1])
		for l in tip[1]: check(l in g.CHARS,"No letter "+l)
	first_run()
	timing()
	remembered()
	DirAccess.remove_absolute(Vault.root+"guide.cfg")
	DirAccess.remove_absolute(Vault.root)
	g.reset_net()
	print("Guide failures ",errors)
	quit(1 if errors else 0)

func first_run():
	fresh()
	wait(.2)
	check(g.guide.current=="move","First tip was "+g.guide.current)
	wait(30.)
	check(g.guide.current=="move","Moving was not learned by waiting")
	zombie(Vector2(150,0))
	wait(.1)
	check(g.guide.current=="shoot","A zombie did not come first: "+g.guide.current)
	p.hp=30
	wait(.1)
	check(g.guide.current=="heal","Low health did not come first")
	g.run.controls[1]=[Vector2.ZERO,Vector2.RIGHT,16]
	g.run.tick(.01)
	wait(.1)
	check(g.guide.learned.has("heal") and g.guide.current=="shoot","Healing was not noticed")
	g.run.zap(g.state.mobs.keys()[0],99.,p)
	wait(.1)
	check(g.guide.learned.has("shoot"),"The kill was not noticed")
	for i in 12:
		p.pos+=Vector2(0,10)
		wait(.1)
	check(g.guide.learned.has("move"),"Walking was not noticed")
	p.pos=g.Run.SPAWN
	wait(2.)
	check(g.guide.current=="loot","Supplies nearby gave: "+g.guide.current)
	for c in g.state.loot.keys():
		if g.state.loot[c]!=2: continue
		p.pos=g.map.pos(c)
		break
	wait(.1)
	g.run.controls[1]=[Vector2.ZERO,Vector2.RIGHT,8]
	g.run.tick(.01)
	wait(.1)
	check(g.guide.learned.has("loot"),"The pickup was not noticed")
	g.state.loot.clear()
	g.state.life.clear()
	g.state.drops.clear()
	g.state.drops[900]=[p.pos+Vector2(20,0),3,g.Salvage.roll(1,1,3,1),0.]
	wait(2.)
	check(g.guide.current=="bag","A dropped bag gave: "+g.guide.current)
	g.run.tick(.01)
	wait(.1)
	check(g.state.drops.is_empty() and g.guide.learned.has("bag"),"Taking the bag was not noticed")
	g.run.controls[1]=g.Run.IDLE
	wait(2.)
	check(g.guide.current=="fuse","The objective did not follow: "+g.guide.current)
	g.state.cells=3
	wait(.1)
	check(g.guide.current=="radio" and g.guide.learned.has("fuse"),"Three fuses gave: "+g.guide.current)
	g.state.hold=45.
	wait(.1)
	check(g.guide.current=="rescue","The rescue gave: "+g.guide.current)

func timing():
	var before=g.guide.learned.duplicate()
	g.page("pause")
	wait(20.)
	check(g.guide.text=="" and g.guide.learned.hash()==before.hash(),"Tips ran on behind a menu")
	g.page("play")
	wait(Guide.SHOW+.5)
	check(g.guide.learned.has("rescue") and g.guide.current!="rescue","A reminder never left")
	# Openings the player finds alone are never explained.
	g.state.hold=-1.
	g.open_book(0)
	wait(.1)
	g.page("play")
	g.page("build")
	wait(.1)
	g.page("play")
	g.view_mode=1
	wait(.1)
	g.view_mode=0
	for id in ["role","build","view"]: check(g.guide.learned.has(id),"Did not notice "+id)
	g.state.time=300.
	p.hp=0
	wait(3.)
	check(g.guide.text=="","Tips shown while downed")
	p.hp=100
	# A fight hides everything that can wait.
	zombie(Vector2(180,0))
	g.guide.clear()
	wait(4.)
	check(g.guide.text=="","A calm tip appeared in a fight: "+g.guide.text)

func remembered():
	var known=g.guide.learned.size()
	fresh()
	check(g.guide.learned.size()==known and known>8,"Learned tips were forgotten")
	g.page("menu")
	g.reset_net()
	g.page("help")
	g.choose(1)
	check(not g.guide.on and g.screen=="help","Tips could not be hidden")
	fresh()
	wait(5.)
	check(g.guide.text=="","Hidden tips came back")
	g.reset_net()
	g.page("help")
	g.choose(1)
	check(g.guide.active() and g.guide.learned.is_empty(),"Tips could not be replayed")
	fresh()
	wait(.2)
	check(g.guide.current=="move","Replay did not start over")
	# A damaged file must not stop the game.
	var file=FileAccess.open(Vault.root+"guide.cfg",FileAccess.WRITE)
	file.store_string("[tips]\non=7\nlearned=\"x\"\n")
	file.close()
	check(Guide.new().learned.is_empty(),"Damaged file was trusted")
