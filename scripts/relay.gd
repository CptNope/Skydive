extends RefCounted
# Host only. The first worker's saved mind owns the route and sequence.
# The actor carrying the water owns the one real bucket, even after a reroute.
const Supply=preload("res://scripts/water_supply.gd")
const W=preload("res://scripts/water.gd")
const FILL=.5
const PASS=.3
const STRIDE=91.
const SEARCH=16
var retry={}
var assigned={}

static func open(r,c):
	return r.map.terrain.has(c) and not r.map.blocked.has(c) and not r.state.fires.has(c)

# Seed the search with safe throwing positions. Walk backwards to the first
# reachable bank, never across a wall or an active fire.
static func route(r,brain,target,loaded):
	var parent={}
	var queue=[]
	for y in range(-2,3):
		for x in range(-2,3):
			var c=target+Vector2i(x,y)
			if not open(r,c) or not brain.clear_throw(r,r.map.pos(c),target): continue
			if x*x+y*y>2 and not r.map.objects.has(target): continue
			parent[c]=c
			queue.append(c)
	if queue.is_empty():
		for y in range(-2,3):
			for x in range(-2,3):
				var c=target+Vector2i(x,y)
				if open(r,c) and brain.clear_throw(r,r.map.pos(c),target):
					parent[c]=c
					queue.append(c)
	var i=0
	while i<queue.size() and i<650:
		var c=queue[i]
		i+=1
		if loaded!=null and c==loaded:
			var road=[c]
			while parent[c]!=c:
				c=parent[c]
				road.append(c)
			return [null,road]
		if loaded==null:
			for side in W.SIDE:
				var source=c+side
				if not Supply.available(r.state,source): continue
				var road=[c]
				while parent[c]!=c:
					c=parent[c]
					road.append(c)
				return [source,road]
		for side in W.SIDE:
			var q=c+side
			if parent.has(q) or not open(r,q) or q.distance_squared_to(target)>SEARCH*SEARCH: continue
			parent[q]=c
			queue.append(q)
	return []

static func stop(a,b):
	for key in ["splash","responding","duty","handoff","work_aim","labor","bucket_at","catch_at"]:
		a.erase(key)
	for key in ["rescue","line","station"]: b.erase(key)
	b.plan=0.
	b.route.clear()

static func face(a,point):
	a.work_aim=a.pos.direction_to(point)
	a.left=a.work_aim.x<0.

static func path(r,start,goal):
	if start==goal: return [goal]
	var queue=[start]
	var parent={}
	parent[start]=start
	var i=0
	while i<queue.size() and i<480:
		var c=queue[i]
		i+=1
		for side in W.SIDE:
			var q=c+side
			if parent.has(q) or not open(r,q): continue
			parent[q]=c
			if q==goal:
				var result=[goal]
				while parent[q]!=start:
					q=parent[q]
					result.push_front(q)
				return result
			queue.append(q)
	return []

# Each participant covers a leg. Neighbours meet on distinct adjacent
# squares, so even a small crew can work a long or winding route.
func recruit(r,brain,id,target):
	var s=r.state
	var a=s.life[id]
	var near=r.map.cell(a.pos)
	var loaded=near if a.get("pail",false) else null
	var plan=route(r,brain,target,loaded)
	if plan.is_empty(): return false
	var road=plan[1]
	var team=[]
	for other in s.life:
		var worker=s.life[other]
		if worker.has("flood") or worker.kind!=a.kind or worker.has("responding") or worker.hp<=0: continue
		if loaded!=null and other!=id: continue
		if loaded==null and worker.get("pail",false): continue
		var spot=r.map.cell(worker.pos)
		# Leave anyone caught in the fire free to escape. Assigning them
		# here would cancel the entire team's trip on the next tick.
		if s.fires.has(spot): continue
		if spot.distance_squared_to(target)>100 and spot.distance_squared_to(road[0])>64: continue
		team.append(other)
	if team.is_empty(): return false
	var ids=[]
	var stations=[]
	var count=mini(team.size(),mini(4,road.size()))
	for j in count:
		var first=road[roundi(float(j)*road.size()/count)]
		var last=road[roundi(float(j+1)*road.size()/count)-1]
		var goal=r.map.pos(first)
		team.sort_custom(func(u,v):return s.life[u].pos.distance_squared_to(goal)<s.life[v].pos.distance_squared_to(goal))
		var approach=[]
		while not team.is_empty():
			var who=team.pop_front()
			approach=path(r,r.map.cell(s.life[who].pos),first)
			if not approach.is_empty():
				ids.append(who)
				stations.append({"start":first,"end":last,"path":approach})
				break
		if approach.is_empty():
			if ids.is_empty(): return false
			stations.back().end=road.back()
			break
	for j in ids.size():
		var who=ids[j]
		var worker=s.life[who]
		var b=r.ecology.minds[who]
		if b.has("hunt"): r.Life.Scavenge.stop(worker,b)
		if b.has("job"): r.Life.Settlement.cancel(worker,b)
		for key in ["upgrade","act","mag"]: worker.erase(key)
		b.route.clear()
		b.station=stations[j]
		worker.responding=target
		worker.duty="TO WATER" if j==0 else "IN LINE"
	r.ecology.minds[ids[0]].line={"team":ids,"source":plan[0],"target":target,"until":s.time+16.}
	run_line(r,brain,r.ecology.minds[ids[0]].line)
	return true

