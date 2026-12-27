extends SceneTree
# Controllers and touch screens, driven through the real game with its own save folder.
const Vault=preload("res://scripts/vault.gd")
const Pads=preload("res://scripts/controls.gd")
const Guide=preload("res://scripts/guide.gd")
const Settings=preload("res://scripts/settings.gd")
var errors=0
var g
var p

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func pad(b,down=true):
	var e=InputEventJoypadButton.new()
	e.button_index=b
	e.pressed=down
	g._input(e)

func tap_pad(b):
	pad(b)
	pad(b,false)
	g.pads.tick(g)

func axis(a,v):
	var e=InputEventJoypadMotion.new()
	e.axis=a
	e.axis_value=v
	g._input(e)

func touch(i,at,down=true):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=at
	e.pressed=down
	g._input(e)

func drag(i,from,to):
	var e=InputEventScreenDrag.new()
	e.index=i
	e.position=to
	e.relative=to-from
	g._input(e)

func tap(at):
	touch(0,at)
	touch(0,at,false)
	g.pads.tick(g)

func fresh():
	g.reset_net()
	g.guide.on=false
	g.view_mode=0
	g.roll_seed=47310
	g.start_run("SOLO")
	p=g.state.players[1]
	for group in ["life","mobs","loot","drops"]: g.state[group].clear()
	g.run.ecology.minds.clear()
	g.run.ecology.population=99999.
	g.run.ecology.raid=99999.
	g.run.timer=99999.
	g.pads.release()
	g.pads.tick(g)
	g.update_camera(0.)

# Fifteen steps of the game with whatever is held right now.
func play(steps=15):
	for i in steps:
		g.elapsed+=.02
		g.run.controls[1]=g.command()
		g.run.tick(.02)
		g.update_camera(0.)

func draw():
	g.queue_redraw()
	await process_frame
	await process_frame

func _initialize():
	Vault.root="user://controls-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	words()
	controller()
	await controller_menus()
	await remapping()
	fingers()
	await finger_menus()
	switching()
	g.page("menu")
	g.reset_net()
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Control failures ",errors)
	quit(1 if errors else 0)

func words():
	for tip in Guide.TIPS:
		for device in 3:
			g.pads.device=device
			var text=g.pads.tip(tip[0],tip[1])
			check(text.length()<=48,"Too wide: "+text)
			for l in text: check(l in g.CHARS,"No letter "+l)
			if device: check(not ["[E]","[I]","[M]","[F5]","[X] TO HARVEST","MOUSE"].any(func(k):return k in text),"Keyboard tip shown: "+text)
	for row in Pads.LINES.values():
		check(row.size()==2,"Missing wording")
		for text in row: for l in g.pads.fill(text): check(l in g.CHARS,"No letter "+l)
	check(Pads.HELP[1].size()==16 and Pads.HELP[2].size()==16,"Field guide rows")
	g.pads.device=1
	if not g.prefs.custom_buttons(): check(g.pads.say("[E] LOOT WALKER / [Z] LOOK")=="[A] LOOT WALKER / [DOWN] LOOK","Controller prompt")
	g.pads.device=2
	check(g.pads.say("[E] LOOT WALKER / [Z] LOOK")=="[USE] LOOT WALKER","Touch prompt")
	g.pads.device=0
	check(g.pads.say("[E] TOGGLE GATE")=="[E] TOGGLE GATE" and g.pads.device==0,"Keyboard prompt changed")

