extends RefCounted
const Breaks=preload("res://scripts/breaks.gd")
const Supply=preload("res://scripts/water_supply.gd")
const Hull=preload("res://scripts/hull.gd")
const Helm=preload("res://scripts/helm.gd")
const Current=preload("res://scripts/current.gd")
const Flood=preload("res://scripts/flood.gd")
const Water=preload("res://scripts/water.gd")
const Fire=preload("res://scripts/wildfire.gd")
const Front=preload("res://scripts/front.gd")
var sky=Front.read({"time":0.})
var hydrology=Water.new()
const Field=preload("res://scripts/fieldwork.gd")
const Action=preload("res://scripts/action_clock.gd")
const Looks=preload("res://scripts/looks.gd")
const Forest = preload("res://scripts/forest.gd")
const SPAWN = Forest.BASE + Vector2(0,50)
const IDLE = [Vector2.ZERO,Vector2.RIGHT,0]
const Salvage=preload("res://scripts/salvage.gd")
const Truck=preload("res://scripts/truck.gd")
const Gear = preload("res://scripts/gear.gd")
const Life = preload("res://scripts/life.gd")
const MAG = 16
const Beacon = preload("res://scripts/beacon.gd")
const Standing = preload("res://scripts/standing.gd")
const Contracts = preload("res://scripts/contracts.gd")
const Cases = preload("res://scripts/cases.gd")
const Vault = preload("res://scripts/vault.gd")
var bags = {}
var ecology = Life.new()
var damage = {}
var map
var state
var controls = {}
var rng = RandomNumberGenerator.new()
# The first minute is for learning the controls. Zombies come late, slowly and
# one kind at a time, and reach the usual pace after a minute.
const QUIET = 10.
const SETTLE = 60.
# Early on, the fallen are likelier to carry rounds when the shooter is low.
const SHORT = 32
const SUPPLY = 180.
var timer = QUIET
var serial = 0
var paths = {}

func _init(world_seed,natural_water=true):
	map = Forest.new(world_seed)
	rng.seed = world_seed
	state = {"seed":world_seed,"time":0.0,"players":{},"mobs":{},"drops":{},"loot":map.supplies.duplicate(),
		"cells":0,"hold":-1.0,"result":"","kills":0,"shots":[],"blood":[],"life":{},"feed":[],"builds":{},"build_rev":0,"lost":0,"food":2,"stolen":0,"plots":{},"version":0,"broken":PackedByteArray()}
	state.broken.resize(Forest.N*Forest.N)
	Beacon.init(state)
	Standing.init(state)
	Contracts.init(state)
	Cases.init(state)
	state.merge({"sounds":[],"sound_id":0})
	Life.Settlement.setup(self)
	Truck.init(self)
	Supply.camps(self)
	if natural_water: Supply.landscape(self)
	ecology.populate(self)

func join(id):
	var used = []
	for p in state.players.values():
		used.append(p.slot)
	for slot in 4:
		if slot in used:
			continue
		state.players[id] = {"slot":slot,"style":Looks.fresh(slot),"pos":SPAWN+Vector2([0,-26,26,46][slot],0),
			"hp":100,"clip":MAG,"reserve":80,"aim":Vector2.RIGHT,"moving":false,"reload":0.0,
			"delay":0.0,"hurt":0.0,"energy":100.0,"swing":0.0,"revive":0.0,"kits":1,"med":0.0,
			"msg":"","notice":0.0,"kills":0}
		var p = state.players[id]
		Gear.init_player(p,rng)
		Beacon.init_player(p)
		bags[slot] = Gear.new()
		bags[slot].add_gun(p,rng)
		p.erase("recent")
		controls[id] = IDLE
		return

func leave(id):
	Helm.depart(self,id)
	controls.erase(id)
	state.players.erase(id)

# Owners are hashes of the guests' private IDs and never enter the shared state.
const MAX_PARKED=12
var owners={}
var parked={}

# Set a departed survivor aside with everything they carry. Returns null for an
# unknown ID. Each parked record can be handed back only once by its owner.
func park(id):
	if not state.players.has(id): return null
	var p=state.players[id]
	var record={"player":p,"bag":bags[p.slot]}
	bags.erase(p.slot)
	leave(id)
	var owner=owners.get(id,"")
	owners.erase(id)
	if owner!="":
		parked.erase(owner)
		parked[owner]=record
		# Rooms are open to anyone with the code. Forget the longest absent first.
		while parked.size()>MAX_PARKED: parked.erase(parked.keys()[0])
	return record

# Everyone but the host, present or away, as plain values for a save.
func squad():
	var all={}
	for owner in parked: all[owner]=[parked[owner].player,parked[owner].bag.order,parked[owner].bag.stacks]
	for id in owners:
		if owners[id]!="" and state.players.has(id):
			var p=state.players[id]
			all[owners[id]]=[p,bags[p.slot].order,bags[p.slot].stacks]
	return all

func unpark(id,record):
	var used=state.players.values().map(func(p):return p.slot)
	var p=record.player
	if p.slot in used:
		for slot in 4:
			if slot not in used:
				p.slot=slot
				break
	if p.slot in used: return false
	# The world moved on. They may now be inside a wall that was built meanwhile.
	if not Helm.aboard(p) and not map.open(p.pos): p.pos=SPAWN
	for k in ["revive","swing","dash","notice"]: p[k]=0.
	p.moving=false
	if p.hp>0: p.shield=maxf(p.shield,3.)
	state.players[id]=p
	bags[p.slot]=record.bag
	controls[id]=IDLE
	message(p,"WELCOME BACK")
	return true

