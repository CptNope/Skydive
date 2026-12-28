extends RefCounted
# Controllers and touch screens. Both are turned into the same commands and menu
# keys that a keyboard and mouse produce, so the host never knows the difference.
# The device used last decides what the screen says.
const Room=preload("res://scripts/room.gd")
const Standing=preload("res://scripts/standing.gd")
enum {KEYS,PAD,TOUCH}
const DEAD=.24
const STICK=40.       # Radius of a touch stick.
const SPRINT=1.5      # Push this far past the ring to run.
const FIRE_AT=.38
const REACH=137.      # Building range, from Run.build().
const ASSIST=.24      # Half angle, in radians, of the help with aiming.
const HOLD={"use":8,"hit":32,"chop":128,"fire":1}
const TAP={"skill":64,"heal":16,"dodge":512}
const CROSS=[JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]
# Triggers are axes. These stand for them wherever a button is expected.
const LT=100
const RT=101
const PULL=.4
# Menu is missing because it always pauses, and always cancels.
const NAMES={JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",LT:"LT",RT:"RT",
	JOY_BUTTON_LEFT_STICK:"L3",JOY_BUTTON_RIGHT_STICK:"R3",JOY_BUTTON_BACK:"VIEW",
	JOY_BUTTON_DPAD_UP:"UP",JOY_BUTTON_DPAD_DOWN:"DOWN",JOY_BUTTON_DPAD_LEFT:"LEFT",JOY_BUTTON_DPAD_RIGHT:"RIGHT"}

var device=KEYS
var axes={}
var held={}
var fingers={}
var running=false
var facing=Vector2.RIGHT  # World direction of the last aim or step.
var aimed=-9.
var firing=false
var pointer=Vector2(320,180)
var reach=Vector2(48,0)   # Building cursor, relative to the survivor.
var removing=false
var faking=false
var nav=0
var nav_at=0.
var letter=0
var on_letters=true
var last_screen=""
var touched_at=-9.
var load_until=-9.
var assist=true
var buttons={}         # From each action's usual button to the chosen one. Shared with settings.

func use(g,kind):
	if device==kind: return
	device=kind
	release()
	g.update_mouse()

func release():
	axes.clear()
	held.clear()
	fingers.clear()
	running=false
	firing=false
	nav=0

# Returns true when the event is finished with.
func handle(g,event):
	if faking: return false
	if event is InputEventJoypadButton:
		use(g,PAD)
		if event.pressed: button(g,event.button_index)
		else: held.erase(event.button_index)
		return true
	if event is InputEventJoypadMotion:
		if absf(event.axis_value)>.5: use(g,PAD)
		if device==PAD: move_axis(g,event.axis,event.axis_value)
		return true
	if event is InputEventScreenTouch:
		use(g,TOUCH)
		touched_at=g.elapsed
		if event.pressed: finger_down(g,event.index,event.position)
		else: finger_up(g,event.index)
		return true
	if event is InputEventScreenDrag:
		touched_at=g.elapsed
		finger_move(g,event.index,event.position,event.relative)
		return true
	if event is InputEventMouse:
		# Some browsers repeat a tap as a mouse click.
		if g.elapsed-touched_at<1.: return true
		if event is InputEventMouseMotion and event.relative.length()<2.: return device!=KEYS
		use(g,KEYS)
	elif event is InputEventKey and event.pressed: use(g,KEYS)
	return false

func key(g,code,unicode=0):
	var e=InputEventKey.new()
	e.keycode=code
	e.unicode=unicode
	e.pressed=true
	faking=true
	g._input(e)
	faking=false

func click(g,at,button=MOUSE_BUTTON_LEFT):
	faking=true
	var move=InputEventMouseMotion.new()
	move.position=at
	g._input(move)
	var e=InputEventMouseButton.new()
	e.position=at
	e.button_index=button
	e.pressed=true
	g._input(e)
	faking=false
	# There is no keyboard to type with.
	g.editing_name=false
	g.editing_search=false

# ---- Controller ----

# The usual button of whatever the pressed one does now. Menus never ask.
func action(b):
	for usual in buttons:
		if buttons[usual]==b: return usual
	return -1 if buttons.has(b) else b

func holding(usual):
	return held.has(buttons.get(usual,usual))

func button(g,b):
	if g.screen=="pads" and g.binding>=0: g.bind_button(b)
	else: press(g,b)

func press(g,b):
	var screen=g.screen
	if screen in ["play","build"]: held[b]=true
	act(g,b)
	# The button that opened a page must be pressed again to do anything there.
	if screen!=g.screen: held.erase(b)
	elif b in CROSS: held[b]=true

