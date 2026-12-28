extends RefCounted
# A lined side pond joins the farm canal through a bidirectional sluice.
# There is no second water inventory. Each scoop and transfer uses grid depth.
const W=preload("res://scripts/water.gd")
const F=preload("res://scripts/forest.gd")
enum {EXCAVATE=16,DAM,SLUICE,OPEN,CLOSE}
const HIGH=34
const LOW=10
const TARGET=18

static func valid(p):
	if not p is Dictionary or not p.get("pool") is Array or p.pool.size() not in [1,2]: return false
	for key in ["tap","gate","dam"]:
		if not p.get(key) is Vector2i or not W.inside(p[key]): return false
	if p.has("inlet"):
		if not p.inlet is Vector2i or not W.inside(p.inlet): return false
		if not p.get("upstream") is Vector2i or not W.inside(p.upstream) or p.upstream.distance_squared_to(p.inlet)>1: return false
	var seen={}
	var last=null
	for c in [p.tap,p.gate]+p.pool+[p.dam]:
		if not c is Vector2i or not W.inside(c) or seen.has(c): return false
		if last!=null and last.distance_squared_to(c)!=1: return false
		seen[c]=true
		last=c
	return p.get("next") is float and p.get("manual") is float

static func reserved(p,c):
	return c in [p.tap,p.gate,p.dam] or c in p.pool

static func owned(s,c,k):
	return s.water.get("lined",{}).get(c,-1)==k and W.source(s,c)==0

# Walk the actual surviving canal, starting at the farm. Never convert
# a bridge, player cut or spring into a flood gate.
static func trunk(s,f,k):
	var cells=[f.sump]
	while cells.size()<26 and cells.back()!=f.tip:
		var at=cells.back()
		for v in W.SIDE:
			var c=at+v
			if c in cells or not owned(s,c,k) or W.kind(s,c) not in [6,9,10,2]: continue
			if f.has("pond") and c!=f.pond.tap and reserved(f.pond,c): continue
			cells.append(c)
			break
		if cells.back()==at: break
	return cells

static func intake(s,f,cells):
	var p=f.pond
	var start=cells.find(p.tap)
	if start<0: return
	for i in range(start+1,cells.size()):
		if W.kind(s,cells[i])==6:
			p.inlet=cells[i]
			p.upstream=cells[i+1] if i+1<cells.size() else f.route[0] if f.route.size()==1 else cells[i]
			return

static func survey(r,k,f):
	var farm=r.Life.Settlement.Irrigation
	var cells=trunk(r.state,f,k)
	# Inland farms can collect rain in a short extension of the sump.
	if cells.size()==1:
		var extension=f.sump+(f.sump-f.plot)
		if f.steps!=0 or not farm.vacant(r,extension) or farm.crossing(r,extension): return
		cells.append(extension)
	for size in [2,1]:
		for tap in cells.slice(1,6):
			for side in W.SIDE:
				var gate=tap+side
				if not farm.vacant(r,gate) or farm.crossing(r,gate) or r.occupied(gate): continue
				for dir in [side,Vector2i(side.y,-side.x),Vector2i(-side.y,side.x)]:
					var pool=[gate+dir]
					if size==2: pool.append(gate+dir*2)
					var dam=pool.back()+dir
					if not farm.vacant(r,dam) or farm.crossing(r,dam) or r.occupied(dam): continue
					if not pool.all(func(c):return farm.vacant(r,c) and r.map.terrain[c]!=3 and not r.occupied(c)): continue
					# A lateral connection would bypass the gate.
					var isolated=true
					for c in [gate]+pool:
						for v in W.SIDE:
							var q=c+v
							if q==tap and c==gate: continue
							if q==tap or W.cut(r.state,q) or r.state.water.get("beds",{}).has(q): isolated=false
					if not isolated: continue
					f.pond={"tap":tap,"gate":gate,"pool":pool,"dam":dam,"next":0.,"manual":0.}
					intake(r.state,f,cells)
					return

static func stored(s,p):
	var total=0
	for c in p.pool: total+=W.depth(s,c)
	return total

static func buckets(s,p):
	var total=0
	for c in p.pool: total+=W.depth(s,c)/3
	return total

static func managed(s,c):
	return s.water.get("controls",{}).has(c) and W.kind(s,c) in [2,10]

static func flood(s,f):
	if W.depth(s,f.sump)>=HIGH or W.depth(s,f.plot)>=2: return true
	if W.depth(s,f.pond.tap)>=HIGH: return true
	if f.route.size()==1:
		var river=f.route[0]
		# Close during sustained rain, ahead of the storm surge.
		if W.Front.read(s).rain>.52: return true
		if W.source(s,river)==2 or W.depth(s,river)>=38: return true
	return false