func message(p,t):
	p.msg = t
	p.notice = 1.5

func spawn():
	var players = state.players.values().filter(func(p):return p.hp>0)
	if players.is_empty():
		return
	var target = players[rng.randi_range(0,players.size()-1)]
	for i in 20:
		var at = target.pos + Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(240,370)
		if not map.open(at) or players.any(func(p):return p.pos.distance_to(at)<205):
			continue
		var kind = 0
		var roll = rng.randf()
		if roll < 0.22 and state.time>40:
			kind = 1
		elif roll>0.84 and state.time>70:
			kind = 2
		undead(at,kind)
		break

func undead(at,kind,boss=false):
	serial+=1
	state.mobs[serial]={"pos":at,"kind":kind,"hp":[2.,1.,5.][kind]*(1+minf(1.2,state.time/350.0)),"hit":0.,"left":false,"ice":0.,"burn":0.}
	Salvage.issue(state,state.mobs[serial],serial,6 if boss else 3+kind)
	paths[serial]={"next":at,"cool":0.}

func hurt(p,amount,element=-1):
	if p.hurt>0 or p.shield>0 or p.hp==0 or p.dash>0: return
	if element>=0 and Helm.aboard(p): Hull.contact(self,p,amount,element)
	if Helm.aboard(p) and p.boat.rig==3: amount=roundi(amount*.7)
	if p.job==3: amount=roundi(amount*0.7)
	if amount>0:
		amount=maxi(1,roundi(amount*(1.-Gear.bonus(p.worn[0])*.01)))
	var block=mini(amount,p.armor)
	p.armor-=block
	p.hp=maxi(0,p.hp-amount+block)
	if p.hp==0:
		p.down_at=state.time
		if Helm.aboard(p):
			Hull.release(state,state.players.find_key(p))
			Helm.drop(self,p.boat)
			p.boat.rowing=false
			p.boat.duel=false
			p.boat.erase("bite")
	p.hurt=0.82
	cue("bite",p.pos)

func zap(id,power,p):
	if not state.mobs.has(id): return
	var z=state.mobs[id]
	power*=Salvage.reduction(z)
	z.hp-=power
	if p!=null:
		state.hits.append([state.time,z.pos,power,p.slot,z.hp<=0])
		if state.hits.size()>30: state.hits.pop_front()
	z.hit=0.04 if z.has("boss") else 0.12
	if z.hp>0: return
	Action.drop(state,z,"mobs")
	Salvage.drop(state,z,id,6 if z.has("boss") else z.kind+3)
	state.mobs.erase(id)
	cue("roar" if z.has("boss") else "death",z.pos,[1.,1.16,.78][z.kind])
	paths.erase(id)
	if p!=null:
		state.kills+=1
		p.kills+=1
		Standing.defended(self,z.pos)
		Contracts.killed(self,z.pos)
		Gear.xp(p,4)
		if p.trait==6: p.hp=mini(100,p.hp+3)
	state.blood.append([z.pos,state.time])
	if state.blood.size()>50: state.blood.pop_front()
	var c=map.cell(z.pos)
	var dry=p!=null and state.time<SUPPLY and p.clip+p.reserve<SHORT
	if rng.randf()<(0.5 if dry else 0.26) and not state.loot.has(c):
		state.loot[c]=1 if dry else [1,1,2,4,4,5,7][rng.randi_range(0,6)]

# The worker collects materials. The culprit answers to the owner.
func strike_cell(c,amount,tool=false,worker=null,culprit=worker):
	if not map.terrain.has(c) or Truck.occupies(state,c): return
	if state.builds.has(c):
		if tool and worker!=null: Field.start(worker,state.time,Field.BUILD,map.pos(c),.32)
		hit_build(c,amount,worker,culprit)
		return
	if tool:
		if state.plots.has(c):
			if culprit!=null and state.plots[c][2]: Standing.change(self,1,-4)
			Breaks.emit(state,map.pos(c),Breaks.plant(state.plots[c],state.time,false))
			state.plots.erase(c)
			return
		if state.loot.has(c):
			Breaks.emit(state,map.pos(c),"loot%d"%state.loot[c])
			if state.loot[c]==0:
				state.lost+=1
				ecology.news(self,"FUSE BROKEN / REBUILD AT RADIO")
			if state.loot[c]==4: state.loot.erase(c)
			else: state.loot[c]=4
			return
		for id in state.life:
			if map.cell(state.life[id].pos)==c:
				ecology.hit(self,id,4,culprit)
				return
	c=map.owners.get(c,c)
	if map.scars.has(c) or (not tool and not map.objects.has(c)): return
	var key=map.objects.get(c,"soil")
	if tool and worker!=null:
		var task=Field.CHOP if key.begins_with("fir") else (Field.MINE if key in ["rock","soil"] else Field.BUILD)
		Field.start(worker,state.time,task,map.pos(c),.34)
	var hp={"rock":8,"hut":18,"radio":25,"soil":2}.get(key,5)
	damage[c]=damage.get(c,0.)+amount
	if damage[c]<hp: return
	if worker!=null:
		if key.begins_with("fir"):
			worker.bag[5]+=5
			message(worker,"+5 WOOD")
		elif key=="rock":
			worker.bag[6]+=5
			message(worker,"+5 STONE")
		elif key=="hut":
			worker.bag[5]+=10
			worker.bag[6]+=5
			message(worker,"+10 WOOD / +5 STONE")
		elif key=="soil":
			worker.bag[6]+=1
			message(worker,"+1 STONE")
		Gear.xp(worker,1)
	damage.erase(c)
	Breaks.emit(state,map.pos(c),key)
	map.destroy(c)
	state.broken[c.y*Forest.N+c.x]=1
	state.version=map.revision
	if key=="radio": ecology.news(self,"RADIO DOWN / HOLD E TO REBUILD")
	elif not state.loot.has(c) and key!="soil":
		state.loot[c]=3 if key=="hut" else 4

