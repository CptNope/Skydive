extends RefCounted
# The host dispatches one reusable rescue craft per camp. The dock, crew,
# passenger and cargo are part of the normal save and multiplayer snapshot.
const Hull=preload("res://scripts/hull.gd")
const W=preload("res://scripts/water.gd")
const RAFT=Vector3i(3,0,0)
const BOAT=Vector3i(6,0,2)
const RANGE=10

static func valid(s):
	for a in s.life.values()+s.players.values():
		if not a is Dictionary: return false
		if a.has("aboard"):
			if not a.aboard is int or a.aboard<0 or a.aboard>=s.get("camps",[]).size(): return false
			if not s.camps[a.aboard].has("craft"): return false
	for camp in s.get("camps",[]):
		if not camp.has("craft"): continue
		var b=camp.craft
		if not b is Dictionary or b.get("kind") not in [0,1] or not s.has("water"): return false
		if not Hull.valid(b): return false
		if not b.get("dock") is Vector2i or not W.inside(b.dock): return false
		if not b.get("pos") is Vector2 or not b.pos.is_finite(): return false
		if not W.inside(Vector2i((b.pos/32.).floor())): return false
		if not b.get("recovered",0) is int or b.get("crate",0) not in range(8): return false
		if not b.has("trip"): continue
		var j=b.trip
		if not j is Dictionary or j.get("group") not in ["life","players","drops","loot","wrecks","raids"]: return false
		if not j.get("pilot") is int or not j.get("until") is float or not j.get("item") is int: return false
		if j.get("stage") not in ["bank","build","out","back","empty"]: return false
		if j.group=="loot":
			if not j.get("target") is Vector2i or not W.inside(j.target): return false
		elif not j.get("target") is int: return false
		if not j.get("walk") is Array or not j.get("route",[]) is Array: return false
		for pos in j.walk:
			if not pos is Vector2 or not pos.is_finite(): return false
		for c in j.get("route",[]):
			if not c is Vector2i or not W.inside(c): return false
	return true

static func navigable(r,c):
	var s=r.state
	return W.inside(c) and W.depth(s,c)>=W.WET and W.kind(s,c) in [-1,6,9,10] and (not r.map.blocked.has(c) or W.kind(s,c)==6) and not s.get("fires",{}).has(c)

static func shore(r,c):
	return W.inside(c) and not r.map.blocked.has(c) and W.depth(r.state,c)<W.WET and not r.state.get("fires",{}).has(c) and not r.Truck.occupies(r.state,c)

static func route(parent,c):
	var cells=[c]
	while parent[c]!=c:
		c=parent[c]
		cells.push_front(c)
	return cells

# Work outwards from the caller. The pilot must be able to reach the
# launch on foot. Never take a straight-line shortcut across a bank.
static func launch(r,worker,goal,dock):
	var from=r.map.cell(worker.pos)
	var parent={goal:goal}
	var queue=[goal]
	var head=0
	var best=[]
	var cost=INF
	while head<queue.size() and head<196:
		var c=queue[head]
		head+=1
		for side in W.SIDE:
			var q=c+side
			if parent.has(q): continue
			parent[q]=c
			if navigable(r,q):
				queue.append(q)
				continue
			if (dock!=null and q!=dock) or not shore(r,q): continue
			var walk=Array(r.map.graph.get_point_path(from,q))
			if walk.is_empty() or walk.size()>24: continue
			if walk.any(func(pt):return W.depth(r.state,r.map.cell(pt))>=W.DEEP or r.state.get("fires",{}).has(r.map.cell(pt))): continue
			var score=walk.size()+.45*q.distance_to(goal)
			if score<cost:
				cost=score
				best=[walk,q]
	return best

static func afloat(r,from,goal):
	if from==goal: return [goal]
	var parent={from:from}
	var queue=[from]
	var head=0
	while head<queue.size() and head<240:
		var c=queue[head]
		head+=1
		for side in W.SIDE:
			var q=c+side
			if parent.has(q): continue
			parent[q]=c
			if q==goal and (navigable(r,q) or shore(r,q)): return route(parent,q)
			if navigable(r,q): queue.append(q)
	return []

