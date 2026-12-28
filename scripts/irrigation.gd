extends RefCounted
# A field has a lined sump, a plot and two adjacent collection points.
# Plans are saved with the camp. No terrain changes until a worker arrives.
const R=preload("res://scripts/reservoir.gd")
const Supply=preload("res://scripts/water_supply.gd")
const W=preload("res://scripts/water.gd")
const F=preload("res://scripts/forest.gd")
enum {WELL=10,BARREL,DIG,SOW,REAP,POUR}
const REACH=24
const RESERVE=2

static func valid(s):
	if not s.get("camps",[]) is Array: return false
	for c in s.get("water",{}).get("controls",{}):
		var team=s.water.controls[c]
		if team>=s.get("camps",[]).size() or not s.camps[team] is Dictionary: return false
		var field=s.camps[team].get("works")
		if not field is Dictionary or not field.get("pond") is Dictionary: return false
		if c not in [field.pond.get("inlet"),field.pond.get("gate")] or W.kind(s,c) not in [2,10]: return false
	for camp in s.get("camps",[]):
		if not camp is Dictionary: return false
		if not camp.has("works"): continue
		var f=camp.works
		if not f is Dictionary or not f.get("route") is Array: return false
		for key in ["plot","sump","well","barrel","tip"]:
			if not f.get(key) is Vector2i or not W.inside(f[key]): return false
		for key in ["plot","well","barrel"]:
			if f[key].distance_squared_to(f.sump)!=1: return false
		if not f.get("harvests") is int or f.harvests<0: return false
		if not f.get("steps") is int or f.steps<0 or f.steps+f.route.size()>REACH+1: return false
		if not f.get("search") is float or not f.get("water_at") is float: return false
		if f.has("pond") and not R.valid(f.pond): return false
		var prev=f.tip
		for c in f.route:
			if not c is Vector2i or not W.inside(c) or c.distance_squared_to(prev)!=1: return false
			prev=c
	return true

static func reserved(camp,c):
	if not camp.has("works"): return false
	var f=camp.works
	if f.has("pond") and R.reserved(f.pond,c): return true
	return c in [f.sump,f.plot,f.well,f.barrel]

static func clear(r,c):
	var s=r.state
	if c.x<1 or c.y<1 or c.x>=F.N-1 or c.y>=F.N-1 or c==F.CENTER: return false
	if r.map.objects.has(c) or r.map.owners.has(c) or c in r.map.sites: return false
	if s.get("recovery",{}).has(c) or r.Truck.occupies(s,c): return false
	if s.get("water",{}).get("beds",{}).has(c) or W.wet(s,c): return false
	return r.Life.Settlement.clear_site(r,c)

static func vacant(r,c):
	for camp in r.state.camps:
		if c-camp.at in camp.layout or reserved(camp,c): return false
	return clear(r,c)

static func survey(r,camp):
	# Rotate the open end of the sump toward the nearest river.
	var s=r.state
	var target=camp.at+Vector2i.DOWN*5
	var best=INF
	for c in s.get("water",{}).get("beds",{}):
		var d=camp.at.distance_squared_to(c)
		if d<best:
			best=d
			target=c
	var options=[]
	for y in range(-5,6):
		for x in range(-5,6):
			var c=camp.at+Vector2i(x,y)
			var radius=c.distance_squared_to(camp.at)
			if radius<8 or radius>26: continue
			options.append(c)
	options.sort_custom(func(a,b): return a.distance_to(target)+a.distance_to(camp.at)*1.4<b.distance_to(target)+b.distance_to(camp.at)*1.4)
	for c in options:
		if not vacant(r,c): continue
		if not W.SIDE.all(func(v):return vacant(r,c+v)): continue
		var out=Vector2i.DOWN
		for v in W.SIDE:
			if (c+v).distance_squared_to(target)<(c+out).distance_squared_to(target): out=v
		var across=Vector2i(out.y,-out.x)
		camp.works={"sump":c,"plot":c-out,"well":c-across,"barrel":c+across,
			"tip":c,"steps":0,"harvests":0,"route":[],"search":0.,"water_at":0.}
		return

static func source(s,c):
	if W.depth(s,c)<Supply.SCOOP: return false
	return s.water.get("beds",{}).has(c) or W.kind(s,c) in [6,9,10]

# Cardinal path from the unfinished end. Protect structures, sites, crops,
# loose supplies and every camp's planned lots. Never cut through a dam.
static func route(r,f):
	var s=r.state
	# Most inland camps have no source within budget. Avoid searching an
	# entire district on each retry, especially when many bags are present.
	var targets={}
	var lined=s.water.get("lined",{})
	for q in s.water.get("beds",{}).keys()+s.builds.keys():
		var gap=(q-f.tip).abs()
		if gap.x+gap.y+f.steps>REACH+1 or not source(s,q): continue
		if lined.has(q) and lined[q]==lined.get(f.sump,-1): continue
		targets[q]=true
	if targets.is_empty(): return []
	var queue=[f.tip]
	var parent={f.tip:f.tip}
	var dist={f.tip:0}
	var head=0
	while head<queue.size():
		var c=queue[head]
		head+=1
		for v in W.SIDE:
			var q=c+v
			if parent.has(q): continue
			parent[q]=c
			if targets.has(q):
				var result=[q]
				while c!=f.tip:
					result.push_front(c)
					c=parent[c]
				return result
			if dist[c]+f.steps>=REACH or not vacant(r,q): continue
			dist[q]=dist[c]+1
			queue.append(q)
	return []