func fight(p,melee):
	var g=p.gun
	cue("swing" if melee else "gun",p.pos,1.0 if melee else g[0])
	if melee:
		p.delay=0.46
		Action.mark(p,state.time,34,.42,p.aim)
		p.swing=0.19
		if Fire.douse(self,p.pos+p.aim*23.,33.)>0: message(p,"SMOTHERED")
	else:
		if g[3]!=4 or rng.randf()>0.2: p.clip-=1
		p.delay=p.stats[1]*(0.68 if p.haste>0 else 1.)
		Action.mark(p,state.time,20,clampf(p.delay,.12,.25),p.aim)
	var shots=1 if melee else p.stats[4]+(1 if g[3]==7 and rng.randf()<0.25 else 0)
	for j in shots:
		var dir=p.aim.rotated((j-(shots-1)*0.5)*(0.045 if g[3]==5 else 0.085))
		var max_range=42. if melee else p.stats[3]
		var waterline=state.builds if Helm.aboard(p) else null
		var reach=map.trace(p.pos,dir,max_range,waterline)
		var impact=p.pos+dir*reach
		var hits=[]
		for group in (["mobs","life","players"] if Helm.armed(p) else ["mobs","life"]):
			for id in state[group]:
				var a=state[group][id]
				if group=="players" and (a.slot==p.slot or not Helm.armed(a)): continue
				if a.has("ferried"): continue
				if group=="life" and (a.kind==5 or (a.kind<3 and not Standing.hostile(state,a.kind))): continue
				var diff=a.pos-p.pos
				var dist=diff.length()
				if melee:
					if dist<42 and (dist<15 or diff.normalized().dot(dir)>0.18) and map.trace(p.pos,diff.normalized(),dist,waterline)>=dist:
						hits.append([id,group])
				elif dist<reach and (dist<10 or (diff.dot(dir)>0 and absf(diff.cross(dir))<11)):
					reach=dist
					hits=[[id,group]]
		var deck=null
		if hits.is_empty() and (state.get("camps",[]).any(func(c):return c.has("craft")) or Helm.armed(p)):
			deck=Hull.aim(self,p,dir,reach,melee)
			if deck!=null:
				reach=p.pos.distance_to(deck.pos)
				Hull.strike(self,deck,9. if melee else p.stats[0]*5.,0 if melee else g[2])
		if not melee:
			var contact=p.pos+dir*reach
			if not hits.is_empty(): contact=state[hits[0][1]][hits[0][0]].pos
			Fire.shot(self,p.pos,contact,g[2])
			state.shots.append([p.pos,p.pos+dir*reach,state.time,Gear.TINT[g[2]]])
		if deck==null and hits.is_empty() and reach<max_range:
			strike_cell(map.cell(impact),2. if melee else p.stats[0],false,null,p)
		for hit in hits:
			var id=hit[0]
			var power=(4.0 if p.job==6 else 2.0) if melee else p.stats[0]
			if hit[1]=="players":
				var victim=state.players[id]
				Hull.contact(self,victim,clampf(power*5.,5.,40.),0 if melee else g[2],melee)
				hurt(victim,clampi(roundi(power*5.),5,40))
				continue
			if hit[1]=="life":
				if state.life.has(id): Hull.contact(self,state.life[id],power*5.,0 if melee else g[2],melee)
				ecology.hit(self,id,power,p)
				continue
			if not state.mobs.has(id): continue
			var z=state.mobs[id]
			if not melee:
				match g[2]:
					1: z.ice=1.7
					2: z.burn=1.8
					3,5:
						for other in state.mobs.keys():
							if id==other: continue
							var a=state.mobs[other]
							if a.pos.distance_to(z.pos)<(90 if g[2]==3 else 48):
								state.shots.append([z.pos,a.pos,state.time,Gear.TINT[g[2]]])
								Fire.shot(self,z.pos,a.pos,g[2])
								zap(other,power*0.66,p)
								if g[2]==3: break
					4: p.hp=mini(100,p.hp+1)
			zap(id,power,p)
			if z.has("boss"): continue
			for i in (5 if melee else 1):
				z.pos=map.slide(z.pos,p.pos.direction_to(z.pos)*4)

func craft(p,i,target=0):
	if target<0 or target>4 or (target>0 and i not in [1,2,3]): return
	var part=Gear.equipped(p,target)
	if part.is_empty(): return
	if i<0 or i>=Gear.RECIPES.size(): return
	var cost=Gear.cost(p,i)
	for j in cost.size():
		if p.bag[j]<cost[j]:
			message(p,"NEED "+Gear.MATERIALS[j])
			return
	var c=map.cell(p.pos)
	if i in [10,11] and (state.plots.has(c) or state.loot.has(c) or (state.builds.has(c) and state.builds[c][0]!=5)):
		message(p,"MOVE TO AN EMPTY TILE")
		return
	if i==3 and part[4]>=4:
		message(p,"ALREADY MYTHIC")
		return
	for j in cost.size(): p.bag[j]-=cost[j]
	var before=Gear.code(part)
	message(p,Gear.RECIPES[i][0]+" READY")
	match i:
		0: message(p,bags[p.slot].add_gun(p,rng))
		1,2,3: Gear.alter(part,i)
		4: p.reserve+=40
		5: p.kits+=1
		6:
			p.hp=mini(100,p.hp+45)
			p.haste=25.
		7:
			p.armor=mini(100,p.armor+50)
			message(p,bags[p.slot].award(p,rng,1))
		12,13,14: message(p,bags[p.slot].award(p,rng,i-10))
		8: ecology.add(self,5,p.pos,45.)
		9: p.bag[4]+=4
		10,11:
			var span=(25. if i==10 else 20.)*(.5 if state.builds.has(c) else 1.)
			state.plots[c]=[i-10,state.time+span,false,span]
			if state.has("recovery") and state.recovery.get(c,{}).get("type")==-1: state.recovery.erase(c)
			message(p,"PLANTED / E TO HARVEST WHEN RIPE")
	if i in [1,2,3]:
		bags[p.slot].follow(p,before,part)
		bags[p.slot].refresh(p)
	Gear.update(p)
	Gear.xp(p,2)
	Field.start(p,state.time,Field.SOW if i in [10,11] else Field.FORGE,p.pos)

