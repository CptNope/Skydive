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
const LOOT = ["FUSE","AMMO","MEDKIT","GUN CACHE","SALVAGE","WILD HERBS","GAME MEAT","SEED PACK"]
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
	["SOW SAGE",[0,0,0,0,1],"GROW MEDICINE HERE IN 20S"]]

static func roll(rng,level):
	var t = rng.randf()
	var rank = 4 if t<0.025 else (3 if t<0.10 else (2 if t<0.30 else (1 if t<0.68 else 0)))
	return [rng.randi_range(0,7),rng.randi_range(0,5),rng.randi_range(0,5),rng.randi_range(0,7),rank,level]

static func title(g):
	return MAKERS[g[1]][0]+" "+FRAMES[g[0]][0]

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
	return [power,rate,cap,reach,a[5]]

static func cost(p,i):
	var amount = RECIPES[i][1].duplicate()
	if p.job==4 and amount[0]>1: amount[0]-=1
	return amount

static func init_player(p,rng):
	p.merge({"job":0,"trait":2,"skill":0,"cooldown":0.0,"haste":0.0,"shield":0.0,
		"armor":0,"xp":0,"lv":1,"bag":[7,3,0,0,5,8,6],"gun":[0,0,0,0,1,1],"page":0,"pages":1,"stock":[],"total":0,
		"action":0.0,"trade":0.0})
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

func refresh(p):
	if not p.has("search"): p.search=""
	if applied!=p.search or dirty:
		applied=p.search
		dirty=false
		if applied=="":
			matches=order
		else:
			matches=[]
			var terms=applied.split(" ",false)
			for g in order:
				var key=title(g)+" "+ELEMENTS[g[2]]+" "+MODS[g[3]]+" "+TIERS[g[4]]+" L"+str(g[5])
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
		p.stock.append([g,stacks[g]])

func deposit(p,g):
	if not stacks.has(g):
		order.append(g)
		dirty=true
		stacks[g]=0
	stacks[g]+=1
	p.total+=1

func add_gun(p,rng):
	var g = roll(rng,p.lv)
	deposit(p,g)
	if p.get("search","")=="": p.page = order.find(g)/ROWS
	refresh(p)
	return TIERS[g[4]]+" "+title(g)

func take(p,index,salvage):
	if index<0 or index>=p.stock.size(): return ""
	var g = p.stock[index][0]
	stacks[g]-=1
	p.total-=1
	if stacks[g]==0:
		stacks.erase(g)
		order.erase(g)
		dirty=true
	if salvage:
		p.bag[0]+=2+g[4]
	else:
		deposit(p,p.gun)
		p.gun=g.duplicate()
		p.reserve+=p.clip
		p.clip=0
		p.reload=0.6
		update(p)
	refresh(p)
	return ("SCRAPPED " if salvage else "EQUIPPED ")+title(g)