func controller():
	fresh()
	var from=p.pos
	axis(JOY_AXIS_LEFT_X,.1)
	play()
	check(p.pos==from,"A resting stick moved the survivor")
	axis(JOY_AXIS_LEFT_X,1.)
	check(g.pads.device==1,"The controller was not noticed")
	play()
	var walked=p.pos.x-from.x
	check(walked>15. and p.aim==Vector2.RIGHT,"Stick movement")
	tap_pad(JOY_BUTTON_LEFT_STICK)
	from=p.pos
	play()
	check(p.pos.x-from.x>walked*1.3,"Sprint")
	axis(JOY_AXIS_LEFT_X,0.)
	play(2)
	check(not g.pads.running,"Sprint stayed on after stopping")
	# Aim down, then fire. A zombie slightly off the line is still hit.
	axis(JOY_AXIS_RIGHT_Y,1.)
	play(2)
	check(p.aim.dot(Vector2.DOWN)>.99 and p.clip==16,"Right stick aim")
	g.run.undead(p.pos+Vector2(14,95),0)
	var foe=g.state.mobs.values()[0]
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	play(3)
	check(p.clip<16 and foe.hp<2.,"Trigger did not hit")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	axis(JOY_AXIS_RIGHT_Y,0.)
	g.state.mobs.clear()
	# Pressed between two shots, it still counts.
	tap_pad(JOY_BUTTON_X)
	play(12)
	check(p.reload>0.,"Reload")
	tap_pad(JOY_BUTTON_B)
	play(2)
	check(p.recover>0.,"Dodge")
	p.hp=30
	tap_pad(JOY_BUTTON_LEFT_SHOULDER)
	play(2)
	check(p.hp==85,"Medkit")
	tap_pad(JOY_BUTTON_Y)
	play(2)
	check(p.cooldown>0.,"Skill")
	g.state.loot[g.map.cell(p.pos)]=2
	pad(JOY_BUTTON_A)
	play(2)
	check(g.state.loot.is_empty(),"Pick up")
	pad(JOY_BUTTON_A,false)
	# Turning in first person, and pushing forward goes where you look.
	tap_pad(JOY_BUTTON_DPAD_LEFT)
	tap_pad(JOY_BUTTON_DPAD_LEFT)
	check(g.view_mode==2,"Camera button")
	g.look=Vector2.RIGHT
	axis(JOY_AXIS_RIGHT_X,1.)
	play(10)
	check(g.look.angle()>.3,"Right stick did not turn")
	axis(JOY_AXIS_RIGHT_X,0.)
	g.look=Vector2.RIGHT
	from=p.pos
	axis(JOY_AXIS_LEFT_Y,-1.)
	play()
	check((p.pos-from).normalized().dot(Vector2.RIGHT)>.95,"Forward was not forward")
	axis(JOY_AXIS_LEFT_Y,0.)
	g.view_mode=0
	# Build a wall to the right and take it away again.
	tap_pad(JOY_BUTTON_DPAD_RIGHT)
	check(g.screen=="build","Build button")
	var before=g.state.builds.duplicate()
	p.pos=g.Run.SPAWN+Vector2(0,64)
	g.update_camera(0.)
	play(2)
	var wall=g.map.cell(g.cursor()+g.camera)
	g.map.objects.erase(wall)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(g.pads.building()==1,"Place trigger")
	g.construction(false)
	check(g.state.builds.has(wall) and not before.has(wall),"Wall was not placed at the cursor: "+p.msg)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	axis(JOY_AXIS_TRIGGER_LEFT,1.)
	check(g.pads.building()==2,"Remove trigger")
	axis(JOY_AXIS_TRIGGER_LEFT,0.)
	tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.tool_index==1,"Next tool")
	g.tool_index=9
	for k in [11,12,0]:
		tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
		check(g.tool_index==k,"Supply tool order")
	tap_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.tool_index==12,"Previous supply tool")
	g.tool_index=1
	tap_pad(JOY_BUTTON_B)
	check(g.screen=="play","Leave building")