static func location(r,job):
	var s=r.state
	var id=job.target
	if job.group=="raids":
		var p=s.players.get(id)
		return r.map.cell(p.boat.pos) if p!=null and p.hp>0 and r.Helm.aboard(p) else null
	if not s.get(job.group,{}).has(id): return null
	if job.group=="players" and (s.players[id].get("boat",{}).get("pilot",false) or s.players[id].has("ferried")): return null
	match job.group:
		"loot": return id if s.loot[id]==job.item else null
		"drops": return r.map.cell(s.drops[id][0])
		_: return r.map.cell(s[job.group][id].pos)

static func request(r,k,group,id):
	var s=r.state
	var camp=s.camps[k]
	var res=r.Life.Settlement
	var job={"group":group,"target":id,"item":s.loot[id] if group=="loot" else -1}
	var c=location(r,job)
	if c==null or c.distance_squared_to(camp.at)>RANGE*RANGE or not navigable(r,c): return false
	if group in ["players","life"] and (W.depth(s,c)<W.DEEP or not r.Flood.exposed(s,c)): return false
	if not W.SIDE.any(func(v):return navigable(r,c+v)): return false
	for other in s.camps:
		var busy=other.get("craft",{}).get("trip",{})
		if busy.get("group")==group and busy.target==id: return false
	if group=="life" and s.life.values().any(func(a):return a.get("aid")==id): return false
	var boat=camp.get("craft",{})
	var kind=boat.get("kind",1 if res.enough(camp.stock,BOAT) else 0)
	if not boat.has("dock") and not res.enough(camp.stock,RAFT): return false
	for who in s.life:
		var worker=s.life[who]
		if worker.has("ferried") or worker.kind!=k or worker.has("trapped") or worker.has("aid") or worker.has("tow") or worker.has("responding") or worker.has("waiting"): continue
		if group=="life" and who==id: continue
		if r.map.cell(worker.pos).distance_squared_to(camp.at)>100 or W.wet(s,r.map.cell(worker.pos)): continue
		var path=launch(r,worker,c,boat.get("dock"))
		if path.is_empty(): continue
		var mind=r.ecology.minds[who]
		if mind.has("job"): res.cancel(worker,mind)
		if mind.has("hunt"): r.Life.Scavenge.stop(worker,mind)
		r.Life.Evacuation.reset(worker,mind)
		worker.sailor=true
		worker.flood="TO SHORE"
		boat.kind=kind
		boat.dock=path[1]
		boat.pos=r.map.pos(path[1])
		job.pilot=who
		job.walk=path[0]
		job.stage="bank"
		job.until=s.time+38.
		boat.trip=job
		camp.craft=boat
		if group=="players": r.message(s.players[id],"RESCUE INBOUND / MOVE TO DECLINE")
		if group=="life":
			var a=s.life[id]
			var b=r.ecology.minds[id]
			if b.has("job"): res.cancel(a,b)
			if b.has("hunt"): r.Life.Scavenge.stop(a,b)
			a.waiting=true
			a.flood="STRANDED"
		return true
	return false

static func dispatch(r,k):
	var s=r.state
	var camp=s.camps[k]
	if camp.get("craft",{}).has("trip") or s.has("surges"): return
	if not camp.has("craft") and camp.stock.x<RAFT.x: return
	# A downed or stationary friendly player gets first priority. Walking
	# or swimming under your own control cancels pickup before boarding.
	if not r.Standing.hostile(s,k):
		for id in s.players:
			var p=s.players[id]
			if not p.has("aboard") and (p.hp<=0 or s.time>=p.get("adrift",INF)) and request(r,k,"players",id): return
	for id in s.life:
		var a=s.life[id]
		if a.has("ferried") or a.kind!=k or a.has("tow") or a.has("aid") or a.has("waiting") or a.has("sailor") or a.has("aboard"): continue
		if W.depth(s,r.map.cell(a.pos))>=9 and request(r,k,"life",id): return
	for id in s.get("wrecks",{}):
		if s.time>=s.wrecks[id].at+5. and request(r,k,"wrecks",id): return
	for c in s.loot:
		if W.depth(s,c)>=W.WET and request(r,k,"loot",c): return
	for id in s.drops:
		if W.depth(s,r.map.cell(s.drops[id][0]))>=W.WET and request(r,k,"drops",id): return
	if r.Standing.hostile(s,k) and s.time>=camp.get("raid_at",0.):
		for id in s.players:
			if r.Helm.aboard(s.players[id]) and request(r,k,"raids",id):
				camp.raid_at=s.time+30.
				return

