extends Node2D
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
var local_id = 1
var camera = Vector2.ZERO
var state = {}
var map
var mode = ""
var art = {}
const Looks=preload("res://scripts/looks.gd")
const Sprites=preload("res://scripts/sprites.gd")
var wardrobe=Sprites.new()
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
var look=Vector2.UP
var mixer=preload("res://scripts/sound.gd").new()
var sound_notice=0.
var fx=preload("res://scripts/effects.gd").new()
var search_text=""
var editing_search=false
var tool_index = 0

func spatial():
	return view_mode!=0 and screen!="build" and not state.is_empty()
var book_tab = 0
const Gear = preload("res://scripts/gear.gd")
const Life = preload("res://scripts/life.gd")

func load_art():
	fx.setup(art)
	wardrobe.setup()
	var names = ["deer","boar","loot3","loot4","loot5","loot6","loot7","plot00","plot01","plot02","plot10","plot11","plot12","logo","ridge","radio","rock","hut","type"]
	for i in 6:
		names.append("tile"+str(i))
		if i<3:
			names.append("loot"+str(i))
			names.append("fir"+str(i))
	for key in names:
		art[key] = load("res://art/"+key+".png")

func box(x,y,w,h,col):
	if w>0 and h>0:
		draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),col)

func label(x,y,s,col=IVORY,scale_factor=1,spacing=1):
	for l in s:
		var i = CHARS.find(l)
		if i>=0:
			draw_texture_rect_region(art.type,Rect2(roundf(x),roundf(y),6*scale_factor,8*scale_factor),Rect2(i*6,0,6,8),col)
		x += (5+spacing)*scale_factor

func center(x,y,s,col=IVORY,sz=1):
	label(x-(s.length()*3*sz),y,s,col,sz)

func icon(x,y,n,c):
	var shapes = [
		[28,62,62,28,62,127,107],
		[34,119,34,0,119,127,85],
		[15,9,41,121,41,9,15],
		[62,65,65,73,65,73,62],
		[30,18,82,113,82,18,30]]
	for j in 7:
		for i in 7:
			if shapes[n][j] & (64>>i): box(x+i,y+j,1,1,c)

func button(x,y,w,title,ico=-1):
	var active = selected==buttons.size()
	buttons.append(Rect2(x,y,w,26))
	var c = DARK if active else IVORY
	box(x,y+2,w,26,Color("080d18"))
	box(x,y,w,26,GOLD if active else Color("242536"))
	box(x,y,w,1,IVORY if active else Color("464050"))
	box(x,y+25,w,1,Color("d67541") if active else Color("323042"))
	if ico>=0: icon(x+11,y+9,ico,c)
	label(x+(29 if ico>=0 else 12),y+9,title,c,1,2)
	if active:
		label(x+w-17,y+9,">",DARK)

func title_screen():
	draw_texture(art.ridge,Vector2.ZERO)
	var pulse = maxf(0,sin(elapsed*3))
	draw_circle(Vector2(501,30),10,Color(1,0.15,0.1,pulse*0.22))
	box(499,28,4,4,Color("f94e3b").lerp(IVORY,pulse))
	for i in 65:
		var x = fmod(i*127+elapsed*(6+i%7),640)
		var y = 360-fmod(i*43+elapsed*(7+i%11),225)+sin(elapsed+i)*5
		box(x,y,1+i%2,1,Color(1,0.48,0.2,0.45+0.35*sin(elapsed*2+i)))
	var x = 48
	if screen=="menu":
		draw_texture(art.logo,Vector2(x+2,62),Color("843e37"))
		draw_texture(art.logo,Vector2(x,58))
		box(x,124,30,1,GOLD)
		label(x+39,121,"ZOMBIE SURVIVAL",GOLD,1,5)
		box(x+193,124,41,1,GOLD)
		var titles = ["PLAY SOLO","HOST CO-OP","JOIN CO-OP","FIELD GUIDE","QUIT"]
		for i in titles.size():
			button(x,158+i*31,183,titles[i],i)
		label(x,334,"1-4 PLAYERS  /  F9 LOAD SOLO" if status=="" else status,DIM)
		return
	box(26,27,273,305,Color("0e1220ee"))
	box(26,27,273,2,GOLD)
	label(x,53,{"help":"FIELD GUIDE","host":"HOST CO-OP","join":"JOIN CO-OP","connecting":"CONNECTING"}[screen],IVORY,2)
	if screen=="help":
		for i in 3:
			label(x,84+13*i,["FIND 3 FUSES AT THE GOLD MARKERS.","RESTORE THE RADIO AT THE CROSSROADS.","SURVIVE 45S AND REACH THE RADIO."][i],GOLD)
		var rows = [["WASD","MOVE"],["SHIFT","SPRINT"],["MOUSE / LMB","AIM / FIRE"],["RMB / SPACE","MELEE"],["R","RELOAD"],["Q","USE MEDKIT"],["E","LOOT / RADIO"],["HOLD E","REVIVE TEAMMATE"],["F / X","SKILL / BREAK"],["TAB / I","BUILD / GUNS"],["C / M","CRAFT / MAP"],["B / F5","BUILD / SAVE SOLO"],["V / L","VIEW / EFFECTS"],["CTRL / G","DODGE / DEFEND"],["P","WARDROBE"]]
		for i in rows.size():
			label(x,120+i*11,rows[i][0],IVORY)
			label(x+105,120+i*11,rows[i][1],DIM)
		button(x,286,223,"BACK")
	if screen=="host":
		label(x,95,"UP TO FOUR SURVIVORS",GOLD)
		label(x,116,"LOOPBACK   /   SAME COMPUTER",IVORY)
		label(x,132,"LAN		/   LOCAL NETWORK",IVORY)
		label(x,148,"SHARE YOUR LAN IP TO INVITE FRIENDS.",DIM)
		button(x,199,223,"HOST LOOPBACK")
		button(x,231,223,"HOST LAN")
		button(x,263,223,"BACK")
	if screen=="join":
		label(x,98,"HOST IPV4 ADDRESS",GOLD)
		box(x,119,223,27,Color("303146"))
		label(x+10,129,address+("_" if sin(elapsed*5)>0 else ""))
		label(x,157,"DEL TO CLEAR   /   UDP 24771",DIM)
		button(x,228,223,"CONNECT")
		button(x,260,223,"BACK")
	if screen=="connecting":
		label(x,128,"CONTACTING "+address,GOLD)
		button(x,251,223,"CANCEL")
	label(x,178,status,RED)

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

