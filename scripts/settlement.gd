extends RefCounted
# Jobs live in the host's saved ecology minds. Shared stores, buildings,
# carried supplies and the visible work step travel in the world snapshot.
const Flood=preload("res://scripts/flood.gd")
const Irrigation=preload("res://scripts/irrigation.gd")
const Recovery=preload("res://scripts/restoration.gd")
const F=preload("res://scripts/forest.gd")
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
const AI=preload("res://scripts/scavenge.gd")
const NAMES=["WARDENS","GROWERS","RAIDERS"]
const STAGES=["CAMP","WORKSHOP","OUTPOST","FORT"]
const BLUEPRINT=[Vector2i(-1,1),Vector2i(1,1),Vector2i(-2,2),Vector2i(2,2),Vector2i(-2,-1),Vector2i(2,-1)]
const SPARES=[Vector2i(-2,-2),Vector2i(2,-2),Vector2i(-2,1),Vector2i(2,1),Vector2i(-1,2),Vector2i(1,2),Vector2i(-2,-3),Vector2i(2,-3)]
# Workbench, stores, timber wall, stone battlement. Wood, stone, scrap.
const COST=[Vector3i(4,0,1),Vector3i(3,0,1),Vector3i(3,0,0),Vector3i(0,3,1)]
const RECIPES=[Vector3i(1,1,2),Vector3i(1,2,1),Vector3i(0,1,1),Vector3i(2,0,1),Vector3i(1,0,1)]
const ORDER=[[0,1,2,3,4],[3,4,1,0,2],[0,4,1,2,3]]
const LABELS=["LOGGING","QUARRYING","UNLOADING","BUILDING","MASONRY","CRAFTING","DOUSING","REBUILDING","REPAIRING","REPLANTING","SINKING WELL","COOPERING","DIGGING CANAL","PLANTING","HARVESTING","IRRIGATING","DIGGING POND","BUILDING DAM","FITTING SLUICE","OPENING GATE","CLOSING GATE","PATCHING DAM","REBUILDING DAM","RAISING LEVEE","LASHING RAFT","BUILDING BOAT"]
const DELAY=[2.,2.5,.7,2.2,3.,2.6,.82,2.7,1.6,1.4,3.,2.,1.65,1.4,1.4,.85,1.8,2.4,2.,.65,.65,1.4,2.6,2.2,1.6,2.6]
const SIDES=[Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]

static func setup(r):
	if r.state.has("camps"): return
	r.state.camps=[]
	for k in 3:
		r.state.camps.append({"layout":BLUEPRINT.duplicate(),"at":r.map.sites[k*2+1],"stock":Vector3i.ZERO,"built":0,"stage":0,
			"made":0,"craft_at":0.,"build_at":0.,"hauls":0})

static func own(s,c,k):
	var tile=s.builds.get(c,[])
	return tile.size()>2 and tile[2]==k

static func recount(r,k):
	var s=r.state
	var camp=s.camps[k]
	var total=0
	var stone=0
	for off in camp.layout:
		var c=camp.at+off
		if own(s,c,k):
			total+=1
			if s.builds[c][0]==1: stone+=1
	var level=0
	if own(s,camp.at+camp.layout[0],k):
		level=1
		if total==6: level=3 if stone==4 else 2
	if level!=camp.stage:
		r.ecology.news(r,NAMES[k]+" / "+STAGES[level])
	camp.stage=level
	camp.built=total+stone

static func enough(stock,cost):
	return stock.x>=cost.x and stock.y>=cost.y and stock.z>=cost.z

static func clear_site(r,c):
	var s=r.state
	for town in s.camps:
		if town.get("craft",{}).get("dock")==c: return false
	if s.get("fires",{}).has(c) or s.builds.has(c) or s.plots.has(c) or s.loot.has(c) or r.map.blocked.has(c): return false
	if c in s.get("truck",{}).get("cans",[]): return false
	for bag in s.drops.values():
		if r.map.cell(bag[0])==c: return false
	return true

static func plan(r,k):
	var s=r.state
	var camp=s.camps[k]
	for index in camp.layout.size():
		var c=camp.at+camp.layout[index]
		if own(s,c,k): continue
		var lost=s.get("recovery",{}).get(c)
		if lost!=null:
			# A bag or cache may stay here for the whole run. Allow the
			# camp to move its own workshop or stores after the fire.
			if lost.team!=k or lost.role<0 or s.time<lost.get("burned",0.)+20.: continue
			if s.get("fires",{}).has(c) or clear_site(r,c): continue
		elif clear_site(r,c): return [c,mini(index,2)]
		# Reserve another footprint instead of paving a player structure,
		# supply cache, garden or a bag from a fight at the cabin.
		for off in SPARES+BLUEPRINT:
			var site=camp.at+off
			if off in camp.layout or not clear_site(r,site) or r.map.owners.has(site) or s.get("recovery",{}).has(site): continue
			if lost!=null:
				s.recovery.erase(c)
				s.recovery[site]=lost
				camp.layout[index]=off
				return []
			camp.layout[index]=off
			return [camp.at+off,mini(index,2)]
	for index in range(2,6):
		var c=camp.at+camp.layout[index]
		if own(s,c,k) and s.builds[c][0]==0: return [c,3]
	return []