static func landing(r,start):
	var seen={start:true}
	var queue=[start]
	var i=0
	while i<queue.size() and i<256:
		var c=queue[i]
		i+=1
		if shore(r,c): return c
		for side in W.SIDE:
			var q=c+side
			if seen.has(q): continue
			seen[q]=true
			if shore(r,q): return q
			if navigable(r,q): queue.append(q)
	return null

static func deposit(r,boat):
	if not boat.has("crate"): return true
	var at=r.map.cell(boat.pos)
	var seen={at:true}
	var queue=[at]
	var head=0
	while head<queue.size() and head<24:
		var c=queue[head]
		head+=1
		for v in W.SIDE:
			if not seen.has(c+v) and shore(r,c+v):
				seen[c+v]=true
				queue.append(c+v)
		if shore(r,c) and not r.state.loot.has(c) and not r.state.plots.has(c) and not r.state.builds.has(c):
			r.state.loot[c]=boat.crate
			boat.erase("crate")
			return true
	return false

static func release(r,camp,landed):
	var s=r.state
	var boat=camp.craft
	var j=boat.trip
	var pilot=s.life.get(j.pilot)
	if pilot!=null:
		pilot.erase("sailor")
		pilot.erase("flood")
		pilot.erase("labor")
		r.ecology.minds[j.pilot].plan=0.
	if landed: Hull.Wreck.deliver(r,camp)
	if j.group in ["players","life"] and s[j.group].has(j.target):
		var a=s[j.group][j.target]
		a.erase("waiting")
		if j.group=="life": a.erase("flood")
		if a.has("aboard"):
			a.erase("aboard")
			a.pos=boat.pos
			if landed:
				a.erase("trapped")
				var guard=r.Flood.guard(camp)
				guard.saved+=1
				r.ecology.news(r,"RESCUE / SAFE ASHORE")
	elif landed and (boat.has("crate") or (j.group=="wrecks" and j.stage=="back") or (j.group=="drops" and s.drops.has(j.target))):
		if not deposit(r,boat):
			boat.pending=true
			boat.erase("trip")
			return
		boat.recovered=boat.get("recovered",0)+1
		r.ecology.news(r,"SUPPLIES / BROUGHT ASHORE")
	boat.erase("trip")
	if not boat.get("built",false): camp.erase("craft")

