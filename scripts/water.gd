extends RefCounted
# Only the host integrates water. One depth unit is 1/40 of a trench.
# Clients get two byte grids and the few cells with a spring or a dam.
const Front=preload("res://scripts/front.gd")
const F=preload("res://scripts/forest.gd")
const SIDE=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const N=F.N
const SIZE=N*N
const DELTA=[-N,1,N,-1]
const HZ=8
const WALL=255
const WET=3
const DEEP=6
const HEAD=[0,34,88]
const FEED=[0,7,16]
const NAMES=["SPRING OFF","STEADY SPRING","FLOOD SPRING"]
var ground=PackedByteArray()
var revision=-1
var built=-1

static func index(c):
	return c.y*N+c.x

static func inside(c):
	return c.x>=0 and c.x<N and c.y>=0 and c.y<N

static func kind(s,c):
	return s.builds[c][0] if s.builds.has(c) else -1

static func cut(s,c):
	return kind(s,c) in [6,9] or (s.has("water") and s.water.cuts.has(c))

static func depth(s,c):
	if not inside(c): return 0
	if not s.has("water"): return 24 if kind(s,c) in [6,9] else 0
	return s.water.depth[index(c)]

static func stream(s,c):
	return s.water.flow[index(c)] if s.has("water") and inside(c) else 0

static func source(s,c):
	return s.water.springs.get(c,0) if s.has("water") else 0

static func wet(s,c):
	return depth(s,c)>0 and kind(s,c) not in [0,1,2,7]

static func flooded(s,c):
	return s.has("water") and depth(s,c)>0 and not cut(s,c)

static func pace(s,c):
	if not s.has("water") or not inside(c): return 1.
	var d=s.water.depth[index(c)]
	if d==0 or kind(s,c) in [3,9,10]: return 1.
	return 1.-minf(.54,d*.075)

# -1 for inundated roots, 1 when a wet neighbor feeds the plot.
static func moisture(s,c):
	if not s.has("water"): return 0
	var local=depth(s,c)
	if local>=DEEP: return -1
	if local>0: return 1
	for v in SIDE:
		if depth(s,c+v)>=WET: return 1
	return 0

static func eta(s,c):
	var w=Front.read(s)
	var rate=1.+.5*moisture(s,c)+growth(s,c,w)
	return ceili(maxf(0.,s.plots[c][1]-s.time)/rate)

static func ensure(s):
	if s.has("water"): return
	var d=PackedByteArray()
	d.resize(SIZE)
	var flow=d.duplicate()
	# Ponds in earlier saves contain standing water, never a flood source.
	for c in s.builds:
		if kind(s,c) in [6,9]: d[index(c)]=24
	s.water={"depth":d,"flow":flow,"springs":{},"cuts":{}}

static func valid(w):
	if not w is Dictionary or not w.get("springs") is Dictionary or not w.get("cuts") is Dictionary: return false
	for name in ["depth","flow"]:
		if not w.get(name) is PackedByteArray or w[name].size()!=SIZE: return false
	if not w.get("pools",{}) is Dictionary or not w.get("controls",{}) is Dictionary: return false
	for c in w.get("pools",{}):
		if not c is Vector2i or not inside(c) or not w.pools[c] is Vector2i or not inside(w.pools[c]): return false
	for c in w.get("controls",{}):
		if not c is Vector2i or not inside(c) or w.controls[c] not in [0,1,2]: return false
	if not w.get("lined",{}) is Dictionary: return false
	for c in w.get("lined",{}):
		if not c is Vector2i or not inside(c) or w.lined[c] not in [0,1,2]: return false
	if not w.get("beds",{}) is Dictionary: return false
	for c in w.get("beds",{}):
		if not c is Vector2i or not inside(c): return false
	for c in w.springs:
		if not c is Vector2i or not inside(c) or w.springs[c] not in [1,2]: return false
	for c in w.cuts:
		if not c is Vector2i or not inside(c): return false
	return true

static func cycle(s,c):
	ensure(s)
	var next=(source(s,c)+1)%3
	if next==0: s.water.springs.erase(c)
	else: s.water.springs[c]=next
	return next

# Closing a barrier displaces its contents. Filling deliberately drains that
# cell. Reopening or breaking a dam exposes the original river bed.
static func change(s,map,c,k):
	if not s.has("water"): return
	var w=s.water
	var channel=cut(s,c)
	if w.has("beds"): w.beds.erase(c)
	if w.has("controls") and k not in [2,10]: w.controls.erase(c)
	if w.has("pools") and k!=6: w.pools.erase(c)
	if w.has("lined") and k not in [6,9,7,2,10]: w.lined.erase(c)
	if k in [2,7,10] and channel: w.cuts[c]=true
	else: w.cuts.erase(c)
	if k not in [6,9]: w.springs.erase(c)
	if k not in [0,1,2,7,8]: return
	var n=index(c)
	var amount=w.depth[n]
	w.depth[n]=0
	w.flow[n]=0
	if k==8 or amount==0: return
	var neighbors=[]
	for v in SIDE:
		var to=c+v
		if inside(to) and (not map.blocked.has(to) or kind(s,to)==6):
			if cut(s,to): neighbors.push_front(to)
			else: neighbors.append(to)
	# Closing a managed blade pushes its contents back toward the
	# source, never preferentially down the canal into the farm.
	if k==2 and w.get("controls",{}).has(c):
		var p=s.camps[w.controls[c]].works.pond
		var back=p.pool[0] if c==p.gate else p.get("upstream",c)
		if back in neighbors:
			neighbors.erase(back)
			neighbors.push_front(back)
	for to in neighbors:
		var q=index(to)
		var take=mini(amount,HEAD[2]-w.depth[q])
		if take<=0: continue
		w.depth[q]+=take
		amount-=take
		if amount==0: break