func controller_menus():
	fresh()
	g.pads.use(g,1)
	tap_pad(JOY_BUTTON_START)
	check(g.screen=="pause","Pause")
	await draw()
	g.elapsed+=1.
	pad(JOY_BUTTON_DPAD_DOWN)
	g.pads.tick(g)
	check(g.selected==1,"Menu down went to %d"%g.selected)
	g.pads.tick(g)
	check(g.selected==1,"Menu repeated at once")
	g.elapsed+=.5
	g.pads.tick(g)
	check(g.selected==2,"Menu did not repeat")
	pad(JOY_BUTTON_DPAD_DOWN,false)
	tap_pad(JOY_BUTTON_B)
	check(g.screen=="play","Back")
	# The button that closed a menu must not act in the world.
	tap_pad(JOY_BUTTON_START)
	await draw()
	g.state.loot[g.map.cell(p.pos)]=2
	g.selected=0
	pad(JOY_BUTTON_A)
	g.pads.tick(g)
	play(3)
	check(g.screen=="play" and not g.state.loot.is_empty(),"Resume also picked something up")
	pad(JOY_BUTTON_A,false)
	g.state.loot.clear()
	tap_pad(JOY_BUTTON_BACK)
	check(g.screen=="book" and g.book_tab==0,"Field kit")
	await draw()
	var job=p.job
	tap_pad(JOY_BUTTON_A)
	check(p.job==posmod(job+1,8),"Choose a job")
	tap_pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.book_tab==5,"Previous page")
	await draw()
	p.bag=[9,9,9,9,9,9,9]
	var element=p.gun[2]
	tap_pad(JOY_BUTTON_Y)
	check(p.gun[2]!=element,"Tune")
	var mod=p.gun[3]
	axis(JOY_AXIS_TRIGGER_LEFT,1.)
	check(p.gun[3]!=mod,"Refit")
	axis(JOY_AXIS_TRIGGER_LEFT,0.)
	tap_pad(JOY_BUTTON_B)
	# Loadouts by controller, and the number keys during play.
	fresh()
	g.pads.use(g,1)
	g.open_book(0)
	await draw()
	g.selected=3
	tap_pad(JOY_BUTTON_A)
	var mine=p.sets[0].duplicate()
	check(mine==g.Gear.outfit(p),"A did not fill the loadout")
	g.pads.key(g,KEY_RIGHT)
	check(g.selected==4 and p.sets[1].is_empty(),"Right did not move to the next loadout")
	g.selected=0
	tap_pad(JOY_BUTTON_A)
	g.selected=3
	tap_pad(JOY_BUTTON_X)
	check(p.sets[0]==mine and g.asking(0),"X did not ask first")
	tap_pad(JOY_BUTTON_X)
	check(p.sets[0]!=mine and p.sets[0]==g.Gear.outfit(p),"X did not save over")
	g.page("play")
	p.job=5
	for code in [KEY_1,KEY_2]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=true
		g._input(e)
		if code==KEY_1: check(p.job==p.sets[0][0],"1 did not switch loadout")
	check(p.sets[1].is_empty() and p.msg=="LOADOUT 2 IS EMPTY","2 filled a loadout during play")
	g.pads.use(g,1)
	# In the armory, Y keeps an item and RT clears out after asking.
	fresh()
	g.pads.use(g,1)
	var bag=g.run.bags[p.slot]
	for item in [[1,2,3,4,0,1],[2,2,3,4,0,1]]: bag.deposit(p,item)
	bag.refresh(p)
	g.open_book(1)
	await draw()
	g.selected=0
	tap_pad(JOY_BUTTON_Y)
	check(p.stock[0][2],"Y did not keep the item")
	var stored=p.total
	var spare=p.spare.duplicate()
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	axis(JOY_AXIS_TRIGGER_RIGHT,.8)
	check(p.total==stored and g.sure(),"RT did not ask first")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(p.total==stored-spare[1],"RT did not clear out")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	tap_pad(JOY_BUTTON_B)
	# Type a room code without a keyboard.
	g.page("menu")
	g.reset_net()
	g.address=""
	g.page("join")
	g.pads.tick(g)
	for want in "KZABC":
		g.pads.letter=g.Room.LETTERS.find(want)
		tap_pad(JOY_BUTTON_A)
	check(g.address=="KZABC" and not g.pads.on_letters and g.selected==0,"Typed "+g.address)
	tap_pad(JOY_BUTTON_X)
	check(g.address=="KZAB","Delete a letter")
	g.page("menu")

# Choose a new button the way a player would.
func rebind(row,button):
	g.selected=row
	g.elapsed+=1.
	tap_pad(JOY_BUTTON_A)
	check(g.binding==row,"Row %d is not waiting"%row)
	if button>=Pads.LT:
		var a=JOY_AXIS_TRIGGER_LEFT if button==Pads.LT else JOY_AXIS_TRIGGER_RIGHT
		axis(a,1.)
		axis(a,0.)
	else: tap_pad(button)
	check(g.binding<0,"Still waiting after a press")