func dress(id,style):
	if not state.players.has(id) or state.result!="" or not Looks.valid(style): return
	if state.players[id].hp>0: state.players[id].style=style.duplicate()

# Armory actions above the rows on a page. Older hosts ignore them.
const KEEP=100
# On the first page, below job, trait and skill.
const SET=3
const CLEAR=200

func action(id,tab,index,alt=false):
	if not state.players.has(id) or state.result!="": return
	var p=state.players[id]
	if p.hp==0: return
	var store=bags[p.slot]
	if tab in [1,2,5]: p.erase("recent")
	match tab:
		0:
			if index>=SET and index<SET+Gear.SETS:
				message(p,store.save_set(p,index-SET) if alt else store.wear_set(p,index-SET))
				cue("click",p.pos)
				return
			if index<0 or index>2: return
			var field=["job","trait","skill"][index]
			p[field]=posmod(p[field]+(-1 if alt else 1),6 if index==2 else 8)
			Gear.update(p)
		1:
			if index==-1:
				p.page=posmod(p.page+(-1 if alt else 1),p.pages)
				store.refresh(p)
			elif index==CLEAR: message(p,store.clear_out(p))
			elif index>=KEEP: message(p,store.keep(p,index-KEEP))
			else:
				message(p,store.take(p,index,alt))
				if p.msg!="": cue("click",p.pos)
		2: craft(p,index)
		4: Looks.change(p,index,alt)
		5:
			# Tens select the operation. Units are the equipment slot.
			if index<0 or index>34 or index%10>4: return
			var s=index%10
			if index<10:
				var note=store.remove_item(p,s)
				if note!="": message(p,note)
			else: craft(p,int(index/10),s)

func skill(p):
	if p.cooldown>0: return
	p.cooldown=18.
	message(p,Gear.SKILLS[p.skill])
	match p.skill:
		0,4:
			for id in state.mobs.keys():
				var a=state.mobs[id]
				if a.pos.distance_to(p.pos)>145: continue
				state.shots.append([p.pos,a.pos,state.time,"8cecfb"])
				if p.skill==0: zap(id,5.,p)
				else:
					a.ice=6.
					a.hit=3.
			if p.skill==0:
				for id in state.life.keys():
					var a=state.life[id]
					if Standing.hostile(state,a.kind) and a.pos.distance_to(p.pos)<145: ecology.hit(self,id,6.,p)
		1:
			for a in state.players.values():
				if a.hp>0 and a.pos.distance_to(p.pos)<200: a.hp=mini(100,a.hp+50)
		2: p.haste=6.
		3: p.shield=5.
		5: ecology.add(self,5,p.pos,15.)

func toggle_gate(p,c):
	var gate=state.builds[c]
	if p.action>0: return
	if gate[0]==10 and occupied(c):
		message(p,"GATE BLOCKED")
		return
	structure(c,10 if gate[0]==2 else 2,gate[1])
	if Water.cut(state,c):
		var team=state.water.get("controls",{}).get(c,-1)
		if team>=0: state.camps[team].works.pond.manual=state.time+30.
		message(p,"SLUICE OPEN" if gate[0]==2 else "SLUICE CLOSED")
		cue("metal",map.pos(c),.62)
	p.action=.7

