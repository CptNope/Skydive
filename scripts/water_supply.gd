extends RefCounted
# A scoop costs three depth units or one stored bucket. The host is the only
# writer. Cistern counts and open water already travel in world snapshots.
const W=preload("res://scripts/water.gd")
const WELL=11
const BARREL=12
const SCOOP=3
const MAX_WELL=6
const MAX_BARREL=5

static func capacity(kind):
	return MAX_WELL if kind==WELL else MAX_BARREL

static func valid(s):
	if not s.has("cisterns"): return true
	if not s.cisterns is Dictionary or s.cisterns.size()>W.SIZE: return false
	for c in s.cisterns:
		if not c is Vector2i or not W.inside(c) or W.kind(s,c) not in [WELL,BARREL]: return false
		var v=s.cisterns[c]
		if not v is int or v<0 or v>capacity(W.kind(s,c)): return false
	return true

static func camps(r):
	var s=r.state
	if s.has("cisterns"): return
	s.cisterns={}
	for camp in s.camps:
		for kind in [WELL,BARREL]:
			var c=camp.at+(Vector2i.LEFT if kind==WELL else Vector2i.RIGHT)
			if not r.Life.Settlement.clear_site(r,c) or W.wet(s,c) or r.Truck.occupies(s,c): continue
			r.structure(c,kind)
			if kind==WELL: s.cisterns[c]=MAX_WELL

static func update(r,dt):
	var s=r.state
	if not s.has("cisterns"): camps(r)
	var second=floori(s.time+.000001)
	if second==floori(s.time-dt+.000001): return
	for c in s.cisterns:
		var kind=W.kind(s,c)
		if s.cisterns[c]>=capacity(kind) or s.get("fires",{}).has(c): continue
		if kind==WELL:
			if second%12==0: s.cisterns[c]+=1
		elif r.sky.rain>.25 and second%2==0: s.cisterns[c]+=1

static func available(s,c):
	if s.get("fires",{}).has(c): return false
	if s.get("cisterns",{}).has(c): return s.cisterns[c]>0
	return W.depth(s,c)>=SCOOP and W.kind(s,c) in [-1,6,9,10]

static func draw(s,c):
	if not available(s,c): return false
	if s.get("cisterns",{}).has(c):
		s.cisterns[c]-=1
	else:
		W.ensure(s)
		s.water.depth[W.index(c)]-=SCOOP
	return true

# Place a spring-fed, fordable stream with a broad pool at its lower end.
# Use existing clearings only. This never rerolls a tree, road or quest site.
static func landscape(r):
	var s=r.state
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+7737
	var best=[]
	var start=rng.randi_range(0,W.SIZE-1)
	for offset in W.SIZE:
		var n=(offset+start)%W.SIZE
		var c=Vector2i(n%W.N,n/W.N)
		if c.x<3 or c.y<3 or c.x>=W.N-4 or c.y>=W.N-4: continue
		var pool=[c,c+Vector2i.RIGHT,c+Vector2i.DOWN,c+Vector2i.ONE]
		if not pool.all(func(q): return natural(r,q)): continue
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var path=pool.duplicate()
			var at=c if d==Vector2i.LEFT else c+Vector2i.ONE
			var across=Vector2i(-d.y,d.x)
			for i in 10:
				var next=at
				for turn in [d,across,-across]:
					var q=at+turn
					if q in path or not natural(r,q): continue
					next=q
					break
				if next==at: break
				path.append(next)
				at=next
			if path.size()>best.size(): best=path
		if best.size()>=13: break
	if best.size()<6: return
	W.ensure(s)
	s.water.beds={}
	for i in best.size():
		var c=best[i]
		s.water.beds[c]=true
		s.water.depth[W.index(c)]=14+i
	# Grow a connected basin off the original pool. Keep obstacles, camps,
	# loot, the radio clearing and the seeded stream's headwater intact.
	var queue=best.slice(0,4)
	var pool=best[0]
	var head=best.back()
	s.water.beds.erase(head)
	while not queue.is_empty() and s.water.beds.size()<64:
		var c=queue.pop_front()
		for step in W.SIDE:
			var q=c+step
			if q==head or s.water.beds.has(q) or q.distance_squared_to(pool)>36: continue
			if not natural(r,q): continue
			s.water.beds[q]=true
			s.water.depth[W.index(q)]=21
			queue.append(q)
	s.water.beds[head]=true
	s.water.springs[head]=1

static func natural(r,c):
	if not W.inside(c) or c.distance_squared_to(r.Forest.CENTER)<49: return false
	if r.map.terrain[c]>=3 or r.state.loot.has(c) or r.map.blocked.has(c) or r.Truck.occupies(r.state,c): return false
	for site in r.map.sites:
		if site.distance_squared_to(c)<20: return false
	return true