func shadow(p,w):
	box(p.x-w,p.y-3,w*2,6,Color("0c192291"))
	box(p.x-w+3,p.y-5,w*2-6,2,Color("0c192291"))
	box(p.x-w+3,p.y+3,w*2-6,2,Color("0c192291"))

func draw_person(p,atlas,aim,frame,size=40,color=Color.WHITE):
	var angle=Sprites.facing(aim)
	var left=angle==1 and aim.x<0
	var rect=Rect2(p.x-size*.5,p.y-size*.925,(-size if left else size),size)
	if frame==7: rect.position.y=p.y-size*.78
	draw_texture_rect_region(atlas,rect,Sprites.region(angle,frame),color)

func draw_actor(p,a,human,id):
	var sprite = a.slot if human else 4+a.kind
	var frame=Sprites.pose(state.time,a.moving if human else walking_until.get(str(id)+"mobs",0.)>state.time,id%17)
	var flash = a.hurt>0.6 if human else a.hit>0.0
	var color=Color(2,1.45,1.4) if flash else Color.WHITE
	if human and a.hp<=0:
		draw_person(p,wardrobe.player(a),a.aim,7,40,Color("ff9282"))
		center(p.x,p.y-30,"+ P"+str(sprite+1),RED)
		box(p.x-14,p.y-21,28*a.revive/1.6,2,MINT)
		return
	if a.has("boss"):
		var tex=art["horn"+str(1+int(state.time*8)%2)]
		draw_texture_rect(tex,Rect2(p.x-22,p.y-52,-44 if a.left else 44,54),false,color)
	elif not human:
		var aim=facing.get(str(id)+"mobs",Vector2.LEFT if a.left else Vector2.RIGHT)
		draw_person(p,wardrobe.resident(a.kind,id,true),aim,frame,48 if a.kind==2 else 40,color)
	if human:
		var start=p-Vector2(0,13)
		var behind=a.aim.y<-.65
		if behind: weapon(start+Vector2(10,-4),a.gun,a.aim,1)
		draw_person(p,wardrobe.player(a),a.aim,frame,40,color)
		if not behind: weapon(start,a.gun,a.aim,1)
		if a.shield>0: draw_arc(start,19,0,TAU,20,MINT,1)
		if a.swing>0:
			draw_arc(start,32,a.aim.angle()-1.2,a.aim.angle()+1.2,12,IVORY,2)
		if a.reload>0:
			box(p.x-12,p.y+5,24,3,DARK)
			box(p.x-12,p.y+5,24*(1.0-a.reload/1.15),2,GOLD)
		if state.players.size()>1:
			box(p.x-10,p.y-53,20,12,DARK)
			center(p.x,p.y-51,"P"+str(sprite+1),PALETTE[sprite])
			box(p.x-10,p.y-42,20*a.hp/100.0,2,MINT)

