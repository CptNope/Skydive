extends RefCounted
# Water.flow is the strongest outgoing edge of the last hydraulic step.
# A breach imparts additional momentum even as the surge fans out.
const W=preload("res://scripts/water.gd")
const Repair=preload("res://scripts/restoration.gd")

static func velocity(s,c):
	var d=W.depth(s,c)
	if d<3 or W.kind(s,c)==9: return Vector2.ZERO
	for origin in s.get("surges",{}):
		var wave=s.surges[origin]
		var offset=c-origin
		var i=offset.x*wave.dir.x+offset.y*wave.dir.y
		if i>=0 and i<wave.reach and offset==wave.dir*i:
			return Vector2(wave.dir)*minf(146.,35.+d*7.)
	if W.cut(s,c) or (s.water.get("beds",{}).has(c) and d<38): return Vector2.ZERO
	var flow=W.stream(s,c)
	if flow==0: return Vector2.ZERO
	return Vector2(W.SIDE[flow-1])*minf(116.,d*6.)

# Sweep in small increments so even a fast crest cannot push a body
# through a wall, the edge of the map or an intact levee.
static func drift(r,at,dt):
	var motion=velocity(r.state,r.map.cell(at))*dt
	if motion.is_zero_approx(): return at
	var steps=maxi(1,ceili(motion.length()/6.))
	for i in steps: at=r.map.slide(at,motion/steps)
	return at

static func impact(r,c,force):
	var s=r.state
	if not W.inside(c) or r.Truck.occupies(s,c): return
	var kind=W.kind(s,c)
	if kind in [0,1,2,3,4,5,9,10,11,12]:
		# Preserve the original settlement role before hit_build removes it.
		var loss=null
		if kind in [0,1,2,3,5,9,10,11,12] and force>=s.builds[c][1]:
			Repair.remember(r,c,r.Fire.TIMBER)
			loss=s.recovery.get(c)
		r.hit_build(c,force)
		if loss!=null: s.recovery[c]=loss
		return
	var owner=r.map.owners.get(c,c)
	if r.map.objects.get(owner)=="hut":
		if r.damage.get(owner,0)+force>=18: Repair.remember(r,owner,r.Fire.HOUSE)
		r.strike_cell(owner,force)

static func erosion(r):
	var s=r.state
	var hits={}
	for c in s.builds.keys()+r.map.owners.keys():
		var q=r.map.owners.get(c,c)
		if not s.builds.has(c) and r.map.objects.get(q)!="hut": continue
		if W.kind(s,c) in [6,7,8]: continue
		for side in W.SIDE:
			var edge=c+side
			if W.depth(s,edge)<W.DEEP or W.cut(s,edge) or s.water.get("beds",{}).has(edge): continue
			var level=W.depth(s,edge)
			var weight=2 if level>=12 else 1
			hits[q]=maxi(hits.get(q,0),weight)
	for q in hits: impact(r,q,hits[q])

static func advance(r,dt):
	var s=r.state
	if not s.has("water") or (not s.water.get("runoff",true) and not s.has("surges")): return
	for group in ["players","mobs","life"]:
		for a in s[group].values():
			if a.has("ferried") or a.get("boat",{}).get("pilot",false) or a.has("aboard") or a.has("tow") or a.has("sailor") or (group=="life" and a.kind==5): continue
			var next=drift(r,a.pos,dt)
			if a.has("aid") and s.life.has(a.aid) and s.life[a.aid].has("tow"):
				var partner=s.life[a.aid]
				var follow=r.map.slide(partner.pos,next-a.pos)
				if follow.distance_to(next)>21.: continue
				partner.pos=follow
			a.pos=next
	for id in s.drops:
		var bag=s.drops[id]
		bag[0]=drift(r,bag[0],dt*1.25)
	if floori((s.time-dt)*4.+.00001)==floori(s.time*4.+.00001): return
	# Loose stacks are keyed by cell. Resolve each once, and never
	# overwrite another stack, a mission pickup or a closed structure.
	for c in s.loot.keys():
		var v=velocity(s,c)
		if v.length()<32.: continue
		var q=c+Vector2i(v.normalized().round())
		if not W.inside(q) or s.loot.has(q) or s.plots.has(q) or r.map.blocked.has(q) or r.Truck.occupies(s,q): continue
		if W.kind(s,q) not in [-1,3,8,9,10]: continue
		for camp in s.camps:
			var j=camp.get("craft",{}).get("trip",{})
			if j.get("group")=="loot" and j.target==c and j.stage!="back": j.target=q
		s.loot[q]=s.loot[c]
		s.loot.erase(c)
	if floori(s.time+.00001)!=floori(s.time-dt+.00001) or s.has("surges"): erosion(r)