func act(g,b):
	match g.screen:
		"play":
			match action(b):
				RT: g.buffered|=1
				LT: g.buffered|=32
				JOY_BUTTON_A: g.buffered|=8
				JOY_BUTTON_B: g.buffered|=512
				JOY_BUTTON_X: load_until=g.elapsed+.5
				JOY_BUTTON_Y: g.buffered|=64
				JOY_BUTTON_LEFT_SHOULDER: g.buffered|=16
				JOY_BUTTON_RIGHT_SHOULDER: g.buffered|=128
				JOY_BUTTON_LEFT_STICK: running=not running
				JOY_BUTTON_DPAD_UP: g.buffered|=256
				JOY_BUTTON_DPAD_DOWN: g.open_fallen()
				JOY_BUTTON_DPAD_LEFT: key(g,KEY_V)
				JOY_BUTTON_DPAD_RIGHT: key(g,KEY_B)
				JOY_BUTTON_BACK: open_kit(g)
				JOY_BUTTON_START: key(g,KEY_ESCAPE)
		"build":
			match b:
				JOY_BUTTON_A: g.buffered|=8
				JOY_BUTTON_LEFT_SHOULDER: g.cycle_tool(-1)
				JOY_BUTTON_RIGHT_SHOULDER: g.cycle_tool(1)
				JOY_BUTTON_LEFT_STICK: running=not running
				JOY_BUTTON_B,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_START: key(g,KEY_B)
				RT,LT: pass
				_: if action(b)==JOY_BUTTON_DPAD_RIGHT: key(g,KEY_B)
		"book":
			match b:
				JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
					var step=1 if b==JOY_BUTTON_RIGHT_SHOULDER else -1
					if g.book_tab==6: g.another_bag(step)
					else: g.open_book(posmod(g.book_tab+step,6))
				JOY_BUTTON_A: key(g,KEY_V if g.book_tab==3 else KEY_ENTER)
				JOY_BUTTON_X: key(g,KEY_R if g.book_tab==4 else KEY_X)
				JOY_BUTTON_Y: key(g,{6:KEY_E,1:KEY_F}.get(g.book_tab,KEY_T))
				JOY_BUTTON_B,JOY_BUTTON_START,JOY_BUTTON_BACK: key(g,KEY_ESCAPE)
		"watch":
			match b:
				JOY_BUTTON_A,JOY_BUTTON_X: key(g,KEY_Z)
				JOY_BUTTON_B,JOY_BUTTON_START,JOY_BUTTON_BACK: key(g,KEY_ESCAPE)
		_:
			match b:
				JOY_BUTTON_A:
					if g.screen=="join" and on_letters: type(g)
					else: key(g,KEY_ENTER)
				JOY_BUTTON_X:
					if g.screen=="join": key(g,KEY_BACKSPACE)
				JOY_BUTTON_START:
					if g.screen=="join": g.selected=0
					key(g,KEY_ENTER if g.screen=="join" else KEY_ESCAPE)
				JOY_BUTTON_B: key(g,KEY_ESCAPE)

func open_kit(g):
	g.open_book(g.book_tab if g.book_tab<6 else 0)

func move_axis(g,axis,value):
	var before=axes.get(axis,0.)
	axes[axis]=value
	if axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		var b=LT if axis==JOY_AXIS_TRIGGER_LEFT else RT
		if value<=PULL: held.erase(b)
		elif before<=PULL and g.screen in ["play","build","pads"]: button(g,b)
	if g.screen=="book" and g.book_tab==1 and axis==JOY_AXIS_TRIGGER_RIGHT and before<=.5 and value>.5: key(g,KEY_G)
	if g.screen=="book" and g.book_tab==5 and before<=.5 and value>.5:
		if axis==JOY_AXIS_TRIGGER_LEFT: key(g,KEY_Y)
		if axis==JOY_AXIS_TRIGGER_RIGHT: key(g,KEY_U)

func stick(x,y):
	var v=Vector2(axes.get(x,0.),axes.get(y,0.))
	if v.length()<=DEAD: return Vector2.ZERO
	return v.normalized()*minf(1.,(v.length()-DEAD)/(.95-DEAD))

func type(g):
	key(g,0,Room.LETTERS.unicode_at(letter))
	if g.address.length()==5:
		on_letters=false
		g.selected=0

