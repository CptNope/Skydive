extends RefCounted
# Everything around the edges of the screen during a run, drawn with large text.
# It says less than the small version: only what helps in the next few seconds.
# The rest is in the field kit and the pause menu.
const Settings=preload("res://scripts/settings.gd")
const Gear=preload("res://scripts/gear.gd")
const Life=preload("res://scripts/life.gd")
const Contracts=preload("res://scripts/contracts.gd")
const Cases=preload("res://scripts/cases.gd")
const Standing=preload("res://scripts/standing.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Beacon=preload("res://scripts/beacon.gd")
const Truck=preload("res://scripts/truck.gd")
const Forest=preload("res://scripts/forest.gd")
const LEFT=8
const RIGHT=632
const NOTES=72        # Announcements start here, below the goal.
const SHORT={"BACKSPACE":"BKSP","PAGEDOWN":"PGDN","PAGEUP":"PGUP","CAPSLOCK":"CAPS","SCROLLLOCK":"SCRL","NUMLOCK":"NUM","INSERT":"INS","DELETE":"DEL"}
const FIRE=Color("ff8749")

static func text(g,x,y,s,color):
	g.label(x,y,s,color,2,1)

static func wide(s):
	return s.length()*12

# A panel just wide enough for one line, against the left or right edge.
static func tag(g,y,s,color,right=false):
	var w=wide(s)+7
	var x=RIGHT-w if right else LEFT
	g.box(x,y,w,20,g.PANEL)
	text(g,x+4,y+3,s,color)
	return Rect2(x,y,w,20)

# Long key names would push everything else aside.
static func short(key):
	return SHORT.get(key,key.left(5))

static func button(g,code,usual):
	return g.pads.label(usual) if g.pads.device else short(g.prefs.label_of(code))

static func draw(g,p):
	health(g,p)
	if g.state.event.is_empty() or g.screen!="play": goal(g)
	g.district(p)
	# The building tools cover everything below.
	if g.screen=="build": return
	if g.pads.device==2:
		# Thumbs cover the lower corners, and the buttons show the rest.
		var rounds="%02d/%03d"%[p.clip,p.reserve]
		g.box(119,330,81,20,g.PANEL)
		text(g,123,333,rounds,g.GOLD if p.clip>0 else g.RED)
		return
	weapon(g,p)
	var ready=p.cooldown<=0
	tag(g,302,button(g,KEY_F,JOY_BUTTON_Y)+" "+(Gear.SKILLS[p.skill] if ready else "%dS"%ceili(p.cooldown)),g.MINT if ready else g.DIM)
	tag(g,330,button(g,KEY_TAB,JOY_BUTTON_BACK)+" KIT",g.IVORY,true)
	tag(g,308,button(g,KEY_B,JOY_BUTTON_DPAD_RIGHT)+" BUILD",g.IVORY,true)
	if g.room_code!="": tag(g,286,"ROOM "+g.room_code,g.GOLD,true)

static func health(g,p):
	var touch=g.pads.device==2
	g.box(LEFT,8,190,70 if touch else 89,g.PANEL)
	g.box(12,12,100,15,Color("493445"))
	g.box(12,12,p.hp,15,g.RED)
	g.box(12,30,100,4,Color("2f4040"))
	g.box(12,30,p.energy,4,g.MINT)
	text(g,118,13,str(p.hp),g.IVORY if p.hp>28 else g.RED)
	if p.armor>0: text(g,118+wide(str(p.hp)),13,"+%d"%p.armor,g.MINT)
	var heal="" if touch else button(g,KEY_Q,JOY_BUTTON_LEFT_SHOULDER)+" "
	text(g,12,39,heal+"HEAL X%d"%p.kits,g.IVORY if p.kits>0 else g.DIM)
	text(g,12,58,"L%d "%p.lv+Gear.JOBS[p.job],g.PALETTE[p.slot] if g.state.players.size()>1 else g.GOLD)
	g.box(12,75,180*p.xp/(25.+5*p.lv),2,g.GOLD)
	if not touch: text(g,12,80,button(g,KEY_V,JOY_BUTTON_DPAD_LEFT)+" CAMERA",g.DIM)

static func goal(g):
	var s=g.state
	var words="FIND FUSES  %d/3"%s.cells
	if s.cells==3: words="FIX THE RADIO"
	if s.hold>=0: words="SURVIVE  %02dS"%ceili(s.hold) if s.hold>0 else "GET TO THE RADIO"
	if s.lost>0: words="REPAIR A FUSE"
	if g.map.scars.has(Forest.CENTER): words="REBUILD RADIO"
	var plan=Truck.words(s,s.players[g.local_id],true)
	if plan!="": words=plan
	g.box(221,8,198,42,g.PANEL)
	g.center(320,13,words,g.GOLD,2)
	var kills="%02d:%02d  %d "%[int(s.time/60),int(s.time)%60,s.kills]
	kills+="KILL" if s.kills==1 else "KILLS"
	if kills.length()>16: kills="%d KILLS"%s.kills
	g.center(320,32,kills,g.DIM,2)

static func weapon(g,p):
	var rounds="/%03d"%p.reserve
	var reload=button(g,KEY_R,JOY_BUTTON_X)
	g.box(LEFT,324,86+wide(rounds+reload),28,g.PANEL)
	g.weapon(Vector2(22,337),p.gun,Vector2.RIGHT,1)
	g.label(38,328,"%02d"%p.clip,g.GOLD if p.clip>0 else g.RED,3)
	text(g,76,335,rounds,g.IVORY)
	text(g,86+wide(rounds),335,reload,g.DIM)

# Drawn after the hud, during play only.
static func status(g,p,season):
	var s=g.state
	var e=s.event
	g.box(555,85,75,18,g.DARK)
	g.center(592,87,season,Color("75e3e5") if season=="NIGHT" else g.GOLD,2)
	if not e.is_empty(): siege(g,e)
	if e.is_empty() or e.windup<=0:
		if s.until>s.time: note(g,s.headline,g.GOLD)
	if g.pads.device==2: return
	var ready=p.recover<=0 and p.energy>=25
	tag(g,280,short(g.dodge_key())+" "+("DODGE" if ready else ("TIRED" if p.energy<25 else "%.1fS"%p.recover)),g.MINT if ready else g.RED)
	if not g.close_bags.is_empty() and p.hp>0:
		var bag=s.drops[g.close_bags[0]][2]
		var count=bag.size()/6
		tag(g,258,button(g,KEY_Z,JOY_BUTTON_DPAD_DOWN)+" %d "%count+("ITEM" if count==1 else "ITEMS"),Color(Gear.COLORS[Salvage.highest(bag)]))
	if g.mixer.muted: tag(g,236,"MUTED",g.RED)

static func siege(g,e):
	var s=g.state
	var hp=s.builds.get(e.cell,[4,0])[1]
	var boss=s.mobs.has(e.boss)
	g.box(221,8,198,42,g.PANEL)
	var words="WAVE %d/3  %dS"%[e.wave,maxi(0,ceili(e.expires-s.time))]
	if e.wave==0: words="WAVE 1 IN %dS"%maxi(0,ceili(e.when-s.time))
	if boss: words="CINDERHORN"
	g.center(320,13,words,g.GOLD if boss else g.IVORY,2)
	if boss:
		var a=s.mobs[e.boss]
		g.box(227,29,186.*a.hp/a.max_hp,3,g.RED)
	text(g,227,33,"FIRE",FIRE)
	g.box(281,35,132,10,Color("493445"))
	g.box(281,35,132.*hp/24,10,FIRE)
	g.marker(g.map.pos(e.cell),FIRE)

# Announcements stack downward so two at once can both be read.
static func note(g,words,color):
	var rows=Settings.wrap(words,18)
	g.big_note(words,g.note_y+rows.size()*19+6,color,18)
	g.note_y+=rows.size()*19+9

# The newest find, without the picture.
static func found(g,p):
	if not p.has("recent") or p.recent.is_empty() or p.hp==0: return
	var item=p.recent[-1]
	var worn=Gear.equipped(p,Gear.slot(item))==item
	var tint=Color(Gear.COLORS[item[4]])
	var rows=[[Gear.title(item).left(18),tint],["NOW WORN" if worn else "IN YOUR KIT",g.MINT]]
	var w=0
	for row in rows: w=maxi(w,wide(row[0])+12)
	g.box(630-w,106,w,43,g.PANEL)
	g.box(630-w,106,3,43,tint)
	for i in 2: text(g,630-w+8,110+i*19,rows[i][0],rows[i][1])

# Two at most. The district page has the rest.
static func jobs(g,p):
	var s=g.state
	var all=[]
	var case=Cases.of(s)
	if not case.is_empty():
		var seen=case.clues.filter(func(c):return c[2]).size()
		if seen>0 or p.pos.distance_to(g.map.pos(s.camps[case.victim].at))<=420.:
			all.append(["REPORT THE "+Cases.TITLES[case.by] if Cases.solved(case) else "FIND CLUES %d/3"%seen,g.GOLD])
	for k in 3:
		var job=Contracts.of(s,k)
		if job.is_empty() or (job.have==0 and p.pos.distance_to(g.map.pos(s.camps[k].at))>280.): continue
		all.append([Contracts.title(job)+" %d/%d"%[job.have,job.need],Color(Life.COLORS[k])])
	var y=81 if g.pads.device==2 else 100
	for row in all.slice(0,2):
		var rows=Settings.wrap(row[0],14)
		g.box(LEFT,y,190,rows.size()*19+5,g.PANEL)
		g.box(LEFT,y,3,rows.size()*19+5,row[1])
		for i in rows.size(): text(g,16,y+4+i*19,rows[i],g.IVORY)
		y+=rows.size()*19+8

static func build(g,p,hint=""):
	var tool=Forest.TOOLS[g.tool_index]
	var touch=g.pads.device==2
	g.box(0,288,640,72,g.DARK)
	text(g,8,294,tool[0],g.GOLD)
	# Only the materials it needs, against what you carry.
	var x=632
	for cost in [["SCRAP",0,3],["STONE",6,2],["WOOD",5,1]]:
		if tool[cost[2]]==0: continue
		var words="%s %d/%d"%[cost[0],p.bag[cost[1]],tool[cost[2]]]
		x-=wide(words)
		text(g,x,294,words,g.MINT if p.bag[cost[1]]>=tool[cost[2]] else g.RED)
		x-=24
	if touch: return
	var notes=["BARRICADE A ROUTE","FORTIFY A WALL","%s OPENS AND CLOSES"%("A" if g.pads.device else short(g.prefs.label_of(KEY_E))),"LAY A WOOD FLOOR","HEAL AND DEFEND HERE","GROW CROPS TWICE AS FAST","DIG A CHANNEL","BUILD A RAISED BARRIER","LEVEL A BANK OR FILL A CHANNEL","BRIDGE A CHANNEL","","WELL / GROUNDWATER","BARREL / COLLECTS RAIN"]
	text(g,8,316,p.msg.left(52) if p.notice>0 else (hint if hint!="" else notes[g.tool_index]),g.GOLD if p.notice>0 else g.IVORY)
	text(g,8,338,"LB RB SELECT  RT PLACE  LT REMOVE  B EXIT" if g.pads.device else "WHEEL SELECT  LEFT PLACE  RIGHT REMOVE  %s EXIT"%short(g.prefs.label_of(KEY_B)),g.DIM)
