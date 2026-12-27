extends RefCounted
# Only these nine small indices travel with a player. Keep their order stable.
const FIELDS = ["SKIN","HAIR","HAIR DYE","HEADWEAR","OUTFIT","FABRIC","DETAIL","ACCENT","PACK"]
const OPTIONS = [
	["PORCELAIN","PEACH","HONEY","UMBER","CHESTNUT","ESPRESSO"],
	["QUIFF","BOB","CURLS","CREST","TOPKNOT","SPIKES","PONYTAIL","SHAVED"],
	["AUBURN","RAVEN","WHEAT","SILVER","OCEAN","BERRY","SAGE","VIOLET"],
	["JOB GEAR","BARE","TRAIL CAP","BEANIE","RESCUE CAP","VISOR","GOGGLES","STRAW HAT","BANDANA","WITCH HAT"],
	["FLIGHT","DUSTER","TACTICAL","RESCUE","CLOAK","OVERALLS","JOB UNIFORM","PILOT","GUNNER","MEDIC","VANGUARD","TINKER","DUELIST","MYSTIC","GROWER","NIGHT SCOUT"],
	["EMBER","LAGOON","IRIS","SAFFRON","MOSS","RUBY","GLACIER","ROSE","MIDNIGHT","BONE","INDIGO","CLAY"],
	["SCARF","FACE WRAP","SHADES","BEARD","HEADSET","FILTER"],
	["MINT","GOLD","FLAME","SKY","BLOSSOM","LIME","ORCHID","FROST"],
	["NONE","SATCHEL","BEDROLL","FIRST AID","RADIO","AIR TANKS"]
]
# Four swatches per dye, from shadow to highlight. Ink never gets tinted.
const SKIN = [
	"ba635c e79679 ffcba6 ffe6c4","9b4d40 da7951 ffb273 ffdc9e","8b423b c66c3b e69551 ffc77b",
	"713039 a55235 c97349 f0a761","5a2932 8d4032 af5b3d d98754","421f2d 673033 894934 b66346"]
const HAIR = [
	"3e2534 743938 ae523b f88a41","1e1b31 302a43 4c465d 75687a","92503d d18039 f6b449 ffe38a","5c5874 9895af d2d2d2 fff4dc",
	"212f56 285482 3e90a3 61e0d2","642038 a02851 ef4867 ff988a","273237 345350 648b62 b3cd73","392047 623882 ab5fbc e398db"]
const COAT = [
	"5a2936 aa4433 ef702f ffb247","173049 195969 269797 68e3cc","392451 633e92 a671bc e399ea","7c3932 ba6629 eba529 ffe17a",
	"253343 36534d 73984d bbd46b","562138 922d44 dc4051 ff8760","273355 385784 5197c2 80e3f3","62264e a23c64 e96a82 ffac98",
	"1b1a30 303049 434559 666f86","594254 997b75 d4bc9a fff0ce","292345 383875 4a69b2 7c9cea","442538 754035 ac6446 e39862"]
const TRIM = [
	"21424d 207483 36b4af 89ffe1","894531 d47630 ffb33b ffe790","721d37 b32b3a f15332 ff9f54","213258 28589a 3ba2e7 88f3ff",
	"842e4c b43e68 f0619b ffacb1","355345 59943c 9acc48 ebff80","452558 75428b bf6fde f6afff","414764 778ea2 b3d6ce fffbe5"]
const PACK = ["2c2435 755446 c48a53 ffcf77","282438 494858 78859a bdcdbf","212332 455554 697862 9fba78"]
const DEFAULTS = [
	[1,0,0,0,0,0,0,0,2], [4,2,1,1,2,1,4,1,4],
	[0,6,3,9,4,2,0,6,5], [3,3,2,8,1,3,1,2,1]]
const NPCS = [
	[4,0,1,5,2,1,4,3,4],[2,6,0,7,5,4,0,5,2],[3,5,2,8,1,5,5,2,1]]
const UNDEAD = [
	[1,0,1,1,0,4,0,0,0],[1,0,1,1,1,5,0,2,0],[1,0,1,1,2,10,0,1,0]]


const PRESETS = [
	[2,6,3,9,4,2,0,6,5], [4,2,1,1,0,3,4,2,4],
	[1,5,2,8,1,5,1,1,1], [5,4,3,6,2,1,5,0,5],
	[3,1,5,4,3,9,4,4,3], [2,0,0,7,5,4,3,1,2],
	[0,6,7,1,4,10,2,3,2], [4,7,1,5,2,8,1,2,4],
	[5,3,5,1,0,7,2,5,5], [1,1,4,3,1,6,0,7,1],
	[2,4,1,1,5,11,3,0,2], [3,0,2,2,0,0,0,3,0]
]
const NAMES = ["NIGHTSHADE","FIREFLY","DUST DEVIL","DEEP DIVER","FIRST LIGHT","ORCHARD",
	"STARLING","WATCHTOWER","NEON","FROSTLINE","FORGE","SUNSET"]

static func favorite(slot,style=null):
	var file_path="user://wardrobe%d.cfg"%(slot+1)
	var config=ConfigFile.new()
	if style!=null:
		config.set_value("outfit","parts",style)
		return config.save(file_path)==OK
	if config.load(file_path)!=OK: return null
	var saved=config.get_value("outfit","parts",null)
	return saved if valid(saved) else null

static func fresh(slot):
	var look=DEFAULTS[slot].duplicate()
	look[4]=[6,8,13,12][slot]
	return look

static func change(p,index,reverse):
	if index<0 or index>FIELDS.size(): return
	if index==FIELDS.size():
		if reverse:
			p.style=fresh(p.slot)
		else:
			# Cosmetics never consume the simulation's seeded RNG.
			for i in FIELDS.size():
				p.style[i]=randi_range(0,5 if i==4 else OPTIONS[i].size()-1)
	else:
		# Illustrated uniforms are complete costumes. Editing a separate part
		# returns to the survivor's modular outfit without losing saved dyes.
		if index!=4 and p.style[4]>=6: p.style[4]=DEFAULTS[p.slot][4]
		p.style[index]=posmod(p.style[index]+(-1 if reverse else 1),OPTIONS[index].size())

static func valid(style):
	if not style is Array or style.size()!=FIELDS.size(): return false
	for i in style.size():
		if not style[i] is int or style[i]<0 or style[i]>=OPTIONS[i].size(): return false
	return true

static func nonplayer(kind,id,infected):
	var variant=posmod(id,4)
	if infected:
		var z=UNDEAD[kind].duplicate()
		z[5]=[[4,11,8,10],[5,0,7,3],[10,8,11,1]][kind][variant]
		return z
	var outfit=NPCS[kind].duplicate()
	outfit[0]=posmod(id*5+kind,6)
	outfit[1]=[0,1,2,6][variant]
	outfit[2]=[1,2,0,3][variant]
	return outfit

static func dye(ramp,shade):
	return Color(ramp.split(" ")[shade])
