extends RefCounted
# Each player's own choices, kept beside their saves and never sent to anyone.
const Vault=preload("res://scripts/vault.gd")
const PerformanceMode=preload("res://scripts/performance_mode.gd")
const Controls=preload("res://scripts/controls.gd")
# The key each action was written for. Rebinding maps another key onto it.
const ACTIONS=[["MOVE UP",KEY_W],["MOVE LEFT",KEY_A],["MOVE DOWN",KEY_S],["MOVE RIGHT",KEY_D],["SPRINT",KEY_SHIFT],["USE AND LOOT",KEY_E],
	["DODGE",KEY_T],["RELOAD",KEY_R],["MEDKIT",KEY_Q],["SKILL",KEY_F],["HARVEST",KEY_X],["MELEE",KEY_SPACE],["START DEFENSE",KEY_G],
	["BUILD",KEY_B],["LOOK IN A BAG",KEY_Z],["CAMERA",KEY_V],["FIELD KIT",KEY_TAB],["MAP",KEY_M]]
# The same for a controller. Triggers and buttons can trade places.
const PADS=[["FIRE",Controls.RT],["MELEE",Controls.LT],["USE AND LOOT",JOY_BUTTON_A],["DODGE",JOY_BUTTON_B],["RELOAD",JOY_BUTTON_X],["SKILL",JOY_BUTTON_Y],["MEDKIT",JOY_BUTTON_LEFT_SHOULDER],
	["HARVEST",JOY_BUTTON_RIGHT_SHOULDER],["SPRINT",JOY_BUTTON_LEFT_STICK],["START DEFENSE",JOY_BUTTON_DPAD_UP],["LOOK IN A BAG",JOY_BUTTON_DPAD_DOWN],["CAMERA",JOY_BUTTON_DPAD_LEFT],["BUILD",JOY_BUTTON_DPAD_RIGHT],["FIELD KIT",JOY_BUTTON_BACK]]
const ROWS=["EFFECTS VOLUME","AMBIENCE VOLUME","SOUND","SCREEN EFFECTS","AIMING HELP","LARGE TEXT","CHANGE KEYS","GRAPHICS","SHOW FPS"]
const ABOUT=["GUNS, ZOMBIES AND FOOTSTEPS","BIRDS, WIND, RAIN AND FIRE","TURN EVERYTHING OFF AT ONCE","WEATHER, GLOW AND DARK NIGHTS","BENDS SHOTS TOWARD ENEMIES ON A CONTROLLER OR TOUCH SCREEN",
	"BIGGER MENUS, PROMPTS, WARNINGS AND FIELD KIT","CHOOSE A KEY FOR EVERY ACTION","AUTO ADAPTS TO FRAME RATE. FAST REDUCES 3D DETAIL.","SHOW FRAME RATE AND ACTIVE GRAPHICS MODE"]
# These keep their meaning in menus and building.
const FIXED=[KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_META,KEY_ALT,KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,
	KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11,KEY_F12]
const CLOSERS=[KEY_TAB,KEY_M,KEY_Z,KEY_E]

var effects=3
var ambience=3
var muted=false
var scenery=true
var assist=true
var large=false
var quality=0
var show_fps=false
var full=false
var binds={}
var buttons={}

func _init():
	reset_keys()
	reset_buttons()
	# Text this small is hard to read on a phone, so they start with large text.
	large=["web_android","web_ios","mobile"].any(func(k):return OS.has_feature(k))
	var config=ConfigFile.new()
	if config.load(Vault.root+"settings.cfg")!=OK: return
	var saved=config.get_value("play","quality",0)
	if saved is int and saved in range(4): quality=saved
	for k in ["effects","ambience"]:
		var v=config.get_value("play",k,3)
		if v is int and v>=0 and v<=4: set(k,v)
	for k in ["muted","scenery","assist","large","full","show_fps"]:
		var v=config.get_value("play",k,get(k))
		if v is bool: set(k,v)
	binds=layout(config.get_value("play","keys",{}),binds,func(k):return not k in FIXED and name_of(k)!="")
	buttons=layout(config.get_value("play","buttons",{}),buttons,func(b):return Controls.NAMES.has(b))

# The whole saved layout or none of it, so two actions never share a key.
static func layout(saved,standard,allowed):
	if not saved is Dictionary: return standard
	var next=standard.duplicate()
	for code in saved:
		if not standard.has(code) or not saved[code] is int or not allowed.call(saved[code]): return standard
		next[code]=saved[code]
	var seen={}
	for code in next.values(): seen[code]=true
	return next if seen.size()==next.size() else standard

func store():
	var config=ConfigFile.new()
	for k in ["effects","ambience","muted","scenery","assist","large","full","show_fps"]: config.set_value("play",k,get(k))
	config.set_value("play","keys",binds)
	config.set_value("play","quality",quality)
	config.set_value("play","buttons",buttons)
	return config.save(Vault.root+"settings.cfg")==OK

