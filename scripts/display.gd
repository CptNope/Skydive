extends Node2D
const ResponseArt=preload("res://scripts/response_art.gd")
var fire_art=preload("res://scripts/fire_art.gd").new()
var lighting=preload("res://scripts/lighting.gd").new()
var overlook=preload("res://scripts/overlook.gd").new()
var canopy=preload("res://scripts/canopy.gd").new()
var supply_art=preload("res://scripts/supply_art.gd").new()
const Hull=preload("res://scripts/hull.gd")
const Helm=preload("res://scripts/helm.gd")
var helm_open=false
var vessels=preload("res://scripts/boat_art.gd").new()
var river=preload("res://scripts/river_art.gd").new()
const Water=preload("res://scripts/water.gd")
const Forest = preload("res://scripts/forest.gd")
const CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:!?/-+[]<>()#=%'_"
const GOLD = Color("ffb75b")
const IVORY = Color("ffedcf")
const DIM = Color("abb2ae")
const DARK = Color("141726")
const MINT = Color("81e9ba")
const RED = Color("ff6d58")
const PALETTE = [GOLD,Color("69e3e0"),Color("c698ff"),Color("f6ed73")]
const PANEL = Color("111421ef")
var elapsed = 0.0
var rendering=preload("res://scripts/performance_mode.gd").new()
var web = OS.has_feature("web")
var room_code = ""
var host_saved = false
var local_id = 1
var camera = Vector2.ZERO
var state = {}
var map
var mode = ""
var art = {}
const Looks=preload("res://scripts/looks.gd")
const Sprites=preload("res://scripts/sprites.gd")
var wardrobe=Sprites.new()
const Action=preload("res://scripts/action_clock.gd")
var motion=preload("res://scripts/motion.gd").new(wardrobe)
var finish_time=0.
var hands=preload("res://scripts/action_hands.gd").new()
const Field=preload("res://scripts/fieldwork.gd")
const Wildlife=preload("res://scripts/wildlife.gd")
var preview_action=1
var preview_since=0.
const Poses=preload("res://scripts/poses.gd")
var facing={}
var walking_until={}
var style_until=0.
var buttons = []
var selected = 0
var screen = "menu"
var status = ""
var address = "127.0.0.1"
var shown = {}
var world3d=preload("res://scripts/perspective.gd").new()
var view_mode=0
var close_camera=false
const CENTRE=Vector2(320,178)

func overhead_scale():
	return 2. if close_camera and screen=="play" and view_mode==0 else 1.

var look=Vector2.UP
var mixer=preload("res://scripts/sound.gd").new()
var sound_notice=0.
var season=preload("res://scripts/season.gd").new()
var fx=preload("res://scripts/effects.gd").new()
var search_text=""
var editing_search=false
var tool_index = 0

func spatial():
	return view_mode!=0 and screen not in ["build","watch"] and not state.is_empty()
var book_tab = 0
var watch_kind=0
var watch_zoom=false
const Salvage=preload("res://scripts/salvage.gd")
var visible_drops=[]
var close_bags=[]
var loot_id=0
var displayed_items=PackedByteArray()
var drop_refresh=0.
const Vault = preload("res://scripts/vault.gd")
var save_rows=[]
var run_slot=0
var run_name=""
var editing_name=false
var confirm_slot=-1
var save_notice=0.
var save_text=""
var guide=preload("res://scripts/guide.gd").new()
var pads=preload("res://scripts/controls.gd").new()
const Settings=preload("res://scripts/settings.gd")
var prefs=Settings.new()
const Records=preload("res://scripts/records.gd")
var records=Records.new()
const Daily=preload("res://scripts/daily.gd")
const Board=preload("res://scripts/board.gd")
var board=Board.new()
var daily=""           # The date of the daily district being played.
var copied=""
var copied_until=0.
var ended={}           # What the last screen says about the run that just finished.
var note_y=72         # Where the next large announcement goes.
var binding=-1
var prompt_rect=Rect2(212,288,216,30)

func say(text):
	return pads.say(text) if pads.device else prefs.say(text)

# Where the player points: the mouse, a controller's cursor or a finger.
func cursor():
	return get_local_mouse_position() if pads.device==0 else pads.pointer
var save_failed=false
const Gear = preload("res://scripts/gear.gd")
const Life = preload("res://scripts/life.gd")
const Standing = Life.Standing
const Contracts = preload("res://scripts/contracts.gd")
const Cases = preload("res://scripts/cases.gd")
const Truck = preload("res://scripts/truck.gd")

func load_art():
	fx.setup(art)
	wardrobe.setup()
	for f in 3: wardrobe.boss_frames.append(art["horn"+str(f)].get_image())
	var names = ["deer","boar","loot3","loot4","loot5","loot6","loot7","plot00","plot01","plot02","plot10","plot11","plot12","truck","loot8","logo","radio","rock","hut","type"]
	for i in 6:
		names.append("tile"+str(i))
		if i<3:
			names.append("loot"+str(i))
			names.append("fir"+str(i))
	for key in names:
		art[key] = load("res://art/"+key+".png")
	wardrobe.dawn.world(art)
	art.sky=load("res://art/dawn/sky.png")
	art.sunset=load("res://art/dawn/sunset.png")
	art.armor=load("res://art/dawn/armor.png")

func box(x,y,w,h,col):
	if w>0 and h>0:
		draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),col)

func label(x,y,s,col=IVORY,scale_factor=1,spacing=1):
	if pads.device: s=pads.line(s)
	if ink!=null: ink.append([s,Rect2(x,y,(5+spacing)*scale_factor*s.length(),8*scale_factor)])
	for l in s:
		var i = CHARS.find(l)
		if i>=0:
			draw_texture_rect_region(art.type,Rect2(roundf(x),roundf(y),6*scale_factor,8*scale_factor),Rect2(i*6,0,6,8),col)
		x += (5+spacing)*scale_factor

func center(x,y,s,col=IVORY,sz=1):
	if pads.device: s=pads.line(s)
	label(x-(s.length()*3*sz),y,s,col,sz)

func icon(x,y,n,c):
	var shapes = [
		[28,62,62,28,62,127,107],
		[34,119,34,0,119,127,85],
		[15,9,41,121,41,9,15],
		[62,65,65,73,65,73,62],
		[30,18,82,113,82,18,30],
		[126,75,73,65,93,93,127],
		[16,127,16,0,4,127,4],
		[34,127,65,85,65,85,127]]
	for j in 7:
		for i in 7:
			if shapes[n][j] & (64>>i): box(x+i,y+j,1,1,c)

func button(x,y,w,title,ico=-1,h=26):
	var active = selected==buttons.size()
	buttons.append(Rect2(x,y,w,h))
	var c = DARK if active else IVORY
	box(x,y+2,w,h,Color("080d18"))
	box(x,y,w,h,GOLD if active else Color("242536"))
	box(x,y,w,1,IVORY if active else Color("464050"))
	box(x,y+h-1,w,1,Color("d67541") if active else Color("323042"))
	var mid=y+int((h-8)/2)
	if ico>=0: icon(x+11,mid,ico,c)
	label(x+(29 if ico>=0 else 12),mid,title,c,1,2)
	if active and x+12+7*title.length()<x+w-17:
		label(x+w-17,mid,">",DARK)

func help_rows():
	var rows = [["WASD","MOVE"],["SHIFT","SPRINT"],["MOUSE / LMB","AIM / FIRE"],["RMB / SPACE","MELEE"],["R","RELOAD"],["Q","USE MEDKIT"],["E","LOOT / RADIO"],["HOLD E","REVIVE TEAMMATE"],["F / X","SKILL / BREAK"],["TAB / I","BUILD / GUNS"],["C / M","CRAFT / MAP"],["B / F5","BUILD / SAVE"],["V / L","VIEW / EFFECTS"],["T / G" if web else "CTRL / G","DODGE / DEFEND"],["P / K","WARDROBE / GEAR"],["Z","SEARCH FALLEN"]]
	if pads.device: rows=pads.help()
	elif prefs.custom():
		var k=func(code):return prefs.label_of(code)
		rows=[[k.call(KEY_W)+" "+k.call(KEY_A)+" "+k.call(KEY_S)+" "+k.call(KEY_D),"MOVE"],[k.call(KEY_SHIFT),"SPRINT"],["MOUSE / LMB","AIM / FIRE"],["RMB / "+k.call(KEY_SPACE),"MELEE"],[k.call(KEY_R),"RELOAD"],[k.call(KEY_Q),"USE MEDKIT"],[k.call(KEY_E),"LOOT / RADIO"],["HOLD "+k.call(KEY_E),"REVIVE TEAMMATE"],[k.call(KEY_F)+" / "+k.call(KEY_X),"SKILL / BREAK"],[k.call(KEY_TAB),"FIELD KIT"],[k.call(KEY_M),"MAP"],[k.call(KEY_B)+" / F5","BUILD / SAVE"],[k.call(KEY_V)+" / L","VIEW / EFFECTS"],[k.call(KEY_T)+" / "+k.call(KEY_G),"DODGE / DEFEND"],[k.call(KEY_Z),"LOOK IN A BAG"]]
	return rows

# Each title button and its icon.
const TITLES={"PLAY SOLO":0,"DAILY CHALLENGE":7,"LOAD RUN":5,"HOST CO-OP":1,"JOIN CO-OP":2,"FIELD GUIDE":3,"SETTINGS":6,"QUIT":4}

func title_items():
	return TITLES.keys().filter(func(t):return t!="QUIT" or not web)

# What today's district is worth to you, and when the next one comes.
func daily_hint():
	var today=Daily.today()
	var streak=records.streak(today)
	return [Daily.day(today)+"  "+records.daily_note(today),"STREAK %d"%streak if streak>1 and records.days.has(today) else "NEXT MAP IN "+Daily.left(Time.get_unix_time_from_system())]

# The seed, or the date for a daily run.
func world_name():
	return "DAILY "+Daily.day(state.daily) if Daily.of(state)!="" else "WORLD SEED %d"%state.seed

func title_screen():
	draw_texture(art.sunset,Vector2.ZERO)
	var pulse = maxf(0,sin(elapsed*3))
	draw_circle(Vector2(372,86),10,Color(1,0.15,0.1,pulse*0.22))
	box(371,85,3,3,Color("f94e3b").lerp(IVORY,pulse))
	for i in 65:
		var x = fmod(i*127+elapsed*(6+i%7),640)
		var y = 360-fmod(i*43+elapsed*(7+i%11),225)+sin(elapsed+i)*5
		box(x,y,1+i%2,1,Color(1,0.48,0.2,0.45+0.35*sin(elapsed*2+i)))
	var x = 48
	if prefs.large:
		if screen=="menu":
			draw_texture(art.logo,Vector2(x+2,50),Color("843e37"))
			draw_texture(art.logo,Vector2(x,46))
		BigMenu.draw(self)
		return
	if screen=="menu":
		draw_texture(art.logo,Vector2(x+2,62),Color("843e37"))
		draw_texture(art.logo,Vector2(x,58))
		box(x,124,30,1,GOLD)
		label(x+39,121,"ZOMBIE SURVIVAL",GOLD,1,5)
		box(x+193,124,41,1,GOLD)
		var titles=title_items()
		for i in titles.size():
			button(x,(146 if titles.size()<8 else 140)+i*(27 if titles.size()<8 else 24),183,titles[i],TITLES[titles[i]],26 if titles.size()<8 else 23)
		var hint="  /  ".join(daily_hint()) if titles[clampi(selected,0,titles.size()-1)]=="DAILY CHALLENGE" else ("1-4 PLAYERS  /  F9 LOAD SOLO" if web else "F9 LOAD SOLO  /  F11 FULL SCREEN")
		label(x,340,hint if status=="" else status,DIM)
		var past=records.summary()
		for i in past.size(): label(624-6*past[i].length(),328+i*12,past[i],GOLD if i else IVORY)
		return
	if screen=="saves":
		save_list()
		return
	if screen in ["settings","keys","pads"]:
		settings_page()
		return
	box(26,27,273,305,Color("0e1220ee"))
	box(26,27,273,2,GOLD)
	label(x,53,{"help":"FIELD GUIDE","host":"HOST CO-OP","join":"JOIN CO-OP","connecting":"CONNECTING"}[screen],IVORY,2)
	if screen=="help":
		for i in 3:
			label(x,84+13*i,["FIND 3 FUSES AT THE GOLD MARKERS.","RESTORE THE RADIO AT THE CROSSROADS.","SURVIVE 45S AND REACH THE RADIO."][i],GOLD)
		var rows=help_rows()
		for i in rows.size():
			label(x,120+i*10,rows[i][0],IVORY)
			label(x+105,120+i*10,rows[i][1],DIM)
		button(x,286,108,"BACK")
		button(x+115,286,108,"HIDE TIPS" if guide.active() else "REPLAY TIPS")
	if screen=="host":
		label(x,86,"UP TO FOUR SURVIVORS",GOLD)
		label(x,106,"ONLINE     /   SHARE A ROOM CODE",IVORY)
		if web:
			label(x,126,"KEEP THIS WINDOW IN VIEW. THE",DIM)
			label(x,139,"SQUAD FREEZES WHILE IT IS HIDDEN.",DIM)
		else:
			label(x,120,"LOOPBACK   /   SAME COMPUTER",IVORY)
			label(x,134,"LAN        /   LOCAL NETWORK",IVORY)
		var titles=["HOST ONLINE","HOST A SAVED WORLD","HOST LOOPBACK","HOST LAN","BACK"]
		if web: titles=[titles[0],titles[1],titles[4]]
		for i in titles.size(): button(x,155+i*28,223,titles[i])
	if screen=="join":
		label(x,98,"ROOM CODE" if web else "ROOM CODE OR IPV4 ADDRESS",GOLD)
		box(x,119,223,27,Color("303146"))
		label(x+10,129,address+("_" if sin(elapsed*5)>0 else ""))
		if pads.device: pads.draw_letters(self)
		else: label(x,157,"DEL TO CLEAR",DIM)
		button(x,228,223,"CONNECT")
		button(x,260,223,"BACK")
	if screen=="connecting":
		label(x,128,"OPENING A ROOM" if mode=="ONLINE" else "CONTACTING "+address,GOLD)
		button(x,251,223,"CANCEL")
	label(x,302 if screen=="host" else (296 if screen=="join" and pads.device else 178),status,MINT if status.begins_with("PRESS") else RED)

