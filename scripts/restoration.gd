extends RefCounted
# The host remembers what stood on each site. This ledger stays in saves,
# while the visible job, stock and resulting buildings travel to clients.
const F=preload("res://scripts/forest.gd")
const W=preload("res://scripts/water.gd")
const CABIN=-2
const PLOT=-1
const REBUILD=7
const REPAIR=8
const PLANT=9

static func remember(r,c,kind):
	var s=r.state
	var tile=s.builds.get(c,[])
	var crop=s.plots.get(c,[])
	if kind==r.Fire.GRASS and crop.is_empty(): return
	if kind==r.Fire.TREE: return
	var type=CABIN if kind==r.Fire.HOUSE else (PLOT if tile.is_empty() else tile[0])
	var team=0
	for k in range(1,3):
		if s.camps[k].at.distance_squared_to(c)<s.camps[team].at.distance_squared_to(c): team=k
	var role=-1
	if tile.size()>=4:
		team=tile[2]
		role=tile[3]
	var operator=s.get("water",{}).get("controls",{}).get(c,-1)
	if operator>=0: team=operator
	if not s.has("recovery"): s.recovery={}
	var seed=-1 if crop.is_empty() else crop[0]
	if s.recovery.has(c) and s.recovery[c].type==type: return
	s.recovery[c]={"team":team,"type":type,"role":role,"seed":seed,"grower":not crop.is_empty() and crop[2],
		"managed":operator>=0,"burned":s.time,"span":crop[3] if crop.size()>3 else 16.}

static func valid(entries):
	if not entries is Dictionary or entries.size()>W.SIZE: return false
	for c in entries:
		var e=entries[c]
		if not c is Vector2i or not W.inside(c) or not e is Dictionary: return false
		if e.get("team") not in [0,1,2] or e.get("type") not in [CABIN,PLOT,0,1,2,3,5,9,10,11,12]: return false
		if e.get("role") not in [-1,0,1,2] or e.get("seed") not in [-1,0,1]: return false
		if typeof(e.get("burned",0.)) not in [TYPE_INT,TYPE_FLOAT]: return false
		if not e.get("grower") is bool or typeof(e.get("span")) not in [TYPE_INT,TYPE_FLOAT]: return false
	return true

static func repair(r,c,e):
	if e.type==CABIN: return r.map.objects.get(c)=="hut"
	return e.type>=0 and W.kind(r.state,c)==e.type

static func cost(r,c,e):
	if repair(r,c,e): return Vector3i(1,0,0)
	if e.role>=0: return r.Life.Settlement.COST[e.role]
	if e.type==CABIN: return Vector3i(8,3,1)
	if e.type==PLOT: return Vector3i(1,0,0)
	var t=F.TOOLS[2 if e.type==10 else e.type]
	return Vector3i(t[1],t[2],t[3])

static func footprint(r,c,e):
	if e.type!=CABIN: return [c]
	var cells=[]
	for q in r.map.owners:
		if r.map.owners[q]==c: cells.append(q)
	return cells

static func possible(r,c,e,finish=false):
	var s=r.state
	var intact=repair(r,c,e)
	var cells=footprint(r,c,e)
	if cells.is_empty(): return false
	for q in cells:
		for off in [Vector2i.ZERO]+W.SIDE:
			if s.get("fires",{}).has(q+off): return false
		if intact: continue
		if r.Truck.occupies(s,q) or s.loot.has(q) or s.plots.has(q): return false
		for bag in s.drops.values():
			if r.map.cell(bag[0])==q: return false
		if e.type in [2,9,10] and W.cut(s,q):
			if W.kind(s,q)!=6: return false
		elif s.builds.has(q) or r.map.blocked.has(q) or W.wet(s,q): return false
		if e.type==9 and not W.cut(s,q): return false
		if finish and r.occupied(q): return false
	return true

# A restored obstacle must not close the only surviving exit. Test the
# surrounding walkable cells before committing any materials.
static func safe(r,cells):
	var ring=[]
	var grid=r.map.graph
	for c in cells:
		for side in W.SIDE:
			var q=c+side
			if q not in cells and q not in ring and r.map.terrain.has(q) and not r.map.blocked.has(q): ring.append(q)
	if ring.size()<2: return true
	var connected=[]
	for q in ring:
		if not grid.get_point_path(ring[0],q).is_empty(): connected.append(q)
	for c in cells: grid.set_point_solid(c,true)
	var ok=true
	for q in connected:
		if grid.get_point_path(ring[0],q).is_empty(): ok=false
	for c in cells: grid.set_point_solid(c,r.map.blocked.has(c))
	return ok

static func choose(r,a,b,claimed):
	var s=r.state
	var camp=s.camps[a.kind]
	var queue=s.get("recovery",{})
	var candidates=[]
	for c in queue:
		var e=queue[c]
		if e.team!=a.kind or claimed.has(c): continue
		if not possible(r,c,e): continue
		var priority=0 if e.role>=0 or e.type==CABIN else (2 if e.type==PLOT else 1)
		candidates.append([priority*100+c.distance_to(camp.at),c])
	candidates.sort_custom(func(x,y): return x[0]<y[0])
	for pair in candidates:
		var c=pair[1]
		var e=queue[c]
		if not r.Life.Settlement.enough(camp.stock,cost(r,c,e)): continue
		var task=REPAIR if repair(r,c,e) else (PLANT if e.type==PLOT else REBUILD)
		if r.Life.Settlement.assign(r,a,b,task,c,e.type): return true
	return false

static func finish(r,a,j):
	var s=r.state
	var c=j.cell
	var e=s.get("recovery",{}).get(c)
	if e==null or e.team!=a.kind or e.type!=j.data or not possible(r,c,e,true): return
	var fixing=repair(r,c,e)
	if (j.kind==REPAIR)!=fixing: return
	var camp=s.camps[a.kind]
	var price=cost(r,c,e)
	if not r.Life.Settlement.enough(camp.stock,price): return
	if not fixing and (e.type==CABIN or e.type in [0,1,2]) and not safe(r,footprint(r,c,e)): return
	if e.type==CABIN:
		r.damage.erase(c)
		if not fixing:
			r.map.restore_hut(c)
			s.broken[W.index(c)]=0
			s.version=r.map.revision
	elif e.type>=0:
		if fixing:
			s.builds[c][1]=F.TOOLS[e.type][4]
		else:
			r.structure(c,e.type)
			if e.get("managed",false) and e.type in [2,10] and W.cut(s,c): s.water.controls[c]=a.kind
			if e.role>=0:
				s.builds[c].append_array([a.kind,e.role])
				r.Life.Settlement.recount(r,a.kind)
	if e.seed>=0 and not s.plots.has(c):
		s.plots[c]=[e.seed,s.time+e.span,e.grower,e.span]
	camp.stock-=price
	camp.recovered=camp.get("recovered",0)+1
	s.recovery.erase(c)
	r.cue("metal",a.pos)
	r.ecology.news(r,r.Life.Settlement.NAMES[a.kind]+" / "+["REBUILT","REPAIRED","REPLANTED"][j.kind-REBUILD]+" "+("CABIN" if e.type==CABIN else ("FIELD" if e.type==PLOT else F.TOOLS[e.type][0])))
