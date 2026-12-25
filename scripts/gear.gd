extends RefCounted
# A weapon is six integer indices. Tables drive both combat and the pixel renderer.
# Frame: name, damage, interval, magazine, range, pellets, barrel length
const FRAMES = [
	["CARBINE",1.0,0.16,16,350,1,17],["SMG",0.65,0.085,28,215,1,12],
	["SCATTERGUN",0.95,0.68,6,164,6,19],["CANNON",3.6,0.62,5,300,1,20],
	["SCOUT",3.0,0.48,9,490,1,24],["REVOLVER",1.85,0.29,6,280,1,11],
	["TWINFANG",1.05,0.28,18,265,2,15],["BELT GUN",0.83,0.11,40,295,1,21]]
# Maker: name, damage, interval, capacity, finish
const MAKERS = [
	["PINE",1.,1.,1.,"c8b49a"],["FOX",0.9,0.77,0.9,"e86941"],
	["LUNA",1.24,1.12,0.8,"89c7d1"],["BISON",0.92,1.05,1.65,"c5ac45"],
	["ONYX",1.35,1.25,1.15,"b198bf"],["ASP",1.08,0.95,0.95,"88a24d"]]
const ELEMENTS = ["LEAD","FROST","EMBER","ARC","LEECH","BLAST"]
const EFFECT = ["+20% DIRECT DAMAGE","SLOWS TARGETS","IGNITES ZOMBIES","CHAINS TO A SECOND ZOMBIE","HEALS ON HIT","AREA DAMAGE"]
const TINT = ["ffdc86","87efff","ff7940","c597ff","94e478","ff626b"]
const MODS = ["SIGHT","DRUM","HAIR TRIGGER","MAGNUM","SIPHON","CHOKE","RIFLING","ECHO"]
const MOD_INFO = ["+15% RANGE","+8 MAGAZINE","20% FASTER FIRE","+25% DAMAGE","20% FREE SHOT","TIGHTER SPREAD","+20% RANGE AND DAMAGE","25% EXTRA PROJECTILE"]
const TIERS = ["WORN","FIELD","RARE","RELIC","MYTHIC"]
const COLORS = ["c5cdce","8deca3","7cc1ff","d796ff","ffb551"]
const JOBS = ["RANGER","GUNNER","MEDIC","VANGUARD","TINKER","GROWER","DUELIST","MYSTIC"]
const JOB_INFO = ["+15% MOVE SPEED","+20% FIRE RATE","DOUBLE REVIVE SPEED","30% LESS INCOMING DAMAGE","CHEAPER SCRAP RECIPES","DOUBLE CROP YIELD","DOUBLE MELEE DAMAGE","25% MORE ELEMENTAL DAMAGE"]
const TALENTS = ["PACKER","RUNNER","STEADY","QUICKDRAW","HUNTER","FORAGER","SIPHON","THORNS"]
const TALENT_INFO = ["+4 MAGAZINE","HALF SPRINT COST","+18% RANGED DAMAGE","HALF RELOAD TIME","DOUBLE HUNT YIELD","DOUBLE CACHE MATERIALS","HEAL 3 HP ON KILL","DAMAGE BITING ZOMBIES"]
const SKILLS = ["NOVA","MEND","HASTE","WARD","BLIZZARD","SENTRY"]
const SKILL_INFO = ["BLAST NEARBY HOSTILES","HEAL NEARBY ALLIES","FAST MOVE AND FIRE FOR 6S","IGNORE DAMAGE FOR 5S","FREEZE NEARBY ZOMBIES","DEPLOY A 15S TURRET"]
const LOOT = ["FUSE","AMMO","MEDKIT","GEAR CACHE","SALVAGE","WILD HERBS","GAME MEAT","SEED PACK"]
const MATERIALS = ["SCRAP","HERB","MEAT","CROP","SEED","WOOD","STONE"]
# Costs follow the order of MATERIALS.
const RECIPES = [
	["BUILD WEAPON",[4,0,0,0,0],"ROLL A NEW WEAPON AT YOUR LEVEL"],
	["TUNE ELEMENT",[2,1,0,0,0],"CYCLE THE EQUIPPED ELEMENT"],
	["SWAP MOD",[2,0,0,0,0],"CYCLE THE EQUIPPED ATTACHMENT"],
	["UPGRADE",[5,0,0,1,0],"RAISE EQUIPPED RARITY ONE TIER"],
	["AMMO BOX",[1,0,0,0,0],"PACK 40 ROUNDS"],
	["MEDKIT",[0,2,0,0,0],"MAKE A FIELD DRESSING"],
	["STEW",[0,0,1,1,0],"HEAL 45 HP AND GAIN 25S OF HASTE"],
	["ARMOR",[3,0,1,0,0],"ADD 50 ARMOR UP TO 100"],
	["SENTRY",[4,1,0,0,0],"PLACE A 45S AUTOMATED GUN"],
	["SEED PACK",[0,0,0,1,0],"SAVE 4 SEEDS"],
	["SOW CORN",[0,0,0,0,1],"GROW FOOD HERE IN 25S"],
	["SOW SAGE",[0,0,0,0,1],"GROW MEDICINE HERE IN 20S"],
	["HELMET",[3,1,0,0,0],"ROLL HEAD GEAR / STAMINA REGEN"],
	["PACK",[3,0,0,0,1],"ROLL A FIELD PACK / FASTER RELOAD"],
	["BOOTS",[2,1,0,0,0],"ROLL FOOTWEAR / MOVE FASTER"]]