func update_camera(dt):
	if shown.size()>512:
		shown.clear()
		facing.clear()
		walking_until.clear()
	for group in ["mobs","players","life"]:
		for id in state[group]:
			var p = state[group][id]
			var key = str(id)+group
			var target = p.pos
			if (mode=="CLIENT" or group=="life") and shown.has(key) and target.distance_to(shown[key])<60:
				target = shown[key].lerp(target,minf(1,dt*25))
			if group!="players" and dt>0:
				var delta=target-shown.get(key,target)
				if delta.length_squared()>.0025:
					facing[key]=delta.normalized()
					walking_until[key]=state.time+.18
			shown[key] = target
	camera = (shown[str(local_id)+"players"]-Vector2(320,190)).round()
	if screen=="watch":
		var camp=state.camps[watch_kind]
		camera=map.pos(camp.at)-Vector2(320,177)
		if camp.get("craft",{}).has("trip"):
			var follow=camp.craft.pos-map.pos(camp.at)
			camera+=(follow*(.8 if watch_zoom else .5)).round()
		elif not watch_zoom and camp.get("works",{}).has("pond"):
			var offset=map.pos(camp.works.pond.dam)-map.pos(camp.at)
			camera+=Vector2(clampf(offset.x*.5,-96.,96.),clampf(offset.y*.5,-60.,48.)).round()

func shadow(p,w):
	box(p.x-w,p.y-3,w*2,6,Color("0c192291"))
	box(p.x-w+3,p.y-5,w*2-6,2,Color("0c192291"))
	box(p.x-w+3,p.y+3,w*2-6,2,Color("0c192291"))

func motion_time():
	return state.time+finish_time

func motion_aim(a,group,id):
	if group=="players":
		return Action.facing(a,state.time,a.aim) if a.has("act") and a.act[1]>=Field.FIRST else a.aim
	if group=="life" and a.has("heading"): return a.heading
	var aim=facing.get(str(id)+group,Vector2.LEFT if a.left else Vector2.RIGHT)
	if a.has("boss") and not state.event.get("rush",{}).is_empty(): return state.event.aim
	if a.has("labor") or a.has("searching") or a.get("duty","") in ["FILLING","RECEIVING","PASSING","IN LINE"]: aim=a.get("work_aim",aim)
	return Action.facing(a,state.time,aim)

func motion_frame(a,group,id):
	if group=="life" and a.kind in [3,4]: return Wildlife.frame(a,motion_time(),id)
	var moving=a.moving if group=="players" else walking_until.get(str(id)+group,0.)>state.time
	return Action.frame(a,group,motion_time(),moving,id)

func draw_motion(p,a,group,id,color=Color.WHITE):
	var aim=a.aim if a.hp<=0 else motion_aim(a,group,id)
	var view=Sprites.facing(aim)
	var frame=motion_frame(a,group,id)
	var factor=1.55 if a.has("boss") else (1.2 if group=="mobs" and a.kind==2 else 1.)
	color*=lighting.tint(p+camera,true)
	var tex=motion.texture(a,group,view,frame,true)
	var width=-64 if view==1 and aim.x<0 else 64
	var pivot=Wildlife.PIVOT if group=="life" and a.kind in [3,4] else Poses.PIVOT
	draw_texture_rect(tex,Rect2(p-Vector2(pivot)*.5*factor,Vector2(width,Poses.HEIGHT*.5)*factor),false,color)

func draw_actor(p,a,human,id):
	var flash=a.hurt>.6 if human else a.hit>0 and a.hit<=.12
	var color=Color(2,1.45,1.4) if flash else Color.WHITE
	if human and a.hp<=0:
		draw_motion(p,a,"players",id,Color("ff9282"))
		center(p.x,p.y-30,"+ P"+str(a.slot+1),RED)
		box(p.x-14,p.y-21,28*a.revive/1.6,2,MINT)
		return
	if not human:
		draw_motion(p,a,"mobs",id,color)
	if human:
		var sprite=a.slot
		var start=p-Vector2(0,13)
		draw_motion(p,a,"players",id,color)
		if lighting.torch_on(a,state): draw_texture_rect(lighting.flame(id),Rect2(p-Vector2(15,42),Vector2(14,28)),false)
		if id==local_id and screen=="play":
			for distance in [24,30]:
				var point=(start+a.aim*distance).round()
				box(point.x-1,point.y-1,3,3,DARK)
				box(point.x,point.y,1,1,MINT)
		if a.shield>0: draw_arc(start,19,0,TAU,20,MINT,1)
		if a.swing>0:
			draw_arc(start,32,a.aim.angle()-1.2,a.aim.angle()+1.2,12,IVORY,2)
		if a.reload>0:
			box(p.x-12,p.y+5,24,3,DARK)
			box(p.x-12,p.y+5,24*clampf(1.0-a.reload/maxf(.01,a.get("load_span",1.15)),0.,1.),2,GOLD)
		if state.players.size()>1:
			box(p.x-10,p.y-53,20,12,DARK)
			center(p.x,p.y-51,"P"+str(sprite+1),PALETTE[sprite])
			box(p.x-10,p.y-42,20*a.hp/100.0,2,MINT)

func ground():
	var items = []
	var origin = map.cell(camera)
	for y in range(origin.y-1,origin.y+15):
		for x in range(origin.x-2,origin.x+23):
			var cell = Vector2i(x,y)
			if not map.terrain.has(cell): continue
			var p = map.pos(cell)-camera
			var k = map.terrain[cell]
			if state.has("fires") and state.fires.has(cell):
				items.append([p+Vector2(0,6),"wildfire",state.fires[cell],cell])
			if map.scars.has(cell) and not fire_art.Fire.charred(state,cell):
				draw_texture_rect(canopy.tex("rubble"),Rect2(p-Vector2(16,16),Vector2(32,32)),false)
			var wet=river.present(state,cell)
			if k<3 and not wet:
				var tuft=season.tuft(map,state,cell,k)
				if tuft!=Vector2.ZERO: canopy.plants(self,p+tuft,cell)
			if state.builds.has(cell):
				var structure=state.builds[cell]
				if structure.size()>2 or structure[0] in [0,1,2,4,7,10,11,12]: items.append([p,"construction",structure,cell])
				elif structure[0]!=6: draw_build(p,structure,cell)
			if state.plots.has(cell):
				draw_texture(canopy.crop(cell,state,season),p-Vector2(18,33),lighting.tint(map.pos(cell)))
				var moisture=Water.moisture(state,cell)
				if moisture!=0: draw_texture(river.drops[int(moisture<0)],p+Vector2(5,-18))
			if k==4 and not wet:
				box(p.x-16,p.y-16,32,1,Color("464650"))
				box(p.x-16,p.y-16,1,32,Color("464650"))
				if x==24 and y!=24: box(p.x-1,p.y-8,2,16,Color("ca935c"))
			if map.objects.has(cell):
				var prop=map.objects[cell]
				items.append([p,prop])
	for mark in state.blood:
		var p = mark[0]-camera
		box(p.x-6,p.y-3,13,6,Color("5e292f"))
		for i in 10:
			var v = Vector2.from_angle(i*2.4)*minf(5+i,(state.time-mark[1])*100)
			box(p.x+v.x,p.y+v.y,3,2,Color("932f35"))
	for burst in season.fragments(state):
		items.append([burst[0]-camera,"fragments",burst])
	for dead in state.get("falls",[]):
		items.append([dead.pos.round()-camera,"fall",dead])
	for wreck in state.get("wrecks",{}).values():
		items.append([wreck.pos.round()-camera,"wreck",wreck])
	for boat in Helm.visible(state):
		for front in [false,true]:
			items.append([boat.pos.round()-camera+Vector2(0,8 if front else -8),"hull",boat,front])
	for id in visible_drops:
		if not state.drops.has(id): continue
		var bag=state.drops[id]
		items.append([bag[0].round()-camera,"fallen",bag,id])
	for c in state.loot:
		items.append([map.pos(c)-camera,"loot"+str(state.loot[c])])
	var truck=Truck.of(state)
	if not truck.is_empty() and screen!="watch":
		items.append([Truck.middle(truck)+Vector2(0,14)-camera,"truck"])
		for c in truck.cans:
			if c!=null: items.append([map.pos(c)-camera,"loot8"])
	for group in ["players","mobs","life"]:
		for id in state[group]:
			var actor=state[group][id]
			var point=shown[str(id)+group].round()-camera
			if actor.has("boarding"): point=actor.pos.round()-camera+Vector2(12,-1)
			elif actor.has("ferried"): point=actor.pos.round()-camera+Vector2(12,-1)
			elif Helm.aboard(actor): point=actor.pos.round()-camera+Vector2(-4,-1)
			elif actor.has("aboard"): point=state.camps[actor.aboard].craft.pos.round()-camera+Vector2(10,-1)
			elif actor.has("sailor") and actor.flood!="TO SHORE": point=state.camps[actor.kind].craft.pos.round()-camera+Vector2(-8,-1)
			items.append([point,group,actor,id])
	items.sort_custom(func(a,b):return a[0].y<b[0].y)
	for item in items:
		var p = item[0]
		var key = item[1]
		if key=="wreck":
			draw_texture(vessels.wreck(item[2],state.time),p-Vector2(42,20),lighting.tint(item[2].pos))
			continue
		if key=="hull":
			var tex=vessels.texture(item[2],item[3],state.time)
			var at=p-Vector2(42,28 if item[3] else 12)
			draw_texture(tex,at,lighting.tint(item[2].pos))
			if item[3]:
				var overlay=vessels.effects(item[2],state.time)
				if overlay!=null: draw_texture(overlay,at-Vector2(0,8))
			continue
		if key=="wildfire":
			fire_art.flat(self,item[3],p-Vector2(0,6),item[2])
			continue
		if key=="fragments":
			draw_texture(item[2][1],p-Vector2(item[2][2]))
			continue
		if p.x< -60 or p.x>700 or p.y< -8 or p.y>460: continue
		shadow(p,10 if item.size()>=3 else art[key].get_width()*0.39)
		if item.size()>=3:
			if key=="fall":
				var alpha=clampf((Action.LINGER-motion_time()+item[2].down_at)*4.,0.,1.)
				draw_motion(p,item[2],item[2].group,0,Color(1,1,1,alpha))
			elif key=="fallen":
				var tier=Salvage.highest(item[2][2])
				draw_texture(canopy.item(10+tier),p-Vector2(12,21))
				if id_nearest(item[3]):
					box(p.x-10,p.y+3,20,1,Color(Gear.COLORS[tier]))
			elif key=="construction": draw_build(p,item[2],item[3])
			elif key=="life": creature(p,item[2],item[3])
			else:
				draw_actor(p,item[2],key=="players",item[3])
				if key=="mobs":
					if item[2].burn>0: box(p.x-3,p.y-33,7,4,RED)
					if item[2].ice>0: box(p.x-5,p.y-32,10,3,Color("73daff"))
		else:
			canopy.prop(self,key,p)
			if key=="radio":
				draw_circle(p-Vector2(0,75),4,GOLD if state.hold<0 else MINT)
				draw_circle(p-Vector2(0,75),10+sin(elapsed*6)*4,Color(1,0.6,0.25,0.18))
			if key=="truck": truck_state(p,state.truck)
			if key=="loot8": center(p.x,p.y-26,"FUEL",Truck.FUEL)
			if key=="loot0":
				center(p.x,p.y-26,"FUSE",GOLD)
	for shot in state.shots:
		var a = shot[0]-camera-Vector2(0,11)
		var b = shot[1]-camera-Vector2(0,11)
		var tip = a+a.direction_to(b)*19
		draw_line(tip,b,Color(shot[3]) if shot.size()>3 else GOLD)
		draw_circle(tip,4,Color(shot[3]) if shot.size()>3 else GOLD)
		box(tip.x-1,tip.y-1,3,3,IVORY)
	if state.hold>=0:
		draw_arc(Forest.BASE-camera,92,0,TAU,64,MINT,2)
		box(0,0,640,360,Color(0.1,0.04,0.22,0.13))


# Smoke, lights and what is left of it, once the engine runs.
func truck_state(p,truck):
	if truck.run<0.: return
	for i in 5:
		var t=fposmod(elapsed*.8+i*.2,1.)
		var size=roundf(2+t*5)
		box(p.x-42-t*20,p.y-4-t*22,size,size,Color(.62,.6,.66,.5*(1.-t)))
	draw_colored_polygon(PackedVector2Array([p+Vector2(34,-16),p+Vector2(98,-34),p+Vector2(98,8)]),Color(1,.92,.6,.16))
	box(p.x-31,p.y-52,62,5,DARK)
	box(p.x-30,p.y-51,60.*truck.hp/Truck.HEALTH,3,MINT if truck.hp>Truck.HEALTH*.4 else RED)

func id_nearest(id):
	return not close_bags.is_empty() and id==close_bags[0]

func drop_markers():
	# Refresh the expensive district-wide query less often than the prompt.
	var pos=state.players[local_id].pos
	if elapsed>=drop_refresh:
		drop_refresh=elapsed+.12
		visible_drops=[]
		for id in state.drops:
			if pos.distance_squared_to(state.drops[id][0])<700.*700.: visible_drops.append(id)
	close_bags=[]
	for id in visible_drops:
		if state.drops.has(id) and pos.distance_squared_to(state.drops[id][0])<=Salvage.REACH*Salvage.REACH:
			close_bags.append(id)
	close_bags.sort_custom(func(a,b):return pos.distance_squared_to(state.drops[a][0])<pos.distance_squared_to(state.drops[b][0]))

