extends SceneTree
# Large text during a run: every panel, message and button at its longest, on each
# kind of input. Nothing may overlap or leave the screen.
const Vault=preload("res://scripts/vault.gd")
const Gear=preload("res://scripts/gear.gd")
const Pads=preload("res://scripts/controls.gd")
const Standing=preload("res://scripts/standing.gd")
const Cases=preload("res://scripts/cases.gd")
const Guide=preload("res://scripts/guide.gd")
const Hud=preload("res://scripts/bighud.gd")
const SAVES=["SAVED TO SLOT 3","SAVE FAILED / LAST SAVE KEPT","RECOVERED INTERRUPTED SAVE","ONLINE SERVICE UNAVAILABLE","INVITE LINK COPIED","ROOM KZABC IS OPEN"]
const NEWS=["BEACON SECURED / I TO INSPECT","BEACON LIT / DEFEND THE FIRE","CINDERHORN / WATCH THE GROUND","DEFEND THE FIRE / WAVE 2 OF 3","WARDENS CAMP WAS HIT / BY WHOM?","GROWERS ARE COMING FOR YOU"]
var errors=0
var seen=0
var g
var p
var s
var who=""

func check(ok,reason):
	if not ok:
		errors+=1
		if errors<40: push_error(reason)

func words():
	return g.ink.filter(func(w):return w[0].strip_edges()!="")

func has(text):
	return words().any(func(w):return text in w[0])

func look(what):
	seen+=1
	g.queue_redraw()
	await process_frame
	await process_frame
	what=who+", "+what
	var all=words()
	check(all.size()>4,"Nothing on "+what)
	for i in all.size():
		var a=all[i][1]
		check(a.position.x>=0 and a.end.x<=641 and a.position.y>=0 and a.end.y<=361,"%s runs off: %s %s"%[what,all[i][0],a])
		for l in all[i][0]: check(l in g.CHARS,"%s has no letter %s"%[what,l])
		for j in range(i+1,all.size()):
			if a.grow(-2).intersects(all[j][1].grow(-2)): check(false,"%s overlaps: %s / %s"%[what,all[i][0],all[j][0]])

func quiet():
	s.event={}
	s.headline=""
	s.until=0.
	s.jobs=[{},{},{}]
	s.case={}
	s.cells=0
	s.hold=-1.
	s.lost=0
	s.mobs.clear()
	s.drops.clear()
	g.close_bags=[]
	g.map.scars.erase(g.Forest.CENTER)
	g.guide.text=""
	g.room_code=""
	g.save_notice=0.
	g.sound_notice=0.
	g.mixer.muted=false
	p.erase("recent")
	p.notice=0.
	p.reload=0.
	p.cooldown=0.
	p.recover=0.
	p.energy=100.

func _initialize():
	Vault.root="user://hud-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	for name in ["settings.cfg","guide.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.guide.on=false
	g.prefs.large=true
	g.roll_seed=47310
	g.start_run("SOLO")
	s=g.state
	p=s.players[1]
	s.life.clear()
	g.run.ecology.minds.clear()
	s.loot.clear()
	g.ink=[]
	for layout in 2:
		if layout:
			# The longest names a player can choose, on the lines that show them.
			for pair in [[KEY_F,KEY_BACKSPACE],[KEY_V,KEY_PAGEDOWN],[KEY_Q,KEY_CAPSLOCK],[KEY_TAB,KEY_SPACE],[KEY_B,KEY_SCROLLLOCK]]: g.prefs.bind(pair[0],pair[1])
			for pair in [[JOY_BUTTON_Y,JOY_BUTTON_DPAD_RIGHT],[JOY_BUTTON_X,JOY_BUTTON_DPAD_LEFT],[JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_DOWN]]: g.prefs.bind_button(pair[0],pair[1])
		for device in 3:
			if layout and device==2: continue
			who="%s%s"%[["keyboard","controller","touch"][device]," with own layout" if layout else ""]
			g.pads.device=device
			await panels()
			await messages()
			await siege()
			await building()
			thumbs()
	g.pads.device=0
	g.ink=null
	g.page("menu")
	g.reset_net()
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Checked %d large play screens. Hud failures %d"%[seen,errors])
	quit(1 if errors else 0)

func panels():
	quiet()
	p.hp=100
	p.armor=100
	p.kits=99
	p.lv=99
	p.clip=99
	p.reserve=999
	s.time=5999.
	s.kills=9999
	for view in 4:
		g.view_mode=view
		await look("camera %d"%view)
	g.view_mode=0
	check(has("100") and has("+100") and has("HEAL X99") and has("999"),who+" lost a number")
	for i in 8:
		p.job=i
		p.skill=i%6
		await look("job and skill %d"%i)
	p.cooldown=18.
	p.recover=1.2
	await look("cooling down")
	check(g.pads.device==2 or (has(" 18S") and has(" 1.2S")),who+" does not show the wait")
	p.recover=0.
	p.energy=3.
	p.hp=1
	p.armor=0
	p.clip=0
	p.reserve=0
	p.reload=1.
	await look("tired, empty and reloading")
	check(has("RELOADING"),who+" does not say reloading")
	p.hp=0
	await look("downed")
	quiet()
	p.hp=100
	g.room_code="KZABC"
	g.mixer.muted=true
	await look("room code and muted")
	check(g.pads.device==2 or (has("ROOM KZABC") and has("MUTED")),who+" lost the room or mute")
	g.room_code=""
	g.mixer.muted=false
	for goal in [["cells",3,"FIX THE RADIO"],["hold",45.,"SURVIVE"],["hold",0.,"GET TO THE RADIO"],["lost",1,"REPAIR A FUSE"]]:
		quiet()
		s[goal[0]]=goal[1]
		await look(goal[2])
		check(has(goal[2]),who+" does not say "+goal[2])
	quiet()
	# The truck: every goal and prompt it can show.
	var truck=s.truck.duplicate(true)
	for state in [[0,0,-1.,100.],[2,5,-1.,100.],[3,12,-1.,100.],[3,12,30.,100.],[3,12,30.,20.],[3,12,0.,100.]]:
		for at in [g.Truck.middle(truck)+Vector2(0,32),g.map.pos(truck.cans[1]),g.Run.SPAWN]:
			for time in [600.,603.,606.]:
				s.truck.merge({"fuel":state[0],"parts":state[1],"run":state[2],"hp":state[3],"seen":true},true)
				s.time=time
				p.pos=at
				p.bag[0]=9
				await look("truck %s"%[state])
	s.truck=truck
	s.time=5999.
	p.pos=g.Run.SPAWN
	quiet()