func ground():
	box(0,0,640,360,Color("16232c"))
	var items = []
	var origin = map.cell(camera)
	for y in range(origin.y-1,origin.y+15):
		for x in range(origin.x-2,origin.x+23):
			var cell = Vector2i(x,y)
			if not map.terrain.has(cell): continue
			var p = map.pos(cell)-camera
			var k = map.terrain[cell]
			draw_texture_rect_region(art["tile"+str(k)],Rect2(p-Vector2(16,16),Vector2(32,32)),Rect2(x%2*32,y%2*32,32,32))
			if map.scars.has(cell):
				box(p.x-14,p.y-10,28,20,Color("2e2a2baa"))
				for i in 8: box(p.x-11+(i*13)%21,p.y-7+(i*7)%16,5,2,Color("69534c"))
			if state.builds.has(cell):
				var structure=state.builds[cell]
				if structure[0] in [0,1,2,4,7,10]: items.append([p,"construction",structure])
				else: draw_build(p,structure)
			if state.plots.has(cell):
				var crop=state.plots[cell]
				var stage=2 if crop[1]<=state.time else (1 if crop[1]-state.time<=12 else 0)
				draw_texture(art["plot%d%d"%[crop[0],stage]],p-Vector2(15,18))
			if k==4:
				box(p.x-16,p.y-16,32,1,Color("464650"))
				box(p.x-16,p.y-16,1,32,Color("464650"))
				if x==24 and y!=24: box(p.x-1,p.y-8,2,16,Color("ca935c"))
			if map.objects.has(cell):
				items.append([p,map.objects[cell]])
	for mark in state.blood:
		var p = mark[0]-camera
		box(p.x-6,p.y-3,13,6,Color("5e292f"))
		for i in 10:
			var v = Vector2.from_angle(i*2.4)*minf(5+i,(state.time-mark[1])*100)
			box(p.x+v.x,p.y+v.y,3,2,Color("932f35"))
	for c in state.loot:
		items.append([map.pos(c)-camera,"loot"+str(state.loot[c])])
	for group in ["players","mobs","life"]:
		for id in state[group]:
			items.append([shown[str(id)+group].round()-camera,group,state[group][id],id])
	items.sort_custom(func(a,b):return a[0].y<b[0].y)
	for item in items:
		var p = item[0]
		if p.x< -60 or p.x>700 or p.y< -8 or p.y>460: continue
		var key = item[1]
		shadow(p,10 if item.size()>=3 else art[key].get_width()*0.39)
		if item.size()>=3:
			if key=="construction": draw_build(p,item[2])
			elif key=="life": creature(p,item[2],item[3])
			else:
				draw_actor(p,item[2],key=="players",item[3])
				if key=="mobs":
					if item[2].burn>0: box(p.x-3,p.y-33,7,4,RED)
					if item[2].ice>0: box(p.x-5,p.y-32,10,3,Color("73daff"))
		else:
			var tex = art[key]
			var tint = Color.WHITE
			var above = Vector2(320,190)-p
			if above.y<=0 and above.y> -tex.get_height() and absf(above.x)<tex.get_width()*0.53:
				tint.a = 0.46
			if key.begins_with("loot"):
				p = p+Vector2(0,roundf(2*sin(elapsed*4)))
			draw_texture(tex,p-Vector2(tex.get_width()/2,tex.get_height()-5),tint)
			if key=="radio":
				draw_circle(p-Vector2(0,85),4,GOLD if state.hold<0 else MINT)
				draw_circle(p-Vector2(0,85),10+sin(elapsed*6)*4,Color(1,0.6,0.25,0.18))
			if key=="loot0":
				center(p.x,p.y-26,"FUSE",GOLD)
	for shot in state.shots:
		var a = shot[0]-camera-Vector2(0,11)
		var b = shot[1]-camera-Vector2(0,11)
		var tip = a+a.direction_to(b)*19
		draw_line(tip,b,Color(shot[3]) if shot.size()>3 else GOLD)
		draw_circle(tip,4,GOLD)
		box(tip.x-1,tip.y-1,3,3,IVORY)
	if state.hold>=0:
		draw_arc(Forest.BASE-camera,92,0,TAU,64,MINT,2)
		box(0,0,640,360,Color(0.1,0.04,0.22,0.13))