func prompt(p):
	if p.hp<=0: return "DOWNED  /  WAIT FOR A REVIVE"
	if p.notice>0 and (p.msg.begins_with("SUNK") or (p.has("helm_at") and state.time-p.helm_at<1.5)): return p.msg
	for w in state.get("wrecks",{}).values():
		if w.pos.distance_to(p.pos)<59.: return "[J] S / RAISE "+("CARGO" if not w.cargo.is_empty() else "HULL")
	if Helm.aboard(p):
		var b=p.boat
		if b.has("bite"): return "[Y] REEL NOW!" if state.time>=b.bite else "LINE OUT / WAIT FOR A BITE"
		if p.notice>0: return p.msg
		if b.has("rider"): return "[J] 9  /  LAND SURVIVOR"
		return "[J] HELM  /  [Y] CAST  /  "+("PVP" if b.duel else "%d:%d"%[b.cargo.size(),Helm.capacity(b)])
	for a in state.players.values():
		if a.hp==0 and not a.has("ferried") and p.pos.distance_to(a.pos)<43: return "HOLD E  /  REVIVE"
	for c in state.loot:
		if p.pos.distance_to(map.pos(c))<=32: return "[E]  TAKE "+Gear.LOOT[state.loot[c]]
	var truck=Truck.prompt(state,p)
	if truck!="" and not (p.notice>0 and p.msg!="" and Truck.near(state,p.pos)): return truck
	for clue in Cases.of(state).get("clues",[]):
		if not clue[2] and p.pos.distance_to(map.pos(clue[0]))<=34: return "[E] EXAMINE THIS"
	for c in state.plots:
		if p.pos.distance_to(map.pos(c))<34:
			if state.plots[c][1]<=state.time:
				return "[E] TAKE GROWER CROP / -TRUST" if state.plots[c][2] else "[E] HARVEST"
			var word=["WATERLOGGED","GROWING","IRRIGATED"][Water.moisture(state,c)+1]
			return word+" %dS"%Water.eta(state,c)
	for c in state.builds:
		if state.builds[c][0] in [2,10] and p.pos.distance_to(map.pos(c))<43:
			if Water.cut(state,c): return "[E] OPEN SLUICE" if state.builds[c][0]==2 else "[E] CLOSE SLUICE"
			return "[E] TOGGLE GATE"
	if map.scars.has(Forest.CENTER) and p.pos.distance_to(Forest.BASE)<65: return "[E] REBUILD RADIO"
	if state.lost>0 and p.pos.distance_to(Forest.BASE)<65: return "[E] REBUILD FUSE"
	for a in state.life.values():
		if a.kind<3 and p.pos.distance_to(a.pos)<40 and p.trade<=0 and not Standing.hostile(state,a.kind):
			match Cases.ear(state,a.kind):
				1: return "[E] TELL THEM THE "+Cases.TITLES[state.case.by]+" DID IT"
				2: return "[E] KEEP QUIET FOR %d SCRAP"%Cases.HUSH_SCRAP
			var job=Contracts.of(state,a.kind)
			var count=Contracts.carrying(state,p,a.kind)
			if count>0: return "[E] GIVE %d %s / %d OF %d"%[count,Gear.MATERIALS[job.what],job.have,job.need]
			return ["[E] CROP FOR AMMO","[E] SCRAP FOR FOOD","[E] %d SCRAP FOR A GUN"%Standing.GUN_PRICE][a.kind]
	if state.cells==3 and state.hold<0 and not Truck.running(state) and p.pos.distance_to(Forest.BASE)<65:
		return "[E]  START RADIO"
	if p.notice>0 and p.msg.length()<=32: return p.msg
	if not close_bags.is_empty() and state.drops.has(close_bags[0]):
		return "[E] LOOT %s / [Z] LOOK"%Salvage.NAMES[state.drops[close_bags[0]][1]]
	if state.event.is_empty() and state.hold<0 and not Truck.running(state) and state.ready_at<=state.time:
		for c in state.builds:
			if state.builds[c][0]==4 and p.pos.distance_to(map.pos(c))<66:
				return "[G] DEFEND FIRE / RELIC REWARD"
	if screen=="play":
		var here=map.cell(p.pos)
		for dx in range(-1,2):
			for dy in range(-1,2):
				if Water.depth(state,here+Vector2i(dx,dy))>=Water.WET: return "[J] BOATYARD"
	if p.clip==0 and p.reserve==0: return "NO AMMO  /  SPACE TO STRIKE"
	return ""

func marker(point,color):
	var delta = point-camera-Vector2(320,180)
	if spatial() and view_mode>=2:
		var clockwise=look.angle_to(delta)
		var xx=clampf(320.+clockwise*99.,28.,612.)
		box(xx-4,53,9,9,DARK)
		box(xx-2,55,5,5,color)
		return
	if spatial() and view_mode==1:
		delta=delta.rotated(PI/4)
		delta.y*=0.632
		delta*=360./(32.*world3d.cam.size)
	else: delta*=overhead_scale()
	if absf(delta.x)<290 and absf(delta.y)<135: return
	var t = minf(291/maxf(absf(delta.x),1),119/maxf(absf(delta.y),1))
	var p = Vector2(320,180)+delta*t
	var u = delta.normalized()
	var v = u.orthogonal()
	draw_circle(p,8,DARK)
	draw_colored_polygon(PackedVector2Array([p+u*5,p-u*3+v*4,p-u*3-v*4]),color)

func hud():
	var p = state.players[local_id]
	if p.hurt>0.5:
		box(0,0,640,360,Color(0.95,0.18,0.12,(p.hurt-0.5)*0.46))
	if prefs.large: BigHud.draw(self,p)
	else: small_hud(p)
	notes(p)
	if screen=="play" and (pads.device!=2 or view_mode>=2 or pads.firing):
		var m = Vector2(320,180) if view_mode>=2 else cursor().round()
		for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			draw_line(m+v*3,m+v*8,DARK,3)
			draw_line(m+v*4,m+v*7,IVORY)
		box(m.x,m.y,1,1,GOLD)

func small_hud(p):
	var touch=pads.device==2
	box(10,10,155,40,PANEL)
	box(18,21,12,4,RED)
	box(22,17,4,12,RED)
	box(38,18,90,8,Color("493445"))
	box(38,18,p.hp*0.9,8,RED)
	box(38,30,p.energy*0.9,3,MINT)
	label(135,18,str(p.hp))
	label(18,38,"P%d"%[p.slot+1],PALETTE[p.slot])
	label(38,38,say("[Q] MEDKIT  X")+str(p.kits),DIM)
	var mission = "FIND FUSES  %d/3"%state.cells
	if state.cells==3: mission = "RESTORE THE RADIO"
	if state.hold>=0: mission = "SURVIVE  %02dS"%ceili(state.hold) if state.hold>0 else "GET TO THE RADIO"
	if state.lost>0: mission="REPAIR FUSE AT RADIO"
	if map.scars.has(Forest.CENTER): mission="REBUILD RADIO"
	var plan=Truck.words(state,p)
	if plan!="": mission=plan
	if state.event.is_empty() or screen!="play":
		box(239,10,162,32,PANEL)
		center(320,16,mission,GOLD)
		center(320,30,"%02d:%02d  /  %d KILLS"%[int(state.time/60),int(state.time)%60,state.kills],DIM)
	district(p)
	if touch:
		# Thumbs cover the lower corners, and the buttons show the rest.
		box(164,293,46,21,PANEL)
		center(188,300,"%02d/%03d"%[p.clip,p.reserve],GOLD if p.clip>0 else RED)
	else:
		var reload=pads.label(JOY_BUTTON_X) if pads.device else prefs.label_of(KEY_R).left(3)
		box(10,323,maxi(133,112+6*reload.length()),27,PANEL)
		weapon(Vector2(22,335),p.gun,Vector2.RIGHT,1)
		label(50,330,"%02d"%p.clip,GOLD if p.clip>0 else RED,2)
		label(79,334,"/ %03d"%p.reserve)
		label(117,334,reload,DIM)
		box(10,298,151,23,PANEL)
		var skill=say("[F] ")+Gear.SKILLS[p.skill]
		label(17,305,skill,MINT)
		label(maxi(109,22+6*skill.length()),305,"READY" if p.cooldown<=0 else "%02dS"%ceili(p.cooldown),IVORY)
	box(10,50,155,15,PANEL)
	label(18,53,"L%d "%p.lv+Gear.JOBS[p.job]+" / ARM "+str(p.armor),GOLD)
	box(10,64,155*p.xp/(25.+5*p.lv),1,GOLD)
	var camera=(pads.say("V / ") if pads.device else prefs.label_of(KEY_V)+" / ")+["OVERHEAD","ISOMETRIC","FIRST PERSON","THIRD PERSON"][0 if screen=="build" else view_mode]
	if close_camera and screen=="play" and view_mode!=2: camera+=" / CLOSE"
	box(10,70,maxi(121,12+6*camera.length()),15,PANEL)
	label(16,74,camera,GOLD)
	if not touch:
		var hint=Vector2i(384,81) if view_mode==2 and screen=="play" else Vector2i(463,306)
		box(hint.x,hint.y,167,18,PANEL)
		label(hint.x+7,hint.y+6,"TAB KIT / B BUILD / J BOAT" if pads.device or not prefs.custom() else "%s KIT / %s BUILD"%[prefs.label_of(KEY_TAB),prefs.label_of(KEY_B)],IVORY)
	if screen=="play" and not touch and not close_bags.is_empty() and p.hp>0:
		var bag=state.drops[close_bags[0]]
		var tier=Salvage.highest(bag[2])
		var text=say("[Z] ")+Salvage.NAMES[bag[1]]+" / "+str(bag[2].size()/6)+(" ITEM" if bag[2].size()==6 else " ITEMS")
		box(10,252,151,21,PANEL)
		box(10,252,2,21,Color(Gear.COLORS[tier]))
		label(17,259,text,Color(Gear.COLORS[tier]))
	if not touch: box(490,328,140,22,PANEL)
	if not touch: center(560,335,"DAILY  /  "+Daily.day(state.daily) if Daily.of(state)!="" else ("ROOM "+room_code if room_code!="" else mode)+"  /  #"+str(state.seed),DIM)

# Roads and the central clearing are fixed for a seed. Keep the live
# markers separate so a pickup, fire or player move appears immediately.
var district_id=0
var district_base:ImageTexture

func district_texture():
	if district_id!=map.get_instance_id():
		var base=Image.create(69,69,false,Image.FORMAT_RGBA8)
		base.fill(Color("273a3a"))
		for c in map.terrain:
			if map.terrain[c] in [3,4]:
				base.fill_rect(Rect2i(roundi(559+c.x*1.37)-558,roundi(14+c.y*1.37)-13,2,2),Color("846751"))
		district_base=ImageTexture.create_from_image(base)
		district_id=map.get_instance_id()
	return district_base

func district(p):
	box(555,10,75,75,DARK)
	draw_texture(district_texture(),Vector2(558,13))
	for c in state.get("fires",{}):
		var glow=Color("ffba45") if fx.effects and posmod(int(state.time*5.)+c.x+c.y,3)==0 else Color("ff5334")
		box(558+c.x*1.37,13+c.y*1.37,3,3,glow)
	box(590,44,5,5,MINT)
	for c in map.targets:
		if state.loot.get(c,-1)==0:
			box(557+c.x*1.37,12+c.y*1.37,5,5,GOLD)
			marker(map.pos(c),GOLD)
	var truck=Truck.of(state)
	if truck.get("seen",false):
		var at=Truck.middle(truck)
		box(555+at.x/32*1.37,12+at.y/32*1.37,6,4,Truck.COLOR)
		marker(at,Truck.COLOR)
		for c in truck.cans:
			if c==null: continue
			box(557+c.x*1.37,12+c.y*1.37,4,4,Truck.FUEL)
			if Truck.begun(truck): marker(map.pos(c),Truck.FUEL)
	if state.cells==3 or state.lost>0 or map.scars.has(Forest.CENTER): marker(Forest.BASE,MINT)
	for a in state.players.values():
		var q = map.cell(a.pos)
		box(558+q.x*1.37,13+q.y*1.37,3,3,IVORY if p==a else PALETTE[a.slot])
		if a.hp==0: marker(a.pos,RED)

# What you can do here, and below it the tip or the gun in your hands.
func notes(p):
	if prefs.large and screen=="build": return
	var note = prompt(p)
	if note!="" and prefs.large:
		var tip=guide.text if guide.text!="" else gun_line(p.gun)
		big_note(say(note),348-lines_of(tip).size()*19-14,GOLD)
		prompt_rect=big_rect
	elif note!="":
		note=say(note)
		var wide=maxf(204,note.length()*6+14)
		box(320-wide/2,293,wide,21,PANEL)
		prompt_rect=Rect2(314-wide/2,288,wide+12,30)
		center(320,300,note,GOLD)
	if prefs.large: big_note(guide.text if guide.text!="" else gun_line(p.gun),352,IVORY if guide.text!="" else Color(Gear.COLORS[p.gun[4]]))
	else: box(171,328,298,20,PANEL)
	if prefs.large: pass
	elif guide.text!="":
		box(171,328,2,20,GOLD)
		var x=320-guide.text.length()*3
		for word in guide.text.split(" "):
			label(x,334,word,GOLD if word.begins_with("[") or word.ends_with("]") else IVORY)
			x+=6*word.length()+6
	else:
		center(320,334,gun_line(p.gun),Color(Gear.COLORS[p.gun[4]]))

func menu_items():
	var today=Daily.of(state)!=""
	if screen=="end": return ([] if mode=="CLIENT" else ["TRY AGAIN" if today else "NEW RUN"])+["COPY RESULT"]+(["LEADERBOARD"] if today else [])+["MAIN MENU"]
	match mode:
		"SOLO": return ["RESUME","SAVE RUN","SETTINGS","MAIN MENU"] if today else ["RESUME","SAVE RUN","INVITE FRIENDS","SETTINGS","MAIN MENU"]
		"ONLINE": return ["RESUME","SAVE WORLD","COPY INVITE LINK","SETTINGS","MAIN MENU"]
		"CLIENT": return ["RESUME","SETTINGS","MAIN MENU"]
	return ["RESUME","SAVE WORLD","SETTINGS","MAIN MENU"]