# Menu movement with the pad or left stick, repeating while held.
func steer_menu(g):
	var v=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	var way=0
	if held.has(JOY_BUTTON_DPAD_UP) or v.y<-.6: way=KEY_UP
	elif held.has(JOY_BUTTON_DPAD_DOWN) or v.y>.6: way=KEY_DOWN
	elif held.has(JOY_BUTTON_DPAD_LEFT) or v.x<-.6: way=KEY_LEFT
	elif held.has(JOY_BUTTON_DPAD_RIGHT) or v.x>.6: way=KEY_RIGHT
	if way==0:
		nav=0
		return
	if way==nav and g.elapsed<nav_at: return
	nav_at=g.elapsed+(.36 if way!=nav else .11)
	nav=way
	if g.screen!="join":
		key(g,way)
		return
	if not on_letters:
		if way==KEY_UP and g.selected==0: on_letters=true
		else: key(g,way)
		return
	match way:
		KEY_LEFT: letter=posmod(letter-1,24)
		KEY_RIGHT: letter=(letter+1)%24
		KEY_UP: letter=posmod(letter-8,24)
		KEY_DOWN:
			if letter>=16:
				on_letters=false
				g.selected=0
			else: letter+=8

# ---- Touch ----

static func big_buttons(g):
	var all=[["use",Vector2(446,290),18],["hit",Vector2(487,306),17],["load",Vector2(479,256),16],["skill",Vector2(500,210),17],
		["heal",Vector2(547,188),17],["dodge",Vector2(598,204),18],["chop",Vector2(616,330),16]]
	if g.view_mode>=2: all.append(["fire",Vector2(436,236),20])
	return all

static func small_buttons(g):
	if g.prefs.large:
		var wide=[["PAUSE",Rect2(485,8,64,26)],["KIT",Rect2(485,37,64,26)],["BUILD",Rect2(485,66,64,26)],["VIEW",Rect2(425,8,57,26)]]
		if not g.close_bags.is_empty(): wide.append(["LOOK",Rect2(425,37,57,26)])
		return wide
	var all=[["PAUSE",Rect2(505,10,44,24)],["KIT",Rect2(505,37,44,24)],["BUILD",Rect2(505,64,44,24)],["VIEW",Rect2(455,10,44,24)]]
	if not g.close_bags.is_empty(): all.append(["LOOK",Rect2(455,37,44,24)])
	return all

const RING=Vector2(556,266)

static func letter_rect(i,big=false):
	if big: return Rect2(8+(i%8)*78,90+(i/8)*50,76,47)
	return Rect2(47+(i%8)*28,152+(i/8)*24,27,23)

static func tool_rect(i):
	return Rect2(6+i*39,314,37,42)

const MODE=Rect2(472,314,80,42)
const DONE=Rect2(556,314,76,42)

func finger_down(g,id,at):
	var f={"part":"menu","from":at,"at":at,"since":g.elapsed,"far":0.}
	fingers[id]=f
	match g.screen:
		"play": f.part=play_part(g,at)
		"build":
			f.part="none"
			if DONE.has_point(at): key(g,KEY_B)
			elif MODE.has_point(at): removing=not removing
			elif at.y>=310:
				for i in g.Forest.PLACEABLE.size():
					if tool_rect(i).has_point(at): g.tool_index=g.Forest.PLACEABLE[i]
			elif at.y<288:
				# The stick starts near the lower left corner. Anywhere else is a tile.
				if at.x<150 and at.y>170: f.part="move"
				else:
					f.part="tile"
					pointer=at
		"join":
			if f.part=="menu":
				for i in 24:
					if letter_rect(i,g.prefs.large).has_point(at):
						letter=i
						f.part="none"
						type(g)
				if (Rect2(8,40,624,42) if g.prefs.large else Rect2(47,119,226,27)).has_point(at):
					f.part="none"
					key(g,KEY_BACKSPACE)
	if f.part=="menu":
		faking=true
		var move=InputEventMouseMotion.new()
		move.position=at
		g._input(move)
		faking=false

func play_part(g,at):
	for b in small_buttons(g):
		if not b[1].grow(3).has_point(at): continue
		match b[0]:
			"PAUSE": key(g,KEY_ESCAPE)
			"KIT": open_kit(g)
			"BUILD": key(g,KEY_B)
			"VIEW": key(g,KEY_V)
			"LOOK": g.open_fallen()
		return "none"
	if Rect2(555,10,75,89).has_point(at):
		g.open_book(3)
		return "none"
	var best="move" if at.x<300 else "aim"
	if g.prompt_rect.has_point(at) and g.prompt(g.state.players[g.local_id])!="": best="use"
	var near=INF
	for b in big_buttons(g):
		var d=at.distance_to(b[1])
		if d<=b[2]+7 and d<near:
			near=d
			best=b[0]
	if TAP.has(best): g.buffered|=TAP[best]
	if best=="load": load_until=g.elapsed+.5
	if HOLD.has(best): g.buffered|=HOLD[best]
	if best=="use" and g.prompt(g.state.players[g.local_id]).begins_with("[G]"): g.buffered|=256
	return best