# Shared six-integer item records keep legacy weapon and stack IDs intact.
# First field 0..7 = gun. Wearables use three shapes per equipment slot.
const SLOTS=["WEAPON","CHEST","HELMET","PACK","BOOTS"]
const SHELLS=["VEST","CUIRASS","COAT","HELM","SALLET","VISOR","RADIO","TANKS","RIG","TREADS","GREAVES","RUNNERS"]
const FITTINGS=["RIVETS","VENTS","STUDS","PLATES","COILS","FINS","STRAPS","SPIKES"]
const PERKS=["","DAMAGE REDUCTION","STAMINA REGEN","RELOAD TIME CUT","MOVE SPEED"]
const EMPTY=[[],[],[],[]]

static func slot(g):
	return 0 if g[0]<8 else 1+int((g[0]-8)/3)

static func equipped(p,s):
	return p.gun if s==0 else p.worn[s-1]

static func mod_name(g):
	return MODS[g[3]] if slot(g)==0 else FITTINGS[g[3]]

static func bonus(g):
	if g.is_empty(): return 0
	return 4+g[4]*2+int(g[5]/5)

static func matches_element(p,g):
	var count=0
	for item in p.worn:
		if not item.is_empty() and item[2]==g[2]: count+=1
	return count

static func restore(p):
	if not p.get("worn") is Array or p.worn.size()!=4: p.worn=EMPTY.duplicate(true)
	for i in 4:
		var g=p.worn[i]
		var ok=g is Array and g.size()==6
		if ok:
			for n in 6:
				if not g[n] is int or g[n]<0 or g[n]>[19,5,5,7,4,20][n]: ok=false
		if not ok or slot(g)!=i+1 or g[5]<1: p.worn[i]=[]
	if not p.get("keep") is PackedInt32Array or p.keep.size()>MOST_KEPT*10: p.keep=PackedInt32Array()
	update(p)


# ---- Kept items ----

# Kept items cannot be scrapped. The mark belongs to a roll, so it survives being
# worn and put back, and covers every identical copy. Six small numbers fit in one,
# because this list is sent to the player with every update.
const MOST_KEPT=60
# Clearing out never touches Relic or Mythic items.
const CLEAR_UP_TO=2

static func code(g):
	return ((((g[0]*8+g[1])*8+g[2])*8+g[3])*8+g[4])*32+g[5]

static func kept(p,g):
	return p.keep.has(code(g))

