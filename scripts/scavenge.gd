extends RefCounted
# Decisions and transfers run inside the host's ecology tick. Only the actor's
# visible kit, search progress and last upgrade need to travel to the clients.
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
const RANGE=200.
const REACH=24.
const SEARCH=.7
const SHOW=1.35

static func enemy(kind,source):
	if kind>=3: return false
	return source>=3 or (kind==2)!=(source==2)

# NPCs fire a single trace. Compare sustained output using the same damage and
# interval as their firing logic, with smaller stat swings than player guns.
static func interval(gun):
	var frame=Gear.FRAMES[gun[0]]
	return clampf(.79+frame[2]*.62,.82,1.2)*(.94 if gun[3]==2 else 1.)

static func power(gun):
	var frame=Gear.FRAMES[gun[0]]
	var mod=1.05 if gun[3] in [3,6,7] else 1.
	var maker=1.+.12*(Gear.MAKERS[gun[1]][1]-1.)
	return (.83+gun[4]*.045+frame[1]*.08+.005*(gun[5]-1))*maker*mod

static func value(g):
	if g.is_empty(): return 0.
	if Gear.slot(g)==0: return power(g)/interval(g)
	return Gear.bonus(g)

static func slots(kit):
	var parts=Salvage.worn(kit)
	parts.push_front(Salvage.item(kit,0))
	return parts

static func upgrade(parts,items):
	for i in range(items.size()/Salvage.STRIDE):
		var g=Salvage.item(items,i)
		if value(g)>value(parts[Gear.slot(g)]): return i
	return -1

static func accessible(r,a,at):
	var d=a.pos.distance_to(at)
	return d<=REACH and r.map.open(at) and r.map.trace(a.pos,a.pos.direction_to(at),d)>=d

static func exchange(r,a,id):
	var s=r.state
	if not s.drops.has(id) or a.hp<=0: return false
	var bag=s.drops[id]
	if not enemy(a.kind,bag[1]) or not accessible(r,a,bag[0]): return false
	if bag.size()>3 and s.time<bag[3]: return false
	# Recheck the current rows after every delay, including other claims.
	var parts=slots(a.kit)
	var i=upgrade(parts,bag[2])
	if i<0: return false
	var g=Salvage.item(bag[2],i)
	var slot=Gear.slot(g)
	var offset=i*Salvage.STRIDE
	var rest=bag[2].slice(0,offset)
	rest.append_array(PackedByteArray(parts[slot]))
	rest.append_array(bag[2].slice(offset+Salvage.STRIDE))
	if rest.is_empty(): s.drops.erase(id)
	else: bag[2]=rest
	equip(r,a,parts,g)
	return true

static func equip(r,a,parts,g):
	var slot=Gear.slot(g)
	# Build a new array in slot order. Never mutate a sprite cache key.
	parts[slot]=g
	var kit=PackedByteArray()
	for part in parts: kit.append_array(PackedByteArray(part))
	a.kit=kit
	a.upgrade=[r.state.time,g]
	r.cue("click",a.pos)

static func stop(a,b):
	a.erase("searching")
	b.erase("hunt")

static func choose(r,a,b):
	var s=r.state
	var parts=slots(a.kit)
	for id in Salvage.near(s,a.pos,RANGE):
		var bag=s.drops[id]
		if not enemy(a.kind,bag[1]) or not r.map.open(bag[0]): continue
		if bag.size()>3 and s.time<bag[3]: continue
		if upgrade(parts,bag[2])<0: continue
		var path=Array(r.map.graph.get_point_path(r.map.cell(a.pos),r.map.cell(bag[0])))
		if path.is_empty() or path.size()>11: continue
		path.append(bag[0])
		b.hunt={"id":id,"path":path,"expires":s.time+16.,"version":s.version,"build":s.build_rev}
		b.plan=0.
		b.route.clear()
		return

# True means this decision used the tick. Normal patrols resume otherwise.
static func act(r,a,b,id,speed,step):
	var s=r.state
	if not b.has("hunt"):
		if s.time<b.get("scan_at",0.): return false
		b.scan_at=s.time+1.+(id%7)*.09
		choose(r,a,b)
		if not b.has("hunt"): return false
	var h=b.hunt
	if not s.drops.has(h.id) or h.expires<s.time or h.version!=s.version or h.build!=s.build_rev:
		stop(a,b)
		return false
	var bag=s.drops[h.id]
	if accessible(r,a,bag[0]):
		if not a.has("searching"):
			if upgrade(slots(a.kit),bag[2])<0:
				stop(a,b)
				return false
			a.searching=s.time+SEARCH
			a.search_at=s.time
			a.work_aim=a.pos.direction_to(bag[0])
			a.left=bag[0].x<a.pos.x
		elif s.time>=a.searching:
			a.erase("searching")
			if not exchange(r,a,h.id):
				stop(a,b)
				return false
			b.pause_until=s.time+SHOW
		return true
	a.erase("searching")
	while not h.path.is_empty() and a.pos.distance_to(h.path[0])<3.: h.path.pop_front()
	if h.path.is_empty():
		stop(a,b)
		return false
	var dir=a.pos.direction_to(h.path[0])
	var next=r.map.slide(a.pos,dir*speed*step)
	if next.is_equal_approx(a.pos):
		stop(a,b)
		return false
	a.left=dir.x<0
	a.pos=next
	return true