func finger_move(g,id,at,relative):
	if not fingers.has(id): return
	var f=fingers[id]
	f.far=maxf(f.far,f.from.distance_to(at))
	f.at=at
	match f.part:
		"move","aim":
			# The stick follows a thumb that wanders off.
			var limit=STICK*(SPRINT+.25)
			var pull=at-f.from
			if pull.length()>limit: f.from=at-pull.normalized()*limit
			if f.part=="aim" and g.screen=="play" and g.view_mode>=2: g.look=g.look.rotated(relative.x*.011).normalized()
		"tile": pointer=at

func finger_up(g,id):
	if not fingers.has(id): return
	var f=fingers[id]
	fingers.erase(id)
	if f.part!="menu": return
	if f.far>34. and absf(f.at.y-f.from.y)>30.:
		click(g,f.from,MOUSE_BUTTON_WHEEL_DOWN if f.at.y<f.from.y else MOUSE_BUTTON_WHEEL_UP)
		return
	if f.far>16.: return
	if g.screen=="watch" and not Rect2(570,0,70,44).has_point(f.at):
		key(g,KEY_LEFT if f.at.x<213 else (KEY_RIGHT if f.at.x>426 else KEY_Z))
	else: click(g,f.at)

func finger(part):
	for f in fingers.values():
		if f.part==part: return f
	return null

func touch_stick(part):
	var f=finger(part)
	return Vector2.ZERO if f==null else (f.at-f.from)/STICK

# ---- Every frame ----

func tick(g):
	if g.screen!=last_screen:
		# A button or finger held through a screen change must be pressed again.
		last_screen=g.screen
		held.clear()
		fingers.clear()
		on_letters=true
		reach=Vector2(48,0)
		nav=KEY_ENTER
		nav_at=g.elapsed+.2
	if device==PAD and g.screen not in ["play","build"]:
		steer_menu(g)
		if g.screen=="join" and on_letters: g.selected=-1
	if device==TOUCH:
		for f in fingers.values():
			# Hold a finger still for the second action, such as scrapping a gun.
			if f.part=="menu" and f.far<10. and g.elapsed-f.since>.5:
				f.part="none"
				click(g,f.at,MOUSE_BUTTON_RIGHT)
				break

# 0 nothing, 1 place, 2 remove.
func building():
	if device==PAD:
		if held.has(RT): return 1
		return 2 if held.has(LT) else 0
	if device==TOUCH and finger("tile")!=null: return 2 if removing else 1
	return 0

static func to_world(v,view):
	return Vector2(v.x,v.y/.632).rotated(-PI/4) if view==1 else v

static func to_screen(v,view):
	if view!=1: return v
	v=v.rotated(PI/4)
	return Vector2(v.x,v.y*.632)

func command(g):
	var p=g.state.players[g.local_id]
	var view=g.view_mode if g.screen=="play" else 0
	var motion=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y) if device==PAD else touch_stick("move")
	var turn=stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y) if device==PAD else touch_stick("aim")
	var flags=g.buffered
	g.buffered=0
	# A tap between two shots would otherwise be lost.
	if g.elapsed<load_until: flags|=4
	if device==PAD:
		if motion.length()<.3: running=false
		if running: flags|=2
		if g.screen=="build" and held.has(JOY_BUTTON_A): flags|=8
		if g.screen=="play":
			if holding(JOY_BUTTON_A): flags|=8
			if holding(JOY_BUTTON_RIGHT_SHOULDER): flags|=128
			if holding(RT): flags|=1
			if holding(LT): flags|=32
	else:
		if motion.length()>SPRINT: flags|=2
		if motion.length()<.2: motion=Vector2.ZERO
		for part in HOLD:
			if finger(part)!=null: flags|=HOLD[part]
	motion=motion.limit_length()
	var base=p.pos-g.camera-Vector2(0,12) if view!=1 else Vector2(320,176)
	if g.screen=="build":
		if device==PAD: reach=(reach+turn*4.).limit_length(REACH)
		if device==PAD: pointer=p.pos-g.camera+reach
		var toward=(pointer-base).normalized()
		return [motion,toward if toward!=Vector2.ZERO else Vector2.RIGHT,flags]
	if view>=2:
		if device==PAD: g.look=g.look.rotated(turn.x*absf(turn.x)*.062).normalized()
		facing=g.look
		if device==TOUCH and target(g,p,.07)!=null: flags|=1
		return [motion.rotated(g.look.angle()+PI/2),g.look,flags]
	if view==1: motion=motion.rotated(-PI/4)
	if turn.length()>.3:
		facing=to_world(turn,view).normalized()
		aimed=g.elapsed
		if device==TOUCH and turn.length()>FIRE_AT: flags|=1
	elif motion!=Vector2.ZERO and g.elapsed-aimed>.7: facing=motion.normalized()
	firing=flags&1!=0
	var aim=facing
	if flags&33 and assist:
		var foe=target(g,p,ASSIST)
		if foe!=null: aim=p.pos.direction_to(foe)
	pointer=base+to_screen(aim,view)*76.
	return [motion,aim,flags]

