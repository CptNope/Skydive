extends RefCounted
# Only the host resolves the numbered actions. Hull and hold travel with the
# survivor record, including while a disconnected guest is parked.
const Hull=preload("res://scripts/hull.gd")
const W=preload("res://scripts/water.gd")
const Fleet=preload("res://scripts/fleet.gd")
const RIG=["OARS","SAIL","TACKLE","PLATING","RACK"]
const BONUS=["STANDARD","SPEED +30%","FASTER BITES","DAMAGE -30%","HOLD +2"]
const PAINT=["LAGOON","EMBER","SAFFRON","IRIS","PEARL"]
const COLORS=["31c9ba","ff7048","ffbd45","ad89ff","fff1cf"]
const WINDOW=2.6

static func aboard(p):
	return p.get("boat",{}).get("pilot",false)

static func armed(p):
	return aboard(p) and p.boat.duel and p.hp>0

static func capacity(b):
	return 2+2*b.kind+(2 if b.rig==4 else 0)

static func visible(s):
	var boats=[]
	for camp in s.get("camps",[]):
		if camp.get("craft",{}).get("built",false): boats.append(camp.craft)
	for p in s.players.values():
		if p.has("boat") and not p.boat.packed: boats.append(p.boat)
	return boats

static func valid(p):
	if not p is Dictionary: return false
	if not p.has("boat"): return true
	var b=p.boat
	if not b is Dictionary or not b.get("pos") is Vector2 or not b.pos.is_finite(): return false
	if not W.inside(Vector2i((b.pos/32.).floor())): return false
	for key in ["pilot","packed","duel","rowing"]:
		if not b.get(key) is bool: return false
	if not Hull.valid(b): return false
	if b.pilot and (b.packed or (not b.has("raid") and p.get("pos")!=b.pos)): return false
	for key in ["kind","paint","rig","fish","saved","casts"]:
		if not b.get(key) is int or b[key]<0: return false
	if b.kind>1 or b.paint>=PAINT.size() or b.rig>=RIG.size(): return false
	if not b.get("cargo") is Array or b.cargo.size()>capacity(b): return false
	if b.has("bite") and not b.bite is float: return false
	if b.has("rider") and (not b.rider is int or b.get("group") not in ["players","life"]): return false
	for item in b.cargo:
		if item is int:
			if item<1 or item>7: return false
		elif not item is Array or item.size()!=4 or not item[0] is int or not item[1] is int or not item[2] is PackedByteArray or item[1]<0 or item[1]>6 or item[2].is_empty() or item[2].size()%6!=0 or not item[3] is float: return false
	return true

# A short reach across a shared bank. Never board or unload through a dam.
static func clear(r,start,end):
	for i in range(1,ceili(start.distance_to(end)/4.)):
		var c=r.map.cell(start.move_toward(end,i*4.))
		if r.map.blocked.has(c) and W.kind(r.state,c)!=6: return false
	return true

static func site(r,p,water,empty=false):
	var origin=r.map.cell(p.pos)
	var best=null
	var score=INF
	for x in range(-1,2):
		for y in range(-1,2):
			var c=origin+Vector2i(x,y)
			if water:
				if not Fleet.navigable(r,c): continue
			elif not Fleet.shore(r,c) or not r.map.open(r.map.pos(c)): continue
			if empty and (r.state.loot.has(c) or r.state.plots.has(c) or r.state.builds.has(c)): continue
			var delta=r.map.pos(c)-p.pos
			var cost=delta.length()-10.*delta.normalized().dot(p.aim)
			if delta.length()<=54 and cost<score and clear(r,p.pos,r.map.pos(c)):
				score=cost
				best=c
	return best

static func make(at,kind):
	return {"pos":at,"kind":kind,"paint":0,"rig":0,"cargo":[],"pilot":true,"packed":false,
		"duel":false,"rowing":false,"fish":0,"saved":0,"casts":0}

static func board(p,b):
	b.pilot=true
	b.packed=false
	p.pos=b.pos
	p.dash=0.
	p.moving=false
	p.erase("adrift")

static func action(r,id,n):
	var s=r.state
	if s.result!="" or not s.players.has(id) or n<0 or n>13: return
	var p=s.players[id]
	if p.hp<=0 or p.has("aboard") or p.has("ferried") or s.time<p.get("helm_at",0.): return
	p.helm_at=s.time+.14
	var response=perform(r,p,n)
	r.message(p,response)
	r.cue("click",p.pos)