func dodge_key():
	if pads.device: return pads.label(JOY_BUTTON_B)
	return "CTRL" if not web and prefs.binds[KEY_T]==KEY_T else prefs.label_of(KEY_T)

func gun_line(g):
	return Gear.TIERS[g[4]]+"  /  "+Gear.title(g)+"  /  "+Gear.ELEMENTS[g[2]]

# Large prompts wrap into the space between the corner panels.
func lines_of(text):
	return Settings.wrap(text,18 if pads.device==2 else 22)

var big_rect=Rect2()

func big_note(text,bottom,color,width=0):
	var rows=Settings.wrap(text,width) if width else lines_of(text)
	var wide=0
	for row in rows: wide=maxi(wide,row.length()*12)
	var y=bottom-rows.size()*19-6
	box(314-wide/2,y,wide+12,rows.size()*19+5,PANEL)
	big_rect=Rect2(314-wide/2,y,wide+12,rows.size()*19+5)
	for i in rows.size():
		var x=320-rows[i].length()*6
		for word in rows[i].split(" "):
			label(x,y+4+i*19,word,GOLD if word.begins_with("[") or word.ends_with("]") else color,2,1)
			x+=12*word.length()+12

func settings_page():
	box(0,0,640,360,Color("080a16b8" if not state.is_empty() else "080a1660"))
	box(110,20,420,322,Color("0e1220f4"))
	box(110,20,420,2,GOLD)
	label(130,34,{"settings":"SETTINGS","keys":"CHANGE KEYS","pads":"CHANGE BUTTONS"}[screen],GOLD,2)
	if screen=="settings":
		for i in Settings.ROWS.size():
			var y=57+i*24
			var on=selected==i
			book_row(130,y,380,Settings.row(i,pads.device),IVORY,23)
			var text=prefs.value(i)
			if i==6: text=prefs.layout_name(pads.device)
			label(498-6*text.length(),y+9,text,DARK if on else MINT)
			if i<2:
				for n in 4: box(330+n*18,y+8,14,10,(DARK if on else GOLD) if n<(prefs.effects if i==0 else prefs.ambience) else Color("6b6478" if on else "393c50"))
		button(130,276,183,"BACK")
		label(130,314,Settings.about(selected,pads.device),IVORY)
		label(130,327,status if status!="" else "LEFT RIGHT CHANGE   /   ENTER CHOOSE   /   ESC BACK",RED if status!="" else DIM)
		return
	var pad=screen=="pads"
	var list=Settings.PADS if pad else Settings.ACTIONS
	var tall=7 if pad else 9
	for i in list.size():
		var x=130+192*int(i/tall)
		var y=58+(i%tall)*24
		var on=selected==i
		book_row(x,y,188,list[i][0],IVORY,22)
		var text=("PRESS ONE" if pad else "PRESS A KEY") if binding==i else (pads.place(list[i][1]) if pad else prefs.label_of(list[i][1]).left(12))
		label(x+182-6*text.length(),y+7,text,DARK if on else MINT)
	button(130,280,183,"BACK")
	button(327,280,183,"STANDARD BUTTONS" if pad else "STANDARD KEYS")
	if pad:
		label(130,240,"L3 AND R3 ARE THE STICKS, PRESSED IN",DIM)
		label(130,253,"MENUS, BUILDING AND THE MENU BUTTON DO NOT CHANGE",DIM)
		label(130,318,status if status!="" else ("MENU TO CANCEL" if binding>=0 else "A THEN PRESS A BUTTON   /   A BUTTON IN USE SWAPS PLACES"),RED if status!="" else DIM)
		return
	label(130,318,status if status!="" else ("ESC TO CANCEL" if binding>=0 else "ENTER THEN PRESS A KEY   /   A KEY IN USE SWAPS PLACES"),RED if status!="" else DIM)

# The daily leaderboard. What you can do is on the left, the day's best on the right.
func board_page():
	box(0,0,640,360,Color("080a1680"))
	box(18,22,222,316,Color("0e1220f0"))
	box(18,22,222,2,GOLD)
	label(32,36,"DAILY CHALLENGE",IVORY,2,1)
	label(32,62,Daily.day(board.date)+"   "+records.daily_note(board.date),GOLD)
	label(32,76,"NEXT MAP IN "+Daily.left(Time.get_unix_time_from_system()),DIM)
	var items=board.items()
	for i in items.size(): button(32,98+i*32,194,items[i],-1,27)
	var lines=Settings.wrap(board.hint(),32)
	for i in lines.size(): label(32,284+i*13,lines[i],IVORY)
	label(32,322,"ENTER CHOOSE  /  ESC BACK",DIM)
	box(250,22,372,316,Color("0e1220f0"))
	box(250,22,372,2,MINT)
	for head in [[262,"SURVIVOR"],[424,"HOW"],[486,"TIME"],[568,"KILLS"]]: label(head[0],36,head[1],DIM)
	for i in board.rows.size(): board_row(board.rows[i],50+i*22)
	if not board.mine.is_empty() and board.mine[0]>Board.TOP: board_row(board.mine,278)
	if board.total>0: label(262,316,"%d POSTED   %d ESCAPED"%[board.total,board.escaped],DIM)

func board_row(row,y):
	box(256,y,360,20,Color("28413f") if row[5] else Color("1d2133"))
	var c=MINT if row[5] else IVORY
	label(262,y+7,str(row[0]),GOLD if row[0]<=3 else DIM)
	label(262+maxi(20,6*str(row[0]).length()+6),y+7,Board.called(row[1]),c)
	label(424,y+7,Board.HOW[row[2]],DIM if row[2]==0 else GOLD)
	label(486,y+7,Vault.clock(row[3]),c)
	label(568,y+7,str(row[4]),DIM)

# The last screen. Buttons sit side by side below the results.
func ending():
	if ended.is_empty(): ended=records.report(state,state.players[local_id])
	box(0,0,640,360,Color("080a16b8"))
	var items=menu_items()
	var side=138 if items.size()<4 else 114
	box(side,34,640-2*side,292,PANEL)
	box(side,34,640-2*side,2,MINT if ended.won else RED)
	center(320,48,state.result,GOLD if ended.won else RED,2)
	center(320,72,ended.how,IVORY)
	for i in ended.rows.size():
		var row=ended.rows[i]
		var y=92+i*22
		box(154,y,332,20,Color("1d2133"))
		label(162,y+7,row[0],DIM)
		label(242,y+7,row[1],IVORY)
		label(478-6*row[2].length(),y+7,row[2],MINT if row[3] else DIM)
	center(320,254,ended.career,GOLD)
	center(320,268,"WAIT FOR HOST TO RESTART" if mode=="CLIENT" else world_name(),DIM)
	var wide=int((624-2*side-6*(items.size()-1))/items.size())
	for i in items.size(): button(side+8+i*(wide+6),286,wide,copied if items[i]=="COPY RESULT" and elapsed<copied_until else items[i])

func overlay():
	box(0,0,640,360,Color("080a16b8"))
	box(188,70,264,254,PANEL)
	box(188,70,264,2,GOLD)
	var paused = screen=="pause"
	var heading = ("PAUSED" if mode=="SOLO" else "SQUAD MENU") if paused else state.result
	center(320,88,heading,GOLD,2)
	center(320,116,"FUSES %d/3   /   KILLS %d   /   %dS"%[state.cells,state.kills,int(state.time)])
	if mode!="SOLO":
		var msg = ("ROOM CODE  "+room_code if room_code!="" else "SESSION LIVE  /  UDP 24771") if paused else "WAIT FOR HOST TO RESTART"
		if not paused and mode!="CLIENT": msg = "SQUAD SIZE  "+str(state.players.size())
		center(320,138,msg,DIM)
	else:
		center(320,138,world_name(),DIM)
	var items=menu_items()
	for i in items.size(): button(219,(158 if items.size()>3 else 174)+i*29,202,items[i])
	if not pads.device: center(320,311,mixer.summary(),DIM)

# Loading shows the autosave and three slots. Saving offers only the slots.
func save_list():
	var saving=not state.is_empty()
	name_rect=Rect2(168,205,342,22)
	box(0,0,640,360,Color("080a16b8" if saving else "080a1660"))
	box(110,24,420,312,Color("0e1220f4"))
	box(110,24,420,2,GOLD)
	label(130,39,("SAVE RUN" if mode=="SOLO" else "SAVE WORLD") if saving else ("HOST A SAVED WORLD" if host_saved else "LOAD RUN"),GOLD,2)
	if saving: label(395,43,"#%d  /  %s"%[state.seed,Vault.clock(state.time)],DIM)
	for i in save_rows.size():
		var row=save_rows[i]
		var meta=row.meta
		var y=66+i*46
		var active=selected==i
		buttons.append(Rect2(130,y,380,41))
		box(130,y,380,41,Color("2f3047") if active else Color("1b1d2d"))
		box(130,y,2,41,GOLD if active else Color("464050"))
		if active: box(130,y+40,380,1,GOLD)
		label(142,y+9,"AUTO" if row.slot==Vault.AUTO else str(row.slot),GOLD if active else DIM)
		if row.status!="ok":
			label(178,y+9,{"missing":"EMPTY SLOT","damaged":"DAMAGED FILE","newer":"NEEDS A NEWER GAME VERSION"}[row.status],DIM if row.status=="missing" else RED)
			if row.status=="damaged": label(178,y+25,"NO READABLE BACKUP FOUND",DIM)
		else:
			label(178,y+9,Vault.title(meta),IVORY)
			var tag="THIS RUN" if saving and row.slot==run_slot else ""
			if row.source!="slot": tag="RECOVERED COPY"
			elif tag=="" and meta.get("squad",0)>0: tag="SQUAD OF %d"%(meta.squad+1)
			if tag!="": label(498-6*tag.length(),y+9,tag,MINT)
			label(178,y+25,"#%d"%meta.seed,GOLD)
			label(232,y+25,Vault.clock(meta.time),IVORY)
			label(286,y+25,"L%d  "%meta.level+Vault.objective(meta),IVORY)
			var date=Vault.stamp(meta.saved)
			label(498-6*date.length(),y+25,date,DIM)
		if confirm_slot==row.slot and active:
			box(178,y+20,332,20,Color("6b2f33"))
			label(184,y+27,"REPLACES THIS RUN  /  PRESS AGAIN TO CONFIRM",IVORY)
	if saving:
		label(130,213,"NAME",DIM)
		box(168,205,342,22,Color("303146"))
		label(178,213,run_name+("_" if editing_name and sin(elapsed*5)>0 else "") if editing_name or run_name!="" else Vault.title({"name":"","seed":state.seed}),IVORY if run_name!="" or editing_name else DIM)
		label(498-6*13,213,"ENTER WHEN OK" if editing_name else "N TO RENAME",GOLD)
		label(130,238,"F5 KEEPS SAVING TO THE SLOT YOU CHOOSE.",DIM)
		label(130,251,"THE PREVIOUS SAVE STAYS BESIDE IT AS A BACKUP.",DIM)
	else:
		label(130,256,"FRIENDS WHO REJOIN GET THEIR SURVIVORS BACK." if host_saved else "RUNS AUTOSAVE EVERY 2 MINUTES AND WHEN YOU LEAVE.",DIM)
	button(130,280,183,"BACK")
	label(130,317,status if status!="" else "UP/DOWN CHOOSE   /   ENTER "+("SAVE" if saving else ("HOST" if host_saved else "LOAD"))+"   /   ESC BACK",RED if status!="" else DIM)

func scavenging():
	ResponseArt.flood(self)
	ResponseArt.spray(self)
	var hero=state.players[local_id]
	for id in state.life:
		var a=state.life[id]
		if not a.has("flood") and not a.has("responding") and not a.has("upgrade") and not a.has("searching") and not a.has("labor") and not a.has("cargo"): continue
		var pos=shown[str(id)+"life"]
		var d=hero.pos.distance_to(pos)
		if (screen!="watch" and d>410) or (spatial() and map.trace(hero.pos,hero.pos.direction_to(pos),d)<d): continue
		ResponseArt.jet(self,pos,a)
		var top=fx.project(self,pos,1.12 if spatial() or screen=="watch" else 1.5)
		if not Rect2(0,25,640,319).has_point(top): continue
		var text="SEARCHING"
		var col=MINT
		var progress=clampf(1.-(a.get("searching",state.time)-state.time)/Life.Scavenge.SEARCH,0.,1.)
		if a.has("cargo"):
			text="HAUL WOOD" if a.cargo.x else "HAUL STONE"
			col=GOLD
		if a.has("responding"):
			text=a.get("duty","FIRE CREW")
			col=Color("79daff")
			progress=1. if a.get("pail",false) else 0.
			if a.has("bucket_at"):
				progress=clampf((state.time-a.bucket_at)/(.5 if text=="FILLING" else .3),0.,1.)
		if a.has("labor"):
			text=Life.Settlement.LABELS[a.labor[0]]
			col=Color(Life.COLORS[a.kind])
			progress=clampf((state.time-a.labor[1])/a.labor[2],0.,1.)
		if a.has("upgrade") and not a.has("labor"):
			var g=a.upgrade[1]
			col=Color(Gear.COLORS[g[4]])
			text="+ "+Gear.title(g)
			var age=state.time-a.upgrade[0]
			progress=1.-clampf(age/Life.Scavenge.SHOW,0.,1.)
			if age<.64:
				var foot=fx.project(self,pos,.5)
				for i in 5:
					var spark=foot+Vector2.from_angle(i*TAU/5.-.9)*(9.+age*22.)-Vector2(0,age*14)
					box(spark.x-1,spark.y,3,1,col)
					box(spark.x,spark.y-1,1,3,col)
		if a.has("aboard"): continue
		if a.has("flood") and not a.has("labor"):
			text=a.flood
			col=RED if text=="STRANDED" else Color("79daff")
			progress=1. if text=="SHELTERED" else .5
			if a.has("tow"): continue
		var w=6*text.length()+10
		var x=clampi(roundi(top.x),w/2,640-w/2)
		var y=roundi(top.y)-16
		if a.get("duty")=="RECEIVING": y-=15
		if a.get("duty")=="IN LINE" and not spatial():
			box(x-3,y+5,6,3,col)
			continue
		box(x-w/2,y,w,14,PANEL)
		center(x,y+2,text,col)
		box(x-w/2,y+12,roundi(w*progress),2,col)