func prompt(p):
	if p.hp<=0: return "DOWNED  /  WAIT FOR A REVIVE"
	for a in state.players.values():
		if a.hp==0 and p.pos.distance_to(a.pos)<43: return "HOLD E  /  REVIVE"
	for c in state.loot:
		if p.pos.distance_to(map.pos(c))<=32: return "[E]  TAKE "+Gear.LOOT[state.loot[c]]
	for c in state.plots:
		if p.pos.distance_to(map.pos(c))<34:
			return "[E] HARVEST" if state.plots[c][1]<=state.time else "GROWING %dS"%ceili(state.plots[c][1]-state.time)
	for c in state.builds:
		if state.builds[c][0] in [2,10] and p.pos.distance_to(map.pos(c))<43: return "[E] TOGGLE GATE"
	if map.scars.has(Forest.CENTER) and p.pos.distance_to(Forest.BASE)<65: return "[E] REBUILD RADIO"
	if state.lost>0 and p.pos.distance_to(Forest.BASE)<65: return "[E] REBUILD FUSE"
	for a in state.life.values():
		if a.kind<2 and p.pos.distance_to(a.pos)<40 and p.trade<=0:
			return "[E] CROP FOR AMMO" if a.kind==0 else "[E] SCRAP FOR FOOD"
	if state.cells==3 and state.hold<0 and p.pos.distance_to(Forest.BASE)<65:
		return "[E]  START RADIO"
	if p.notice>0: return p.msg
	if state.event.is_empty() and state.hold<0 and state.ready_at<=state.time:
		for c in state.builds:
			if state.builds[c][0]==4 and p.pos.distance_to(map.pos(c))<66:
				return "[G] DEFEND FIRE / RELIC REWARD"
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
	box(10,10,155,40,PANEL)
	box(18,21,12,4,RED)
	box(22,17,4,12,RED)
	box(38,18,90,8,Color("493445"))
	box(38,18,p.hp*0.9,8,RED)
	box(38,30,p.energy*0.9,3,MINT)
	label(135,18,str(p.hp))
	label(18,38,"P%d"%[p.slot+1],PALETTE[p.slot])
	label(38,38,"[Q] MEDKIT  X"+str(p.kits),DIM)
	var mission = "FIND FUSES  %d/3"%state.cells
	if state.cells==3: mission = "RESTORE THE RADIO"
	if state.hold>=0: mission = "SURVIVE  %02dS"%ceili(state.hold) if state.hold>0 else "GET TO THE RADIO"
	if state.lost>0: mission="REPAIR FUSE AT RADIO"
	if map.scars.has(Forest.CENTER): mission="REBUILD RADIO"
	if state.event.is_empty() or screen!="play":
		box(239,10,162,32,PANEL)
		center(320,16,mission,GOLD)
		center(320,30,"%02d:%02d  /  %d KILLS"%[int(state.time/60),int(state.time)%60,state.kills],DIM)
	box(555,10,75,75,DARK)
	box(558,13,69,69,Color("273a3a"))
	for c in map.terrain:
		if map.terrain[c] in [3,4]:
			box(559+c.x*1.37,14+c.y*1.37,2,2,Color("846751"))
	box(590,44,5,5,MINT)
	for c in map.targets:
		if state.loot.get(c,-1)==0:
			box(557+c.x*1.37,12+c.y*1.37,5,5,GOLD)
			marker(map.pos(c),GOLD)
	if state.cells==3 or state.lost>0 or map.scars.has(Forest.CENTER): marker(Forest.BASE,MINT)
	for a in state.players.values():
		var q = map.cell(a.pos)
		box(558+q.x*1.37,13+q.y*1.37,3,3,IVORY if p==a else PALETTE[a.slot])
		if a.hp==0: marker(a.pos,RED)
	box(10,323,133,27,PANEL)
	weapon(Vector2(22,335),p.gun,Vector2.RIGHT,1)
	label(50,330,"%02d"%p.clip,GOLD if p.clip>0 else RED,2)
	label(79,334,"/ %03d"%p.reserve)
	label(117,334,"R",DIM)
	box(10,298,151,23,PANEL)
	label(17,305,"[F] "+Gear.SKILLS[p.skill],MINT)
	label(109,305,"READY" if p.cooldown<=0 else "%02dS"%ceili(p.cooldown),IVORY)
	box(10,50,155,15,PANEL)
	label(18,53,"L%d "%p.lv+Gear.JOBS[p.job]+" / ARM "+str(p.armor),GOLD)
	box(10,64,155*p.xp/(25.+5*p.lv),1,GOLD)
	box(10,70,121,15,PANEL)
	label(16,74,"V / "+["OVERHEAD","ISOMETRIC","FIRST PERSON","THIRD PERSON"][0 if screen=="build" else view_mode],GOLD)
	box(463,306,167,18,PANEL)
	label(470,312,"TAB KIT / P STYLE / B BUILD",IVORY)
	var note = prompt(p)
	if note!="":
		box(218,293,204,21,PANEL)
		center(320,300,note,GOLD)
	if state.time>=12:
		box(171,328,298,20,PANEL)
		var g=p.gun
		center(320,334,Gear.TIERS[g[4]]+"  /  "+Gear.title(g)+"  /  "+Gear.ELEMENTS[g[2]],Color(Gear.COLORS[g[4]]))
	if state.time<12:
		box(171,328,298,20,PANEL)
		center(320,334,"WASD MOVE / LMB FIRE / E LOOT / X HARVEST")
	box(490,328,140,22,PANEL)
	center(560,335,mode+"  /  #"+str(state.seed),DIM)
	if screen=="play":
		var m = Vector2(320,180) if view_mode>=2 else get_local_mouse_position().round()
		for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			draw_line(m+v*3,m+v*8,DARK,3)
			draw_line(m+v*4,m+v*7,IVORY)
		box(m.x,m.y,1,1,GOLD)

