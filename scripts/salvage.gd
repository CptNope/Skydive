extends RefCounted
const Field=preload("res://scripts/fieldwork.gd")
# Both a living actor and a recoverable kit use the same sequence of six-byte
# item records. Missing slots use no space. No random draws occur on transfer.
const Gear=preload("res://scripts/gear.gd")
const NAMES=["WARDEN","GROWER","RAIDER","WALKER","RUNNER","BRUTE","CINDERHORN"]
const REACH=46.
const STRIDE=6
const NEARBY=32
# Gun preferences and chances of a helmet, pack and boots, in that order.
const FRAMES=[[0,1,4,7],[0,2,5],[1,2,3,6,7],[0,1,2,5],[1,4,5,6],[2,3,6,7],[3,6,7]]
const ODDS=[[75,58,65],[25,88,40],[52,56,64],[17,20,30],[10,24,76],[50,44,61],[0,100,100]]

static func roll(world_seed,id,source,level):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([world_seed,id,source,97531])
	var items=PackedByteArray()
	var lvl=clampi(level+rng.randi_range(-1,1),1,20)
	var gun=Gear.roll(rng,lvl)
	var choices=FRAMES[source]
	gun[0]=choices[rng.randi_range(0,choices.size()-1)]
	if source==6: gun[4]=rng.randi_range(3,4)
	items.append_array(PackedByteArray(gun))
	for slot in range(1,5):
		if slot>1 and rng.randi_range(1,100)>ODDS[source][slot-2]: continue
		var piece=Gear.roll(rng,lvl)
		piece[0]=8+(slot-1)*3+rng.randi_range(0,2)
		# Leave infected eyes visible, and keep Cinderhorn's antlers free.
		if source>=3 and slot==2: piece[0]=11
		if rng.randf()<.42: piece[1]=gun[1]
		if rng.randf()<.35: piece[2]=gun[2]
		if source==6: piece[4]=maxi(2,piece[4])
		items.append_array(PackedByteArray(piece))
	return items

static func issue(state,actor,id,source):
	var level=1+int(state.time/60.)
	for p in state.players.values(): level=maxi(level,p.lv)
	actor.kit=roll(state.seed,id,source,level)

static func item(items,index):
	return Array(items.slice(index*STRIDE,(index+1)*STRIDE))

static func worn(items):
	var wear=Gear.EMPTY.duplicate(true)
	for i in range(1,items.size()/STRIDE):
		var g=item(items,i)
		wear[Gear.slot(g)-1]=g
	return wear

static func highest(items):
	var tier=0
	for i in range(4,items.size(),STRIDE): tier=maxi(tier,items[i])
	return tier

static func perk(actor,slot):
	for i in range(STRIDE*2,actor.kit.size(),STRIDE):
		if 1+int((actor.kit[i]-8)/3)==slot: return Gear.bonus(item(actor.kit,i/STRIDE))
	return 0

static func reduction(actor,faction=false):
	# Every living kit starts with its weapon followed by its chest piece.
	if not actor.has("kit"): return 1.
	var helmet=perk(actor,2) if faction else 0
	return 1.-.01*Gear.bonus(item(actor.kit,1))-.0025*helmet

static func drop(state,actor,id,source):
	if not actor.has("kit"): return
	# Separate IDs allow several deaths and a quest item on the same tile.
	state.drops[id]=[actor.pos,source,actor.kit.duplicate(),state.time+2.]

static func restore(state):
	state.merge({"drops":{}})
	for id in state.life:
		var npc=state.life[id]
		if npc.kind<3 and not npc.has("kit"): issue(state,npc,-id,npc.kind)
	for id in state.mobs:
		var z=state.mobs[id]
		if not z.has("kit"): issue(state,z,id,6 if z.has("boss") else 3+z.kind)

static func near(state,pos,radius=REACH):
	var ids=[]
	for id in state.drops:
		if pos.distance_squared_to(state.drops[id][0])<=radius*radius: ids.append(id)
	ids.sort_custom(func(a,b):
		var da=pos.distance_squared_to(state.drops[a][0])
		var db=pos.distance_squared_to(state.drops[b][0])
		return a<b if da==db else da<db)
	return ids

static func snapshot(state):
	# Long sessions retain every bag in the world/save. Bound the traffic per
	# update to the union of the nearest bags for each connected survivor.
	var trim=state.drops.size()>NEARBY*state.players.size()
	if not trim and not state.has("recovery"): return state
	var view=state.duplicate()
	view.erase("recovery")
	if not trim: return view
	view.drops={}
	for p in state.players.values():
		var ids=near(state,p.pos,700.)
		for i in mini(NEARBY,ids.size()):
			var id=ids[i]
			view.drops[id]=state.drops[id]
	return view

static func collect(run,player_id,id,index,expected):
	var s=run.state
	if s.result!="" or not s.players.has(player_id) or not s.drops.has(id): return false
	var p=s.players[player_id]
	var bag=s.drops[id]
	if p.hp<=0 or p.pos.distance_to(bag[0])>REACH: return false
	var items=bag[2]
	var count=items.size()/STRIDE
	if index< -1 or index>=count or items!=expected or count==0: return false
	var keep=PackedByteArray()
	var gained=[]
	for i in count:
		var g=item(items,i)
		if index==-1 or i==index: gained.append(g)
		else: keep.append_array(PackedByteArray(g))
	# Consume the host's copy before crediting anything. A second request for
	# the old list cannot take an item that shifted into the selected row.
	if keep.is_empty(): s.drops.erase(id)
	else: bag[2]=keep
	var store=run.bags[p.slot]
	var equipped=0
	p.recent=[]
	for g in gained:
		if store.receive(p,g): equipped+=1
		if p.recent.size()<2: p.recent.append(g.duplicate())
	p.recent_time=3.
	Gear.update(p)
	store.refresh(p)
	Field.start(p,s.time,Field.LOOT,bag[0])
	run.cue("click",p.pos)
	run.message(p,"%d EQUIPPED / %d STORED"%[equipped,gained.size()-equipped])
	return true