static func advance_worker(r,brain,worker,station,goal):
	if worker.pos.distance_to(r.map.pos(goal))<2.: return 1
	if station.path.is_empty() or station.path.back()!=goal:
		station.path=path(r,r.map.cell(worker.pos),goal)
	if station.path.is_empty(): return -1
	var speed=STRIDE*W.pace(r.state,r.map.cell(worker.pos))
	if not brain.follow(r,worker,station.path,speed,.1): return -1
	return 0

static func wait(a,now,duration):
	if not a.has("bucket_at"): a.bucket_at=now
	return now-a.bucket_at+.00001>=duration

# Count non-overlapping throws in reach of the last station. A long
# line can refill behind the first pass while the front worker throws.
static func targets(r,brain,line,at):
	var cells=[]
	var s=r.state
	if s.fires.has(line.target) and not brain.claimed.has(line.target):
		cells.append(line.target)
	if line.team.size()>1:
		for c in s.fires:
			if brain.claimed.has(c) or not brain.clear_throw(r,at,c): continue
			if cells.any(func(q): return c.distance_squared_to(q)<2): continue
			cells.append(c)
	return cells

static func transfer(s,a,next):
	if a.pos.distance_to(next.pos)>36.: return false
	face(a,next.pos)
	face(next,a.pos)
	a.duty="PASSING"
	next.duty="RECEIVING"
	if not next.has("catch_at"): next.catch_at=s.time
	if wait(a,s.time,PASS):
		a.erase("bucket_at")
		a.erase("handoff")
		a.erase("pail")
		a.duty="IN LINE"
		next.erase("catch_at")
		next.pail=true
		next.duty="CARRYING"
	return true

func progress(r,brain,line):
	var s=r.state
	var minds=r.ecology.minds
	var ids=line.team
	if s.time>=line.until: return false
	var carried=0
	for who in ids:
		if not s.life.has(who) or not minds[who].has("station"): return false
		var a=s.life[who]
		if a.has("flood") or a.hp<=0 or a.get("responding")!=line.target or s.fires.has(r.map.cell(a.pos)): return false
		if a.get("pail",false): carried+=1
	var supplied=line.source!=null and Supply.available(s,line.source)
	if carried==0 and not supplied: return false
	var last=s.life[ids.back()]
	var at=r.map.pos(minds[ids.back()].station.end)
	var pending=targets(r,brain,line,at)
	if pending.is_empty(): return false
	if line.target!=pending[0]:
		last.erase("splash")
		last.erase("labor")
		line.target=pending[0]
	for c in pending: brain.claimed[c]=ids[0]
	var ready=[]
	for j in ids.size():
		var a=s.life[ids[j]]
		var post=minds[ids[j]].station
		if not open(r,post.start) or not open(r,post.end): return false
		a.responding=line.target
		var full=a.get("pail",false)
		var moving=advance_worker(r,brain,a,post,post.end if full else post.start)
		if moving<0: return false
		ready.append(moving==1)
		if a.has("splash") or a.has("bucket_at"): continue
		a.duty="CARRYING" if full else ("TO WATER" if j==0 and moving==0 else "IN LINE")
		if moving==1 and j>0 and not full: face(a,r.map.pos(minds[ids[j-1]].station.end))
	if ready.back() and last.get("pail",false):
		if not brain.clear_throw(r,last.pos,line.target): return false
		if not last.has("splash"):
			face(last,r.map.pos(line.target))
			last.splash=s.time
			last.duty="DOUSING"
			last.labor=[6,s.time,brain.THROW]
		elif s.time-last.splash>=brain.THROW:
			last.erase("pail")
			last.erase("splash")
			last.erase("labor")
			last.duty="IN LINE"
			brain.throw_water(r,last,line.target)
			if pending.size()==1: return false
			line.until=s.time+12.
			ready[-1]=false
	for j in range(ids.size()-2,-1,-1):
		var a=s.life[ids[j]]
		var next=s.life[ids[j+1]]
		if not ready[j] or not ready[j+1] or not a.get("pail",false) or next.get("pail",false): continue
		a.handoff=ids[j+1]
		if not transfer(s,a,next): return false
		ready[j]=false
	var first=s.life[ids[0]]
	if ready[0] and not first.get("pail",false) and carried<pending.size() and supplied:
		first.duty="FILLING"
		face(first,r.map.pos(line.source))
		if wait(first,s.time,FILL):
			if not Supply.draw(s,line.source): return false
			first.erase("bucket_at")
			first.pail=true
			first.duty="CARRYING"
			r.cue("swing",first.pos,.58)
	elif first.get("duty")=="FILLING":
		first.erase("bucket_at")
		first.duty="IN LINE"
	return true

func run_line(r,brain,line):
	var active=progress(r,brain,line)
	for id in line.team:
		if not r.state.life.has(id): continue
		if active: assigned[id]=true
		else: stop(r.state.life[id],r.ecology.minds[id])

func update(r,brain):
	var s=r.state
	assigned.clear()
	var minds=r.ecology.minds
	for id in s.life:
		if minds[id].has("line"): run_line(r,brain,minds[id].line)
	# Release orphans after a death, or an older save with a free throw.
	for id in s.life:
		var a=s.life[id]
		if a.has("responding") and not assigned.has(id): stop(a,minds[id])
	if brain.danger.is_empty():
		retry.clear()
		return
	for loaded in [true,false]:
		for id in s.life:
			var a=s.life[id]
			if a.has("flood") or a.kind>=3 or assigned.has(id) or a.get("pail",false)!=loaded: continue
			var target=brain.pick(r,a,id)
			if target==null or s.time<retry.get(target,0.): continue
			if not recruit(r,brain,id,target) and not loaded: retry[target]=s.time+.6
