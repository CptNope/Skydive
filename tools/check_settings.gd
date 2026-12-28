extends SceneTree
# Settings and key remapping on the real game, with its own save folder.
const Vault=preload("res://scripts/vault.gd")
const Settings=preload("res://scripts/settings.gd")
var errors=0
var g

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func press(code,faked=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func click(at,button=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.position=at
	e.button_index=button
	e.pressed=true
	g._input(e)

func draw():
	g.queue_redraw()
	await process_frame
	await process_frame

func _initialize():
	Vault.root="user://settings-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	DirAccess.remove_absolute(Vault.root+"settings.cfg")
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.guide.on=false
	await screens()
	fullscreen()
	await keys()
	wording()
	files()
	g.reset_net()
	g.page("menu")
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Settings failures ",errors)
	quit(1 if errors else 0)

# F11 and Alt+Enter work on every screen and are remembered. Plain Enter is untouched.
func fullscreen():
	for name in ["menu","settings","pause"]:
		g.page(name)
		press(KEY_F11)
		check(g.prefs.full and g.screen==name and Settings.new().full,"Full screen from "+name)
		var e=InputEventKey.new()
		e.keycode=KEY_ENTER
		e.alt_pressed=true
		e.pressed=true
		g._input(e)
		check(not g.prefs.full and g.screen==name and not Settings.new().full,"Window again from "+name)
		e.echo=true
		g._input(e)
		check(not g.prefs.full,"Holding the key does nothing more")
	g.page("menu")

func screens():
	g.page("menu")
	g.choose(g.title_items().find("SETTINGS"))
	check(g.screen=="settings","Settings from the title")
	await draw()
	check(g.buttons.size()==Settings.ROWS.size()+1,"%d rows"%g.buttons.size())
	press(KEY_RIGHT)
	check(g.prefs.effects==4 and g.mixer.effects==4,"Volume up")
	press(KEY_LEFT)
	press(KEY_LEFT)
	check(g.mixer.effects==2 and g.mixer.ambience==3,"Volume down")
	click(g.buttons[1].get_center(),MOUSE_BUTTON_RIGHT)
	check(g.mixer.ambience==2,"Right click goes back")
	for row in [[2,func():return g.mixer.muted],[3,func():return not g.fx.effects],[4,func():return not g.pads.assist],[5,func():return g.prefs.large]]:
		click(g.buttons[row[0]].get_center())
		check(row[1].call(),Settings.ROWS[row[0]]+" did not change")
	click(g.buttons[7].get_center())
	click(g.buttons[8].get_center())
	var saved=Settings.new()
	check(saved.quality==1 and saved.show_fps,"Graphics preferences not saved")
	click(g.buttons[7].get_center(),MOUSE_BUTTON_RIGHT)
	click(g.buttons[8].get_center())
	check(g.prefs.quality==0 and not g.prefs.show_fps,"Restore auto mode")
	press(KEY_ESCAPE)
	check(g.screen=="menu" and g.title_items()[g.selected]=="SETTINGS","Back to the title")
	# From a run, and back to the same place.
	g.roll_seed=47310
	g.start_run("SOLO")
	var time=g.state.time
	press(KEY_ESCAPE)
	await draw()
	g.choose(g.menu_items().find("SETTINGS"))
	await draw()
	for i in 5: g._physics_process(.05)
	check(g.screen=="settings" and g.state.time==time,"A solo run went on behind the settings")
	press(KEY_ESCAPE)
	check(g.screen=="pause" and g.menu_items()[g.selected]=="SETTINGS","Back to the pause menu")
	press(KEY_ESCAPE)
	# The shortcuts during play are remembered as well.
	press(KEY_F8)
	press(KEY_L)
	check(not g.prefs.muted and g.prefs.scenery and not Settings.new().muted and Settings.new().scenery,"F8 and L were not saved")
	# A controller has its own list. Touch has neither.
	for device in [1,2]:
		g.page("pause")
		g.open_settings()
		g.pads.device=device
		await draw()
		if device==1:
			g.pads.key(g,KEY_RIGHT)
			check(g.prefs.effects==3,"Volume with a controller")
		else:
			g.pads.click(g,g.buttons[0].get_center())
			check(g.prefs.effects==4,"Volume by touch")
		g.pick_setting(6)
		if device==1: check(g.screen=="pads","No button list")
		else: check(g.screen=="settings" and g.status!="","A list for fingers")
		g.pads.device=0
	g.page("play")

func keys():
	var p=g.prefs
	g.page("pause")
	g.open_settings()
	g.pick_setting(6)
	await draw()
	check(g.screen=="keys" and g.buttons.size()==20,"Key list")
	# Use moves to F, so the skill takes E.
	g.selected=5
	press(KEY_ENTER)
	check(g.binding==5,"Not waiting for a key")
	press(KEY_F)
	check(p.binds[KEY_E]==KEY_F and p.binds[KEY_F]==KEY_E and g.binding<0,"Keys did not swap")
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	check(g.screen=="keys" and p.binds[KEY_E]==KEY_F,"Escape did not cancel")
	press(KEY_ENTER)
	press(KEY_F5)
	check(p.binds[KEY_E]==KEY_F and g.status!="","A fixed key was taken")
	check(not p.bind(KEY_T,KEY_CTRL,true) and p.binds[KEY_T]==KEY_T,"Ctrl closes browser tabs")
	check(p.bind(KEY_W,KEY_UP) and p.translate(KEY_UP)==KEY_W and p.translate(KEY_W)==KEY_NONE,"Arrow keys")
	check(p.bind(KEY_TAB,KEY_O),"Free key")
	g.page("play")
	g.buffered=0
	press(KEY_E)
	check(g.buffered==64,"The new skill key gave %d"%g.buffered)
	g.buffered=0
	press(KEY_F)
	check(g.buffered==8,"The new use key gave %d"%g.buffered)
	g.buffered=0
	press(KEY_TAB)
	check(g.screen=="play","The old kit key still works")
	press(KEY_O)
	check(g.screen=="book","The new kit key")
	press(KEY_O)
	check(g.screen=="play","The new kit key does not close it")
	# Typing is not remapped.
	g.page("menu")
	g.reset_net()
	g.address=""
	g.page("join")
	for l in "FEWOT":
		var e=InputEventKey.new()
		e.keycode=OS.find_keycode_from_string(l)
		e.unicode=l.unicode_at(0)
		e.pressed=true
		g._input(e)
	check(g.address=="FEWT","A room code was remapped: "+g.address)
	g.page("keys")
	g.pick_setting(19)
	check(not p.custom(),"Standard keys")

func wording():
	var p=g.prefs
	check(p.say("[E] LOOT WALKER / [Z] LOOK")=="[E] LOOT WALKER / [Z] LOOK","Standard prompts changed")
	p.bind(KEY_E,KEY_F)
	p.bind(KEY_Z,KEY_SHIFT)
	check(p.say("[E] LOOT WALKER / [Z] LOOK")=="[F] LOOT WALKER / [SHIFT] LOOK","Prompt: "+p.say("[E] LOOT WALKER / [Z] LOOK"))
	check(p.say("HOLD E  /  REVIVE")=="HOLD F  /  REVIVE","Hold prompt: "+p.say("HOLD E  /  REVIVE"))
	check(p.say("AIM WITH THE MOUSE / HOLD [LEFT CLICK] TO FIRE")=="AIM WITH THE MOUSE / HOLD [LEFT CLICK] TO FIRE","Mouse tip")
	for a in Settings.ACTIONS:
		check(a[0].length()<=15 and Settings.name_of(a[1])!="","Row "+a[0])
		for l in a[0]+Settings.name_of(a[1]): check(l in g.CHARS,"No letter "+l)
	for l in "".join(Settings.ROWS+Settings.ABOUT): check(l in g.CHARS,"No letter "+l)
	for text in Settings.ABOUT: check(130+6*text.length()<=524,"Too wide: "+text)
	# Large prompts must fit between the corner panels at every width.
	for tip in g.guide.TIPS:
		for width in [18,22]:
			for device in 3:
				g.pads.device=device
				var rows=Settings.wrap(g.pads.tip(tip[0],tip[1]),width)
				check(rows.size()<=4 and rows.all(func(r):return r.length()<=width),"Wrapped badly: %s"%[rows])
	g.pads.device=0

func files():
	g.prefs.effects=1
	g.prefs.store()
	var again=Settings.new()
	check(again.effects==1 and again.binds[KEY_E]==KEY_F and again.large==g.prefs.large,"Not remembered")
	var file=FileAccess.open(Vault.root+"settings.cfg",FileAccess.WRITE)
	file.store_string("[play]\neffects=99\nmuted=\"yes\"\nkeys={69:70,70:70}\n")
	file.close()
	again=Settings.new()
	check(again.effects==3 and not again.muted and not again.custom(),"A damaged file was trusted")
	# A damaged button list must not take the good keys with it, or the reverse.
	for row in [["{0: 1}",false],["{0: 1, 1: 0}",true],["{0: 6, 1: 0}",false],["{0: \"x\"}",false],["{77: 1}",false],["{101: 9, 9: 101}",true]]:
		file=FileAccess.open(Vault.root+"settings.cfg",FileAccess.WRITE)
		file.store_string("[play]\nkeys={69:70,70:69}\nbuttons=%s\n"%row[0])
		file.close()
		again=Settings.new()
		check(again.custom() and again.custom_buttons()==row[1],"Saved buttons %s"%row[0])
		check(again.store() and Settings.new().buttons==again.buttons,"Buttons were not kept")