func apply(g):
	g.mixer.effects=effects
	g.mixer.ambience=ambience
	g.mixer.muted=muted
	g.fx.effects=scenery
	g.pads.assist=assist
	g.pads.buttons=buttons

# Browsers have their own full screen, so only the downloads use this.
static func wants_full(event):
	if not event is InputEventKey or not event.pressed or event.echo: return false
	return event.keycode==KEY_F11 or (event.keycode==KEY_ENTER and event.alt_pressed)

func show_full():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)

# F6, F7, F8 and L change the same things during play.
func keep(g):
	effects=g.mixer.effects
	ambience=g.mixer.ambience
	muted=g.mixer.muted
	scenery=g.fx.effects
	store()

func value(row):
	match row:
		0: return "%d%%"%(effects*25)
		1: return "%d%%"%(ambience*25)
		2: return "MUTED" if muted else "ON"
		3: return "ON" if scenery else "OFF"
		4: return "ON" if assist else "OFF"
		5: return "ON" if large else "OFF"
		7: return PerformanceMode.NAMES[quality]
		8: return "ON" if show_fps else "OFF"
	return ""

# The last row opens the list for whatever is being used. Fingers have none.
static func row(i,device):
	return "CHANGE BUTTONS" if i==6 and device==1 else ROWS[i]

static func about(i,device):
	if i<0 or i>=ROWS.size(): return ""
	return "CHOOSE A BUTTON FOR EVERY ACTION" if i==6 and device==1 else ABOUT[i]

func layout_name(device):
	if device==2: return "NOT FOR TOUCH"
	return "CUSTOM" if (custom_buttons() if device==1 else custom()) else "STANDARD"

func change(g,row,step):
	match row:
		0: effects=posmod(effects+step,5)
		1: ambience=posmod(ambience+step,5)
		2: muted=not muted
		3: scenery=not scenery
		4: assist=not assist
		5: large=not large
		7: quality=posmod(quality+step,4)
		8: show_fps=not show_fps
	apply(g)
	store()

# ---- Keys ----

func reset_keys():
	for a in ACTIONS: binds[a[1]]=a[1]

func custom():
	return binds.keys().any(func(k):return binds[k]!=k)

func reset_buttons():
	for a in PADS: buttons[a[1]]=a[1]

func custom_buttons():
	return buttons.keys().any(func(b):return buttons[b]!=b)

func bind_button(usual,pressed):
	if not Controls.NAMES.has(pressed): return false
	for other in buttons:
		if buttons[other]==pressed: buttons[other]=buttons[usual]
	buttons[usual]=pressed
	store()
	return true

static func name_of(code):
	return OS.get_keycode_string(code).to_upper()

func label_of(code):
	return name_of(binds.get(code,code))

# Whoever held the key takes this action's old one. Returns false if it cannot be used.
func bind(code,pressed,web=false):
	if pressed in FIXED or name_of(pressed)=="" or (web and pressed==KEY_CTRL): return false
	for other in binds:
		if binds[other]==pressed: binds[other]=binds[code]
	binds[code]=pressed
	store()
	return true

# From the key on the keyboard to the key the game was written for.
func translate(pressed):
	for code in binds:
		if binds[code]==pressed: return code
	return KEY_NONE if binds.has(pressed) else pressed

func down(code):
	if binds.has(code): return Input.is_key_pressed(binds[code])
	return Input.is_key_pressed(code) and not binds.values().has(code)

# Prompts are written with the original keys in brackets.
func say(text):
	if not custom(): return text
	var out=""
	var at=0
	while at<text.length():
		var from=text.find("[",at)
		var to=text.find("]",from)
		if from<0 or to<0: break
		var word=text.substr(from+1,to-from-1)
		out+=text.substr(at,from-at)+"["
		for a in ACTIONS:
			if name_of(a[1])==word:
				word=label_of(a[1])
				break
		out+=word+"]"
		at=to+1
	out+=text.substr(at)
	if out.begins_with("HOLD E "): out="HOLD "+label_of(KEY_E)+out.substr(6)
	return out.replace("SPACE TO STRIKE",label_of(KEY_SPACE)+" TO STRIKE")

static func wrap(text,width):
	var lines=[""]
	for word in text.replace("  "," ").split(" ",false):
		# A break replaces the slash between two halves.
		if word=="/" and lines[-1].length()>width/2:
			lines.append("")
			continue
		if lines[-1]!="" and lines[-1].length()+1+word.length()>width: lines.append("")
		lines[-1]+=("" if lines[-1]=="" else " ")+word
	return lines.filter(func(l):return l!="")