func camp_view():
	var camp=state.camps[watch_kind]
	var color=Color(Life.COLORS[watch_kind])
	var zoom=1.5 if watch_zoom else 1.
	draw_set_transform(Vector2(320,177)*(1.-zoom),0,Vector2.ONE*zoom)
	ground()
	scavenging()
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	box(0,0,640,37,DARK)
	box(0,36,640,1,color)
	label(14,11,Life.Settlement.NAMES[watch_kind],color,2)
	label(119,15,"/  "+Life.Settlement.STAGES[camp.stage],IVORY)
	for i in 10:
		box(205+i*10,15,8,6,color if i<camp.built else Color("35394c"))
	box(337,15,5,5,RED)
	label(349,14,"LIVE   %02d:%02d"%[int(state.time/60.),int(state.time)%60],IVORY)
	label(467,14,"SURVIVOR  %d HP"%state.players[local_id].hp,GOLD)
	label(594,14,"[X]",IVORY)
	box(0,313,640,47,DARK)
	box(0,313,640,1,color)
	label(14,322,"WOOD %d  STONE %d  SCRAP %d  DELIVERIES %d  CRAFTED %d"%[camp.stock.x,camp.stock.y,camp.stock.z,camp.hauls,camp.made],IVORY)
	label(14,342,"< > SWITCH CAMP    Z ZOOM    M MAP    ESC RETURN",color)
	if camp.has("works"):
		var f=camp.works
		var water=state.cisterns.get(f.well,0)+state.cisterns.get(f.barrel,0)
		var moisture=Water.moisture(state,f.plot)
		var status="FLOOD" if moisture<0 else ("WET" if moisture>0 else "DRY")
		label(391,322,"%s  WATER %d/11  CANAL %d  YIELD %d"%[status,water,f.steps,f.harvests],Color("67d6de") if moisture>0 else GOLD)
		if f.has("pond"):
			var p=f.pond
			var control=Life.Settlement.Irrigation.R
			var reserve=control.buckets(state,p)
			var mode="DROUGHT" if Water.Front.read(state).drought else ("FLOOD" if control.flood(state,f) else "NORMAL")
			var held=Water.kind(state,p.dam)==7
			var inlet=Water.kind(state,p.get("inlet",Vector2i.ZERO))
			var gate=Water.kind(state,p.gate)
			box(9,44,117,58,DARK)
			box(9,44,2,58,color)
			label(17,51,"%s  %s"%["MANUAL" if p.manual>state.time else "AUTO",mode],GOLD if mode!="NORMAL" else color)
			label(17,63,"RESERVE %d PAILS"%reserve,Color("67d6de") if held else GOLD)
			label(17,75,"INLET   "+("OPEN" if inlet==10 else "CLOSED" if inlet==2 else "-"),IVORY)
			label(17,87,"POND    "+("OPEN" if gate==10 else "CLOSED" if gate==2 else "-"),IVORY)
	if camp.has("guard"):
		var g=camp.guard
		var alarm=g.until>state.time
		var count=0
		for c in g.banks:
			if Water.kind(state,c)==7: count+=1
		box(500,44,130,46,DARK)
		box(628,44,2,46,RED if alarm else color)
		label(508,51,"EVACUATE" if alarm else ("DAM AT RISK" if not g.damage.is_empty() else "FLOOD DEFENCE"),RED if alarm else GOLD)
		label(508,63,"LEVEES %d  SAVED %d"%[count,g.saved],IVORY)
		label(508,75,"REPAIRS DUE %d"%g.damage.size(),IVORY)
	if camp.get("craft",{}).get("built",false):
		var boat=camp.craft
		box(500,93,130,19,DARK)
		label(508,98,("BOAT" if boat.kind else "RAFT")+"  RECOVERED %d"%boat.get("recovered",0),Color("83e3de"))
	label(460,342,"YOUR SURVIVOR IS EXPOSED",GOLD)

func _draw():
	buttons.clear()
	note_y=BigHud.NOTES
	if ink!=null: ink.clear()
	if screen=="board":
		draw_texture(art.sunset,Vector2.ZERO)
		if prefs.large: BigMenu.draw(self)
		else: board_page()
		return
	if state.is_empty():
		title_screen()
	else:
		update_camera(0.0)
		if screen=="watch":
			camp_view()
			return
		if spatial():
			draw_texture_rect(art.sky,Rect2(0,0,640,165),false,lighting.sky)
			if lighting.night>.02: lighting.night_sky(self)
			fx.atmosphere.horizon(self)
			draw_texture_rect(world3d.get_texture(),Rect2(0,0,640,360),false)
			if view_mode==2: first_person_gun()
		else:
			var mag=overhead_scale()
			draw_set_transform(CENTRE*(1.-mag),0,Vector2.ONE*mag)
			ground()
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		fx.sky(self)
		fx.action(self)
		fx.atmosphere.hazard(self)
		if screen=="play":
			scavenging()
			clue_marks()
		hud()
		if screen=="play":
			fx.status(self)
			fire_art.status(self)
			recent_items(state.players[local_id])
			job_list(state.players[local_id])
			deck_status(state.players[local_id])
			if pads.device==2: pads.draw_play(self,state.players[local_id])
		if screen=="end" and state.result=="SIGNAL LOST" and finish_time<Action.DIE and state.players[local_id].has("down_at"): return
		if screen=="build": build_mode()
		elif screen=="book": book()
		elif screen!="play" and prefs.large: BigMenu.draw(self)
		elif screen=="saves": save_list()
		elif screen in ["settings","keys","pads"]: settings_page()
		elif screen=="end": ending()
		elif screen!="play": overlay()
	if screen=="play" and prefs.show_fps:
		var caption="%d FPS  %s"%[rendering.fps,rendering.NAMES[rendering.level+1]]
		box(9,102,caption.length()*6+12,15,DARK)
		label(15,106,caption,MINT if rendering.fps>=45 else GOLD)
	if screen=="play" and helm_open:
		boatyard(state.players[local_id])
		return
	if prefs.large and screen in ["play","build"]:
		if elapsed<save_notice: BigHud.note(self,save_text,RED if save_failed else MINT)
		if elapsed<sound_notice: BigHud.note(self,mixer.summary(),MINT)
		return
	if elapsed<save_notice and not state.is_empty() and screen!="saves":
		var wide=6*save_text.length()+14
		box(630-wide,101,wide,16,DARK)
		label(637-wide,106,save_text,RED if save_failed else MINT)
	if elapsed<sound_notice:
		box(184,2,272,17,DARK)
		center(320,7,mixer.summary(),MINT)
	elif mixer.muted and screen=="play":
		label(17,90,"F8 MUTED",RED)

# The same layered pixel parts render on the character and in the inspection pane.
func weapon(at,g,dir,sz):
	draw_set_transform(at,dir.angle(),Vector2(sz,sz*(-1 if dir.x<0 else 1)))
	draw_texture(wardrobe.forge.weapon(g),Vector2(-8,-9))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func creature(p,a,id):
	var k=a.kind
	var col=Color(Life.COLORS[k])
	if k<3:
		draw_motion(p,a,"life",id)
		if screen=="watch" or a.has("responding") or a.has("flood"):
			box(p.x-4,p.y+1,8,2,col)
		else:
			box(p.x-25,p.y-48,50,11,PANEL)
			center(p.x,p.y-46,Life.NAMES[k],RED if k<2 and Standing.hostile(state,k) else col)
			if Standing.of(state,k)>=Standing.ALLIED: box(p.x-25,p.y-38,50,1,MINT)
	elif k<5:
		draw_motion(p,a,"life",id,Color(1.8,1.2,1.3) if a.hit>0 else Color.WHITE)
	else:
		draw_texture_rect(canopy.item(9),Rect2(p-Vector2(16,29),Vector2(32,32)),false)
	if a.hit>0: box(p.x-7,p.y-29,15,2,RED)

# Clearing out asks once. What it would scrap must not change in between.
var clearing=[]
var clear_until=0.

func sure():
	return elapsed<clear_until and clearing==state.players[local_id].get("spare",[])

var asked=0
var ask_until=0.

func asking(i):
	return elapsed<ask_until and asked==i

# Two short lines for a loadout: who you are and what you carry.
func set_lines(p,i):
	var kit=p.sets[i]
	if asking(i): return ["SAVE OVER IT?",["X AGAIN","X AGAIN","HOLD AGAIN"][pads.device]]
	if kit.is_empty(): return ["%d EMPTY"%(i+1),["ENTER SAVES","A SAVES","TAP TO SAVE"][pads.device]]
	return ["%d "%(i+1)+Gear.JOBS[kit[0]],Gear.title(Gear.uncode(kit[3]))]

func set_hint():
	return ["ENTER WEAR   X SAVE   1 2 3 DURING PLAY","A WEAR   X SAVE OVER","TAP TO WEAR   HOLD TO SAVE OVER"][pads.device]

const KEEP_AT=Rect2(302,317,96,19)
const CLEAR_AT=Rect2(404,317,171,19)

# A closed lock means the item cannot be scrapped.
func lock(x,y,closed,color,n=1):
	box(x,y+4*n,7*n,5*n,color)
	box(x+n,y+(0 if closed else -2)*n,5*n,n,color)
	box(x+n,y+(0 if closed else -2)*n,n,4*n,color)
	if closed: box(x+5*n,y,n,4*n,color)

func book_row(x,y,w,s,c,h=19):
	var active=buttons.size()==selected
	buttons.append(Rect2(x,y,w,h))
	box(x,y,w,h-1,GOLD if active else Color("252939"))
	label(x+7,y+floori((h-8)/2),s,DARK if active else c)

func inspect_gun(x,y,p,g):
	var stat=Gear.stats(p,g)
	var col=Color(Gear.COLORS[g[4]])
	label(x,y,Gear.TIERS[g[4]]+" / LV "+str(g[5]),col)
	label(x,y+17,Gear.title(g),IVORY,2)
	weapon(Vector2(x+42,y+64),g,Vector2.RIGHT,4)
	label(x,y+104,"DMG %.2f X%d	%.1f/S	MAG %d"%[stat[0],stat[4],1./stat[1],stat[2]],IVORY)
	label(x,y+124,Gear.ELEMENTS[g[2]]+" / "+Gear.EFFECT[g[2]],Color(Gear.TINT[g[2]]))
	label(x,y+143,Gear.MODS[g[3]]+" / "+Gear.MOD_INFO[g[3]],DIM)

func atlas_map():
	box(66,85,196,196,Color("2c4142"))
	for c in map.terrain:
		var k=map.terrain[c]
		var x=66+c.x*4
		var y=85+c.y*4
		if k in [3,4]: box(x,y,4,4,Color("aa775b"))
		if map.blocked.has(c): box(x,y,4,4,Color("152932"))
		if state.has("water"):
			if Water.cut(state,c): box(x,y,4,4,Color("81583f"))
			if Water.wet(state,c): box(x,y,4,4,Color("42cfed" if Water.cut(state,c) else "3976ae"))
			if Water.source(state,c): box(x,y,3,3,Color("ffe48c"))
	for c in state.plots:
		box(66+c.x*4,85+c.y*4,4,4,MINT)
	for c in state.loot:
		if state.loot[c]==0: box(65+c.x*4,84+c.y*4,6,6,GOLD)
		if state.loot[c]==3: box(66+c.x*4,85+c.y*4,4,4,Color("cc97ff"))
	for a in state.life.values():
		var point=a.pos/8+Vector2(66,85)
		draw_circle(point,2,Color(Life.COLORS[a.kind]))
	for a in state.mobs.values():
		var point=a.pos/8+Vector2(66,85)
		draw_circle(point,1,RED)
	for a in state.players.values():
		var point=a.pos/8+Vector2(66,85)
		draw_circle(point,3,IVORY)
	for k in 3:
		var camp=state.camps[k]
		var col=Color(Life.COLORS[k])
		var pt=Vector2(68,87)+Vector2(camp.at)*4.
		draw_rect(Rect2(pt-Vector2(11,11),Vector2(22,22)),col,false,1.)
		for off in camp.layout:
			var c=camp.at+off
			if Life.Settlement.own(state,c,k): box(66+c.x*4,85+c.y*4,4,4,col)
		box(pt.x-4,pt.y-4,9,9,DARK)
		center(pt.x,pt.y-3,Life.NAMES[k][0],col)
	var truck=Truck.of(state)
	if truck.get("seen",false):
		box(64+truck.at.x*4,83+truck.at.y*4,13,9,DARK)
		box(65+truck.at.x*4,84+truck.at.y*4,11,7,Truck.COLOR)
		for c in truck.cans:
			if c!=null: box(65+c.x*4,84+c.y*4,6,6,Truck.FUEL)
	for clue in Cases.of(state).get("clues",[]):
		if not clue[2]: center(68+clue[0].x*4,84+clue[0].y*4,"?",IVORY)