# A tuned or upgraded item is a new roll, so its mark has to follow.
func follow(p,old,now):
	if not p.keep.has(old): return
	if not order.any(func(g):return code(g)==old): p.keep.remove_at(p.keep.find(old))
	if not kept(p,now): p.keep.append(code(now))
	dirty=true

func keep(p,index):
	if index<0 or index>=p.stock.size(): return ""
	var g=p.stock[index][0]
	var at=p.keep.find(code(g))
	if at>=0: p.keep.remove_at(at)
	elif p.keep.size()>=MOST_KEPT: return "%d KEPT IS THE MOST"%MOST_KEPT
	else: p.keep.append(code(g))
	dirty=true
	refresh(p)
	return ("NO LONGER KEPT " if at>=0 else "KEEPING ")+title(g)

# Scraps everything of the lowest quality in the current list, apart from kept items.
func clear_out(p):
	if p.spare.is_empty(): return "NOTHING TO CLEAR OUT"
	var tier=p.spare[0]
	var count=0
	for g in matches:
		if g[4]!=tier or kept(p,g): continue
		count+=stacks[g]
		stacks.erase(g)
	order=order.filter(func(g):return stacks.has(g))
	p.total-=count
	p.bag[0]+=count*(2+tier)
	dirty=true
	refresh(p)
	return "SCRAPPED %d / +%d SCRAP"%[count,count*(2+tier)]

static func roll(rng,level):
	var t = rng.randf()
	var rank = 4 if t<0.025 else (3 if t<0.10 else (2 if t<0.30 else (1 if t<0.68 else 0)))
	return [rng.randi_range(0,7),rng.randi_range(0,5),rng.randi_range(0,5),rng.randi_range(0,7),rank,level]

static func title(g):
	return MAKERS[g[1]][0]+" "+(FRAMES[g[0]][0] if g[0]<8 else SHELLS[g[0]-8])

static func stats(p,g):
	var a = FRAMES[g[0]]
	var b = MAKERS[g[1]]
	var cap = roundi(a[3]*b[3])+(8 if g[3]==1 else 0)+(4 if p.trait==0 else 0)
	var power = a[1]*b[1]*(1.0+0.14*g[4]+0.045*(g[5]-1))
	if g[2]==0: power *= 1.2
	elif p.job==7: power *= 1.25
	if g[3]==3: power *= 1.25
	if g[3]==6: power *= 1.20
	if p.trait==2: power *= 1.18
	var rate = a[2]*b[2]*(0.8 if g[3]==2 else 1.)*(0.8 if p.job==1 else 1.)
	var reach = a[4]*(1.2 if g[3]==6 else (1.15 if g[3]==0 else 1.))
	power*=1.+.02*matches_element(p,g)
	return [power,rate,cap,reach,a[5]]

static func cost(p,i):
	var amount = RECIPES[i][1].duplicate()
	if p.job==4 and amount[0]>1: amount[0]-=1
	return amount

static func init_player(p,rng):
	p.merge({"job":0,"trait":2,"skill":0,"cooldown":0.0,"haste":0.0,"shield":0.0,
		"worn":EMPTY.duplicate(true),"armor":0,"xp":0,"lv":1,"bag":[7,3,0,0,5,8,6],"gun":[0,0,0,0,1,1],"page":0,"pages":1,"stock":[],"total":0,
		"action":0.0,"trade":0.0,"keep":PackedInt32Array(),"spare":[]})
	update(p)

static func update(p):
	p.stats = stats(p,p.gun)
	if p.clip>p.stats[2]:
		p.reserve += p.clip-p.stats[2]
		p.clip = p.stats[2]

static func xp(p,points):
	if p.lv>=20: return
	p.xp += points
	if p.xp>=25+p.lv*5:
		p.xp -= 25+p.lv*5
		p.lv+=1
		p.bag[0]+=2
		p.kits+=1

# Only the visible rows travel over the network. Identical rolls share one stack.
const ROWS = 8
var stacks = {}
var order = []
var matches = []
var applied = "#"
var dirty = true
var moved = true     # A count changed, even if the list of rolls did not.