func interact(p,dt):
	for other in state.players.values():
		if other.hp==0 and not other.has("ferried") and p.pos.distance_to(other.pos)<43:
			other.revive += dt*(2 if p.job==2 else 1)
			if other.revive>=1.6:
				other.hp = 60
				other.erase("down_at")
				other.hurt = 2.0
				other.revive = 0.0
				message(other,"BACK ON YOUR FEET")
			return
	for c in state.loot:
		if p.pos.distance_to(map.pos(c))>32:
			continue
		match state.loot[c]:
			0:
				state.cells += 1
				message(p,"FUSE RECOVERED")
				cue("radio",p.pos)
			1:
				p.reserve += 32
				cue("click",p.pos)
				message(p,"+32 ROUNDS")
			2:
				p.kits += 1
				message(p,"+1 MEDKIT")
			3:
				var store=bags[p.slot]
				var weapon=store.add_gun(p,rng)
				message(p,weapon+" / "+store.award(p,rng,rng.randi_range(1,4),-1,true))
			_:
				var item=state.loot[c]-4
				if item==3: item=4
				var qty=4 if p.trait==5 else 2
				p.bag[item]+=qty
				message(p,"+"+str(qty)+" "+Gear.MATERIALS[item])
		Gear.xp(p,3)
		state.loot.erase(c)
		Field.start(p,state.time,Field.LOOT,map.pos(c))
		return
	if Truck.use(self,p): return
	var clue=Cases.near(self,p)
	if clue>=0:
		Cases.examine(self,p,clue)
		return
	for c in state.plots:
		if p.pos.distance_to(map.pos(c))<34:
			var plot=state.plots[c]
			if state.time<plot[1]:
				message(p,"GROWING  %dS"%Water.eta(state,c))
				return
			if plot[2]:
				Standing.change(self,1,-4)
				Contracts.stole(self)
			state.plots.erase(c)
			Field.start(p,state.time,Field.REAP,map.pos(c))
			p.bag[3 if plot[0]==0 else 1]+=6 if p.job==5 else 3
			p.bag[4]+=2
			Gear.xp(p,5)
			message(p,"CROP HARVESTED / +2 SEEDS")
			return
	for c in state.builds:
		var gate=state.builds[c]
		if gate[0] in [2,10] and p.pos.distance_to(map.pos(c))<43:
			toggle_gate(p,c)
			return
	if map.scars.has(Forest.CENTER) and p.pos.distance_to(Forest.BASE)<65:
		if state.players.values().any(func(a):return a.hp>0 and a.pos.distance_to(Forest.BASE)<30):
			message(p,"CLEAR THE TOWER FOOTPRINT")
			return
		for a in state.life.values()+state.mobs.values():
			if a.pos.distance_to(Forest.BASE)<32:
				a.pos=SPAWN
		map.restore()
		state.version=map.revision
		state.broken[Forest.CENTER.y*Forest.N+Forest.CENTER.x]=0
		Field.start(p,state.time,Field.BUILD,Forest.BASE)
		message(p,"RADIO REBUILT")
		return
	if state.lost>0 and p.pos.distance_to(Forest.BASE)<65:
		state.lost-=1
		state.cells+=1
		Field.start(p,state.time,Field.FORGE,Forest.BASE)
		message(p,"FUSE REBUILT")
		return
	for a in state.life.values():
		if a.kind>2 or p.pos.distance_to(a.pos)>40 or p.trade>0 or Standing.hostile(state,a.kind): continue
		p.trade=3.
		if Cases.talk(self,p,a.kind): return
		if Contracts.deliver(self,p,a.kind): return
		if a.kind==0:
			if p.bag[3]<1: message(p,"WARDEN NEEDS 1 CROP")
			else:
				p.bag[3]-=1
				var rounds=Standing.ROUNDS[Standing.rate(state,0)]
				p.reserve+=rounds
				message(p,"TRADED FOR %d ROUNDS"%rounds)
				Standing.traded(self,0)
		elif a.kind==2:
			if p.bag[0]<Standing.GUN_PRICE: message(p,"RAIDER WANTS %d SCRAP"%Standing.GUN_PRICE)
			else:
				p.bag[0]-=Standing.GUN_PRICE
				message(p,"BOUGHT "+bags[p.slot].add_gun(p,rng))
				Standing.traded(self,2)
		elif state.food>0 and p.bag[0]>=1:
			p.bag[0]-=1
			state.food-=1
			var crops=Standing.CROPS[Standing.rate(state,1)]
			p.bag[3]+=crops
			message(p,"TRADED FOR %d CROP%s"%[crops,"" if crops==1 else "S"])
			Standing.traded(self,1)
		else: message(p,"NEED 1 SCRAP AND FARM STOCK")
		return
	if state.hold<0 and state.cells==3 and p.pos.distance_to(Forest.BASE)<65:
		if not state.event.is_empty():
			message(p,"FINISH THE BEACON DEFENSE")
			return
		if Truck.running(state):
			message(p,"THE TRUCK IS RUNNING")
			return
		state.hold = 45.0
		cue("radio",p.pos)
		message(p,"RESCUE INBOUND")
		return
	# Last, so a bag on the ground never gets in the way of anything else.
	var bags_near=Salvage.near(state,p.pos)
	if not bags_near.is_empty():
		var bag=bags_near[0]
		Salvage.collect(self,state.players.find_key(p),bag,-1,state.drops[bag][2])