func overlay():
	box(0,0,640,360,Color("080a16b8"))
	box(188,78,264,204,PANEL)
	box(188,78,264,2,GOLD)
	var paused = screen=="pause"
	var heading = ("PAUSED" if mode=="SOLO" else "SQUAD MENU") if paused else state.result
	center(320,103,heading,GOLD,2)
	center(320,134,"FUSES %d/3   /   KILLS %d   /   %dS"%[state.cells,state.kills,int(state.time)])
	if mode!="SOLO":
		var msg = "SESSION LIVE  /  UDP 24771" if paused else "WAIT FOR HOST TO RESTART"
		if not paused and mode!="CLIENT": msg = "SQUAD SIZE  "+str(state.players.size())
		center(320,157,msg,DIM)
	else:
		center(320,157,"WORLD SEED "+str(state.seed),DIM)
	if paused or mode!="CLIENT":
		button(219,186,202,"RESUME" if paused else "NEW RUN")
	button(219,220,202,"MAIN MENU")
	center(320,260,mixer.summary(),DIM)

func _draw():
	buttons.clear()
	if state.is_empty():
		title_screen()
	else:
		update_camera(0.0)
		if spatial():
			draw_texture_rect_region(art.ridge,Rect2(0,0,640,216),Rect2(310,0,132,162))
			draw_texture(world3d.get_texture(),Vector2.ZERO)
			if view_mode==2: first_person_gun()
		else:
			ground()
		fx.sky(self)
		fx.action(self)
		hud()
		if screen=="play": fx.status(self)
		if screen=="build": build_mode()
		elif screen=="book": book()
		elif screen!="play": overlay()
	if elapsed<sound_notice:
		box(184,2,272,17,DARK)
		center(320,7,mixer.summary(),MINT)
	elif mixer.muted and screen=="play":
		label(17,90,"F8 MUTED",RED)

# The same layered pixel parts render on the character and in the inspection pane.
func weapon(at,g,dir,sz):
	draw_set_transform(at,dir.angle(),Vector2(sz,sz*(-1 if dir.x<0 else 1)))
	var l=Gear.FRAMES[g[0]][6]
	var base=Color(Gear.MAKERS[g[1]][4])
	var stripe=Color(Gear.TINT[g[2]])
	var h=3 if g[0] in [2,3,7] else 2
	box(1,-h-1,l-4,2*h+2,Color("080c15"))
	box(-3,-1,7,3,base.darkened(0.5))
	box(-4,-2,2,5,base)
	box(6,0,3,6,Color("62545a"))
	box(7,1,3,4,base.darkened(0.55))
	if g[0] in [0,1,6,7]: box(11,2,3,4,Color("7b7578"))
	box(3,-h,l-6,2*h,base.darkened(0.33))
	box(3,-h,l-6,1,base)
	box(l-4,-h+1,6,h*2-1,DARK)
	box(l-3,-h+1,4,1,Color("939598"))
	box(5,-1,4,1,stripe)
	if g[0]==6 or g[3]==7: box(l-3,2,5,2,base)
	if g[3]==0 or g[0]==4:
		box(5,-h-3,6,3,Color("585d66"))
		box(9,-h-2,2,1,stripe)
	if g[3]==1 or g[0]==7: draw_circle(Vector2(12,3),3,base)
	if g[3]==5 or g[3]==6: box(l,-2,4,4,stripe)
	if g[3]==3: box(l-4,-h-1,4,2*h+2,base)
	if g[3]==2 or g[3]==4: box(4,h,3,3,stripe)
	box(2,-1,2,2,Color(Gear.COLORS[g[4]]))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func creature(p,a,id):
	var k=a.kind
	var col=Color(Life.COLORS[k])
	var rect=Rect2(p-Vector2(12,28),Vector2(-24 if a.left else 24,30))
	if k<3:
		var aim=facing.get(str(id)+"life",Vector2.LEFT if a.left else Vector2.RIGHT)
		draw_person(p,wardrobe.resident(k,id,false),aim,Sprites.pose(state.time*.63,walking_until.get(str(id)+"life",0.)>state.time,id%17))
		box(p.x-25,p.y-48,50,11,PANEL)
		center(p.x,p.y-46,Life.NAMES[k],col)
	elif k<5:
		rect.position.x-=7
		rect.size.x=-38 if a.left else 38
		draw_texture_rect(art.deer if k==3 else art.boar,rect,false,Color(1.8,1.2,1.3) if a.hit>0 else Color.WHITE)
	else:
		box(p.x-9,p.y-8,18,9,DARK)
		box(p.x-7,p.y-14,14,8,col)
		box(p.x-3,p.y-18,6,8,DARK)
	if a.hit>0: box(p.x-7,p.y-29,15,2,RED)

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
	weapon(Vector2(x+29,y+65),g,Vector2.RIGHT,5)
	label(x,y+104,"DMG %.2f X%d	%.1f/S	MAG %d"%[stat[0],stat[4],1./stat[1],stat[2]],IVORY)
	label(x,y+124,Gear.ELEMENTS[g[2]]+" / "+Gear.EFFECT[g[2]],Color(Gear.TINT[g[2]]))
	label(x,y+143,Gear.MODS[g[3]]+" / "+Gear.MOD_INFO[g[3]],DIM)

