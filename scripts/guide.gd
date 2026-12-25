extends RefCounted
# Tips for new players, shown one at a time when they matter. Each player's game
# keeps its own list of what has been learned. Nothing here touches the world.
const Vault=preload("res://scripts/vault.gd")
const Standing=preload("res://scripts/standing.gd")
const SHOW=12.      # A tip marked false leaves after this long, followed or not.
const LINGER=2.     # Stops tips flickering as zombies come and go.
const REST=1.2
# Most urgent first. Tips marked true stay until the player has done it.
const TIPS=[
	["heal","[Q] USES A MEDKIT / YOU ARE BADLY HURT",true],
	["shoot","AIM WITH THE MOUSE / HOLD [LEFT CLICK] TO FIRE",true],
	["skill","SURROUNDED? [F] USES YOUR SKILL",false],
	["rescue","STAY ALIVE / STAND AT THE RADIO WHEN IT HITS 0",false],
	["radio","ALL FUSES FOUND / TAKE THEM TO THE RADIO TOWER",false],
	["move","[W] [A] [S] [D] TO MOVE / HOLD [SHIFT] TO RUN",true],
	["loot","STAND BY A COLORED CASE / [E] TO TAKE IT",true],
	["bag","THE FALLEN DROP GEAR / [E] TO TAKE IT ALL",true],
	["fuse","GOLD ARROWS POINT TO FUSES / YOU NEED THREE",false],
	["truck","THIS OLD TRUCK COULD GET YOU OUT / BRING SCRAP",false],
	["gear","NEW GUN / [I] TO SEE IT AND EQUIP IT",false],
	["faction","NEIGHBORS! [M] SHOWS THEIR JOBS AND TRUST",false],
	["role","[TAB] PICKS YOUR JOB, TRAIT AND SKILL",false],
	["view","[V] CHANGES THE CAMERA / THERE ARE FOUR",false],
	["harvest","FACE A TREE OR ROCK / [X] TO HARVEST IT",false],
	["build","[B] TO BUILD WALLS, GATES AND CAMPFIRES",false],
	["save","[F5] SAVES THIS RUN",false],
]
const URGENT=["heal","shoot","skill","rescue","radio"]

var on=true
var learned={}
var text=""
var current=""
var spent={}
var linger=0.
var rest=0.
var walked=0.
var world=-1
var last={}

func _init():
	var config=ConfigFile.new()
	if config.load(Vault.root+"guide.cfg")!=OK: return
	var wanted=config.get_value("tips","on",true)
	on=wanted if wanted is bool else true
	var saved=config.get_value("tips","learned",[])
	if saved is Array:
		for tip in TIPS:
			if tip[0] in saved: learned[tip[0]]=true

func store():
	var config=ConfigFile.new()
	config.set_value("tips","on",on)
	config.set_value("tips","learned",learned.keys())
	return config.save(Vault.root+"guide.cfg")==OK

func active():
	return on and learned.size()<TIPS.size()

func toggle():
	on=not active()
	if on: learned.clear()
	clear()
	spent.clear()
	store()

func clear():
	text=""
	current=""
	linger=0.

func learn(id):
	if learned.has(id): return
	learned[id]=true
	if current==id:
		clear()
		rest=REST
	store()

func tick(dt,g):
	if g.state.is_empty() or not g.state.players.has(g.local_id):
		clear()
		world=-1
		return
	if not active():
		clear()
		return
	var s=g.state
	var p=s.players[g.local_id]
	if world!=s.seed:
		world=s.seed
		last={}
		walked=0.
	watch(g,s,p)
	if g.screen!="play" or p.hp<=0 or s.result!="":
		clear()
		return
	rest=maxf(0.,rest-dt)
	var near=[]
	for z in s.mobs.values(): near.append(z.pos.distance_to(p.pos))
	var best=""
	for tip in TIPS:
		var id=tip[0]
		if learned.has(id) or (rest>0. and id not in URGENT): continue
		if wants(id,g,s,p,near):
			best=id
			break
	if best!="" and (best==current or current=="" or linger<=0. or rank(best)<rank(current)):
		current=best
		linger=LINGER
	else: linger-=dt
	if best=="" and linger<=0.: clear()
	if current=="": return
	text=g.pads.tip(current,TIPS[rank(current)][1])
	if not g.pads.device: text=g.prefs.say(text)
	if not TIPS[rank(current)][2]:
		spent[current]=spent.get(current,0.)+dt
		if spent[current]>=SHOW: learn(current)