func player_tick(p,cmd,dt):
	if p.has("aboard"): cmd=[Vector2.ZERO,cmd[1],0]
	if p.hp==0:
		return
	if p.get("recent_time",0.)>0.:
		p.recent_time-=dt
		if p.recent_time<=0.: p.erase("recent")
	var sailing=Helm.aboard(p)
	var keys = cmd[2]
	if sailing: keys&=1|4|16|32
	if keys&256: Beacon.start(self,p)
	p.recover=maxf(0.,p.recover-dt)
	p.dash=maxf(0.,p.dash-dt)
	if keys&512 and p.recover<=0 and p.energy>=25:
		p.energy-=25
		p.dash=0.21
		p.recover=1.25
		p.roll=cmd[0] if cmd[0]!=Vector2.ZERO else cmd[1]
	var sprint = not sailing and keys&2 and p.energy>1 and cmd[0]!=Vector2.ZERO
	p.energy = clampf(p.energy + ((-15 if p.trait==1 else -31) if sprint else 16*(1.+Gear.bonus(p.worn[1])*.01))*dt,0,100)
	var motion=cmd[0]*(145 if sprint else 92)*(1.15 if p.job==0 else 1.0)*(1.35 if p.haste>0 else 1.)
	if p.dash>0: motion=p.roll*360.
	if p.dash<=0: motion*=1.+Gear.bonus(p.worn[3])*.01
	if sailing:
		Helm.steer(self,p,cmd[0],keys,dt)
	else:
		p.pos=map.slide(p.pos,motion*dt*Water.pace(state,map.cell(p.pos))*Front.traction(sky,state,map.cell(p.pos)))
	p.moving = not sailing and (cmd[0]!=Vector2.ZERO or p.dash>0)
	p.running=bool(sprint) or p.dash>0
	p.reverse=cmd[0].dot(cmd[1])<-.4
	p.aim = cmd[1]
	for k in ["delay","swing","hurt","med","notice","trade","haste","shield","cooldown","action"]:
		p[k] = maxf(p[k]-dt,0)
	if keys&64: skill(p)
	if keys&128 and p.action<=0:
		p.swing=0.19
		p.action=0.28
		Action.mark(p,state.time,34,.28,p.aim)
		var c=map.cell(p.pos+p.aim*29)
		strike_cell(c,4.,true,p)
		cue("swing",p.pos,.78)
	if keys&8:
		interact(p,dt)
	if keys&16 and p.kits>0 and p.hp<100 and p.med<=0:
		p.hp = mini(100,p.hp+55)
		p.kits -= 1
		p.med = 1
		message(p,"PATCHED UP")
	if p.reload>0:
		p.reload = maxf(0,p.reload-dt)
		if p.reload==0:
			var rounds = mini(p.stats[2]-p.clip,p.reserve)
			p.clip += rounds
			p.reserve -= rounds
	if p.delay<=0:
		if keys&32:
			fight(p,true)
		elif p.reload==0:
			if (keys&4 or p.clip==0) and p.clip<p.stats[2] and p.reserve>0:
				p.reload = (0.58 if p.trait==3 else 1.15)*(1.-Gear.bonus(p.worn[2])*.01)
				p.load_span=p.reload
				cue("reload",p.pos,1.65 if p.trait==3 else 1.)
			elif keys&1 and p.clip>0:
				fight(p,false)

# Optional host rule. The normal campaign and daily challenge stay bite-only.
func ranged_infected(id,z,victim,best):
	if state.time<z.get("shoot_at",0.) or not z.has("kit"): return
	if not z.has("shoot_at"):
		z.shoot_at=state.time+1.3+float(id%7)*.18
		return
	var aim=z.pos.direction_to(victim.pos)
	if map.trace(z.pos,aim,best)<best: return
	var gun=Salvage.item(z.kit,0)
	Action.mark(z,state.time,20,.27,aim)
	z.shoot_at=state.time+2.4
	z.rounds=z.get("rounds",0)+1
	if z.rounds==3:
		z.rounds=0
		z.mag=[state.time+.30,1.05]
	state.shots.append([z.pos,victim.pos,state.time,Gear.TINT[gun[2]]])
	Fire.shot(self,z.pos,victim.pos,gun[2])
	cue("gun",z.pos,gun[0])
	hurt(victim,4)

func mob_tick(id,z,dt):
	z.ice=maxf(0,z.ice-dt)
	if z.burn>0:
		z.burn-=dt*(1.+sky.rain*4.)
		z.hp-=dt*1.3
		if z.hp<=0:
			zap(id,1.,null)
			return
	z.hit = maxf(0,z.hit-dt)
	if z.has("boss") and Beacon.busy(state): return
	var best = INF
	var victim
	for p in state.players.values():
		var dist = p.pos.distance_to(z.pos)
		if p.hp>0 and dist<best:
			victim = p
			best = dist
	var prey=0
	for k in state.life:
		var a=state.life[k]
		var dist=a.pos.distance_to(z.pos)
		if dist<minf(148,best):
			prey=k
			best=dist
			victim=a
	if not victim: return
	# A running engine and a beacon still give the horde a bearing.
	if sky.fog>.04 and best>Front.sight(sky) and not z.has("boss") and state.event.is_empty() and state.hold<0 and not Truck.running(state):
		var drift=Vector2.from_angle(id*2.4+sin(state.time*.39+id))
		z.pos=map.slide(z.pos,drift*dt*10.)
		z.left=drift.x<0.
		return
	if state.get("armed_infected",false) and not prey and best>54 and best<138 and z.hit<=0 and not z.has("boss"):
		ranged_infected(id,z,victim,best)
	var siege=z.has("assault") and not state.event.is_empty()
	if siege and best>42:
		victim={"pos":map.pos(state.event.cell)}
		best=z.pos.distance_to(victim.pos)
		if best<23:
			if z.hit<=0 and state.builds.has(state.event.cell):
				hit_build(state.event.cell,3 if z.has("boss") else 1)
				z.hit=0.88
				Action.mark(z,state.time,34,.48,z.pos.direction_to(victim.pos))
			return
	# A running engine draws anything that is not already on top of somebody.
	if Truck.running(state) and not siege and best>58:
		victim={"pos":Truck.middle(state.truck)+Vector2(0,20)}
		best=z.pos.distance_to(victim.pos)
		if best<34:
			if z.hit<=0:
				Truck.hurt(self,[2.,1.,5.][z.kind])
				z.hit=0.9
				Action.mark(z,state.time,34,.48,z.pos.direction_to(victim.pos))
			return
	if best<19 and z.hit<=0:
		if prey:
			ecology.hit(self,prey,2.)
			z.hit=0.62
			Action.mark(z,state.time,34,.46,z.pos.direction_to(victim.pos))
			return
		elif victim.hurt<=0:
			if not z.has("act") or state.time>=z.act[0]+z.act[2]:
				Action.mark(z,state.time,34,.44,z.pos.direction_to(victim.pos))
			hurt(victim,[14,10,25][z.kind],0)
			if victim.trait==7: zap(id,1.,victim)
	var nav = paths.get(id)
	if nav==null: return
	nav.cool -= dt
	if nav.cool<=0 or (nav.next.distance_to(z.pos)<4 and best>20 and not nav.get("stuck",false)):
		var a = map.cell(z.pos)
		var b = map.cell(victim.pos)
		var route = map.graph.get_point_path(a,b)
		nav.stuck=route.is_empty()
		if route.is_empty():
			var d=z.pos.direction_to(victim.pos)
			var c=map.cell(z.pos+d*21)
			if state.builds.has(c) and z.hit<=0:
				hit_build(c,4)
				cue("bite",z.pos,.73)
				z.hit=0.55
				Action.mark(z,state.time,34,.43,d)
		nav.next = route[1] if route.size()>1 else victim.pos
		if best<50 and map.trace(z.pos,z.pos.direction_to(victim.pos),best)>=best:
			nav.next = victim.pos
		nav.cool = 0.32
	var direction = z.pos.direction_to(nav.next)
	if best<=13:
		direction = Vector2.ZERO
	for other in state.mobs.values():
		var diff = z.pos-other.pos
		if diff.length_squared()<256:
			direction += diff.normalized()*(1.0-diff.length()/16.0)*1.3
	if z.hit<=0:
		z.left = direction.x<0
		z.pos = map.slide(z.pos,direction.limit_length()*(45 if z.has("boss") else [38,76,27][z.kind])*dt*(0.32 if z.ice>0 else 1.)*Water.pace(state,map.cell(z.pos))*Front.traction(sky,state,map.cell(z.pos)))