func atlas(p):
	atlas_map()
	for k in 3:
		var camp=state.camps[k]
		var col=Color(Life.COLORS[k])
		var y=99+23*k
		box(277,y,295,21,Color("21263b"))
		box(277,y,2,21,col)
		label(284,y+3,Life.Settlement.NAMES[k]+" / "+Life.Settlement.STAGES[camp.stage],col)
		for i in 10:
			box(284+i*11,y+14,9,3,col if i<camp.built else Color("474b5f"))
		for j in 4:
			var n=camp.stock[j] if j<3 else camp.made
			center(436+36*j,y+7,str(n),IVORY)
	label(280,86,"SETTLEMENTS",GOLD)
	for j in 4: center(436+36*j,86,["WOOD","STONE","SCRAP","MADE"][j],DIM)
	for k in 3:
		var y=171+11*k
		var v=Standing.of(state,k)
		var mood=RED if Standing.hostile(state,k) else (MINT if v>=Standing.FRIENDLY else IVORY)
		label(281,y,Standing.NAMES[k],Color(Life.COLORS[k]))
		box(328,y+1,61,5,Color("35394c"))
		box(359+minf(0,v*.3),y+1,maxf(1,absf(v)*.3),5,mood)
		box(358,y,1,7,IVORY)
		label(395,y,Standing.tier(state,k),mood)
		label(450,y,Standing.offer(state,k),DIM)
	label(281,206,"JOBS",GOLD)
	for k in 3:
		var y=217+11*k
		var job=Contracts.of(state,k)
		label(281,y,Standing.NAMES[k],Color(Life.COLORS[k]))
		if job.is_empty():
			label(328,y,"NOTHING FOR ENEMIES" if Standing.hostile(state,k) else "NEXT JOB SOON",Color("6f7683"))
			continue
		label(328,y,Contracts.title(job),IVORY)
		label(454,y,"%d/%d"%[job.have,job.need],MINT if job.have>0 else IVORY)
		label(490,y,Contracts.PAY[k],GOLD)
		var left=ceili(maxf(0.,job.until-state.time))
		label(548,y,"%d:%02d"%[left/60,left%60],RED if left<60 else DIM)
	var case=Cases.of(state)
	if case.is_empty():
		label(281,253,"RADIO LOG",GOLD)
		for i in mini(3,state.feed.size()): label(281,264+10*i,state.feed[i],DIM)
		return
	var rest=ceili(maxf(0.,case.until-state.time))
	label(281,253,"WHO HIT THE %s?"%Cases.TITLES[case.victim],GOLD)
	label(548,253,"%d:%02d"%[rest/60,rest%60],RED if rest<60 else DIM)
	label(281,264,"WHO",DIM)
	label(305,264,Cases.TITLES[case.by] if Cases.who(case) else "UNKNOWN",Color(Life.COLORS[case.by]) if Cases.who(case) else IVORY)
	label(362,264,"WHY",DIM)
	label(386,264,Cases.reason(case) if Cases.found(case,Cases.MOTIVE) else "UNKNOWN",IVORY)
	for i in mini(2,state.feed.size()): label(281,275+9*i,state.feed[i],DIM)

# Jobs in progress, or offered by a camp close by.
func job_list(p):
	if prefs.large:
		BigHud.jobs(self,p)
		return
	var y=98
	for k in 3:
		var job=Contracts.of(state,k)
		if job.is_empty() or (job.have==0 and p.pos.distance_to(map.pos(state.camps[k].at))>280.): continue
		var text=Contracts.title(job)
		box(10,y,155,24,PANEL)
		box(10,y,2,24,Color(Life.COLORS[k]))
		label(17,y+4,text,IVORY)
		label(17,y+14,Standing.NAMES[k],Color(Life.COLORS[k]))
		label(160-6*("%d/%d"%[job.have,job.need]).length(),y+14,"%d/%d"%[job.have,job.need],MINT if job.have>0 else GOLD)
		y+=26
	var case=Cases.of(state)
	if case.is_empty(): return
	var seen=case.clues.filter(func(c):return c[2]).size()
	if seen==0 and p.pos.distance_to(map.pos(state.camps[case.victim].at))>420.: return
	box(10,y,155,24,PANEL)
	box(10,y,2,24,GOLD)
	if Cases.solved(case):
		label(17,y+4,Cases.TITLES[case.by]+" HIT THE "+Cases.TITLES[case.victim],GOLD)
		label(17,y+14,"REPORT IT OR GET BRIBED",IVORY)
	else:
		label(17,y+4,"WHO HIT THE "+Cases.TITLES[case.victim]+"?",GOLD)
		label(17,y+14,"CLUES EXAMINED",DIM)
		label(142,y+14,"%d/3"%seen,MINT if seen else GOLD)

# Clues lie on the ground and are marked in every camera.
func clue_marks():
	var hero=state.players[local_id]
	for clue in Cases.of(state).get("clues",[]):
		var at=map.pos(clue[0])
		if clue[2] or hero.pos.distance_to(at)>(410 if spatial() else 700): continue
		var spot=fx.project(self,at,0.)
		if not Rect2(0,25,640,300).has_point(spot): continue
		if not spatial():
			for i in 4: box(spot.x-8+i*5,spot.y-2+(i%2)*4,3,2,Color("e9d9b0"))
		var top=fx.project(self,at,.7)+Vector2(0,sin(elapsed*4.)*1.5)
		box(top.x-6,top.y-6,12,13,DARK)
		box(top.x-6,top.y+6,12,1,GOLD)
		center(top.x+1,top.y-3,"?",GOLD)

func search_fallen(p):
	if not state.drops.has(loot_id): return
	var bag=state.drops[loot_id]
	displayed_items=bag[2].duplicate()
	var count=displayed_items.size()/6
	selected=clampi(selected,0,count-1)
	var tier=Color(Gear.COLORS[Salvage.highest(displayed_items)])
	box(0,0,640,360,Color("090b189e"))
	box(49,18,542,324,Color("121625fc"))
	box(49,18,542,2,tier)
	draw_texture(wardrobe.bags[Salvage.highest(displayed_items)],Vector2(62,24))
	label(94,30,"FIELD LOOT",IVORY,2)
	label(259,33,p.msg if p.notice>0 and p.msg.length()<32 else "ARMORY  "+str(p.total)+" STORED",MINT if p.notice>0 else DIM)
	label(478,33,"PAUSED" if mode=="SOLO" else "LIVE",MINT if mode=="SOLO" else RED)
	label(564,32,"[X]",IVORY)
	box(65,53,510,23,Color("252939"))
	label(73,61,Salvage.NAMES[bag[1]]+" / "+str(count)+" REMAINING",tier)
	if close_bags.size()>1:
		label(403,61,"<    BAG %d / %d    >"%[close_bags.find(loot_id)+1,close_bags.size()],GOLD)
	else: label(457,61,"RECOVER GEAR",DIM)
	for i in count:
		var g=Salvage.item(displayed_items,i)
		var y=82+34*i
		var col=Color(Gear.COLORS[g[4]])
		var active=i==selected
		buttons.append(Rect2(65,y,225,32))
		box(65,y,225,32,Color("393c50") if active else Color("212436"))
		box(65,y,3,32,col)
		label(75,y+6,Gear.title(g)+"  L"+str(g[5]),col)
		label(75,y+18,Gear.SLOTS[Gear.slot(g)]+" / "+Gear.ELEMENTS[g[2]]+" / "+Gear.mod_name(g),IVORY if active else DIM)
		if active: label(277,y+6,">",GOLD)
	var piece=Salvage.item(displayed_items,selected)
	inspect_item(p,piece,false)
	box(65,259,107,30,GOLD)
	center(118,270,"ENTER  TAKE",DARK)
	box(177,259,113,30,Color("275049"))
	center(233,270,"E  TAKE ALL",MINT)
	box(65,297,510,1,Color("49485c"))
	var free=Gear.equipped(p,Gear.slot(piece)).is_empty()
	label(65,306,"EMPTY SLOT / AUTO EQUIP" if free else "GOES TO ARMORY / KEEP CURRENT GEAR",MINT)
	label(425,306,"Z OR ESC   CLOSE",IVORY)
	label(65,323,"CLICK TO TAKE    /    UP DOWN SELECT    /    LEFT RIGHT CHANGE BAG",DIM)

const BigKit=preload("res://scripts/bigkit.gd")
const BigMenu=preload("res://scripts/bigmenu.gd")
const BigHud=preload("res://scripts/bighud.gd")
var name_rect=Rect2(168,205,342,22)
# Tests fill this with everything written on the screen.
var ink=null
var hot=[]

func book():
	var p=state.players[local_id]
	hot.clear()
	if prefs.large:
		BigKit.draw(self,p)
		return
	if book_tab==6:
		search_fallen(p)
		return
	box(0,0,640,360,Color("090b18a8"))
	box(49,18,542,324,Color("121625fc"))
	box(49,18,542,2,GOLD)
	label(64,30,"FIELD KIT",IVORY,2)
	label(224,32,"LV %d   XP %d/%d   ARMOR %d   /   "%[p.lv,p.xp,25+p.lv*5,p.armor]+("PAUSED" if mode=="SOLO" else "LIVE"),GOLD)
	label(564,32,"[X]",IVORY)
	for i in 6:
		box(58+i*87,51,85,23,GOLD if book_tab==i else Color("333448"))
		center(100+i*87,59,["1 BUILD","2 ARMORY","3 WORKBENCH","4 DISTRICT","5 WARDROBE","6 GEAR"][i],DARK if book_tab==i else IVORY)
	var hint=""
	match book_tab:
		0:
			var titles=["JOB   / "+Gear.JOBS[p.job],"TRAIT / "+Gear.TALENTS[p.trait],"SKILL / "+Gear.SKILLS[p.skill]]
			var desc=[Gear.JOB_INFO[p.job],Gear.TALENT_INFO[p.trait],Gear.SKILL_INFO[p.skill]]
			for i in 3:
				book_row(65,84+i*53,230,titles[i],GOLD,25)
				label(69,114+i*53,desc[i],DIM)
			inspect_gun(315,93,p,p.gun)
			label(69,235,"F TO USE SKILL   /   18S COOLDOWN",MINT)
			label(315,247,"EQUIPPED",MINT)
			if p.has("sets"):
				label(65,250,"LOADOUTS",GOLD)
				for i in p.sets.size():
					var x=65+172*i
					var on=selected==buttons.size()
					var worn=p.sets[i]==Gear.outfit(p)
					buttons.append(Rect2(x,261,166,33))
					box(x,261,166,33,GOLD if on else Color("252939"))
					box(x,261,2,33,MINT if worn else DIM)
					var words=set_lines(p,i)
					label(x+9,267,words[0],DARK if on else (RED if asking(i) else IVORY))
					label(x+9,280,words[1],DARK if on else DIM)
					if worn: label(x+148,267,"ON",DARK if on else MINT)
			hint="CLICK TO CYCLE   /   F SKILL   /   X HARVEST   /   B BUILD   /   F5 SAVE"
			if selected>=3: hint=set_hint()
		1:
			box(65,79,225,18,Color("484051") if editing_search else Color("32354a"))
			var query=search_text+"_" if editing_search else (p.search if p.search!="" else "/ SEARCH ALL GEAR")
			label(71,85,query,GOLD if editing_search else IVORY)
			label(268,85,"[X]",DIM)
			label(66,284,"%d STACKS / %d STORED"%[p.found,p.total],DIM)
			if p.stock.is_empty():
				center(177,165,"NO MATCHES" if p.search!="" else "NO SPARE GEAR",GOLD)
			selected=clampi(selected,0,maxi(0,p.stock.size()-1))
			for i in p.stock.size():
				var g=p.stock[i][0]
				var name_text=Gear.title(g)+" / "+Gear.ELEMENTS[g[2]]+" X"+str(p.stock[i][1])
				book_row(65,100+20*i,225,name_text,Color(Gear.COLORS[g[4]]),20)
				if p.stock[i].size()>2: lock(276,105+20*i,p.stock[i][2],DARK if selected==i else (GOLD if p.stock[i][2] else Color("4a4d62")))
			box(65,263,225,18,Color("292e40"))
			center(178,269,"<   PAGE %d / %d   >"%[p.page+1,p.pages],IVORY)
			var candidate=p.gun if p.stock.is_empty() else p.stock[selected][0]
			inspect_item(p,candidate,p.stock.is_empty())
			var spare=p.get("spare",[])
			if not p.stock.is_empty() and p.stock[selected].size()>2:
				box(KEEP_AT.position.x,KEEP_AT.position.y,KEEP_AT.size.x,KEEP_AT.size.y,Color("292e40"))
				center(KEEP_AT.get_center().x,KEEP_AT.position.y+6,["F   ","Y   ",""][pads.device]+("LET GO" if p.stock[selected][2] else "KEEP"),GOLD)
			if not spare.is_empty():
				box(CLEAR_AT.position.x,CLEAR_AT.position.y,CLEAR_AT.size.x,CLEAR_AT.size.y,Color("5b2f3a" if sure() else "292e40"))
				center(CLEAR_AT.get_center().x,CLEAR_AT.position.y+6,["G   ","RT   ",""][pads.device]+("SURE? +%d SCRAP"%(spare[1]*(2+spare[0])) if sure() else "SCRAP %s TIER X%d"%[Gear.TIERS[spare[0]],spare[1]]),IVORY)
			hint="CLICK EQUIP / RIGHT CLICK SCRAP / WHEEL PAGE / DEL CLEAR SEARCH"
			if editing_search: hint="ENTER SEARCH / ESC CANCEL / TRY RARE FROST OR LUNA"
		2:
			for i in Gear.RECIPES.size():
				var cost=Gear.cost(p,i)
				var ok=true
				for j in cost.size():
					if cost[j]>p.bag[j]: ok=false
				book_row(65,81+i*14,196,Gear.RECIPES[i][0],IVORY if ok else Color("838596"),14)
			var recipe=Gear.RECIPES[selected]
			label(281,91,recipe[0],IVORY,2)
			label(281,117,recipe[2],DIM)
			label(281,141,"MATERIAL	  NEED	   OWNED",GOLD)
			# Recipe preview keeps playing while the solo simulation is paused.
			var task=Field.SOW if selected in [10,11] else Field.FORGE
			var frame=Field.FIRST+task*8+int(elapsed*Field.FPS[task])%8
			var tex=motion.texture(p,"players",1,frame,true)
			draw_texture_rect(tex,Rect2(451,151,128,112),false)
			var needs=Gear.cost(p,selected)
			for i in 5:
				label(281,157+15*i,Gear.MATERIALS[i])
				label(365,157+15*i,str(needs[i]))
				label(431,157+15*i,str(p.bag[i]),MINT if p.bag[i]>=needs[i] else RED)
			label(281,241,"K GEAR / I ARMORY / EMPTY SLOTS AUTO EQUIP",DIM)
			if selected==7 or selected>=12:
				var current=Gear.equipped(p,1 if selected==7 else selected-10)
				label(281,261,"EMPTY / NEW PIECE WILL BE WORN" if current.is_empty() else "WORN "+Gear.title(current)+" / NEW ROLL STORED",GOLD)
			else:
				label(281,261,Gear.title(p.gun)+" / "+Gear.ELEMENTS[p.gun[2]]+" / "+Gear.MODS[p.gun[3]],GOLD)
				var next=Gear.preview(p,0,selected) if selected in [1,2,3] else []
				if not next.is_empty():
					var words="NEXT > "+next[0]+" / "+next[1]
					label(281,275,words,IVORY)
					label(281+6*words.length()+12,275,next[2],MINT if next[3]>0 else (RED if next[3]<0 else DIM))
			hint="CLICK OR ENTER TO CRAFT   /   CROPS GROW DURING PLAY"
		5:
			loadout(p)
			hint="T TUNE   Y REFIT   U UPGRADE   X REMOVE   /   ENTER ARMORY   K CLOSE"
		4:
			style_page(p)
			hint="R PRESETS / V ACTION / F10 LOOK / SHIFT+F10 MOTION / CTRL+F10 WORK / P CLOSE"
		3:
			atlas(p)
			hint="V OR CLICK A FACTION TO WATCH LIVE   /   GOLD FUSES   /   BLUE TRUCK"
	box(65,295,510,1,Color("49485c"))
	label(65,304,hint,DIM)
	if book_tab==4:
		label(65,322,status if elapsed<style_until and status!="" else "SHIFT + F1-F3 SAVE   /   F1-F3 LOAD   /   # COVERED BY GEAR",MINT)
	else:
		label(65,322,p.msg if p.notice>0 else ("SELECT A SLOT   /   RIGHT CLICK TO REMOVE   /   MODS COST MATERIALS" if book_tab==5 else "TAB  /  BACK TO FIELD"),MINT)