# Each decision is checked again when the worker reaches the lever.
# The gap between start and stop thresholds prevents constant cycling.
static func order(s,f):
	var p=f.pond
	if s.time<p.manual: return []
	var danger=flood(s,f)
	var level=W.depth(s,f.sump)
	var tap=W.depth(s,p.tap)
	if p.has("inlet") and managed(s,p.inlet):
		var upstream=W.depth(s,p.upstream)
		var dry=W.Front.read(s).drought
		if W.kind(s,p.inlet)==10:
			if danger or (dry and level<=16 and stored(s,p)>0) or (upstream+4<tap and tap>LOW):
				return [CLOSE,p.inlet]
		elif not danger and not dry and level<29 and tap<30 and upstream>tap+1 and upstream<HIGH:
			return [OPEN,p.inlet]
	if not managed(s,p.gate): return []
	var pool=W.depth(s,p.pool[0])
	var reserve=stored(s,p)/p.pool.size()
	if W.kind(s,p.gate)==10:
		if danger or (reserve>=TARGET and tap>pool) or (level>=12 and pool>tap) or abs(pool-tap)<=1:
			return [CLOSE,p.gate]
	elif not danger:
		if level<=LOW and pool>=tap+4: return [OPEN,p.gate]
		if tap>=14 and tap>=pool+5 and reserve<TARGET: return [OPEN,p.gate]
	return []

static func operate(r,a,b,claimed):
	var s=r.state
	var f=s.camps[a.kind].get("works",{})
	if not f.has("pond") or s.time<f.pond.next: return false
	var cmd=order(s,f)
	if cmd.is_empty() or claimed.has(cmd[1]): return false
	if cmd[0]==CLOSE and r.occupied(cmd[1]): return false
	return r.Life.Settlement.assign(r,a,b,cmd[0],cmd[1])

static func price(job):
	if job==EXCAVATE: return Vector3i(0,1,0)
	var t=F.TOOLS[7 if job==DAM else 2]
	return Vector3i(t[1],t[2],t[3])

static func possible(r,c,k,job):
	var s=r.state
	var farm=r.Life.Settlement.Irrigation
	if r.occupied(c) or s.get("fires",{}).has(c) or s.get("recovery",{}).has(c): return false
	if W.kind(s,c)==6:
		return job in [DAM,SLUICE] and owned(s,c,k)
	return farm.clear(r,c) and not farm.crossing(r,c)

static func build(r,a,b,claimed):
	var s=r.state
	var camp=s.camps[a.kind]
	var f=camp.works
	if not owned(s,f.sump,a.kind) or f.harvests<1 or f.route.size()>1: return false
	if not f.has("pond"):
		if s.time<f.get("inspect",0.): return false
		f.inspect=s.time+40.
		survey(r,a.kind,f)
		if not f.has("pond"): return false
	var p=f.pond
	if not p.has("inlet") and f.tip!=p.tap and f.steps>1: intake(s,f,trunk(s,f,a.kind))
	var tasks=[]
	if W.kind(s,p.tap)==-1:
		if f.steps>0: return false
		if not claimed.has(p.tap) and camp.stock.y>0 and possible(r,p.tap,a.kind,EXCAVATE):
			return r.Life.Settlement.assign(r,a,b,EXCAVATE,p.tap)
		return false
	if p.has("inlet") and W.kind(s,p.inlet)==6: tasks.append([SLUICE,p.inlet])
	if W.kind(s,p.dam)!=7 and not camp.get("guard",{}).get("damage",{}).has(p.dam): tasks.append([DAM,p.dam])
	for c in p.pool:
		if W.kind(s,c)!=6: tasks.append([EXCAVATE,c])
	if W.kind(s,p.gate) not in [2,10]: tasks.append([SLUICE,p.gate])
	for task in tasks:
		var c=task[1]
		if claimed.has(c) or not r.Life.Settlement.enough(camp.stock,price(task[0])): continue
		if not possible(r,c,a.kind,task[0]): continue
		if r.Life.Settlement.assign(r,a,b,task[0],c): return true
	return false

static func finish(r,a,j):
	var s=r.state
	var camp=s.camps[a.kind]
	var f=camp.works
	var p=f.pond
	var c=j.cell
	if j.kind in [OPEN,CLOSE]:
		if order(s,f)!=[j.kind,c] or (j.kind==CLOSE and r.occupied(c)): return
		r.structure(c,10 if j.kind==OPEN else 2,s.builds[c][1])
		p.next=s.time+2.
	else:
		if not possible(r,c,a.kind,j.kind): return
		var cost=price(j.kind)
		if not r.Life.Settlement.enough(camp.stock,cost): return
		camp.stock-=cost
		if W.kind(s,c)!=6:
			r.structure(c,6)
			s.water.lined[c]=a.kind
		match j.kind:
			EXCAVATE:
				if c==p.tap:
					f.tip=c
					f.steps+=1
				else:
					if not s.water.has("pools"): s.water.pools={}
					s.water.pools[c]=p.dam
			DAM: r.structure(c,7)
			SLUICE:
				var close=c==p.gate or flood(s,f)
				if not s.water.has("controls"): s.water.controls={}
				s.water.controls[c]=a.kind
				r.structure(c,2 if close else 10)
	r.cue("swing" if j.kind==EXCAVATE else "metal",a.pos)