# The hostile closest to the line of fire, if the shot is clear.
func target(g,p,spread):
	var best=null
	var least=spread
	var distance=p.stats[3]
	for group in ["mobs","life"]:
		for id in g.state[group]:
			var a=g.state[group][id]
			if group=="life" and not Standing.hostile(g.state,a.kind): continue
			var d=p.pos.distance_to(a.pos)
			if d>distance or d<1.: continue
			var off=absf(facing.angle_to(p.pos.direction_to(a.pos)))
			if off<least and g.map.trace(p.pos,p.pos.direction_to(a.pos),d)>=d:
				least=off
				best=a.pos
	return best

# ---- Words ----

# Buttons in {braces} are the usual ones and become the player's own. {+LEFT} says
# where to find it. Buttons without braces belong to menus and building.
func label(usual):
	return NAMES[buttons.get(usual,usual)]

func place(usual):
	var chosen=buttons.get(usual,usual)
	return ("D-PAD " if chosen in CROSS else "")+NAMES[chosen]

func fill(text):
	if not "{" in text: return text
	for usual in NAMES:
		text=text.replace("{%s}"%NAMES[usual],label(usual))
		var usual_run=usual==JOY_BUTTON_LEFT_STICK and buttons.get(usual,usual)==usual
		text=text.replace("{+%s}"%NAMES[usual],"CLICK IT" if usual_run else place(usual))
	return text

const SAY=[[],
	[["HOLD E ","HOLD {A} "],["[E]","[{A}]"],["[Z]","[{DOWN}]"],["[G]","[{UP}]"],["SPACE TO","{LT} TO"],["[Q]","[{LB}]"],["[F]","[{Y}]"],["V /","{LEFT} /"]],
	[["HOLD E ","HOLD USE "],["[E]","[USE]"],[" / [Z] LOOK",""],["[G]","[USE]"],["SPACE TO STRIKE","USE HIT"],["[Q] ",""],["[F] ",""],["V / ",""]]]

func say(text):
	for pair in SAY[device]: text=text.replace(pair[0],pair[1])
	return fill(text)