func recent_items(p):
	if prefs.large:
		BigHud.found(self,p)
		return
	if not p.has("recent") or p.hp==0: return
	var y=113
	for item in p.recent:
		var s=Gear.slot(item)
		var worn=Gear.equipped(p,s)==item
		var tint=Color(Gear.COLORS[item[4]])
		box(461,y,169,53,PANEL)
		box(461,y,2,53,tint)
		var tex=wardrobe.player(p,true,item)
		var angle=2 if s==3 else 1 if s==4 else 0
		draw_texture_rect_region(tex,Rect2(463,y+2,48,48),Sprites.region(angle,0))
		label(511,y+6,Gear.TIERS[item[4]]+" / "+Gear.ELEMENTS[item[2]],tint)
		label(511,y+17,Gear.title(item),IVORY)
		label(511,y+28,Gear.mod_name(item),Color(Gear.TINT[item[2]]))
		label(511,y+39,"K EQUIPPED" if worn else "I STORED",MINT)
		y+=56

func inspect_item(p,g,active):
	var s=Gear.slot(g)
	var current=Gear.equipped(p,s)
	var ink=Color(Gear.COLORS[g[4]])
	var element=Color(Gear.TINT[g[2]])
	box(302,82,273,208,Color("1d2133"))
	box(302,82,273,2,ink)
	label(311,92,Gear.TIERS[g[4]]+"  /  L"+str(g[5])+"  /  "+Gear.SLOTS[s],ink)
	label(507,92,"EQUIPPED" if active else "TRY ON",MINT)
	label(311,106,Gear.title(g),IVORY,2)
	var angle=2 if s==3 else (1 if s==4 else 0)
	var tex=wardrobe.player(p,true,g,true)
	box(310,126,104,101,Color("292e44"))
	box(333,216,58,5,DARK)
	draw_texture_rect_region(tex,Rect2(302,111,120,120),Sprites.region(angle,Sprites.pose(elapsed*.67,true),tex))
	if s==0:
		weapon(Vector2(453,154),g,Vector2.RIGHT,3)
		var stats=Gear.stats(p,g)
		label(425,191,"DMG %.2f X%d"%[stats[0],stats[4]],IVORY)
		label(425,205,"MAG %d / %.1f PER SEC"%[stats[2],1./stats[1]],DIM)
		var delta=stats[0]*stats[4]/stats[1]-p.stats[0]*p.stats[4]/p.stats[1]
		label(311,260,"BURST DPS %+.1f  /  MAG %+d"%[delta,stats[2]-p.stats[2]],MINT if delta>=0 else RED)
	else:
		var idx=g[0]-8
		draw_texture_rect_region(art.armor,Rect2(459,126,65,65),Rect2(idx%3*96,idx/3*96,96,96))
		label(424,196,Gear.PERKS[s],DIM)
		label(424,207,"+%d%%"%Gear.bonus(g),IVORY,2)
		var delta=Gear.bonus(g)-Gear.bonus(current)
		label(311,260,"PERK %+.0f%%  /  "%delta+("MATCH +2% GUN DMG" if g[2]==p.gun[2] else "DIFFERENT ELEMENT"),MINT if delta>=0 else RED)
	label(311,234,Gear.ELEMENTS[g[2]]+" / "+Gear.mod_name(g),element)
	label(311,247,Gear.MOD_INFO[g[3]] if s==0 else "MATCH YOUR GUN ELEMENT TO BOOST DAMAGE",DIM)
	label(311,276,"WORN   "+("EMPTY" if current.is_empty() else Gear.TIERS[current[4]]+" "+Gear.title(current)),IVORY)

func loadout(p):
	selected=clampi(selected,0,4)
	var g=Gear.equipped(p,selected)
	var accent=MINT if g.is_empty() else Color(Gear.COLORS[g[4]])
	box(65,82,222,207,Color("1c2135"))
	for i in 7:
		box(66,91+21*i,220,1,Color("262c42"))
		box(85+i*30,83,1,158,Color("262c42"))
	label(76,87,"P%d / "%(p.slot+1)+Gear.JOBS[p.job],IVORY)
	label(211,87,"ARM "+str(p.armor),GOLD)
	var tex=wardrobe.player(p,true,[],true)
	var row=Sprites.pose(elapsed*.65,true)
	for angle in [2,0]:
		var size=148 if angle==0 else 80
		var x=143 if angle==0 else 239
		box(x-size*.22,232,size*.44,6,DARK)
		draw_texture_rect_region(tex,Rect2(x-size/2,235-size*.925,size,size),Sprites.region(angle,row,tex))
	var matches=Gear.matches_element(p,p.gun)
	var col=Color(Gear.TINT[p.gun[2]])
	box(75,248,202,1,Color("454a62"))
	label(76,257,Gear.ELEMENTS[p.gun[2]]+" LINK   "+str(matches)+"/4",col)
	label(200,257,"+%d%% DMG"%(2*matches),MINT)
	for i in 4:
		box(76+i*50,272,47,5,col if i<matches else Color("41465c"))
	for i in 5:
		var item=Gear.equipped(p,i)
		var empty=item.is_empty()
		var y=82+i*26
		book_row(296,y,280,Gear.SLOTS[i],DIM,25)
		var rarity=DIM if empty else Color(Gear.COLORS[item[4]])
		box(296,y,3,24,rarity)
		label(351,y+8,"EMPTY" if empty else Gear.title(item),DARK if selected==i else rarity)
		if not empty:
			var tint=Color(Gear.TINT[item[2]])
			box(483,y+7,9,10,DARK)
			box(485,y+9,5,6,tint)
			label(499,y+8,Gear.ELEMENTS[item[2]],DARK if selected==i else tint)
			label(541,y+8,"L"+str(item[5]),DARK if selected==i else IVORY)
	if g.is_empty():
		label(300,223,"EMPTY SLOT",GOLD)
		label(300,240,"CRAFT AT THE WORKBENCH OR OPEN A CACHE.",DIM)
	else:
		label(300,216,Gear.TIERS[g[4]]+" / "+Gear.mod_name(g)+" / "+Gear.ELEMENTS[g[2]],accent)
		label(300,229,Gear.MOD_INFO[g[3]] if selected==0 else "+%d%% "%Gear.bonus(g)+Gear.PERKS[selected],IVORY)
		for j in 3:
			var cost=Gear.cost(p,j+1)
			var affordable=p.bag[0]>=cost[0] and p.bag[1]>=cost[1] and p.bag[3]>=cost[3]
			var caption=["T TUNE","Y REFIT","U UPGRADE"][j]
			var price=str(cost[0])+" SCRAP"+[" 1 HERB",""," 1 CROP"][j]
			if j==2 and g[4]==4:
				price="MAX TIER"
				affordable=false
			var x=296+94*j
			box(x,243,92,51,Color("252939"))
			label(x+3,246,caption,MINT if affordable else DIM)
			var next=Gear.preview(p,selected,j+1)
			if not next.is_empty():
				label(x+3,256,"> "+next[0],IVORY)
				label(x+3,265,next[1],DIM)
				label(x+3,274,next[2],MINT if next[3]>0 else (RED if next[3]<0 else DIM))
			label(x+3,284,price,GOLD if affordable else DIM)

func preview_name():
	return "V / "+(Poses.LABELS+Field.LABELS)[preview_action].to_upper()

func preview_pose(p,view,x,y,ratio):
	var clip=preview_action-Poses.LABELS.size()
	var frame
	if clip>=0:
		frame=Field.FIRST+clip*8+int((elapsed-preview_since)*Field.FPS[clip])%8
	else:
		var count=Poses.LENGTH[preview_action]
		var exposure=int((elapsed-preview_since)*Poses.FPS[preview_action])
		frame=Poses.START[preview_action]+mini(count-1,exposure%(count+(3 if preview_action>=3 else 0)))
	var tex=motion.texture(p,"players",view,frame,true)
	draw_texture_rect(tex,Rect2(Vector2(x,y)-Vector2(Poses.PIVOT)*ratio,Vector2(tex.get_size())*(ratio*.5)),false)

func style_page(p):
	var style=p.style
	var fabric=Looks.COAT[style[5]]
	var trim=Looks.TRIM[style[7]]
	var accent=Looks.dye(trim,3)
	box(65,82,252,207,Color("202439"))
	for i in 9:
		box(65,85+20*i,252,1,Color("292d43"))
	for i in 12:
		box(74+i*21,82,1,182,Color("292d43"))
	label(76,92,"P"+str(p.slot+1)+"  /  "+Gear.JOBS[p.job],GOLD)
	label(236,92,preview_name(),accent)
	# Large animated front and two additional angles, anchored on the same floor.
	for view in [1,2,0]:
		var x=[190,102,278][view]
		var w=37 if view==0 else 21
		box(x-w,237,w*2,6,Color("111727"))
		preview_pose(p,view,x,238,1.65 if view==0 else .82)
		center(x,252,["FRONT","SIDE","BACK"][view],IVORY)
	for i in 4:
		box(75+29*i,271,29,8,Looks.dye(fabric,i))
		box(191+29*i,271,29,8,Looks.dye(trim,i))
	for i in Looks.FIELDS.size():
		var y=82+21*i
		var active=selected==i
		book_row(326,y,249,Looks.FIELDS[i],DIM,21)
		var choice=Looks.OPTIONS[i][style[i]]
		if i==3 and style[i]==0: choice="AUTO / "+Gear.JOBS[p.job]
		if style[4]>=6 and i!=4: choice="CUSTOMIZE"
		if i==3 and not p.worn[1].is_empty(): choice+=" #"
		if i==8 and not p.worn[2].is_empty(): choice+=" #"
		label(419,y+6,choice,DARK if active else IVORY)
		label(546,y+6,"< >",DARK if active else GOLD)
		if i in [0,2,5,7]:
			var ramp={0:Looks.SKIN[style[0]],2:Looks.HAIR[style[2]],5:fabric,7:trim}[i]
			box(529,y+5,10,10,DARK)
			box(530,y+6,8,8,Looks.dye(ramp,2))
	book_row(326,272,249,"SHUFFLE    /    RIGHT CLICK TO RESET",MINT,19)

func draw_build(p,a,cell=null):
	var x=p.x-16
	var y=p.y-16
	var k=a[0]
	var t=Forest.TOOLS[k]
	if k in [11,12]:
		var count=state.get("cisterns",{}).get(cell,0) if cell!=null else 4
		var tex=supply_art.texture(k,count)
		if cell==null: draw_texture_rect(tex,Rect2(p-Vector2(15,19),Vector2(30,40)),false)
		else:
			draw_texture_rect(tex,Rect2(p-Vector2(17,39),Vector2(34,45)),false,lighting.tint(map.pos(cell)))
			if a[1]<t[4]: box(x+3,y-25,26*a[1]/t[4],2,RED)
		return
	if cell==null:
		# The touch toolbar requests icons outside the world, including
		# an empty channel which normally only draws a water surface.
		draw_texture_rect(art["build"+str(k)],Rect2(p-Vector2(16,16),Vector2(32,32)),false)
		return
	if a.size()>2:
		draw_texture_rect(canopy.camp(a[2],a[3]),Rect2(p-Vector2(20,50),Vector2(40,64)),false,lighting.tint(p+camera))
		if a[3]==3:
			draw_texture_rect(lighting.flame(cell.x),Rect2(p+Vector2(5,-40),Vector2(14,28)),false)
			box(p.x-3,p.y-52,2,24,Color("703b36"))
			draw_texture_rect(canopy.pennant(a[2],cell,season),Rect2(p-Vector2(3,55),Vector2(24,20)),false)
		if a[1]<t[4]: box(x+3,y-34,26*a[1]/t[4],2,RED)
		return
	canopy.construction(self,p,k,cell)
	if k in [2,10]: draw_texture_rect(lighting.flame(cell.x),Rect2(p+Vector2(5,-40),Vector2(14,28)),false)
	if a[1]<t[4]: box(x+3,y-16,26*a[1]/t[4],2,RED)