func atlas(p):
	box(66,85,196,196,Color("2c4142"))
	for c in map.terrain:
		var k=map.terrain[c]
		var x=66+c.x*4
		var y=85+c.y*4
		if k in [3,4]: box(x,y,4,4,Color("aa775b"))
		if map.blocked.has(c): box(x,y,4,4,Color("152932"))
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
	label(282,90,"LIVE DISTRICT",GOLD,2)
	label(282,118,"WARDENS  /  TRADE A CROP FOR 60 ROUNDS",Color(Life.COLORS[0]))
	label(282,133,"GROWERS  /  1 SCRAP FOR FOOD   X"+str(state.food),MINT)
	label(282,148,"RAIDERS  /  CACHES STOLEN "+str(state.stolen),RED)
	label(282,170,"GOLD FUSE   /   PURPLE GUN   /   WHITE TEAM",IVORY)
	label(282,189,"RADIO LOG",GOLD)
	for i in state.feed.size(): label(282,204+13*i,state.feed[i],DIM)

func book():
	var p=state.players[local_id]
	box(0,0,640,360,Color("090b18a8"))
	box(49,18,542,324,Color("121625fc"))
	box(49,18,542,2,GOLD)
	label(64,30,"FIELD KIT",IVORY,2)
	label(224,32,"LV %d   XP %d/%d   ARMOR %d   /   "%[p.lv,p.xp,25+p.lv*5,p.armor]+("PAUSED" if mode=="SOLO" else "LIVE"),GOLD)
	label(564,32,"[X]",IVORY)
	for i in 5:
		box(58+i*105,51,103,23,GOLD if book_tab==i else Color("333448"))
		center(109+i*105,59,["1  BUILD","2  ARMORY","3  WORKBENCH","4  DISTRICT","5  WARDROBE"][i],DARK if book_tab==i else IVORY)
	var hint=""
	match book_tab:
		0:
			var titles=["JOB   / "+Gear.JOBS[p.job],"TRAIT / "+Gear.TALENTS[p.trait],"SKILL / "+Gear.SKILLS[p.skill]]
			var desc=[Gear.JOB_INFO[p.job],Gear.TALENT_INFO[p.trait],Gear.SKILL_INFO[p.skill]]
			for i in 3:
				book_row(65,89+i*57,230,titles[i],GOLD,25)
				label(69,121+i*57,desc[i],DIM)
			inspect_gun(315,93,p,p.gun)
			label(68,264,"F TO USE SKILL   /   18S COOLDOWN",MINT)
			label(315,264,"EQUIPPED",MINT)
			hint="CLICK TO CYCLE   /   F SKILL   /   X HARVEST   /   B BUILD   /   F5 SOLO SAVE"
		1:
			box(65,79,225,18,Color("484051") if editing_search else Color("32354a"))
			var query=search_text+"_" if editing_search else (p.search if p.search!="" else "/ SEARCH WEAPONS")
			label(71,85,query,GOLD if editing_search else IVORY)
			label(268,85,"[X]",DIM)
			label(66,284,"%d STACKS / %d STORED"%[p.found,p.total],DIM)
			if p.stock.is_empty():
				center(177,165,"NO MATCHES" if p.search!="" else "NO SPARE WEAPONS",GOLD)
			selected=clampi(selected,0,maxi(0,p.stock.size()-1))
			for i in p.stock.size():
				var g=p.stock[i][0]
				var name_text=Gear.title(g)+" L"+str(g[5])+"  X"+str(p.stock[i][1])
				book_row(65,100+20*i,225,name_text,Color(Gear.COLORS[g[4]]),20)
			box(65,263,225,18,Color("292e40"))
			center(178,269,"<   PAGE %d / %d   >"%[p.page+1,p.pages],IVORY)
			inspect_gun(313,92,p,p.gun if p.stock.is_empty() else p.stock[selected][0])
			label(313,281,"USING "+Gear.title(p.gun),DIM)
			if not p.stock.is_empty():
				var st=Gear.stats(p,p.stock[selected][0])
				var change=st[0]*st[4]/st[1]-p.stats[0]*p.stats[4]/p.stats[1]
				label(313,263,"BURST DPS %+.1f  /  MAG %+d"%[change,st[2]-p.stats[2]],MINT if change>=0 else RED)
			hint="CLICK EQUIP / RIGHT CLICK SCRAP / WHEEL PAGE / DEL CLEAR SEARCH"
			if editing_search: hint="ENTER SEARCH / ESC CANCEL / TRY RARE FROST OR LUNA"
		2:
			for i in Gear.RECIPES.size():
				var cost=Gear.cost(p,i)
				var ok=true
				for j in cost.size():
					if cost[j]>p.bag[j]: ok=false
				book_row(65,83+i*17,196,Gear.RECIPES[i][0],IVORY if ok else Color("838596"),17)
			var recipe=Gear.RECIPES[selected]
			label(281,91,recipe[0],IVORY,2)
			label(281,117,recipe[2],DIM)
			label(281,141,"MATERIAL	  NEED	   OWNED",GOLD)
			var needs=Gear.cost(p,selected)
			for i in 5:
				label(281,157+15*i,Gear.MATERIALS[i])
				label(365,157+15*i,str(needs[i]))
				label(431,157+15*i,str(p.bag[i]),MINT if p.bag[i]>=needs[i] else RED)
			label(281,241,"E HARVEST / G AT FIRE TO DEFEND",DIM)
			label(281,261,Gear.title(p.gun)+" / "+Gear.ELEMENTS[p.gun[2]]+" / "+Gear.MODS[p.gun[3]],GOLD)
			hint="CLICK OR ENTER TO CRAFT   /   CROPS GROW DURING PLAY"
		4:
			style_page(p)
			hint="CHANGE WITH ARROWS   /   R PRESETS   /   F10 EXPORT PNG   /   P CLOSE"
		3:
			atlas(p)
			hint="GOLD ARROWS LEAD TO FUSES   /   GREEN LEADS TO THE RADIO"
	box(65,295,510,1,Color("49485c"))
	label(65,304,hint,DIM)
	if book_tab==4:
		label(65,322,status if elapsed<style_until and status!="" else "SHIFT + F1-F3   SAVE LOOK     /     F1-F3   LOAD LOOK",MINT)
	else:
		label(65,322,p.msg if p.notice>0 else "TAB  /  BACK TO FIELD",MINT)