# Whole lines that name keys: controller wording, then touch wording.
const LINES={
	"TAB KIT / K GEAR / B BUILD":["{VIEW} KIT / {RIGHT} BUILD",""],
	"T / DODGE":["{B} / DODGE",""],"CTRL / DODGE":["{B} / DODGE",""],
	"K EQUIPPED":["EQUIPPED","EQUIPPED"],"I STORED":["STORED","STORED"],
	"1-4 PLAYERS  /  F9 LOAD SOLO":["1-4 PLAYERS  /  A TO CHOOSE","1-4 PLAYERS  /  TAP TO CHOOSE"],
	"F9 LOAD SOLO  /  F11 FULL SCREEN":["1-4 PLAYERS  /  A TO CHOOSE","1-4 PLAYERS  /  TAP TO CHOOSE"],
	"DEL TO CLEAR":["",""],"N TO RENAME":["",""],"/ SEARCH ALL GEAR":["ALL GEAR","ALL GEAR"],
	"F5 KEEPS SAVING TO THE SLOT YOU CHOOSE.":["CHOOSE A SLOT FOR THIS RUN.","CHOOSE A SLOT FOR THIS RUN."],
	"UP/DOWN CHOOSE   /   ENTER SAVE   /   ESC BACK":["A SAVE   /   B BACK","TAP A SLOT TO SAVE"],
	"UP/DOWN CHOOSE   /   ENTER HOST   /   ESC BACK":["A HOST   /   B BACK","TAP A WORLD TO HOST IT"],
	"UP/DOWN CHOOSE   /   ENTER LOAD   /   ESC BACK":["A LOAD   /   B BACK","TAP A RUN TO LOAD IT"],
	"REPLACES THIS RUN  /  PRESS AGAIN TO CONFIRM":["REPLACES THIS RUN  /  A AGAIN TO CONFIRM","REPLACES THIS RUN  /  TAP AGAIN TO CONFIRM"],
	"TAB  /  BACK TO FIELD":["B  /  BACK TO FIELD     LB RB  /  PAGES","[X]  /  BACK TO FIELD"],
	"CLICK TO CYCLE   /   F SKILL   /   X HARVEST   /   B BUILD   /   F5 SAVE":["LEFT RIGHT CHANGE   /   {Y} SKILL   /   {RB} HARVEST   /   MENU SAVES","TAP TO CHANGE   /   HOLD TO GO BACK   /   PAUSE TO SAVE"],
	"F TO USE SKILL   /   18S COOLDOWN":["{Y} TO USE SKILL   /   18S COOLDOWN","18S COOLDOWN"],
	"CLICK EQUIP / RIGHT CLICK SCRAP / WHEEL PAGE / DEL CLEAR SEARCH":["A EQUIP   /   X SCRAP   /   LEFT RIGHT PAGE","TAP TO EQUIP   /   HOLD TO SCRAP   /   SWIPE FOR PAGES"],
	"CLICK OR ENTER TO CRAFT   /   CROPS GROW DURING PLAY":["A TO CRAFT   /   CROPS GROW DURING PLAY","TAP TO CRAFT   /   CROPS GROW DURING PLAY"],
	"K GEAR / I ARMORY / EMPTY SLOTS AUTO EQUIP":["EMPTY SLOTS AUTO EQUIP","EMPTY SLOTS AUTO EQUIP"],
	"T TUNE   Y REFIT   U UPGRADE   X REMOVE   /   ENTER ARMORY   K CLOSE":["Y TUNE   LT REFIT   RT UPGRADE   X REMOVE   /   A ARMORY","TAP A SLOT, THEN A CHANGE BELOW IT"],
	"SELECT A SLOT   /   RIGHT CLICK TO REMOVE   /   MODS COST MATERIALS":["MODS COST MATERIALS","HOLD A SLOT TO REMOVE IT   /   MODS COST MATERIALS"],
	"T TUNE":["Y TUNE","TUNE"],"Y REFIT":["LT REFIT","REFIT"],"U UPGRADE":["RT UPGRADE","UPGRADE"],
	"CHANGE WITH ARROWS   /   R PRESETS   /   F10 EXPORT PNG   /   P CLOSE":["LEFT RIGHT CHANGE   /   X PRESETS   /   B CLOSE","TAP TO CHANGE   /   HOLD TO GO BACK"],
	"SHIFT + F1-F3 SAVE   /   F1-F3 LOAD   /   # COVERED BY GEAR":["# COVERED BY GEAR","# COVERED BY GEAR"],
	"SHUFFLE    /    RIGHT CLICK TO RESET":["SHUFFLE","SHUFFLE    /    HOLD TO RESET"],
	"V OR CLICK A FACTION TO WATCH LIVE   /   GOLD FUSES   /   BLUE TRUCK":["A TO WATCH A CAMP LIVE   /   GOLD FUSES   /   BLUE TRUCK","TAP A FACTION TO WATCH LIVE   /   GOLD FUSES   /   BLUE TRUCK"],
	"ENTER  TAKE":["A  TAKE","TAKE"],"E  TAKE ALL":["Y  TAKE ALL","TAKE ALL"],"Z OR ESC   CLOSE":["B   CLOSE",""],
	"CLICK TO TAKE    /    UP DOWN SELECT    /    LEFT RIGHT CHANGE BAG":["UP DOWN SELECT    /    LB RB CHANGE BAG","TAP AN ITEM TO TAKE IT"],
	"< > SWITCH CAMP    Z ZOOM    M MAP    ESC RETURN":["< > SWITCH CAMP    A ZOOM    B RETURN","TAP A SIDE TO SWITCH CAMP    TAP THE MIDDLE TO ZOOM"],
	"1-0 OR WHEEL SELECT   /   LMB PLACE   /   RMB HARVEST OR REMOVE   /   B EXIT":["LB RB SELECT   /   RIGHT STICK AIM   /   RT PLACE   /   LT REMOVE   /   B EXIT",""],
	"LEFT RIGHT CHANGES YOUR NAME, ENTER SHUFFLES IT":["LEFT RIGHT CHANGES YOUR NAME, A SHUFFLES IT","TAP YOUR NAME TO SHUFFLE IT"],
	"ENTER CHOOSE  /  ESC BACK":["A CHOOSE  /  B BACK","TAP TO CHOOSE"],
	"LEFT RIGHT CHANGE   /   ENTER CHOOSE   /   ESC BACK":["LEFT RIGHT CHANGE   /   A CHOOSE   /   B BACK","TAP TO CHANGE   /   HOLD TO GO BACK"],
	"BUILD A CAMPFIRE WITH B THEN 5":["BUILD A CAMPFIRE FIRST","BUILD A CAMPFIRE FIRST"],
	"PLANTED / E TO HARVEST WHEN RIPE":["PLANTED / {A} TO HARVEST","PLANTED / USE TO HARVEST"],
	"+2 SCRAP / Z TO SEARCH":["+2 SCRAP","+2 SCRAP"],
}

func line(text):
	return fill(LINES[text][device-1]) if LINES.has(text) else text