static func place(r,a,c,role):
	var s=r.state
	var k=a.kind
	var camp=s.camps[k]
	var cost=COST[role]
	if not enough(camp.stock,cost) or s.time<camp.build_at: return false
	if not r.map.terrain.has(c) or r.map.objects.has(c) or s.plots.has(c) or s.loot.has(c): return false
	if role==3:
		if not own(s,c,k) or s.builds[c][0]!=0: return false
	elif not clear_site(r,c): return false
	if role==2:
		if r.occupied(c): return false
		# Prevent new walls from sealing routes around cabins or player builds.
		var neighbors=[]
		for off in SIDES:
			if not r.map.blocked.has(c+off): neighbors.append(c+off)
		r.map.graph.set_point_solid(c,true)
		var safe=true
		for neighbor in neighbors:
			if r.map.graph.get_point_path(neighbors[0],neighbor).is_empty(): safe=false
		r.map.graph.set_point_solid(c,false)
		if not safe: return false
	camp.stock-=cost
	camp.build_at=s.time+5.
	r.structure(c,[3,3,0,1][role])
	s.builds[c].append_array([k,role])
	recount(r,k)
	if role==0: camp.craft_at=s.time+2.
	r.cue("metal",a.pos)
	return true

static func product(s,a):
	var camp=s.camps[a.kind]
	var parts=AI.slots(a.kit)
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([s.seed,a.kind,camp.made,camp.stage,a.kit])
	for i in 5:
		var slot=ORDER[a.kind][(camp.made+i)%5]
		var old=parts[slot]
		var level=clampi(1+camp.stage*3+int(s.time/60.),1,20)
		var rank=mini(4,camp.stage+(1 if rng.randf()<.2 else 0))
		# Try several frame/attachment combinations but never equip a downgrade.
		for attempt in (8 if slot==0 else 1):
			var g=Gear.roll(rng,level)
			var frames=Salvage.FRAMES[a.kind]
			g[0]=frames[rng.randi_range(0,frames.size()-1)] if slot==0 else 8+3*(slot-1)+rng.randi_range(0,2)
			g[4]=rank
			if AI.value(g)>AI.value(old): return g
	return []

static func craft(r,a,c,g):
	var s=r.state
	var camp=s.camps[a.kind]
	if not own(s,c,a.kind) or s.builds[c][3]!=0 or s.time<camp.craft_at: return false
	var slot=Gear.slot(g)
	var cost=RECIPES[slot]
	var parts=AI.slots(a.kit)
	var old=parts[slot]
	if not enough(camp.stock,cost) or AI.value(g)<=AI.value(old): return false
	camp.stock-=cost
	camp.craft_at=s.time+12.
	camp.made+=1
	if not old.is_empty():
		# Share the monotonic positive drop ID space with the infected.
		r.serial+=1
		s.drops[r.serial]=[a.pos,a.kind,PackedByteArray(old),s.time+2.]
	AI.equip(r,a,parts,g)
	return true

static func cancel(a,b):
	a.erase("labor")
	b.erase("job")

static func assign(r,a,b,kind,c,data=null):
	var from=r.map.cell(a.pos)
	var sides=SIDES.duplicate()
	sides.sort_custom(func(x,y): return from.distance_squared_to(c+x)<from.distance_squared_to(c+y))
	for side in sides:
		var at=c+side
		if kind==Irrigation.POUR and at!=data: continue
		if kind>=Recovery.REBUILD and kind<Irrigation.WELL and data==Recovery.CABIN and r.map.owners.get(at)==c: continue
		if r.map.blocked.has(at) or not r.map.terrain.has(at): continue
		var path=Array(r.map.graph.get_point_path(from,at))
		if path.is_empty(): continue
		b.job={"kind":kind,"cell":c,"data":data,"path":path,"deadline":r.state.time+(maxf(40.,path.size()*2.5) if kind==Irrigation.DIG else 40.)}
		b.plan=0.
		b.route.clear()
		return true
	return false

