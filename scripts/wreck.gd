extends RefCounted
# A wreck owns its contents. Bags keep their unique drop ID while below water.
const W=preload("res://scripts/water.gd")

static func item_ok(item):
	if item is int: return item in range(8)
	return item is Array and item.size()==4 and item[0] is int and item[1] is int and item[1] in range(7) and item[2] is PackedByteArray and not item[2].is_empty() and item[2].size()%6==0 and item[3] is float

static func valid(s):
	if not s.get("wrecks",{}) is Dictionary or not s.get("wreck_id",0) is int: return false
	var ids={}
	for id in s.get("wrecks",{}):
		var w=s.wrecks[id]
		if not id is int or id<1 or id>s.wreck_id or not w is Dictionary: return false
		if not w.get("pos") is Vector2 or not w.pos.is_finite() or not W.inside(Vector2i((w.pos/32.).floor())): return false
		if w.get("kind") not in [0,1] or not w.get("at") is float: return false
		if not w.get("cargo") is Array or w.cargo.size()>6: return false
		if not w.get("wood") is int or w.wood<0 or not w.get("scrap") is int or w.scrap<0: return false
		for item in w.cargo:
			if not item_ok(item): return false
			if item is Array:
				if ids.has(item[0]) or s.get("drops",{}).has(item[0]): return false
				ids[item[0]]=true
	return true

static func nearest(r,p):
	var target=0
	var best=59.
	for id in r.state.get("wrecks",{}):
		var pos=r.state.wrecks[id].pos
		var distance=p.pos.distance_to(pos)
		if distance<best and r.Helm.clear(r,p.pos,pos):
			target=id
			best=distance
	return target

static func recover(r,p):
	var id=nearest(r,p)
	if id==0: return "NO WRECK WITHIN REACH"
	var s=r.state
	var w=s.wrecks[id]
	if s.time<w.at+1.2: return "WAIT FOR HULL TO SETTLE"
	var result=""
	if not w.cargo.is_empty():
		var item=w.cargo.front()
		if item is int and item==0:
			s.cells+=1
			result="FUSE RECOVERED"
		elif r.Helm.aboard(p):
			if p.boat.cargo.size()>=r.Helm.capacity(p.boat): return "UNLOAD YOUR HOLD FIRST"
			p.boat.cargo.append(item)
			result="SALVAGE STOWED"
		elif item is int:
			var bank=r.Helm.site(r,p,false,true)
			if bank==null:
				bank=r.map.cell(p.pos)
				if s.loot.has(bank) or s.plots.has(bank) or s.builds.has(bank): return "NEED SPACE FOR SUPPLIES"
			s.loot[bank]=item
			result="SUPPLIES RAISED"
		else:
			if s.drops.has(item[0]): return "BAG ALREADY RECOVERED"
			s.drops[item[0]]=[p.pos,item[1],item[2],s.time+4.]
			result="GEAR BAG RAISED"
		w.cargo.pop_front()
	else:
		p.bag[5]+=w.wood
		p.bag[0]+=w.scrap
		result="+%d WOOD +%d SCRAP"%[w.wood,w.scrap]
		s.wrecks.erase(id)
	r.cue("metal",p.pos)
	return result

# Crews bring one item back per trip. Only the final trip strips the frame.
static func collect(s,b,id):
	var w=s.wrecks[id]
	if not w.cargo.is_empty():
		stow(b,w.cargo.pop_front())
	else:
		b.timber=Vector3i(w.wood,0,w.scrap)
		s.wrecks.erase(id)

static func stow(b,item):
	if item is int: b.crate=item
	else: b.haul=item

static func deliver(r,camp):
	var b=camp.craft
	if b.has("timber"):
		camp.stock+=b.timber
		b.erase("timber")
	if b.has("haul"):
		var bag=b.haul
		r.state.drops[bag[0]]=[b.pos,bag[1],bag[2],r.state.time+1.]
		b.erase("haul")

# A normal NPC gear run tows the actual world drop behind the crew.
static func take_load(s,b):
	if b.has("cargo"):
		if not b.cargo.is_empty(): return b.cargo.pop_front()
	elif b.has("crate"):
		var item=b.crate
		b.erase("crate")
		return item
	elif b.has("haul"):
		var item=b.haul
		b.erase("haul")
		return item
	elif b.get("trip",{}).get("group")=="drops" and b.trip.stage=="back" and s.drops.has(b.trip.target):
		var id=b.trip.target
		var bag=s.drops[id]
		s.drops.erase(id)
		return [id,bag[1],bag[2],bag[3]]
	return null

static func castaway(r,a):
	# Dug channels block walking. Reach the first connected bank rather than
	# leaving a dismounted character trapped in the collision grid.
	if a==null or r.map.open(a.pos): return
	var cell=r.map.cell(a.pos)
	var bank=r.Life.Fleet.landing(r,cell)
	if bank!=null: a.pos=r.map.pos(bank)
	elif not r.map.blocked.has(cell): a.pos=r.map.pos(cell)
	else: a.pos=r.SPAWN

static func sink(r,owner,b):
	var s=r.state
	var cargo=[]
	var item=take_load(s,b)
	while item!=null:
		cargo.append(item)
		item=take_load(s,b)
	if not s.has("wrecks"): s.wrecks={}
	s.wreck_id=s.get("wreck_id",0)+1
	var wood=(2 if b.kind else 1)+b.get("timber",Vector3i.ZERO).x
	s.wrecks[s.wreck_id]={"pos":b.pos,"kind":b.kind,"at":s.time,"cargo":cargo,"wood":wood,"scrap":b.kind+b.get("timber",Vector3i.ZERO).z}
	var crew=[]
	if owner>0:
		var p=s.players[owner]
		if b.pilot: crew.append(p)
		if b.has("rider"): crew.append(s[b.group].get(b.rider))
		r.Helm.drop(r,b)
		p.erase("boat")
		r.message(p,"SUNK / J THEN S TO SALVAGE")
	else:
		var camp=s.camps[-owner-1]
		if b.has("trip"):
			var j=b.trip
			crew.append(s.life.get(j.pilot))
			if j.group in ["players","life"] and s[j.group].has(j.target) and s[j.group][j.target].has("aboard"):
				crew.append(s[j.group][j.target])
			r.Life.Fleet.release(r,camp,false)
		camp.erase("craft")
	for a in crew: castaway(r,a)
	r.cue("metal",b.pos,.55)
	r.ecology.news(r,"SKIFF SUNK" if b.kind else "RAFT SUNK")