static func perform(r,p,n):
	var s=r.state
	var b=p.get("boat",{})
	if Hull.locked(b) and n not in [0,10,11,12]: return "DECK FIGHT / MELEE OR G"
	if n>=10: return Hull.order(r,p,n)
	var near=not b.is_empty() and (b.packed or (p.pos.distance_to(b.pos)<=54 and clear(r,p.pos,b.pos)))
	if n in [1,2]:
		if not b.is_empty() and (n==1 or b.kind==1): return "ONE HULL / 3 TO BOARD"
		if not b.is_empty() and not near: return "MOVE TO YOUR RAFT"
		var wood=3 if n==1 or not b.is_empty() else 6
		var scrap=2 if n==2 else 0
		if p.bag[5]<wood or p.bag[0]<scrap: return "NEED %d WOOD  %d SCRAP"%[wood,scrap]
		if b.is_empty():
			var at=site(r,p,true)
			if at==null: return "STAND BESIDE OPEN WATER"
			p.boat=make(r.map.pos(at),n-1)
			board(p,p.boat)
		else: b.kind=1
		p.bag[5]-=wood
		p.bag[0]-=scrap
		r.cue("metal",p.pos)
		return "RAFT READY" if n==1 else "SKIFF READY"
	if b.is_empty(): return "BUILD A HULL FIRST"
	if not near: return "RETURN TO YOUR HULL"
	if n==3:
		if b.pilot:
			if b.get("flame",0.)>0.: return "DOUSE WITH D BEFORE LANDING"
			var land=site(r,p,false)
			if land==null: return "ROW CLOSER TO DRY LAND"
			drop(r,b,land)
			p.pos=r.map.pos(land)
			b.pilot=false
			b.duel=false
			b.rowing=false
			b.erase("bite")
			b.packed=b.cargo.is_empty()
			return "HULL PACKED" if b.packed else "MOORED / CARGO ABOARD"
		if b.packed or not Fleet.navigable(r,r.map.cell(b.pos)):
			var wet=site(r,p,true)
			if wet==null: return "MOVE BESIDE OPEN WATER"
			b.pos=r.map.pos(wet)
		board(p,b)
		return "AT THE HELM"
	if n==4:
		b.paint=(b.paint+1)%PAINT.size()
		return PAINT[b.paint]+" / HULL PAINT"
	if n==5:
		if b.rig==4 and b.cargo.size()>capacity(b)-2: return "UNLOAD THE RACK FIRST"
		b.rig=(b.rig+1)%RIG.size()
		return RIG[b.rig]+" / "+BONUS[b.rig]
	if n==8: return unload(r,p,b)
	if not b.pilot: return "BOARD WITH 3 FIRST"
	match n:
		6:
			if not Fleet.navigable(r,r.map.cell(p.pos)): return "WATER TOO SHALLOW"
			if not b.has("bite"):
				b.casts+=1
				b.bite=s.time+(1.1 if b.rig==2 else 2.6)+posmod(hash([s.seed,b.casts,p.slot]),18)*.1
				return "CAST / WAIT FOR A BITE"
			var late=s.time-b.bite
			b.erase("bite")
			if late<0: return "TOO EARLY"
			if late>WINDOW: return "FISH GOT AWAY"
			b.fish+=1
			var meat=1+int(b.casts%4==0)
			p.bag[2]+=meat
			return "FISH LANDED / +%d MEAT"%meat
		7: return load_near(r,p,b)
		9:
			if not b.has("rider"): return pickup(r,b)
			var land=site(r,p,false)
			if land==null: return "ROW CLOSER TO DRY LAND"
			drop(r,b,land)
			return "SURVIVOR ASHORE"
		0:
			if b.has("rider"): return "LAND PASSENGER FIRST"
			if Hull.locked(b):
				var other=b.get("invader",b.get("raid"))
				if other<0: return "HOSTILE CREW / FIGHT BACK"
				Hull.release(s,s.players.find_key(p))
			b.duel=not b.duel
			return "RED FLAG / PVP ON" if b.duel else "PVP OFF"
	return "UNKNOWN ORDER"

static func load_near(r,p,b):
	if b.cargo.size()>=capacity(b): return "HOLD FULL"
	var s=r.state
	var distance=56.
	var target=null
	for group in ["drops","loot"]:
		for key in s[group]:
			if group=="loot" and s.loot[key]==0: continue # Never park a quest fuse.
			var at=s.drops[key][0] if group=="drops" else r.map.pos(key)
			var d=p.pos.distance_to(at)
			if d<distance and clear(r,p.pos,at):
				target=key
				distance=d
	if target==null: return "MOVE CLOSER TO LOOSE LOOT"
	if target is Vector2i:
		b.cargo.append(s.loot[target])
		s.loot.erase(target)
	else:
		var bag=s.drops[target]
		b.cargo.append([target,bag[1],bag[2],bag[3]])
		s.drops.erase(target)
	return "STOWED / %d OF %d"%[b.cargo.size(),capacity(b)]

static func unload(r,p,b):
	if b.cargo.is_empty(): return "HOLD EMPTY"
	var c=site(r,p,false,true)
	if c==null: return "NEED A CLEAR BANK"
	var item=b.cargo.front()
	if item is int: r.state.loot[c]=item
	else:
		if r.state.drops.has(item[0]): return "BAG ALREADY ASHORE"
		r.state.drops[item[0]]=[r.map.pos(c),item[1],item[2],maxf(item[3],r.state.time+3.)]
	b.cargo.pop_front()
	if not b.pilot and b.cargo.is_empty() and b.get("flame",0.)<=0.: b.packed=true
	return "DELIVERED / %d LEFT"%b.cargo.size()