func tick(dt):
	if state.result!="":
		return
	state.time += dt
	sky=Front.read(state)
	Front.lightning(self,sky)
	Supply.update(self,dt)
	hydrology.advance(state,map,dt)
	Flood.advance(self,dt)
	Current.advance(self,dt)
	Fire.advance(self,sky,dt)
	Breaks.prune(state)
	if state.has("falls"):
		while not state.falls.is_empty() and state.time-state.falls[0].down_at>=Action.LINGER: state.falls.pop_front()
	while not state.sounds.is_empty() and state.time-state.sounds[0][1]>.36: state.sounds.pop_front()
	if floori(state.time)!=floori(state.time-dt):
		for c in state.builds:
			if state.builds[c][0]!=4: continue
			for p in state.players.values():
				if p.hp>0 and p.pos.distance_to(map.pos(c))<77: p.hp=mini(100,p.hp+3)
	while not state.shots.is_empty() and state.time-state.shots[0][2]>0.105:
		state.shots.pop_front()
	for id in state.players:
		var p = state.players[id]
		if p.hp==0:
			p.revive = maxf(0,p.revive-dt*0.3)
		player_tick(p,controls[id],dt)
	Beacon.update(self)
	ecology.update(self,dt)
	Hull.advance(self,dt)
	timer -= dt
	if timer<=0 and state.mobs.size()<52 and state.event.is_empty():
		spawn()
		var usual=maxf(0.7,2.25-state.time*0.012)
		timer = (0.51 if state.hold>=0 or Truck.running(state) else lerpf(4.5,usual,minf(1.,state.time/SETTLE)))/(1+0.50*(state.players.size()-1))
	for id in state.mobs.keys():
		mob_tick(id,state.mobs[id],dt)
	if not state.players.values().any(func(p):return p.hp>0):
		state.result = "SIGNAL LOST"
	else: Truck.tick(self,dt)
	if state.result=="" and state.hold>=0 and not map.scars.has(Forest.CENTER):
		state.hold = maxf(0,state.hold-dt)
		if state.hold==0 and state.players.values().any(func(p):return p.hp>0 and p.pos.distance_to(Forest.BASE)<92):
			state.result = "EXTRACTED"

# Solo saves contain plain values, including the off-screen simulation and every stack.
func pack():
	var world=state
	if state.has("breaks") or state.players.size()>1:
		world=state.duplicate()
		world.erase("breaks")
	if state.players.size()>1:
		world.players={1:state.players[1]}
	var mates=squad()
	var data=[1,world,rng.state,timer,serial,paths,damage,bags[0].order,bags[0].stacks,
		ecology.minds,ecology.next_id,ecology.clock,ecology.population,ecology.raid]
	if not mates.is_empty(): data.append(mates)
	return data

func save_run(path,meta={}):
	return Vault.write(path,pack(),meta)

func read_run(path):
	return unpack(Vault.recover(path).data)

# Validate before touching anything, so a bad file leaves this run as it was.
func unpack(data):
	if not Vault.valid(data): return false
	state=data[1]
	Salvage.restore(state)
	for survivor in state.players.values():
		Gear.restore(survivor)
		if not Looks.valid(survivor.get("style",null)):
			survivor.style=Looks.fresh(survivor.slot)
	Beacon.init(state)
	Standing.init(state)
	Contracts.init(state)
	Cases.init(state)
	state.merge({"sounds":[],"sound_id":0})
	map=Forest.new(state.seed)
	map.apply_changes(state)
	hydrology=Water.new()
	if not state.has("water") and state.builds.values().any(func(tile):return tile[0] in [6,9]):
		Water.ensure(state)
	Life.Settlement.setup(self)
	Truck.init(self)
	rng.state=data[2]
	timer=data[3]
	serial=data[4]
	paths=data[5]
	damage=data[6]
	bags[0]=Gear.new()
	bags[0].order=data[7]
	bags[0].stacks=data[8]
	bags[0].refresh(state.players[1])
	controls[1]=IDLE
	ecology.minds=data[9]
	ecology.next_id=data[10]
	ecology.clock=data[11]
	ecology.population=data[12]
	ecology.raid=data[13]
	owners={}
	parked={}
	if data.size()>Vault.SQUAD:
		for owner in data[Vault.SQUAD]:
			var record=data[Vault.SQUAD][owner]
			var mate=record[0]
			Gear.restore(mate)
			Beacon.init_player(mate)
			if not Looks.valid(mate.get("style",null)): mate.style=Looks.fresh(mate.slot)
			var bag=Gear.new()
			bag.order=record[1]
			bag.stacks=record[2]
			bag.refresh(mate)
			parked[owner]={"player":mate,"bag":bag}
	Helm.restore(self)
	return true