func style_page(p):
	var texture=wardrobe.player(p,true)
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
	label(248,92,"PREVIEW",accent)
	# Large animated front and two additional angles, anchored on the same floor.
	var frame=Sprites.pose(elapsed*.7,true)
	for view in [1,2,0]:
		var x=[190,102,278][view]
		var size=160 if view==0 else 80
		var w=37 if view==0 else 21
		box(x-w,237,w*2,6,Color("111727"))
		draw_texture_rect_region(texture,Rect2(x-size/2,240-size*.925,size,size),Sprites.region(view,frame))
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
		label(419,y+6,choice,DARK if active else IVORY)
		label(546,y+6,"< >",DARK if active else GOLD)
		if i in [0,2,5,7]:
			var ramp={0:Looks.SKIN[style[0]],2:Looks.HAIR[style[2]],5:fabric,7:trim}[i]
			box(529,y+5,10,10,DARK)
			box(530,y+6,8,8,Looks.dye(ramp,2))
	book_row(326,272,249,"SHUFFLE    /    RIGHT CLICK TO RESET",MINT,19)

func draw_build(p,a):
	var x=p.x-16
	var y=p.y-16
	var k=a[0]
	var t=Forest.TOOLS[k]
	if k in [0,1,7]:
		var surface=["98603e","72747b","796243"][0 if k==0 else (1 if k==1 else 2)]
		var base=Color(surface)
		box(x,y-12,32,43,DARK)
		for j in 5:
			box(x+1,y-11+j*8,30,7,base if j<2 else base.darkened(0.23))
			box(x+1,y-11+j*8,30,1,base.lightened(0.25))
			if k==1: box(x+9+j%2*13,y-11+j*8,2,7,DARK)
		if k==0:
			for i in [3,24]:
				box(x+i,y-10,5,38,Color("634330"))
				box(x+i,y-10,1,38,Color("daa060"))
				box(x+i+1,y+20,2,2,IVORY)
		if k==7:
			box(x,y-12,32,16,Color("577048"))
			for i in 15: box(x+(i*7)%30,y-12+(i*23)%16,3,1,Color("899356"))
	if k in [2,10]:
		if k==2:
			box(x,y,32,24,DARK)
			for i in 6: box(x+1+i*5,y+1,4,22,Color("ab6842"))
			draw_line(Vector2(x+3,y+2),Vector2(x+28,y+21),Color("f5b966"),3)
		for i in [0,27]:
			box(x+i,y-5,5,32,Color("493233"))
			box(x+i,y-6,5,5,GOLD)
	if k in [6,9]:
		box(x,y,32,32,Color("215367"))
		for i in 9:
			box(x+posmod(int(elapsed*4)+i*11,26),y+(i*19)%32,6,1,Color("528d99"))
	if k in [3,9]:
		box(x,y,32,32,Color("492e2d"))
		for i in 5:
			box(x+1,y+1+i*6,30,5,Color("946345"))
			box(x+2,y+1+i*6,28,1,Color("cd8b52"))
			box(x+4,y+3+i*6,2,2,DARK)
			box(x+26,y+3+i*6,2,2,DARK)
	if k in [5,8]:
		box(x,y,32,32,Color("73503e"))
		if k==5:
			for i in 5: box(x+1,y+3+i*6,30,4,Color("432d30"))
		else:
			for i in 25: box(x+(i*23)%30,y+(i*17)%30,3,2,Color("916149"))
	if k==4:
		draw_circle(p,45,Color("ff9a4225"))
		for i in 9:
			var q=p+Vector2.from_angle(i*TAU/9)*11
			box(q.x-3,q.y-3,6,6,Color("727178"))
		for i in 6:
			var h=11+sin(elapsed*9+i*3)*6
			box(p.x+i*3-8,p.y-h,3,h,RED)
			box(p.x+i*3-8,p.y-h/2,3,h/2,GOLD)
	if a[1]<t[4]: box(x+3,y-16,26*a[1]/t[4],2,RED)