func water_hint(c):
	if not Water.inside(c): return ""
	var k=Water.kind(state,c)
	var level=Water.depth(state,c)
	if k in [11,12]:
		return ("%s  %d / %d BUCKETS"%[Forest.TOOLS[k][0],state.cisterns[c],supply_art.Supply.capacity(k)])
	if tool_index==11: return "WELL / REFILLS FROM GROUNDWATER"
	if tool_index==12: return "BARREL / COLLECTS RAIN"
	if state.has("water") and state.water.get("beds",{}).has(c):
		return "OPEN WATER / %d BUCKETS"%(level/3)
	if k in [6,9]:
		var src=Water.source(state,c)
		if tool_index==6:
			return ["TAP TO START SPRING","STEADY / TAP TO FLOOD","FLOOD / TAP TO STOP"][src]
		if src: return Water.NAMES[src]+" / TOOL 7 TO CHANGE"
		if k==6 and tool_index==2: return "BUILD SLUICE / TAP TO RELEASE"
		if k==6 and tool_index==7: return "DAM HERE / BREAK TO RELEASE"
		return "DRY / TOOL 7 FOR SPRING" if level==0 else "WATER %d / 3 SLUICE / 8 DAM"%level
	if Water.cut(state,c): return "DAM / BREAK TO RELEASE" if k==7 else "SLUICE / TOOL 3 TO TOGGLE"
	if k==5 or state.plots.has(c):
		return ["WATERLOGGED / HALF GROWTH","DRY / WATER NEXT TO CROPS","IRRIGATED / +50% GROWTH"][Water.moisture(state,c)+1]
	if level>0: return "FLOOD %d / BANK TO DIVERT"%level
	if tool_index==6: return "DIG / TAP AGAIN FOR SPRING"
	if tool_index==7: return "BANK / DAM A CHANNEL"
	if tool_index==2: return "GATE / SLUICE ON CHANNEL"
	if tool_index==5: return "SOW BY WATER FOR +50% GROWTH"
	return ""

func build_mode():
	var p=state.players[local_id]
	var tool=Forest.TOOLS[tool_index]
	var c=map.cell(cursor()+camera)
	var q=map.pos(c)-camera
	var ok=map.pos(c).distance_to(p.pos)<=137 and map.terrain.has(c)
	var color=MINT if ok else RED
	draw_arc(p.pos-camera,137,0,TAU,64,Color("def8da77"))
	draw_rect(Rect2(q-Vector2(16,16),Vector2(32,32)),Color(color,0.25))
	draw_rect(Rect2(q-Vector2(16,16),Vector2(32,32)),color,false,2)
	var m=cursor()
	box(m.x-4,m.y-1,9,2,IVORY)
	box(m.x-1,m.y-4,2,9,IVORY)
	var hint=water_hint(c)
	if pads.device==2 and hint!="":
		var scale_hint=2 if prefs.large else 1
		var w=hint.length()*6*scale_hint+12
		box(320-w/2,105,w,10+8*scale_hint,PANEL)
		center(320,110,hint,MINT,scale_hint)
	if prefs.large:
		BigHud.build(self,p,hint)
		if pads.device==2: pads.draw_build(self)
		return
	box(0,288,640,72,DARK)
	label(17,297,"BUILD   /   "+tool[0],GOLD,2)
	label(332,298,"WOOD %d/%d   STONE %d/%d   SCRAP %d/%d"%[p.bag[5],tool[1],p.bag[6],tool[2],p.bag[0],tool[3]],IVORY)
	label(17,320,"1-0 OR WHEEL   /   - WELL   /   = BARREL   /   LMB PLACE   /   RMB REMOVE   /   B EXIT",DIM)
	if pads.device==2:
		pads.draw_build(self)
		return
	var notes=["BARRICADE A ROUTE","FORTIFY A WALL","E OPENS AND CLOSES","LAY A WOOD FLOOR","HEAL HERE / G TO DEFEND","SOW HERE FOR DOUBLE GROWTH","DIG A CHANNEL","BUILD A RAISED BARRIER","LEVEL A BANK OR FILL A CHANNEL","BRIDGE A CHANNEL"]
	var key=("-" if tool_index==11 else "=") if tool_index>=11 else str((tool_index+1)%10)
	label(17,340,"[%s] "%key+(hint if hint!="" else notes[tool_index]),MINT)
	if p.notice>0: label(333,340,p.msg,GOLD)

func first_person_gun():
	var p=state.players[local_id]
	if Helm.aboard(p):
		var bob=roundi(sin(state.time*4.)*3.)
		for j in 12:
			box(188+j*2,252+bob+j,264-j*4,2,[DARK,Color(Helm.COLORS[p.boat.paint]),GOLD,DARK,Color("723f31"),Color("9c5435")][int(j/2)])
		for side in [-1,1]:
			for j in range(0,110,2):
				var x=320+side*(118+j*2)
				box(x-13,255+j+bob,26,4,DARK)
				box(x-10,254+j+bob,20,3,Color(Helm.COLORS[p.boat.paint]))
				box(x-6,254+j+bob,12,2,GOLD)
		if p.boat.get("flame",0.)>0.:
			for side in 2:
				var x=144+side*242
				if fx.effects: fx.glow(self,Vector2(x+55,245+bob),80,Color("ff5b20"),.47)
				draw_texture_rect(vessels.bow_fire(state.time,side),Rect2(x,169+bob,108,96),false)
		if Hull.leaking(p.boat):
			for i in 18:
				var splash=posmod(int(state.time*27.)+i,12)
				box(173+i%3*4+splash*2,263+bob+int(pow(splash-5.,2.)*.46)+i%7,4,3,Color("a5f6fa") if i%2 else Color("43bbdb"))
		if p.boat.has("bite"):
			var at=Vector2(323,207+bob+(6 if state.time>=p.boat.bite else 0))
			draw_line(Vector2(431,107),at,IVORY,1.)
			box(at.x-4,at.y,9,10,DARK)
			box(at.x-3,at.y,7,5,RED)
			box(at.x-3,at.y+5,7,3,IVORY)
			for j in range(0,255,2):
				var x=430+int(j*.42)+bob
				box(x-2,105+j,6+int(j*.048),4,DARK)
				box(x,105+j,2+int(j*.04),3,GOLD if j%42<6 else Color("b46337"))
			box(470,267,32,35,DARK)
			box(474,270,24,26,Color("669694"))
			box(478,274,16,18,GOLD)
			for j in 80:
				var x=473+int(j*.46)
				var y=284+j
				box(x-9,y,30,2,DARK)
				box(x-6,y,23,2,Color("944e2d" if j%16<4 else "d59052") if j<34 else Color("345063"))
				box(x-4,y,5,2,Color("efb76e" if j<34 else "4e7784"))
			return
	var f=motion_frame(p,"players",local_id)
	if f in [20,21,22] and fx.effects:
		fx.glow(self,Vector2(hands.muzzle(p,f))*2.,66,Color(Gear.TINT[p.gun[2]]),.62)
	if lighting.torch_on(p,state):
		var dy=roundi(sin(lighting.clock*(11. if p.moving else 3.))*3.)
		if fx.effects: fx.glow(self,Vector2(166,232+dy),98,Color("ff7e2a"),.38)
		draw_set_transform(Vector2(200,370+dy),-.25,Vector2.ONE)
		draw_texture_rect(lighting.flame(local_id),Rect2(-51,-206,102,206),false)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	draw_texture_rect(hands.frame(p,f,wardrobe.forge),Rect2(0,0,640,360),false,lighting.tint(p.pos,true))

func warning(b):
	if b.has("invader"): return "BOARDED / MELEE TO REPEL"
	if b.has("raid"): return "BOARDING / %.1f S"%maxf(0.,b.board_end-state.time)
	if b.get("flame",0.)>0.: return "FIRE / J THEN D"
	if Hull.leaking(b): return "LEAK / J THEN R"
	if b.get("bilge",0.)>1.: return "BAIL / J THEN D"
	return ""

func deck_status(p):
	if not Helm.aboard(p) or helm_open: return
	var b=p.boat
	var alert=warning(b)
	var flood=b.get("bilge",0.)
	var col=RED if alert!="" else MINT
	if alert=="" and not b.get("damage",0.): return
	box(209,48,222,31,DARK)
	box(209,48,3,31,col)
	label(218,53,"HULL %d/%d"%[Hull.health(b),Hull.maximum(b)],col)
	label(346,53,"WATER %d%%"%int(flood),IVORY)
	box(218,63,93,2,Color("42313d"))
	box(218,63,93.*Hull.health(b)/Hull.maximum(b),2,col)
	box(346,63,76,2,Color("234358"))
	box(346,63,76.*flood/100.,2,Color("61ddef"))
	center(320,68,alert if alert!="" else "J THEN R / PATCH",GOLD)

func order_rect(i):
	return Rect2(76+(i%2)*248,153+int(i/2)*22,240,20)

func boatyard(p):
	var b=p.get("boat",{})
	var owned=not b.is_empty()
	var active=Helm.aboard(p)
	if not owned: b=Helm.make(p.pos,0)
	var trim=Color(Helm.COLORS[b.paint])
	var accent=RED if b.duel else MINT
	var navy=Color("102034")
	box(0,0,640,360,Color("07101bb5"))
	box(61,32,524,306,DARK)
	box(58,29,524,306,Color("45616c"))
	box(59,30,522,304,navy)
	box(59,30,522,3,accent)
	label(76,44,"AT THE HELM" if active else "BOATYARD",IVORY,2)
	label(296,48,"%d WOOD   %d SCRAP"%[p.bag[5],p.bag[0]],GOLD)
	label(507,48,"[J] CLOSE",MINT)
	box(76,70,186,78,Color("18394b"))
	for j in 40:
		var x=79+posmod(j*137-int(state.time*9),158)
		box(x,95+j*19%49,4+j%17,1,Color("245468" if j%3 else "317484"))
	for front in [false,true]:
		draw_texture_rect(vessels.texture(b,front,state.time),Rect2(85,71+roundi(sin(state.time*3.)),168,80),false)
	var damage=vessels.effects(b,state.time)
	if damage!=null: draw_texture_rect(damage,Rect2(85,55+roundi(sin(state.time*3.)),168,96),false)
	var title=("SKIFF" if b.kind else "RAFT")+"  /  "+Helm.PAINT[b.paint]
	label(278,74,title if owned else "RAFT PREVIEW",trim,2)
	label(278,94,Helm.RIG[b.rig]+"  /  "+Helm.BONUS[b.rig],IVORY)
	label(278,108,"HULL %d/%d   WATER %d%%"%[Hull.health(b),Hull.maximum(b),int(b.get("bilge",0.))],RED if warning(b)!="" else MINT)
	label(278,121,"HOLD %d/%d    FISH %d    SAVED %d"%[b.cargo.size(),Helm.capacity(b),b.fish,b.saved],DIM)
	var locator="BUILD NEXT TO WATER"
	if not active:
		var target=b.pos
		if not owned or b.packed:
			var nearest=INF
			target=p.pos
			for cell in state.get("water",{}).get("beds",{}):
				if Water.depth(state,cell)<Water.WET: continue
				var distance=map.pos(cell).distance_to(p.pos)
				if distance<nearest:
					nearest=distance
					target=map.pos(cell)
		var delta=target-p.pos
		if delta.length()>54:
			var bearing=["E","SE","S","SW","W","NW","N","NE"][posmod(roundi(delta.angle()*4./PI),8)]
			locator=("WATER" if not owned or b.packed else "MOORED")+" / %d TILES %s"%[roundi(delta.length()/32.),bearing]
		elif owned: locator="PACKED / READY TO LAUNCH" if b.packed else "MOORED / BOARD OR UNLOAD"
	var status="PASSENGER ON BOARD" if b.has("rider") else ("RED FLAG / PVP ON" if b.duel else "CO-OP / PVP OFF")
	if not active:
		status=locator
	if b.has("bite"): status="FISH ON / REEL NOW!" if state.time>=b.bite else "FISHING / WAIT FOR A BITE"
	label(278,135,warning(b).replace("J THEN ","") if warning(b)!="" else status,RED if warning(b)!="" else accent)
	var titles=["RAFT","UPGRADE" if owned and not b.kind else "SKIFF","LAND" if active else "BOARD","PAINT","RIG","REEL" if b.has("bite") else "FISH","LOAD","UNLOAD","DROP OFF" if b.has("rider") else "RESCUE","PVP"]
	var hints=["3 WOOD",("3" if owned else "6")+" WOOD + 2 SCRAP","DRY BANK" if active else "NEAR WATER",Helm.PAINT[b.paint],Helm.RIG[b.rig],"[Y] QUICK CAST","NEAREST LOOT","ONTO BANK","ONE SURVIVOR","LOWER FLAG" if b.duel else "RAISE RED FLAG"]
	if owned:
		hints[0]="OWNED" if not b.kind else "ONE HULL ONLY"
		if b.kind: hints[1]="OWNED"
	if b.has("bite"): hints[5]="[Y] REEL IN"
	if not b.cargo.is_empty():
		var item=b.cargo.front()
		hints[7]=Gear.LOOT[item] if item is int else Salvage.NAMES[item[1]]+" BAG"
	titles.append_array(["PATCH","DOUSE","RETURN" if b.has("raid") else "GRAPPLE","SALVAGE"])
	hints.append_array(["1 WOOD / +32 HP","BAIL 45%","ENEMY DECK","NEARBY WRECK"])
	for i in 14:
		var rect=order_rect(i)
		var hover=rect.has_point(get_local_mouse_position())
		var ink_color=RED if i==9 and b.duel else (GOLD if i>=10 else MINT)
		draw_rect(rect,Color("315464" if hover else "1b3043"))
		var x=rect.position.x
		var y=rect.position.y
		box(x,y,22,20,ink_color if hover else Color("294256"))
		label(x+8,y+6,str((i+1)%10) if i<10 else "RDGS"[i-10],DARK if hover else ink_color)
		label(x+31,y+6,titles[i],IVORY)
		label(x+235-hints[i].length()*6,y+6,hints[i],GOLD if hover else DIM)
	box(76,310,488,1,Color("405864"))
	center(320,317,p.msg if p.notice>0 else "WASD STEER   /   Y CAST OR REEL   /   PVP REQUIRES BOTH FLAGS",GOLD if p.notice>0 else MINT)
