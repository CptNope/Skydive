extends RefCounted
# Simulation time, wind and map coordinates are shared by all cameras.
# Drawing never advances the game RNG or changes an object's collision.
const B=preload("res://scripts/breaks.gd")
const Sound=preload("res://scripts/sound.gd")
const SHEETS={
	"pines":preload("res://art/weather/pines.png"),
	"banks":preload("res://art/weather/banks.png"),
	"meadow":preload("res://art/weather/meadow.png"),
	"grass":preload("res://art/weather/grass.png"),
	"water":preload("res://art/weather/water.png"),
	"fire":preload("res://art/weather/fire.png"),
	"crops":preload("res://art/weather/crops.png"),
	"collapse":preload("res://art/weather/collapse.png"),
	"debris":preload("res://art/weather/debris.png")}
const CELLS={"meadow":Vector2i(96,48),"banks":Vector2i(32,32),"pines":Vector2i(80,92),"grass":Vector2i(36,20),"fire":Vector2i(48,64),
	"crops":Vector2i(40,36),"water":Vector2i(32,32),"collapse":B.BIG,"debris":B.TILE}
var frames={}
var moving=true
var now=0.
var storm=false
var blanket=0.
var breeze=0.
const Fire=preload("res://scripts/wildfire.gd")
var wind=0
var flow=0
var world_seed=0

func sync(s,enabled,finish=0.):
	moving=enabled
	now=s.time+finish
	world_seed=s.seed
	var front=Sound.Front.read(s)
	breeze=front.wind
	blanket=front.pack if enabled else 0.
	storm=enabled and maxf(front.rain,front.snow)>.46
	# The front of a gust travels across the map. Gusts peak in bad weather.
	wind=int(now*7.+1.5*sin(now*1.37))+posmod(world_seed,16) if enabled else 0
	flow=int(now*11.)%16 if enabled else 0

func tile(key,row,column):
	var id=Vector2i(column,row)
	if not frames.has(key): frames[key]={}
	var bank=frames[key]
	if not bank.has(id):
		var t=AtlasTexture.new()
		t.atlas=SHEETS[key]
		t.region=Rect2i(id*CELLS[key],CELLS[key])
		t.filter_clip=true
		bank[id]=t
	return bank[id]

func phase(c):
	return posmod(wind-c.x*2-c.y,16) if moving else 0

func pine(key,c):
	return tile("pines",int(key.right(1))+(3 if storm else 0),phase(c))

func grass(c,k,close_up=false):
	var variant=posmod(hash(c),5)
	return tile("meadow" if close_up else "grass",k+mini(variant,2)*3+(9 if storm else 0),phase(c))

func tuft(map,s,c,k):
	if k>2 or map.scars.has(c) or map.objects.has(c): return Vector2.ZERO
	if s!=null and (Fire.charred(s,c) or s.builds.has(c) or s.plots.has(c) or s.loot.has(c)): return Vector2.ZERO
	var n=hash(Vector3i(c.x,c.y,world_seed))
	if posmod(n,10)>[3,5,2][k]: return Vector2.ZERO
	return Vector2(posmod(n/13,13)-6,posmod(n/37,14)-6)

func flame(c):
	var f=posmod(int(now*14.)+c.x*5+c.y*3,16) if moving else 0
	return tile("fire",int(storm),f)

func crop(c,s):
	var plot=s.plots[c]
	var stage=B.growth(plot,s.time,s.builds.has(c))
	var sway=posmod(wind-c.x*2-c.y,8) if moving else 0
	return tile("crops",plot[0]*12+stage,sway)

func uv(c):
	return Vector2i(flow*2+c.x%2,int(storm)*2+c.y%2)

func water(c):
	var cell=uv(c)
	return tile("water",cell.y,cell.x)

static func banks(s,c):
	var mask=0
	var sides=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
	for j in 4:
		var next=c+sides[j]
		if not s.builds.has(next) or s.builds[next][0] not in [6,9]: mask|=1<<j
	return mask

func fragments(s):
	var result=[]
	if not moving: return result
	for event in s.get("breaks",[]):
		var f=floori((now-event[0])*B.RATE)
		if f<0 or f>=B.STEPS: continue
		var k=B.TALL.find(event[2])
		if k>=0:
			result.append([event[1],tile("collapse",k,f),B.ROOT])
		else:
			k=B.SMALL.find(event[2])
			if k>=0: result.append([event[1],tile("debris",k,f),B.FOOT])
	return result

func coat(key,c):
	# Stagger the change so the whole forest doesn't switch at once.
	if blanket>.18+posmod(hash(c),63)*.01: return "frost_"+key
	return key