const TIPS=[{},{
	"heal":"[{LB}] USES A MEDKIT / YOU ARE BADLY HURT",
	"shoot":"[RIGHT STICK] TO AIM / HOLD [{RT}] TO FIRE",
	"skill":"SURROUNDED? [{Y}] USES YOUR SKILL",
	"move":"[LEFT STICK] TO MOVE / {+L3} TO RUN",
	"loot":"STAND BY A COLORED CASE / [{A}] TO TAKE IT",
	"bag":"THE FALLEN DROP GEAR / [{A}] TO TAKE IT ALL",
	"gear":"NEW GUN / [{+VIEW}] TO SEE IT AND EQUIP IT",
	"faction":"NEIGHBORS! [{+VIEW}] SHOWS JOBS AND TRUST",
	"role":"[{+VIEW}] PICKS YOUR JOB, TRAIT AND SKILL",
	"view":"[{+LEFT}] CHANGES THE CAMERA",
	"harvest":"FACE A TREE OR ROCK / [{RB}] TO HARVEST IT",
	"build":"[{+RIGHT}] TO BUILD WALLS AND CAMPFIRES",
	"save":"[MENU] LETS YOU SAVE THIS RUN",
},{
	"heal":"TAP [HEAL] / YOU ARE BADLY HURT",
	"shoot":"DRAG ON THE [RIGHT] TO AIM AND FIRE",
	"skill":"SURROUNDED? TAP [SKILL]",
	"move":"DRAG ON THE [LEFT] TO MOVE / FURTHER TO RUN",
	"loot":"STAND BY A COLORED CASE / TAP [USE]",
	"bag":"THE FALLEN DROP GEAR / TAP [USE] TO TAKE IT",
	"gear":"NEW GUN / TAP [KIT] TO SEE IT AND EQUIP IT",
	"faction":"NEIGHBORS! TAP THE [MAP] FOR JOBS AND TRUST",
	"role":"TAP [KIT] TO PICK YOUR JOB, TRAIT AND SKILL",
	"view":"TAP [VIEW] TO CHANGE THE CAMERA",
	"harvest":"FACE A TREE OR ROCK / HOLD [CHOP]",
	"build":"TAP [BUILD] FOR WALLS, GATES AND CAMPFIRES",
	"save":"TAP [PAUSE] TO SAVE THIS RUN",
}]

func tip(id,text):
	return fill(TIPS[device].get(id,text))

const HELP=[[],[
	["LEFT STICK","MOVE"],["{+L3}","SPRINT"],["RIGHT STICK","AIM"],["{RT} / {LT}","FIRE / MELEE"],["{+A}","LOOT / TALK / RADIO"],["HOLD {A}","REVIVE TEAMMATE"],
	["{+B}","DODGE"],["{+X}","RELOAD"],["{+Y}","SKILL"],["{+LB}","USE MEDKIT"],["{+RB}","HARVEST"],["{+UP}","DEFEND A CAMPFIRE"],["{+DOWN}","LOOK IN A BAG"],
	["{+LEFT}","CHANGE CAMERA"],["{+RIGHT}","BUILD"],["{VIEW} / MENU","FIELD KIT / PAUSE"]],[
	["DRAG LEFT","MOVE"],["DRAG FURTHER","SPRINT"],["DRAG RIGHT","AIM AND FIRE"],["USE","LOOT / TALK / RADIO"],["HOLD USE","REVIVE TEAMMATE"],["HIT","MELEE"],
	["LOAD","RELOAD"],["HEAL","USE MEDKIT"],["CHOP","HARVEST"],["SKILL / DODGE","AS NAMED"],["MAP","DISTRICT AND JOBS"],["KIT","GEAR AND CRAFTING"],
	["BUILD","TAP TILES TO BUILD"],["VIEW","CHANGE CAMERA"],["LOOK","LOOK IN A BAG"],["HOLD A ROW","SCRAP OR GO BACK"]]]

func help():
	return HELP[device].map(func(row):return [fill(row[0]),row[1]])

# ---- Drawing ----

func circle(g,at,r,text,on,color,part=1.):
	g.draw_circle(at,r,Color(.07,.08,.14,.78 if on else .5))
	g.draw_arc(at,r,-PI/2,-PI/2+TAU*part,28,Color(color,1. if on else .8),2.)
	var color2=g.IVORY if part>=1. else g.DIM
	if g.prefs.large:
		# Wider than its circle, so a shadow keeps it readable over anything.
		var x=clampf(at.x+1,text.length()*6+1,639-text.length()*6)
		ring_label(g,x,at.y-6,text,color2)
	else: g.center(at.x+1,at.y-(7 if text=="HEAL" else 3),text,color2)

# A small fixed vocabulary. Cache each word at the font's native size so
# the four outline passes do not each lay out and draw every glyph.
var ring_words={}
var letters:Image