func rank(id):
	for i in TIPS.size():
		if TIPS[i][0]==id: return i
	return TIPS.size()

func wants(id,g,s,p,near):
	var calm=not near.any(func(d):return d<230.)
	match id:
		"heal": return p.hp<=45 and p.kits>0
		"shoot": return near.any(func(d):return d<200.) and p.clip+p.reserve>0
		"skill": return p.cooldown<=0. and near.filter(func(d):return d<140.).size()>=3
		"rescue": return s.hold>=0.
		"radio": return s.cells>=3 and s.hold<0.
		"move": return true
		"loot":
			for c in s.loot:
				if g.map.pos(c).distance_to(p.pos)<170.: return true
			return false
		"bag": return s.drops.values().any(func(b):return b[0].distance_to(p.pos)<120.)
		"fuse": return s.cells<3 and s.hold<0.
		"truck": return calm and s.get("truck",{}).get("run",0.)<0. and Vector2(s.truck.at*32).distance_to(p.pos)<330.
		"gear": return calm and p.stock.size()>last.stock_at_start
		"faction":
			if not calm: return false
			for a in s.life.values():
				if a.kind<3 and a.pos.distance_to(p.pos)<150. and not Standing.hostile(s,a.kind): return true
			return false
		"role": return calm and s.time>20.
		"view": return calm and s.time>40.
		"harvest":
			if not calm or s.time<50.: return false
			var here=g.map.cell(p.pos)
			for x in range(-1,2):
				for y in range(-1,2):
					var what=str(g.map.objects.get(here+Vector2i(x,y),""))
					if what.begins_with("fir") or what=="rock": return true
			return false
		"build": return calm and s.time>75.
		"save": return calm and s.time>90. and g.mode!="CLIENT"
	return false

# Learning comes from what happened, so it works the same for a co-op guest.
func watch(g,s,p):
	if last.is_empty(): last={"stock_at_start":p.stock.size(),"pos":p.pos,"kits":p.kits,"hp":p.hp,"view":g.view_mode,"case":null,"bag":null,"goods":p.bag[5]+p.bag[6]}
	var step=p.pos.distance_to(last.pos)
	if step<30.: walked+=step
	if walked>90.: learn("move")
	if last.case!=null and not s.loot.has(last.case): learn("loot")
	last.case=null
	for c in s.loot:
		if g.map.pos(c).distance_to(p.pos)<=32.: last.case=c
	if last.bag!=null and not s.drops.has(last.bag): learn("bag")
	last.bag=null
	if not learned.has("bag"):
		for id in s.drops:
			if s.drops[id][0].distance_to(p.pos)<=46.: last.bag=id
	if p.kits<last.kits and p.hp>last.hp: learn("heal")
	if p.kills>0: learn("shoot")
	if p.cooldown>0.: learn("skill")
	if s.cells+s.lost>0: learn("fuse")
	if s.hold>=0.: learn("radio")
	if s.get("truck",{}).get("parts",0)>0: learn("truck")
	if g.view_mode!=last.view: learn("view")
	if p.bag[5]+p.bag[6]>last.goods: learn("harvest")
	if g.screen=="build": learn("build")
	if g.run_slot>0 or g.screen=="saves": learn("save")
	if g.screen=="book":
		match g.book_tab:
			0: learn("role")
			1,5: learn("gear")
			3: learn("faction")
	last.merge({"pos":p.pos,"kits":p.kits,"hp":p.hp,"view":g.view_mode,"goods":p.bag[5]+p.bag[6]},true)