static func cost(kind):
	if kind==6: return Vector3i(0,1,0)
	var t=F.TOOLS[kind]
	return Vector3i(t[1],t[2]+int(kind==9),t[3])

static func tap(s,f):
	for q in [f.barrel,f.well]:
		if W.kind(s,q)!=(Supply.BARREL if q==f.barrel else Supply.WELL): continue
		if s.cisterns.get(q,0)>RESERVE and Supply.available(s,q): return q
	return null

static func choose(r,a,b,claimed):
	var s=r.state
	var camp=s.camps[a.kind]
	var jobs=r.Life.Settlement
	if not camp.has("works"):
		if s.time<camp.get("survey_at",0.): return false
		camp.survey_at=s.time+30.
		survey(r,camp)
		if not camp.has("works"): return false
	var f=camp.works
	for q in [f.well,f.barrel]:
		var kind=Supply.WELL if q==f.well else Supply.BARREL
		if not claimed.has(q) and jobs.enough(camp.stock,cost(kind)) and clear(r,q):
			if jobs.assign(r,a,b,WELL if q==f.well else BARREL,q,kind): return true
	if W.kind(s,f.sump) not in [6,9]:
		if claimed.has(f.sump) or not clear(r,f.sump) or camp.stock.y<1: return false
		return jobs.assign(r,a,b,DIG,f.sump)
	if not claimed.has(f.plot):
		var crop=s.plots.get(f.plot)
		if crop==null and clear(r,f.plot) and s.plots.size()<48:
			if jobs.assign(r,a,b,SOW,f.plot): return true
		elif crop!=null and crop[2] and s.time>=crop[1]:
			if jobs.assign(r,a,b,REAP,f.plot): return true
	if W.depth(s,f.sump)<W.WET and s.time>=f.water_at and not claimed.has(f.sump):
		var q=tap(s,f)
		if q!=null and jobs.assign(r,a,b,POUR,f.sump,q): return true
	if f.has("pond") and R.build(r,a,b,claimed): return true
	if f.has("pond") and f.steps==0: return false
	if W.kind(s,f.tip) not in [6,9]: return false
	if f.route.size()==1 and not source(s,f.route[0]) and s.time>=f.search and not r.sky.get("drought",false):
		f.route.clear()
	if f.route.is_empty() and s.time>=f.search and not r.sky.get("drought",false):
		f.search=s.time+35.
		f.route=route(r,f)
	if f.route.size()<2: return false if f.has("pond") else R.build(r,a,b,claimed)
	if camp.stock.y<1: return false
	var tile=f.route.front()
	if not vacant(r,tile) or not source(s,f.route.back()):
		f.route.clear()
		return false
	if claimed.has(tile): return false
	if jobs.assign(r,a,b,DIG,tile): return true
	f.route.clear()
	return false

# Keep roads and narrow walkways passable. Use a plank crossing wherever
# blocking this tile would split the navigation graph.
static func crossing(r,c):
	if r.map.terrain[c]==3: return true
	var near=[]
	for v in W.SIDE:
		if not r.map.blocked.has(c+v): near.append(c+v)
	var graph=r.map.graph
	graph.set_point_solid(c,true)
	var bridge=near.any(func(q):return graph.get_point_path(near[0],q).is_empty())
	graph.set_point_solid(c,false)
	return bridge

static func finish(r,a,j):
	var s=r.state
	var camp=s.camps[a.kind]
	var f=camp.works
	var c=j.cell
	match j.kind:
		WELL,BARREL,DIG:
			if not clear(r,c): return
			var kind=j.data
			if j.kind==DIG:
				if c!=f.sump:
					if f.route.size()<2 or c!=f.route.front() or not vacant(r,c): return
					if W.kind(s,f.tip) not in [6,9] or not source(s,f.route.back()): return
				kind=9 if crossing(r,c) else 6
				if kind==6 and r.occupied(c): return
			var price=cost(kind)
			if not r.Life.Settlement.enough(camp.stock,price): return
			camp.stock-=price
			if j.kind==DIG:
				W.ensure(s)
				if not s.water.has("lined"): s.water.lined={}
				if c!=f.sump:
					f.route.pop_front()
					f.steps+=1
					f.tip=c
				r.structure(c,kind)
				s.water.lined[c]=a.kind
				r.cue("swing",a.pos)
			else:
				r.structure(c,kind)
				r.cue("metal",a.pos)
		SOW:
			if clear(r,c) and s.plots.size()<48: s.plots[c]=[0,s.time+24.,true,24.]
		REAP:
			if s.plots.has(c) and s.plots[c][2] and s.time>=s.plots[c][1]:
				s.plots.erase(c)
				s.food+=1
				f.harvests+=1
		POUR:
			if W.kind(s,c) not in [6,9] or W.depth(s,c)>=W.WET: return
			if r.map.cell(a.pos)!=j.data or tap(s,f)!=j.data or not Supply.draw(s,j.data): return
			s.water.depth[W.index(c)]+=Supply.SCOOP
			f.water_at=s.time+10.