static func elevation(map,c):
	# A gentle southerly grade, local ridges and excavated scars.
	return 40+(N-1-c.y)/7+[0,1,3,1,0,2][map.terrain[c]]-(3 if map.scars.has(c) else 0)

func prepare(s,map):
	if built==map.build_rev and revision==map.revision and ground.size()==SIZE: return
	built=map.build_rev
	revision=map.revision
	ground.resize(SIZE)
	for c in map.terrain:
		var n=index(c)
		var k=kind(s,c)
		if k in [6,9] or (k==10 and cut(s,c)) or s.water.get("beds",{}).has(c): ground[n]=0
		elif map.blocked.has(c): ground[n]=WALL
		else: ground[n]=elevation(map,c)

# Compute flux from the same surface levels on every edge. New water can
# advance just one cell per step, even if its destination comes later in scan order.
func step(s,map,tick,front=null):
	prepare(s,map)
	var w=s.water
	var d=w.depth
	w.runoff=false
	if w.springs.is_empty() and d.count(0)==SIZE: return
	if front==null: front=Front.read(s)
	var drought=front.drought
	for c in w.springs:
		# Natural headwaters recede. A player-controlled spring keeps its setting.
		var natural=w.get("beds",{}).has(c)
		if drought and natural: continue
		var mode=w.springs[c]
		var n=index(c)
		var cap=HEAD[mode]
		if natural and mode==1 and front.storm>.75 and front.rain>.6: cap=48
		if d[n]<cap: d[n]=mini(cap,d[n]+FEED[mode])
	var next=d.duplicate()
	var flow=w.flow
	flow.fill(0)
	for n in SIZE:
		if d[n]==0 or ground[n]==WALL: continue
		if (ground[n]>0 and d[n]>=WET) or d[n]>=38: w.runoff=true
		var level=ground[n]+d[n]
		var left=d[n]
		var strongest=0
		var x=n%N
		for j in 4:
			# Rotate ties so a shallow puddle has no preferred axis.
			var dir=(tick+n+j)%4
			var q=n+DELTA[dir]
			var edge=q<0 or q>=SIZE or (dir==1 and x==N-1) or (dir==3 and x==0)
			var drop=level if edge else level-ground[q]-d[q]
			if drop<2: continue
			# Leave a thin film on the floodplain. Small puddles absorb
			# instead of jumping back and forth between adjacent cells.
			if ground[n]>0 and not edge and ground[q]>0 and (left<=1 or drop<3): continue
			var amount=mini(left,mini(10,maxi(1,drop/5)))
			if not edge:
				amount=mini(amount,255-next[q])
				next[q]+=amount
			next[n]-=amount
			left-=amount
			if amount>strongest:
				strongest=amount
				flow[n]=dir+1
			if left==0: break
		# Exposed ground drains faster than a dug channel.
		if next[n]>0:
			var period=HZ
			if ground[n]==0:
				var cell=Vector2i(x,n/N)
				period=HZ*3
				if w.has("lined") and w.lined.has(cell): period=HZ*12
				if drought:
					var dam=w.get("pools",{}).get(cell)
					if dam==null or kind(s,dam)!=7:
						period=HZ*2 if period==HZ*12 else HZ+HZ/2
			if (tick+n)%period==0: next[n]-=1
	w.depth=next
	for c in s.plots:
		var crop=s.plots[c]
		if crop[1]<=s.time: continue
		var wetness=moisture(s,c)
		if wetness!=0: crop[1]=maxf(s.time,crop[1]-wetness*.5/HZ)

# Rain and melt help dry plots only. Flooded roots still suffer, and
# irrigated plots never get a second bonus from precipitation.
static func growth(s,c,w):
	if moisture(s,c)!=0: return 0.
	return maxf(w.rain*.33,w.melt*.22)

func precipitation(s,w,tick):
	if w.rain<.01 and w.melt<.01: return
	for c in s.plots:
		var crop=s.plots[c]
		if crop[1]>s.time: crop[1]=maxf(s.time,crop[1]-growth(s,c,w)/HZ)
	if not s.has("water") or tick%HZ!=0: return
	var amount=2 if w.storm>.55 else 1
	if maxf(w.rain,w.melt)<.35: return
	for c in s.builds:
		if not cut(s,c) or kind(s,c) in [2,7]: continue
		var n=index(c)
		if s.water.depth[n]<26: s.water.depth[n]=mini(26,s.water.depth[n]+amount)

func advance(s,map,delta):
	if not s.has("water") and s.plots.is_empty(): return
	var before=floori((s.time-delta)*HZ+0.000001)
	var after=floori(s.time*HZ+0.000001)
	if before==after: return
	var front=Front.read(s)
	for tick in range(before+1,after+1):
		precipitation(s,front,tick)
		if s.has("water"): step(s,map,tick,front)