func remapping():
	fresh()
	g.pads.use(g,1)
	tap_pad(JOY_BUTTON_START)
	g.open_settings()
	await draw()
	g.selected=6
	tap_pad(JOY_BUTTON_A)
	await draw()
	check(g.screen=="pads" and g.buttons.size()==16,"Button list")
	var b=g.prefs.buttons
	# Fire and harvest trade places, and dodge goes to a free button.
	rebind(0,JOY_BUTTON_RIGHT_SHOULDER)
	check(b[Pads.RT]==JOY_BUTTON_RIGHT_SHOULDER and b[JOY_BUTTON_RIGHT_SHOULDER]==Pads.RT,"Buttons did not swap")
	rebind(3,JOY_BUTTON_RIGHT_STICK)
	check(b[JOY_BUTTON_B]==JOY_BUTTON_RIGHT_STICK,"Free button")
	rebind(1,Pads.LT)
	check(b[Pads.LT]==Pads.LT,"The same button again")
	rebind(2,JOY_BUTTON_START)
	check(b[JOY_BUTTON_A]==JOY_BUTTON_A and g.status=="" and g.screen=="pads","Menu did not cancel")
	rebind(2,JOY_BUTTON_GUIDE)
	check(b[JOY_BUTTON_A]==JOY_BUTTON_A and g.status!="","A button without a name")
	# While waiting, the stick stays put and keys other than Escape do nothing.
	g.elapsed+=1.
	g.selected=4
	tap_pad(JOY_BUTTON_A)
	axis(JOY_AXIS_LEFT_Y,1.)
	g.elapsed+=1.
	g.pads.tick(g)
	check(g.selected==4 and g.binding==4,"The list moved while waiting")
	axis(JOY_AXIS_LEFT_Y,0.)
	var e=InputEventKey.new()
	e.keycode=KEY_J
	e.pressed=true
	g._input(e)
	check(g.binding==4 and not g.prefs.custom(),"A key became a button")
	e=e.duplicate()
	e.keycode=KEY_ESCAPE
	g._input(e)
	check(g.binding<0 and g.screen=="pads","Escape did not cancel")
	# Every action always has a button of its own.
	seed(5)
	for i in 400: g.prefs.bind_button(Settings.PADS.pick_random()[1],Pads.NAMES.keys().pick_random())
	var seen={}
	for v in b.values(): seen[v]=true
	check(seen.size()==Settings.PADS.size(),"Two actions share a button")
	for a in Settings.PADS: check(g.pads.action(b[a[1]])==a[1],"Lost "+a[0])
	g.prefs.reset_buttons()
	g.prefs.bind_button(Pads.RT,JOY_BUTTON_RIGHT_SHOULDER)
	g.prefs.bind_button(JOY_BUTTON_B,JOY_BUTTON_RIGHT_STICK)
	g.prefs.bind_button(JOY_BUTTON_A,Pads.LT)
	g.prefs.bind_button(JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_X)
	check(Settings.new().buttons==b,"Not remembered")
	# In play the new buttons work and the old ones do not.
	fresh()
	g.pads.use(g,1)
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	play(20)
	check(p.clip<=14,"Holding the new fire button, clip %d"%p.clip)
	pad(JOY_BUTTON_RIGHT_SHOULDER,false)
	var clip=p.clip
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	play(20)
	check(p.clip==clip,"The old trigger still fires")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	tap_pad(JOY_BUTTON_B)
	play(2)
	check(p.recover<=0.,"The old dodge button still works")
	tap_pad(JOY_BUTTON_RIGHT_STICK)
	play(2)
	check(p.recover>0.,"The new dodge button")
	g.state.loot[g.map.cell(p.pos)]=2
	axis(JOY_AXIS_TRIGGER_LEFT,1.)
	play(2)
	check(g.state.loot.is_empty(),"Pick up with a trigger")
	axis(JOY_AXIS_TRIGGER_LEFT,0.)
	# Prompts, tips and the Field Guide say the same thing.
	check(g.pads.say("[E] LOOT WALKER / [Z] LOOK")=="[LT] LOOT WALKER / [DOWN] LOOK","Prompt: "+g.pads.say("[E] LOOT WALKER / [Z] LOOK"))
	check(g.pads.say("HOLD E  /  REVIVE")=="HOLD LT  /  REVIVE","Hold prompt")
	check(g.pads.tip("shoot","").contains("[RB]") and g.dodge_key()=="R3","Tip or dodge prompt")
	check(["RB / A","FIRE / MELEE"] in g.pads.help(),"Field guide %s"%[g.pads.help()[3]])
	# Building opens with the new button and closes with it. Its own buttons stay.
	g.tool_index=0
	tap_pad(JOY_BUTTON_X)
	check(g.screen=="build" and g.pads.building()==0,"New build button")
	tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.screen=="build" and g.tool_index==1,"Building tools moved")
	tap_pad(JOY_BUTTON_X)
	check(g.screen=="play","New build button does not close it")
	# On a trigger, opening must not also place a wall.
	g.prefs.bind_button(JOY_BUTTON_DPAD_RIGHT,Pads.RT)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(g.screen=="build" and g.pads.building()==0,"Opening placed something")
	g.pads.tick(g)
	axis(JOY_AXIS_TRIGGER_RIGHT,.9)
	check(g.pads.building()==0,"A shaking trigger placed something")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(g.pads.building()==1,"Place after opening")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	tap_pad(JOY_BUTTON_B)
	# Menus are never remapped.
	tap_pad(JOY_BUTTON_START)
	await draw()
	g.selected=0
	g.elapsed+=1.
	tap_pad(JOY_BUTTON_A)
	check(g.screen=="play","A no longer chooses in menus")
	# Every wording still fits and has letters with the longest names.
	for swap in [[JOY_BUTTON_LEFT_STICK,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_X,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_Y,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_BACK,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_A,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT],[Pads.RT,JOY_BUTTON_DPAD_RIGHT]]:
		g.prefs.reset_buttons()
		g.prefs.bind_button(swap[0],swap[1])
		words()
		g.pads.device=1
		for tip in Guide.TIPS:
			var rows=Settings.wrap(g.pads.tip(tip[0],tip[1]),22)
			check(rows.size()<=4 and rows.all(func(r):return r.length()<=22),"Wrapped badly: %s"%[rows])
		for row in g.pads.help(): check(row[0].length()<=13 and not "{" in row[0],"Field guide: "+row[0])
		for line in Pads.LINES: check(not "{" in g.pads.line(line),"Not filled in: "+line)
	g.prefs.reset_buttons()
	check(g.pads.tip("move","").contains("CLICK IT"),"Standard wording")
	g.prefs.store()