func structure(c,type,hp=0):
	# A later build or deliberate removal supersedes pending fire work.
	if state.has("recovery") and not state.get("fires",{}).has(c): state.recovery.erase(c)
	if state.has("cisterns"): state.cisterns.erase(c)
	if type in [Supply.WELL,Supply.BARREL]:
		if not state.has("cisterns"): state.cisterns={}
		state.cisterns[c]=0
	Water.change(state,map,c,type)
	if type<0:
		state.builds.erase(c)
	else:
		state.builds[c]=[type,hp if hp>0 else Forest.TOOLS[type][4]]
	map.set_structure(c,type)
	state.build_rev+=1
	map.build_rev=state.build_rev

func hit_build(c,amount,worker=null,culprit=worker):
	var a=state.builds[c]
	if a[0]==6: return
	a[1]-=amount
	if a[1]>0: return
	var t=Forest.TOOLS[a[0]]
	if worker!=null:
		worker.bag[5]+=t[1]
		worker.bag[6]+=t[2]
		worker.bag[0]+=t[3]
		message(worker,"MATERIALS RECOVERED")
	Breaks.emit(state,map.pos(c),Breaks.structure(a))
	structure(c,6 if Water.cut(state,c) else -1)
	if a.size()>2:
		if culprit!=null: Standing.change(self,a[2],-10)
		Life.Settlement.recount(self,a[2])

func occupied(c):
	var at=map.pos(c)
	for a in state.players.values()+state.life.values()+state.mobs.values():
		var diff=(a.pos-at).abs()
		if diff.x<22 and diff.y<22: return true
	return false

func build(id,c,i,remove):
	if not state.players.has(id) or i not in Forest.PLACEABLE or not map.terrain.has(c): return
	var p=state.players[id]
	if p.hp==0 or state.result!="" or p.action>0 or Helm.aboard(p): return
	if map.pos(c).distance_to(p.pos)>137:
		message(p,"OUT OF REACH")
		return
	if not remove and i==2 and Water.kind(state,c) in [2,10] and Water.cut(state,c):
		toggle_gate(p,c)
		return
	p.action=0.16
	if remove:
		p.swing=0.16
		Action.mark(p,state.time,34,.24,p.aim)
		strike_cell(c,9.,true,p)
		cue("swing",p.pos,.82)
		return
	var old=state.builds.get(c,[-1])[0]
	if old in [6,9] and i==6:
		var mode=Water.cycle(state,c)
		message(p,["SPRING OFF / WATER WILL DRAIN","STEADY / TAP AGAIN TO FLOOD","FLOOD / TAP AGAIN TO STOP"][mode])
		Field.start(p,state.time,Field.MINE,map.pos(c))
		cue("click",p.pos)
		return
	if map.objects.has(c) or (map.blocked.has(c) and old<0) or c==Forest.CENTER or Truck.occupies(state,c) or state.plots.has(c) or state.loot.has(c):
		message(p,"CLEAR THE TILE FIRST")
		return
	if old==6 and i in [2,7] and Water.source(state,c)>0:
		message(p,"STOP THE SPRING WITH TOOL 7")
		return
	if old>=0 and not (i==8 or (old==6 and i in [2,7,9]) or (old==8 and i!=8)):
		message(p,"REMOVE WITH RIGHT CLICK")
		return
	if i==9 and old!=6:
		message(p,"BRIDGE NEEDS WATER")
		return
	if i in [11,12] and Water.wet(state,c):
		message(p,"BUILD ON DRY GROUND")
		return
	if i==8 and old not in [6,7,-1]:
		message(p,"FILL PONDS OR BANKS")
		return
	var t=Forest.TOOLS[i]
	if t[5] and occupied(c):
		message(p,"TILE OCCUPIED")
		return
	if t[1]>p.bag[5] or t[2]>p.bag[6] or t[3]>p.bag[0]:
		message(p,"NEED MORE MATERIALS")
		return
	p.bag[5]-=t[1]
	p.bag[6]-=t[2]
	p.bag[0]-=t[3]
	if i==6: Water.ensure(state)
	if old>=0 and old!=i and i!=9:
		Breaks.emit(state,map.pos(c),Breaks.structure(state.builds[c]))
	structure(c,i)
	Field.start(p,state.time,Field.MINE if i==6 else Field.BUILD,map.pos(c))
	cue("metal",map.pos(c),.62)
	if i==6: message(p,"CHANNEL / TAP AGAIN FOR SPRING")
	elif old==6 and i==7: message(p,"DAM / BREAK TO RELEASE")
	elif old==6 and i==2: message(p,"SLUICE / TAP WITH 3 TO RELEASE")
	else: message(p,t[0])
	if i==4: ecology.news(self,"NEW CAMPFIRE / HEAL NEARBY")

# Repeat recent cues in snapshots. Each client plays a given event ID only once.
func cue(k,at,param=1.0):
	state.sound_id+=1
	state.sounds.append([state.sound_id,state.time,k,at,param])
	if state.sounds.size()>40: state.sounds.pop_front()