func messages():
	quiet()
	var bag=g.Salvage.roll(1,1,3,1)
	s.drops[900]=[p.pos+Vector2(10,0),3,bag,0.]
	g.drop_refresh=0.
	g.drop_markers()
	# Everything at once, with the longest work on offer.
	s.jobs=[{"type":1,"what":0,"need":14,"have":12,"until":99999.},{"type":3,"what":0,"need":14,"have":12,"until":99999.},{"type":2,"what":1,"need":14,"have":12,"until":99999.}]
	for i in NEWS.size():
		s.headline=NEWS[i]
		s.until=s.time+9.
		g.save_text=SAVES[i]
		g.save_notice=g.elapsed+9.
		if i%2: g.sound_notice=g.elapsed+9.
		p.recent=[Gear.roll(g.run.rng,4)]
		await look(NEWS[i])
	g.sound_notice=0.
	g.save_notice=0.
	s.until=0.
	for solved in [false,true]:
		s.case={"camp":1,"victim":1,"by":0,"clues":[[Vector2i(3,3),0,true],[Vector2i(5,3),1,solved],[Vector2i(7,3),2,solved]],"until":99999.,"blame":-1}
		s.jobs=[{},{},{}]
		await look("case")
		check(has("REPORT THE") if Cases.solved(s.case) else has("FIND CLUES"),who+" lost the case")
	s.case={}
	var all={}
	for a in Gear.MAKERS.size():
		for b in 20:
			var item=p.gun.duplicate()
			item[0]=b
			item[1]=a
			if b<Gear.FRAMES.size() or (b>=8 and b-8<Gear.SHELLS.size()): all[Gear.title(item)]=item
	var longest=all.keys()
	longest.sort_custom(func(a,b):return a.length()>b.length())
	for name in longest.slice(0,6):
		p.recent=[all[name]]
		await look("found "+name)
		check(name.length()<=18 and has(name),who+" cut short "+name)
	p.erase("recent")
	for tip in Guide.TIPS:
		g.guide.text=g.pads.tip(tip[0],tip[1]) if g.pads.device else g.prefs.say(tip[1])
		await look("tip "+tip[0])
	g.guide.text=""
	quiet()

func siege():
	quiet()
	var fire=g.map.cell(p.pos)+Vector2i(2,2)
	s.builds[fire]=[4,24]
	s.event={"cell":fire,"wave":0,"when":s.time+4.,"boss":-1,"expires":s.time+120.,"windup":0.,"next":s.time+999.,"target":p.pos,"attack":0,"from":p.pos,"aim":Vector2.RIGHT,"reach":100.}
	s.headline=NEWS[1]
	s.until=s.time+5.
	await look("before the first wave")
	check(has("WAVE 1 IN 4S") and has("FIRE"),who+" lost the first wave")
	s.event.wave=3
	await look("third wave")
	check(has("WAVE 3/3  120S"),who+" lost the wave")
	g.run.undead(p.pos-Vector2(105,0),2,true)
	var a=s.mobs[g.run.serial]
	a.boss=true
	a.hp=30.
	a.max_hp=60.
	s.event.boss=g.run.serial
	await look("boss")
	check(has("CINDERHORN"),who+" lost the boss")
	for kind in 3:
		s.event.attack=kind
		s.event.windup=s.time+.7
		for at in [a.pos+Vector2(20,0),a.pos+Vector2(290,60)]:
			p.pos=at
			await look("boss attack %d"%kind)
	p.pos=g.Run.SPAWN
	s.builds.erase(fire)
	quiet()

func building():
	quiet()
	g.page("build")
	for row in [[0,""],[99,""],[99,"NOT ENOUGH MATERIALS FOR THIS"]]:
		p.bag=[row[0],row[0],row[0],row[0],row[0],row[0],row[0]]
		p.msg=row[1]
		p.notice=1. if row[1]!="" else 0.
		for i in g.Forest.PLACEABLE:
			g.tool_index=i
			await look("building %d"%i)
			check(has(g.Forest.TOOLS[i][0]),who+" lost the tool name")
	p.notice=0.
	g.page("play")

# Fingers need targets that do not touch, away from the map.
func thumbs():
	if g.pads.device!=2: return
	g.close_bags=[900]
	var all=Pads.small_buttons(g)
	g.close_bags=[]
	check(all.size()==5,"A touch button is missing")
	for i in all.size():
		var r=all[i][1]
		check(Rect2(0,0,640,360).encloses(r) and not r.intersects(Rect2(555,10,75,75)) and not r.intersects(Rect2(221,8,198,42)),"In the way: "+all[i][0])
		check(r.size.x>=44 and r.size.y>=24,"Too small: "+all[i][0])
		for j in range(i+1,all.size()): check(not r.intersects(all[j][1]),"Touching: %s %s"%[all[i][0],all[j][0]])