func fingers():
	fresh()
	var from=p.pos
	touch(0,Vector2(90,260))
	check(g.pads.device==2,"The touch was not noticed")
	drag(0,Vector2(90,260),Vector2(125,260))
	play()
	var walked=p.pos.x-from.x
	check(walked>15. and p.clip==16,"Left thumb movement, or it fired")
	drag(0,Vector2(125,260),Vector2(170,260))
	from=p.pos
	play()
	check(p.pos.x-from.x>walked*1.3,"Dragging further did not run")
	# The other thumb aims and fires while the first keeps moving.
	touch(1,Vector2(556,266))
	play(2)
	check(p.clip==16,"Resting a thumb fired")
	drag(1,Vector2(556,266),Vector2(556,230))
	from=p.pos
	play(5)
	check(p.clip<16 and p.aim.dot(Vector2.UP)>.99 and p.pos.x>from.x,"Two thumbs at once")
	touch(1,Vector2(556,230),false)
	touch(0,Vector2(170,260),false)
	from=p.pos
	var clip=p.clip
	play(20)
	check(p.pos==from and p.clip==clip,"Kept going after both thumbs left")
	for row in [["dodge",func():return p.recover>0.],["load",func():return p.reload>0.],["skill",func():return p.cooldown>0.]]:
		for b in Pads.big_buttons(g):
			if b[0]!=row[0]: continue
			touch(0,b[1])
			play(2)
			touch(0,b[1],false)
			check(row[1].call(),"Button "+row[0])
	# Tapping the prompt itself works as well as the button.
	g.state.drops[900]=[p.pos+Vector2(10,0),3,g.Salvage.roll(1,1,3,1),0.]
	g.drop_refresh=0.
	g.drop_markers()
	check(g.prompt(p).contains("LOOT") or p.notice>0.,"No loot prompt")
	p.notice=0.
	touch(0,Vector2(320,300))
	play(2)
	touch(0,Vector2(320,300),false)
	check(g.state.drops.is_empty(),"Tapping the prompt did not loot")
	# Buttons must not overlap, or a thumb hits two things.
	for view in [0,2]:
		g.view_mode=view
		var all=Pads.big_buttons(g)
		for a in all:
			check(Rect2(0,0,640,360).encloses(Rect2(a[1]-Vector2.ONE*a[2],Vector2.ONE*a[2]*2)),"Off screen: "+a[0])
			for b in all: check(a==b or a[1].distance_to(b[1])>=a[2]+b[2]+4,"Too close: %s and %s"%[a[0],b[0]])
	# Dragging turns the view in first person and never aims with the stick.
	g.look=Vector2.RIGHT
	touch(1,Vector2(556,266))
	drag(1,Vector2(556,266),Vector2(586,266))
	play(2)
	check(g.look.angle()>.2 and p.clip==clip,"Turning by touch")
	touch(1,Vector2(586,266),false)
	g.view_mode=0