func refresh(p):
	if not p.has("search"): p.search=""
	if applied!=p.search or dirty:
		moved=true
		applied=p.search
		dirty=false
		if applied=="":
			matches=order
		else:
			matches=[]
			var terms=applied.split(" ",false)
			for g in order:
				var key=title(g)+" "+SLOTS[slot(g)]+" "+ELEMENTS[g[2]]+" "+mod_name(g)+" "+TIERS[g[4]]+" L"+str(g[5])+(" KEPT" if kept(p,g) else "")
				var ok=true
				for term in terms:
					if not key.contains(term):
						ok=false
						break
				if ok: matches.append(g)
	p.found=matches.size()
	p.pages = maxi(1,ceili(float(matches.size())/ROWS))
	p.page = clampi(p.page,0,p.pages-1)
	p.stock = []
	for i in range(p.page*ROWS,mini(matches.size(),(p.page+1)*ROWS)):
		var g = matches[i]
		p.stock.append([g,stacks[g],kept(p,g)])
	if not moved: return
	moved=false
	# The lowest quality that can be cleared out, and how many there are.
	p.spare=[]
	for g in matches:
		if g[4]>CLEAR_UP_TO or (not p.spare.is_empty() and g[4]>p.spare[0]) or kept(p,g): continue
		if p.spare.is_empty() or g[4]<p.spare[0]: p.spare=[g[4],0]
		p.spare[1]+=stacks[g]

func deposit(p,g):
	if not stacks.has(g):
		order.append(g)
		dirty=true
		stacks[g]=0
	stacks[g]+=1
	p.total+=1
	moved=true

func add_gun(p,rng,least=0):
	var g = roll(rng,p.lv)
	g[4]=maxi(g[4],least)
	p.recent=[g.duplicate()]
	p.recent_time=3.
	deposit(p,g)
	if p.get("search","")=="": p.page = order.find(g)/ROWS
	refresh(p)
	return TIERS[g[4]]+" "+title(g)

func award(p,rng,s,rank=-1,paired=false):
	var g=roll(rng,p.lv)
	g[0]=8+(s-1)*3+rng.randi_range(0,2)
	if rank>=0: g[4]=rank
	if not paired: p.recent=[]
	p.recent.append(g.duplicate())
	p.recent_time=3.
	var free=receive(p,g)
	if free: update(p)
	else: refresh(p)
	return ("EQUIPPED " if free else "STORED ")+TIERS[g[4]]+" "+title(g)

# Receive an existing roll. Callers refresh once after a batch.
func receive(p,g):
	var s=slot(g)
	if s>0 and p.worn[s-1].is_empty():
		p.worn[s-1]=g.duplicate()
		return true
	deposit(p,g)
	if p.search=="": p.page=order.find(g)/ROWS
	return false

func remove_item(p,s):
	if s<1 or s>4 or p.worn[s-1].is_empty(): return ""
	var item=p.worn[s-1]
	deposit(p,item)
	p.worn[s-1]=[]
	p.search=""
	p.page=order.find(item)/ROWS
	update(p)
	refresh(p)
	return "STORED "+title(item)

func take(p,index,salvage):
	if index<0 or index>=p.stock.size(): return ""
	var g = p.stock[index][0]
	if salvage and kept(p,g): return "KEPT / LET IT GO FIRST"
	moved=true
	stacks[g]-=1
	p.total-=1
	if stacks[g]==0:
		stacks.erase(g)
		order.erase(g)
		dirty=true
	if salvage:
		p.bag[0]+=2+g[4]
	elif slot(g)>0:
		var i=slot(g)-1
		if not p.worn[i].is_empty(): deposit(p,p.worn[i])
		p.worn[i]=g.duplicate()
		update(p)
	else:
		deposit(p,p.gun)
		p.gun=g.duplicate()
		p.reserve+=p.clip
		p.clip=0
		p.reload=0.6*(1.-bonus(p.worn[2])*.01)
		update(p)
	refresh(p)
	return ("SCRAPPED " if salvage else "EQUIPPED ")+title(g)
