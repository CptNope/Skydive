extends RefCounted

const N = 49
const CELL = 32
const CENTER = Vector2i(24,24)
const BASE = Vector2(784,784)
var terrain = {}
var objects = {}
var blocked = {}
var supplies = {}
var targets = []
var sites = []
var owners = {}
var scars = {}
var revision = 0
var build_rev = 0
var solids = {}
# Name, wood, stone, scrap, durability, solid
const PLACEABLE=[0,1,2,3,4,5,6,7,8,9,11,12]
const TOOLS = [
	["TIMBER WALL",2,0,0,32,true],["STONE WALL",0,3,0,72,true],
	["GATE",3,0,1,40,true],["PLANK FLOOR",1,0,0,16,false],
	["CAMPFIRE",2,2,0,24,false],["GARDEN BED",1,0,0,12,false],
	["DIG CHANNEL",0,0,0,1,true],["BANK OR DAM",0,2,0,26,true],
	["FILL GROUND",0,0,0,1,false],["BRIDGE",2,0,0,18,false],
	["OPEN GATE",3,0,1,40,false],["WELL",3,5,2,50,false],["RAIN BARREL",3,0,1,18,false]]
var graph = AStarGrid2D.new()
var rng = RandomNumberGenerator.new()

func pos(c):
	return Vector2(c) * CELL + Vector2(16,16)

func cell(p):
	return Vector2i((p / CELL).floor())

func prop(c,kind):
	objects[c] = kind
	blocked[c] = true

func road(a,b):
	var c = a
	while c != b:
		terrain[c] = 3
		if c.x != b.x and (c.y == b.y or rng.randf() < 0.5):
			c.x += signi(b.x-c.x)
		else:
			c.y += signi(b.y-c.y)
	terrain[b] = 3

func _init(world_seed):
	rng.seed = world_seed
	var noise = FastNoiseLite.new()
	noise.seed = world_seed
	noise.frequency = 0.13
	var reserved = {}
	for y in N:
		for x in N:
			var c = Vector2i(x,y)
			var v = noise.get_noise_2d(x,y)
			terrain[c] = 1 if v > 0.16 else (2 if v < -0.18 else 0)
			if x == 0 or x == N-1 or y == 0 or y == N-1:
				terrain[c] = 5
				prop(c,"fir1")
			elif c.distance_to(CENTER) < 4:
				terrain[c] = 4
	prop(CENTER,"radio")
	supplies[CENTER+Vector2i(2,1)] = 1
	supplies[CENTER+Vector2i(-2,1)] = 2
	var angle = rng.randf()*TAU
	for i in 6:
		var site = CENTER + Vector2i((Vector2.from_angle(angle+i*TAU/6)*rng.randi_range(15,19)).round())
		sites.append(site)
		road(CENTER,site)
		for y in range(-4,3):
			for x in range(-2,3):
				var c = site + Vector2i(x,y)
				reserved[c] = true
				if abs(x)<=1 and y>=-2 and y<0:
					blocked[c] = true
					owners[c] = site+Vector2i.UP
				if abs(x)<=1 and y>=0:
					terrain[c] = 3
		objects[site+Vector2i.UP] = "hut"
		supplies[site] = 0 if i%2==0 else 1
		supplies[site+Vector2i(2,0)] = 3
		if i%2==0:
			targets.append(site)
	# Isolated solids leave a connected network around each obstacle.
	for i in 1450:
		var c = Vector2i(rng.randi_range(2,46),rng.randi_range(2,46))
		if terrain[c]>=3 or reserved.has(c) or c.distance_to(CENTER)<4:
			continue
		var free = true
		for j in range(-1,2):
			for k in range(-1,2):
				if blocked.has(c+Vector2i(j,k)):
					free = false
		if not free:
			continue
		if rng.randf() < 0.07:
			supplies[c] = rng.randi_range(1,7)
		elif not supplies.has(c):
			prop(c,"rock" if rng.randf()<0.21 else ("fir"+str(rng.randi_range(0,2))))
	supplies[CENTER+Vector2i(3,2)] = 3
	supplies[CENTER+Vector2i(-3,2)] = 4
	graph.region = Rect2i(0,0,N,N)
	graph.cell_size = Vector2(CELL,CELL)
	graph.offset = Vector2(16,16)
	graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	for c in blocked:
		graph.set_point_solid(c)

func open(p):
	for offset in [Vector2(-5,-5),Vector2(5,5),Vector2(-5,5),Vector2(5,-5)]:
		var c = cell(p+offset)
		if blocked.has(c) or not terrain.has(c):
			return false
	return true

func slide(p,motion):
	if open(p+Vector2(motion.x,0)):
		p.x += motion.x
	if open(p+Vector2(0,motion.y)):
		p.y += motion.y
	return p

func trace(p,dir,reach,waterline=null):
	for i in range(0,int(reach),4):
		var c=cell(p+dir*i)
		if blocked.has(c):
			if waterline!=null and waterline.has(c) and waterline[c][0]==6: continue
			return float(i)
	return reach

func destroy(c):
	c = owners.get(c,c)
	if scars.has(c): return
	scars[c] = true
	if objects.get(c)=="hut":
		for k in owners:
			if owners[k]==c:
				blocked.erase(k)
				graph.set_point_solid(k,false)
				scars[k] = true
	objects.erase(c)
	blocked.erase(c)
	graph.set_point_solid(c,false)
	revision+=1

func restore_hut(c):
	objects[c]="hut"
	for q in owners:
		if owners[q]!=c: continue
		scars.erase(q)
		blocked[q]=true
		graph.set_point_solid(q,true)
	revision+=1

func restore():
	prop(CENTER,"radio")
	graph.set_point_solid(CENTER,true)
	scars.erase(CENTER)
	revision+=1

func set_structure(c,kind):
	if solids.has(c):
		solids.erase(c)
		blocked.erase(c)
		graph.set_point_solid(c,false)
	if kind>=0 and TOOLS[kind][5]:
		solids[c]=true
		blocked[c]=true
		graph.set_point_solid(c,true)

# The truck fills two cells. It can only appear or go, never move.
var parked = null

func park(s):
	var at=s.get("truck",{}).get("at",null)
	if at==parked: return
	for spot in [[parked,false],[at,true]]:
		if spot[0]==null: continue
		for x in 2:
			var c=spot[0]+Vector2i(x,0)
			if spot[1]: blocked[c]=true
			else: blocked.erase(c)
			graph.set_point_solid(c,spot[1])
	parked=at

func apply_changes(s):
	park(s)
	if revision==s.version and build_rev==s.build_rev: return
	for k in solids.keys(): set_structure(k,-1)
	build_rev=s.build_rev
	for i in s.broken.size():
		var c = Vector2i(i%N,i/N)
		if s.broken[i] and not scars.has(c): destroy(c)
	for site in sites:
		var c=site+Vector2i.UP
		if scars.has(c) and not s.broken[c.y*N+c.x]: restore_hut(c)
	if scars.has(CENTER) and not s.broken[CENTER.y*N+CENTER.x]: restore()
	for k in s.builds: set_structure(k,s.builds[k][0])
	revision=s.version