func finger_menus():
	fresh()
	g.pads.use(g,2)
	tap(Vector2(527,22))
	check(g.screen=="pause","Pause by touch")
	await draw()
	tap(g.buttons[0].get_center())
	check(g.screen=="play","Resume by touch")
	tap(Vector2(590,45))
	check(g.screen=="book" and g.book_tab==3,"The map did not open")
	tap(Vector2(573,34))
	check(g.screen=="play","Close by touch")
	# A tap equips. Holding scraps. A swipe does neither.
	g.run.bags[p.slot].add_gun(p,g.run.rng)
	g.open_book(1)
	g.pads.tick(g)
	await draw()
	var row=g.buttons[0].get_center()
	var scrap=p.bag[0]
	touch(0,row)
	drag(0,row,row+Vector2(0,50))
	touch(0,row+Vector2(0,50),false)
	check(p.total>0 and p.bag[0]==scrap,"A swipe pressed something")
	touch(0,row)
	g.elapsed+=.6
	g.pads.tick(g)
	touch(0,row,false)
	check(p.bag[0]>scrap,"Holding did not scrap")
	g.page("play")
	g.pads.tick(g)
	tap(Vector2(527,76))
	check(g.screen=="build","Build by touch")
	for n in [10,11]:
		tap(Pads.tool_rect(n).get_center())
		check(g.tool_index==n+1,"Touch supplies")
	tap(Pads.tool_rect(3).get_center())
	check(g.tool_index==3,"Choose a tool")
	touch(0,Vector2(400,200))
	check(g.pads.building()==1 and g.cursor()==Vector2(400,200),"Touch a tile")
	touch(0,Vector2(400,200),false)
	check(g.pads.building()==0,"Kept building")
	tap(Pads.MODE.get_center())
	touch(0,Vector2(400,200))
	check(g.pads.building()==2,"Remove by touch")
	touch(0,Vector2(400,200),false)
	tap(Pads.DONE.get_center())
	check(g.screen=="play","Finish building")
	g.page("menu")
	g.reset_net()
	g.address=""
	g.page("join")
	g.pads.tick(g)
	for want in "KZABC": tap(Pads.letter_rect(g.Room.LETTERS.find(want)).get_center())
	check(g.address=="KZABC","Tapped "+g.address)
	g.page("menu")

func switching():
	fresh()
	g.pads.use(g,2)
	touch(0,Vector2(90,260))
	drag(0,Vector2(90,260),Vector2(125,260))
	# The mouse click some browsers send after a tap is not a second press.
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
	check(g.pads.device==2 and g.buffered&1==0,"An echoed click counted")
	g.elapsed+=2.
	var k=InputEventKey.new()
	k.keycode=KEY_R
	k.pressed=true
	g._input(k)
	check(g.pads.device==0 and g.pads.fingers.is_empty(),"The keyboard did not take over")
	pad(JOY_BUTTON_X)
	check(g.pads.device==1,"The controller did not take over")
	g._controller_changed(0,false)
	check(g.screen=="pause" and g.pads.device==0,"Losing the controller did not pause")