func build_mode():
	var p=state.players[local_id]
	var tool=Forest.TOOLS[tool_index]
	var c=map.cell(get_local_mouse_position()+camera)
	var q=map.pos(c)-camera
	var ok=map.pos(c).distance_to(p.pos)<=137 and map.terrain.has(c)
	var color=MINT if ok else RED
	draw_arc(p.pos-camera,137,0,TAU,64,Color("def8da77"))
	draw_rect(Rect2(q-Vector2(16,16),Vector2(32,32)),Color(color,0.25))
	draw_rect(Rect2(q-Vector2(16,16),Vector2(32,32)),color,false,2)
	var m=get_local_mouse_position()
	box(m.x-4,m.y-1,9,2,IVORY)
	box(m.x-1,m.y-4,2,9,IVORY)
	box(0,288,640,72,DARK)
	label(17,297,"BUILD   /   "+tool[0],GOLD,2)
	label(332,298,"WOOD %d/%d   STONE %d/%d   SCRAP %d/%d"%[p.bag[5],tool[1],p.bag[6],tool[2],p.bag[0],tool[3]],IVORY)
	label(17,320,"1-0 OR WHEEL SELECT   /   LMB PLACE   /   RMB HARVEST OR REMOVE   /   B EXIT",DIM)
	var notes=["BARRICADE A ROUTE","FORTIFY A WALL","E OPENS AND CLOSES","LAY A WOOD FLOOR","HEAL HERE / G TO DEFEND","SOW HERE FOR DOUBLE GROWTH","BLOCK MOVEMENT WITH WATER","BUILD A RAISED BARRIER","LEVEL A BANK OR FILL A POND","SPAN WATER WITH PLANKS"]
	label(17,340,"[%d] "%[(tool_index+1)%10]+notes[tool_index],MINT)
	if p.notice>0: label(333,340,p.msg,GOLD)

func first_person_gun():
	var p=state.players[local_id]
	var g=p.gun
	var dx=roundf(sin(elapsed*11)*4) if p.moving else 0.
	var kick=clampf(p.delay/maxf(.09,p.stats[1]),0.,1.)
	var dy=roundf(6*kick+absf(dx)+42*minf(1.,p.reload*3))
	draw_set_transform(Vector2(dx,dy),0,Vector2.ONE)
	var finish=Color(Gear.MAKERS[g[1]][4])
	var element=Color(Gear.TINT[g[2]])
	var w=17 if g[0] in [2,3,7] else 12
	var h=Gear.FRAMES[g[0]][6]
	for i in 32:
		var x=364+3*i
		var y=235+4*i-h
		var r=w+i*1.4
		box(x-r,y,2*r,7,DARK)
		box(x-r+4,y,1.35*r,6,finish.darkened(0.5))
		box(x-r+4,y,6,5,finish)
		box(x+r*0.42,y,3,4,element)
	box(357,225-h,12,13,DARK)
	box(361,226-h,4,5,element)
	box(376,251,57,37,DARK)
	box(381,256,46,19,Color("494659"))
	box(388,260,31,6,element)
	box(398,279,13,5,Color(Gear.COLORS[g[4]]))
	for j in 6:
		box(331-j*3,278+j*10,43,11,DARK)
		box(335-j*3,278+j*10,29,8,Looks.dye(Looks.SKIN[p.style[0]],1))
	box(287,329,79,36,Looks.dye(Looks.COAT[p.style[5]],1))
	box(435,311,70,51,DARK)
	box(441,318,51,43,Looks.dye(Looks.COAT[p.style[5]],0))
	box(296,331,65,6,Looks.dye(Looks.TRIM[p.style[7]],2))
	box(444,320,45,5,Looks.dye(Looks.TRIM[p.style[7]],1))
	if p.delay>p.stats[1]*0.72 and p.swing<=0:
		box(344,205-h,32,17,GOLD)
		box(353,197-h,13,30,IVORY)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