static func choose(r,a,b):
	var s=r.state
	var k=a.kind
	var camp=s.camps[k]
	if a.has("cargo"): return assign(r,a,b,2,camp.at+Vector2i.DOWN)
	var claimed={}
	var builder=false
	var smith=false
	var farming=false
	var tending=false
	var pending=Vector3i.ZERO
	for other in r.ecology.minds.values():
		if not other.has("job"): continue
		var j=other.job
		claimed[j.cell]=true
		if other.home.distance_to(r.map.pos(camp.at))>84.: continue
		if j.kind in [3,4,7,8,9]: builder=true
		if j.kind==5: smith=true
		if j.kind>=Irrigation.WELL: farming=true
		if j.kind>=Irrigation.R.OPEN: tending=true
		if j.kind==0: pending.x+=5
		if j.kind==1: pending.y+=5
	if not tending and Irrigation.R.operate(r,a,b,claimed): return true
	if Flood.choose(r,a,b,claimed): return true
	var restoring=false
	for e in s.get("recovery",{}).values():
		if e.team==k:
			restoring=true
			break
	if restoring and Recovery.choose(r,a,b,claimed): return true
	var target=[] if builder else plan(r,k)
	if s.time>=camp.build_at and not target.is_empty():
		var c=target[0]
		var role=target[1]
		if enough(camp.stock,COST[role]) and not claimed.has(c):
			if assign(r,a,b,4 if role==3 else 3,c,role): return true
	if not farming and camp.stage>=2 and Irrigation.choose(r,a,b,claimed): return true
	var bench=camp.at+camp.layout[0]
	if not smith and (not restoring or (camp.stock.x>9 and camp.stock.z>3)) and camp.stage>0 and s.time>=camp.craft_at and not claimed.has(bench):
		var g=product(s,a)
		if not g.is_empty() and enough(camp.stock,RECIPES[Gear.slot(g)]):
			if assign(r,a,b,5,bench,g): return true
	var stock=camp.stock+pending
	var limit=13 if restoring or camp.stage!=3 else 8
	if stock.x>=limit and stock.y>=limit and stock.z>=5: return false
	var best=[INF,INF]
	var tiles=[null,null]
	for c in r.map.objects:
		if claimed.has(c) or c.x<=0 or c.y<=0 or c.x>=F.N-1 or c.y>=F.N-1: continue
		var key=r.map.objects[c]
		var type=0 if key.begins_with("fir") else (1 if key=="rock" else -1)
		if type<0 or (stock[type]>=limit and stock.z>=5): continue
		var dist=c.distance_squared_to(camp.at)
		if (dist<=256 or restoring) and dist<best[type]:
			best[type]=dist
			tiles[type]=c
	var order=[0,1] if stock.x<=stock.y else [1,0]
	for type in order:
		if tiles[type]!=null and assign(r,a,b,type,tiles[type]): return true
	return false

static func finish(r,a,b):
	var j=b.job
	var c=j.cell
	var camp=r.state.camps[a.kind]
	match j.kind:
		0,1:
			var key=r.map.objects.get(c,"")
			if (j.kind==0 and not key.begins_with("fir")) or (j.kind==1 and key!="rock"): return
			var intact=not r.state.loot.has(c)
			r.strike_cell(c,8)
			if r.map.objects.has(c): return
			if intact and r.state.loot.get(c,-1)==4: r.state.loot.erase(c)
			a.cargo=Vector3i(5,0,1) if j.kind==0 else Vector3i(0,5,3)
			r.cue("swing",a.pos)
		2:
			if not a.has("cargo"): return
			camp.stock+=a.cargo
			camp.hauls+=1
			a.erase("cargo")
		3,4: place(r,a,c,j.data)
		7,8,9: Recovery.finish(r,a,j)
		10,11,12,13,14,15: Irrigation.finish(r,a,j)
		16,17,18,19,20: Irrigation.R.finish(r,a,j)
		21,22,23: Flood.finish(r,a,j)
		5:
			if craft(r,a,c,j.data): b.pause_until=r.state.time+AI.SHOW

static func urgent(s,k):
	for e in s.get("recovery",{}).values():
		if e.team==k and e.role>=0: return true
	return false

static func work(r,a,b,speed,step):
	var s=r.state
	if not b.has("job"):
		if s.time<b.get("shift",0.): return false
		b.shift=s.time+2.
		if not choose(r,a,b): return false
	var j=b.job
	var at=r.map.pos(j.cell)
	if s.get("fires",{}).has(j.cell) or s.time>j.deadline or (j.kind<2 and not r.map.objects.has(j.cell)):
		cancel(a,b)
		return false
	while not j.path.is_empty() and a.pos.distance_to(j.path[0])<3.: j.path.pop_front()
	if not j.path.is_empty():
		if s.get("fires",{}).has(r.map.cell(j.path[0])):
			cancel(a,b)
			return false
		var dir=a.pos.direction_to(j.path[0])
		var next=r.map.slide(a.pos,dir*speed*step)
		if next.is_equal_approx(a.pos):
			cancel(a,b)
			return false
		a.pos=next
		a.left=dir.x<0
	elif a.pos.distance_to(at)>36.:
		cancel(a,b)
		return false
	elif not a.has("labor"):
		a.labor=[j.kind,s.time,DELAY[j.kind]]
		a.work_aim=a.pos.direction_to(at)
		a.left=at.x<a.pos.x
	elif s.time>=a.labor[1]+a.labor[2]:
		finish(r,a,b)
		cancel(a,b)
		b.shift=s.time+(.1 if a.has("cargo") else .8)
	return true