func ring_label(g,x,y,text,color):
	var word=line(text)
	if not ring_words.has(word):
		if letters==null: letters=g.art.type.get_image()
		var image=Image.create(6*word.length(),8,false,Image.FORMAT_RGBA8)
		for i in word.length():
			var glyph=g.CHARS.find(word[i])
			if glyph>=0: image.blit_rect(letters,Rect2i(glyph*6,0,6,8),Vector2i(i*6,0))
		ring_words[word]=ImageTexture.create_from_image(image)
	var tex=ring_words[word]
	var dest=Rect2(roundf(x-word.length()*6),roundf(y),word.length()*12,16)
	if g.ink!=null: g.ink.append([word,dest])
	for off in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
		g.draw_texture_rect(tex,Rect2(dest.position+off*2,dest.size),false,g.DARK)
	g.draw_texture_rect(tex,dest,false,color)

func draw_stick(g,part,color):
	var f=finger(part)
	if f==null: return
	g.draw_circle(f.from,STICK,Color(.07,.08,.14,.3))
	g.draw_arc(f.from,STICK,0,TAU,36,Color(color,.7),2.)
	g.draw_circle(f.from+(f.at-f.from).limit_length(STICK*1.3),16,Color(color,.65))

func draw_play(g,p):
	var ran=touch_stick("move").length()>SPRINT
	draw_stick(g,"move",g.GOLD if ran else g.IVORY)
	if finger("move")==null and not g.guide.learned.has("move"): circle(g,Vector2(92,262),STICK,"MOVE",false,g.IVORY)
	if finger("aim")==null: circle(g,RING,STICK-4,"AIM" if g.view_mode<2 else "TURN",false,g.IVORY)
	else: draw_stick(g,"aim",g.RED if firing or g.view_mode>=2 else g.IVORY)
	for b in big_buttons(g):
		var on=finger(b[0])!=null
		var color=g.GOLD if b[0]=="use" and g.prompt(p)!="" else g.IVORY
		var part=1.
		match b[0]:
			"skill":
				part=1.-clampf(p.cooldown/18.,0.,1.)
				color=g.MINT
			"dodge": part=minf(1.-clampf(p.recover/1.25,0.,1.),1. if p.energy>=25 else p.energy/25.)
			"load": part=1. if p.reload<=0 else .3
			"heal": color=g.RED if p.kits>0 and p.hp<60 else g.IVORY
		circle(g,b[1],b[2],b[0].to_upper(),on,color,part)
		if b[0]=="heal" and not g.prefs.large: g.center(b[1].x+1,b[1].y+3,"X%d"%p.kits,g.DIM)
	for b in small_buttons(g):
		g.box(b[1].position.x,b[1].position.y,b[1].size.x,b[1].size.y,Color(.07,.08,.14,.85))
		g.box(b[1].position.x,b[1].end.y-2,b[1].size.x,2,g.GOLD)
		if g.prefs.large: g.center(b[1].get_center().x+1,b[1].position.y+6,b[0],g.IVORY,2)
		else: g.center(b[1].get_center().x+1,b[1].position.y+8,b[0],g.IVORY)

func draw_build(g):
	draw_stick(g,"move",g.IVORY)
	if finger("move")==null: circle(g,Vector2(66,238),STICK-6,"MOVE",false,g.IVORY)
	for i in g.Forest.PLACEABLE:
		var r=tool_rect(g.Forest.PLACEABLE.find(i))
		var on=i==g.tool_index
		g.box(r.position.x,r.position.y,r.size.x,r.size.y,g.GOLD if on else Color("2a2d42"))
		g.box(r.position.x+1,r.position.y+1,r.size.x-2,r.size.y-2,Color("1d2133"))
		g.draw_set_transform(r.get_center()+Vector2(0,-3),0,Vector2(.7,.7))
		g.draw_build(Vector2.ZERO,[i,g.Forest.TOOLS[i][4]])
		g.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for b in [[MODE,"REMOVE" if removing else "PLACE",g.RED if removing else g.MINT],[DONE,"DONE",g.GOLD]]:
		g.box(b[0].position.x,b[0].position.y,b[0].size.x,b[0].size.y,Color("2a2d42"))
		g.box(b[0].position.x,b[0].position.y,b[0].size.x,2,b[2])
		if g.prefs.large: g.center(b[0].get_center().x,b[0].get_center().y-6,b[1],b[2],2)
		else: g.center(b[0].get_center().x,b[0].get_center().y-3,b[1],b[2])

func draw_letters(g):
	for i in 24:
		var r=letter_rect(i)
		var on=device==PAD and on_letters and i==letter
		g.box(r.position.x,r.position.y,r.size.x,r.size.y,g.GOLD if on else Color("303146"))
		g.center(r.get_center().x+1,r.position.y+8,Room.LETTERS[i],g.DARK if on else g.IVORY)