static func step(r,camp,dt):
	var s=r.state
	var boat=camp.craft
	var j=boat.trip
	if Hull.locked(boat): return
	var pilot=s.life.get(j.pilot)
	var target=location(r,j)
	if pilot==null:
		if j.stage in ["bank","build"]:
			release(r,camp,false)
			return
		# A passenger or drifting hull can finish a return, never a pickup.
		if j.stage=="out": j.stage="empty"
		pilot={"pos":boat.pos}
	if j.stage in ["bank","build"]:
		if j.group=="players" and target!=null and s.players[j.target].hp>0 and s.players[j.target].get("moving",false):
			release(r,camp,false)
			return
		if s.time>j.until or target==null or not (shore(r,boat.dock) or (navigable(r,boat.dock) and r.map.cell(pilot.pos)==boat.dock)) or not navigable(r,target):
			release(r,camp,false)
			return
		while not j.walk.is_empty() and pilot.pos.distance_to(j.walk[0])<3.: j.walk.pop_front()
		if not j.walk.is_empty():
			var dir=pilot.pos.direction_to(j.walk[0])
			pilot.left=dir.x<0
			pilot.pos=r.map.slide(pilot.pos,dir*dt*52.)
			return
		if not boat.get("built",false):
			var price=BOAT if boat.kind==1 else RAFT
			if not r.Life.Settlement.enough(camp.stock,price):
				release(r,camp,false)
				return
			if j.stage=="bank":
				j.stage="build"
				pilot.labor=[24+boat.kind,s.time,1.6+boat.kind]
				pilot.work_aim=pilot.pos.direction_to(r.map.pos(target))
				return
			if s.time<pilot.labor[1]+pilot.labor[2]: return
			camp.stock-=price
			boat.built=true
			pilot.erase("labor")
			r.cue("metal",pilot.pos)
		j.stage="out"
		pilot.flood="ROWING"
	if j.stage=="out":
		# Rescue missions keep priority. Outbound salvage crews can intercept
		# a rival that is returning with cargo on the same stretch of water.
		if j.group in ["loot","drops","wrecks"] and navigable(r,r.map.cell(boat.pos)):
			for other in s.camps.size():
				var rival=s.camps[other].get("craft",{})
				if rival.get("trip",{}).get("stage")!="back": continue
				if not (rival.has("haul") or rival.has("crate") or rival.trip.group=="drops"): continue
				if Hull.grapple(r,-1-pilot.kind,-1-other):
					pilot.flood="BOARDING"
					return
		if target==null or s.time>j.until or not navigable(r,target) or (j.group=="players" and s.players[j.target].hp>0 and s.players[j.target].get("moving",false)):
			j.stage="empty"
		elif j.group=="raids" and navigable(r,r.map.cell(boat.pos)) and boat.pos.distance_to(s.players[j.target].pos)<=Hull.REACH:
			var k=pilot.kind
			if Hull.grapple(r,-1-k,j.target):
				pilot.flood="BOARDING"
				return
			j.stage="empty"
		elif boat.pos.distance_to(r.map.pos(target))<12.:
			if j.group in ["players","life"]:
				var passenger=s[j.group][j.target]
				passenger.aboard=pilot.kind
				if j.group=="players": r.message(passenger,"ABOARD / RETURNING TO SHORE")
				passenger.erase("waiting")
				if j.group=="life": passenger.flood="ASSISTED"
				pilot.flood="RESCUING"
			else:
				if j.group=="wrecks": Hull.Wreck.collect(s,boat,j.target)
				if j.group=="loot":
					boat.crate=s.loot[j.target]
					s.loot.erase(j.target)
				pilot.flood="SALVAGING"
			j.stage="back"
	var at=r.map.cell(boat.pos)
	if j.stage!="out" and not shore(r,boat.dock):
		var alternate=landing(r,at)
		if alternate==null: return
		boat.dock=alternate
	var goal=target if j.stage=="out" else boat.dock
	if goal==boat.dock and boat.pos.distance_to(r.map.pos(goal))<4.:
		pilot.pos=r.map.pos(goal)
		boat.pos=pilot.pos
		release(r,camp,j.stage=="back")
		return
	if not j.has("route") or j.route.is_empty() or j.route.back()!=goal or (j.route[0]!=goal and j.route[0]!=at and not navigable(r,j.route[0])):
		j.route=afloat(r,at,goal)
	if j.route.is_empty():
		if j.stage=="out": j.stage="empty"
		elif shore(r,at):
			boat.dock=at
			release(r,camp,j.stage=="back")
		else:
			# Flooded landing or a newly closed gate. Find a reachable bank.
			var alternate=landing(r,at)
			if alternate!=null: boat.dock=alternate
		return
	var point=r.map.pos(j.route[0])
	boat.pos=boat.pos.move_toward(point,dt*(78. if boat.kind else 55.)*(1.-boat.get("bilge",0.)*.006))
	if boat.pos==point: j.route.pop_front()
	pilot.pos=boat.pos
	if j.stage=="back":
		if j.group in ["players","life"] and s[j.group].has(j.target): s[j.group][j.target].pos=boat.pos
		if j.group=="drops" and s.drops.has(j.target): s.drops[j.target][0]=boat.pos

static func update(r,dt):
	var s=r.state
	if not s.has("water"): return
	for id in s.players:
		var p=s.players[id]
		# A reconnect can restore a guest after their original trip ended.
		if p.has("aboard"):
			var trip=s.camps[p.aboard].get("craft",{}).get("trip",{})
			if trip.get("group")!="players" or trip.target!=id: p.erase("aboard")
		if p.has("ferried") or p.get("boat",{}).get("pilot",false) or p.get("moving",false) or W.depth(s,r.map.cell(p.pos))<9: p.erase("adrift")
		elif not p.has("adrift"): p.adrift=s.time+2.
	for k in s.camps.size():
		var camp=s.camps[k]
		if Hull.locked(camp.get("craft",{})): continue
		if camp.get("craft",{}).has("pending"):
			if deposit(r,camp.craft):
				camp.craft.recovered=camp.craft.get("recovered",0)+1
				camp.craft.erase("pending")
		elif camp.get("craft",{}).has("trip"): step(r,camp,dt)
		elif floori(s.time+.00001)!=floori(s.time-dt+.00001) or (camp.has("guard") and not camp.guard.has("launch_check")):
			if camp.has("guard"): camp.guard.launch_check=true
			dispatch(r,k)
