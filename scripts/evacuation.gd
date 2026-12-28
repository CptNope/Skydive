extends RefCounted
# Host-only navigation stays in the saved worker mind. Actors carry the
# visible task and partner id so clients can follow the same rescue.
const Flood=preload("res://scripts/flood.gd")
const W=preload("res://scripts/water.gd")

static func clear(r,c):
	return W.inside(c) and not r.map.blocked.has(c) and not r.state.get("fires",{}).has(c)

static func refuge(r,camp,c):
	if not clear(r,c) or W.wet(r.state,c) or W.cut(r.state,c): return false
	if c.distance_squared_to(camp.at)<16 or c.distance_squared_to(camp.guard.focus)<16: return false
	for v in W.SIDE:
		if Flood.exposed(r.state,c+v) or r.state.get("fires",{}).has(c+v): return false
	return true

static func path(r,camp,start,target=null):
	# Try a dry path first. Do not strand a crew inside a flooded ring.
	for shallow in [true,false]:
		var parent={start:start}
		var queue=[start]
		var head=0
		while head<queue.size() and head<380:
			var c=queue[head]
			head+=1
			if (c==target if target!=null else refuge(r,camp,c)):
				var cells=[c]
				while c!=start:
					c=parent[c]
					cells.push_front(c)
				return cells
			for v in W.SIDE:
				var next=c+v
				if parent.has(next) or not clear(r,next): continue
				if shallow and W.depth(r.state,next)>=W.DEEP and next!=target: continue
				queue.append(next)
				parent[next]=c
	return []

static func reset(a,b):
	for key in ["flood","aid","tow","trapped"]: a.erase(key)
	b.erase("exit_path")
	b.plan=0.
	b.route.clear()

static func prepare(r):
	var s=r.state
	var minds=r.ecology.minds
	var victims=[]
	var taken={}
	var pending={}
	for a in s.life.values():
		if a.has("aid"): pending[a.aid]=true
	for id in s.life:
		var a=s.life[id]
		if a.kind>=3 or a.has("ferried") or a.has("sailor") or a.has("waiting") or a.has("aboard"): continue
		var camp=s.camps[a.kind]
		if not camp.has("guard"): continue
		var b=minds[id]
		var c=r.map.cell(a.pos)
		if camp.guard.until<=s.time and not a.has("aid") and not a.has("tow") and not pending.has(id):
			if a.has("flood"): reset(a,b)
			continue
		if not a.has("flood"):
			if c.distance_squared_to(camp.at)>64: continue
			if b.has("job"): r.Life.Settlement.cancel(a,b)
			if b.has("hunt"): r.Life.Scavenge.stop(a,b)
			a.flood="EVACUATING"
		if a.has("aid"):
			if s.life.has(a.aid) and s.life[a.aid].get("trapped",0.)>s.time:
				taken[a.aid]=true
				continue
			reset(a,b)
			a.flood="EVACUATING"
		if a.has("tow"):
			if s.life.has(a.tow) and s.life[a.tow].get("aid")==id: continue
			a.erase("tow")
		if Flood.exposed(s,c) and (W.depth(s,c)>=9 or a.hp<5):
			a.trapped=s.time+10.
		if a.get("trapped",0.)>s.time:
			a.flood="STRANDED"
			victims.append(id)
		elif a.flood=="STRANDED":
			a.flood="EVACUATING"
			a.erase("trapped")
	for victim in victims:
		if taken.has(victim): continue
		var person=s.life[victim]
		var best=INF
		var helper=null
		var route=[]
		for id in s.life:
			var a=s.life[id]
			if a.has("ferried") or a.has("sailor") or a.has("waiting") or a.has("aboard") or a.kind!=person.kind or not a.has("flood") or a.has("trapped") or a.has("aid"): continue
			var dist=a.pos.distance_squared_to(person.pos)
			if dist>=best: continue
			var cells=path(r,s.camps[a.kind],r.map.cell(a.pos),r.map.cell(person.pos))
			if cells.is_empty(): continue
			helper=id
			best=dist
			route=cells
		if helper!=null:
			s.life[helper].aid=victim
			s.life[helper].flood="RESCUING"
			minds[helper].exit_path=route
			person.trapped=s.time+18.

static func walk(r,a,b,camp,step,target=null):
	var start=r.map.cell(a.pos)
	var route=b.get("exit_path",[])
	if route.is_empty() or (target!=null and target!=route.back()) or not clear(r,route[0]) or (target==null and not refuge(r,camp,route.back())):
		route=path(r,camp,start,target)
		b.exit_path=route
	while not route.is_empty() and a.pos.distance_to(r.map.pos(route[0]))<3.: route.pop_front()
	if route.is_empty(): return
	var dir=a.pos.direction_to(r.map.pos(route[0]))
	var speed=39. if a.flood=="ESCORTING" else 58.
	var next=r.map.slide(a.pos,dir*speed*step)
	if next.is_equal_approx(a.pos): route.clear()
	a.pos=next
	a.running=true
	a.left=dir.x<0

static func act(r,id,a,b,step):
	if not a.has("flood"): return false
	if a.has("ferried") or a.has("sailor") or a.has("waiting") or a.has("aboard") or a.has("tow") or a.flood=="STRANDED": return true
	var s=r.state
	var camp=s.camps[a.kind]
	if a.has("aid"):
		var person=s.life.get(a.aid)
		if person==null:
			reset(a,b)
			return false
		if not person.has("tow"):
			if a.pos.distance_to(person.pos)>14.:
				walk(r,a,b,camp,step,r.map.cell(person.pos))
				return true
			person.tow=id
			person.flood="ASSISTED"
			a.flood="ESCORTING"
			b.erase("exit_path")
		var gap=person.pos.distance_to(a.pos)
		if gap<20.:
			walk(r,a,b,camp,step)
		if gap>13.:
			person.pos=r.map.slide(person.pos,person.pos.direction_to(a.pos)*minf(gap-13.,step*54.))
			person.left=a.left
		if refuge(r,camp,r.map.cell(person.pos)) and refuge(r,camp,r.map.cell(a.pos)):
			camp.guard.saved+=1
			r.ecology.news(r,r.Life.Settlement.NAMES[a.kind]+" / RESCUE COMPLETE")
			reset(person,r.ecology.minds[a.aid])
			reset(a,b)
			a.flood="SHELTERED"
			person.flood="SHELTERED"
		return true
	if refuge(r,camp,r.map.cell(a.pos)):
		a.flood="SHELTERED"
	else:
		a.flood="EVACUATING"
		walk(r,a,b,camp,step)
	return true