static func pickup(r,b):
	if b.duel: return "LOWER RED FLAG FIRST"
	var s=r.state
	var best=52.
	for group in ["players","life"]:
		for id in s[group]:
			var a=s[group][id]
			if a.has("aboard") or a.has("ferried") or a.has("tow") or a.has("sailor") or a.has("aid") or a.has("waiting"): continue
			var depth=W.depth(s,r.map.cell(a.pos))
			if group=="players":
				if a.hp>0 or depth<W.WET: continue
			elif a.kind>=3 or r.Standing.hostile(s,a.kind) or (depth<9 and a.get("flood")!="STRANDED"): continue
			var distance=b.pos.distance_to(a.pos)
			if distance>=best or not clear(r,b.pos,a.pos): continue
			best=distance
			b.rider=id
			b.group=group
	if not b.has("rider"): return "NO STRANDED ALLY IN REACH"
	var person=s[b.group][b.rider]
	if b.group=="life":
		var mind=r.ecology.minds[b.rider]
		if mind.has("job"): r.Life.Settlement.cancel(person,mind)
		if mind.has("hunt"): r.Life.Scavenge.stop(person,mind)
		r.Life.Evacuation.reset(person,mind)
		person.flood="ASSISTED"
	elif aboard(person):
		person.boat.pilot=false
		person.boat.duel=false
		person.boat.rowing=false
		person.boat.erase("bite")
	person.ferried=true
	person.pos=b.pos
	return "SURVIVOR ABOARD / FIND LAND"

static func drop(r,b,land=null):
	if not b.has("rider"): return
	var a=r.state[b.group].get(b.rider)
	b.erase("rider")
	b.erase("group")
	if a==null or not a.has("ferried"): return
	a.erase("ferried")
	a.erase("flood")
	if land==null: return
	a.pos=r.map.pos(land)
	b.saved+=1
	if a.has("kind"):
		a.erase("trapped")
		var guard=r.Flood.guard(r.state.camps[a.kind])
		guard.saved+=1
		r.Standing.change(r,a.kind,3)
		r.ecology.news(r,"RESCUE / SAFE ASHORE")
	else:
		a.hp=35
		a.hurt=2.
		a.revive=0.
		a.erase("down_at")
		r.message(a,"RESCUED / SAFE ASHORE")

static func depart(r,id):
	if not r.state.players.has(id): return
	var p=r.state.players[id]
	Hull.release(r.state,id)
	if p.has("boat"):
		p.boat.duel=false
		drop(r,p.boat)
	for other in r.state.players.values():
		var b=other.get("boat",{})
		if b.get("group")=="players" and b.rider==id: drop(r,b)

# Guest IDs are session-local. Only an active host and NPC can resume a tow.
static func restore(r):
	for owner in Hull.afloat(r.state): Hull.clear_link(r.state,owner)
	var b=r.state.players[1].get("boat",{})
	if b.has("rider") and b.group=="players": drop(r,b)
	if not b.is_empty(): b.duel=false
	for record in r.parked.values():
		var guest=record.player
		guest.erase("ferried")
		if guest.has("boat"):
			if guest.boat.has("raid"): guest.pos=guest.boat.pos
			guest.erase("boarding")
			for key in ["raid","invader","board_end"]: guest.boat.erase(key)
			guest.boat.duel=false
			guest.boat.erase("rider")
			guest.boat.erase("group")
	var host=r.state.players[1]
	host.erase("ferried")
	for id in r.state.life:
		var a=r.state.life[id]
		if a.has("ferried") and id!=b.get("rider"):
			a.erase("ferried")
			a.erase("flood")

static func steer(r,p,motion,keys,dt):
	var b=p.boat
	var s=r.state
	var c=r.map.cell(b.pos)
	if Hull.locked(b): return
	var speed=(127. if b.kind else 88.)*(1.3 if b.rig==1 else 1.)
	speed*=1.-b.get("bilge",0.)*.006
	var delta=motion.limit_length()*speed+r.Current.velocity(s,c)*.34
	var start=b.pos
	if Fleet.navigable(r,c):
		var steps=maxi(1,ceili(delta.length()*dt/4.))
		for i in steps:
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var to=b.pos+axis*delta*dt/steps
				if Fleet.navigable(r,r.map.cell(to)): b.pos=to
	b.rowing=b.pos!=start and motion!=Vector2.ZERO
	p.pos=b.pos
	if b.has("bite"):
		if motion!=Vector2.ZERO or keys&33 or not Fleet.navigable(r,c):
			b.erase("bite")
			r.message(p,"LINE IN")
		elif s.time>b.bite+WINDOW:
			b.erase("bite")
			r.message(p,"FISH GOT AWAY")
	if b.has("rider"):
		var rider=s[b.group].get(b.rider)
		if rider==null or not rider.has("ferried") or (b.group=="players" and rider.hp>0): drop(r,b)
		else: rider.pos=b.pos
