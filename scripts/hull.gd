extends RefCounted
const Wreck=preload("res://scripts/wreck.gd")
const W=preload("res://scripts/water.gd")
const BOARD_TIME=3.5
const REACH=48.

# Undamaged old saves have no hull fields. Store damage instead of HP so an
# upgraded raft gains the extra planking without losing existing damage.
static func maximum(b):
	return 100 if b.kind else 60

static func health(b):
	return maxi(0,ceili(maximum(b)-b.get("damage",0.)))

static func leaking(b):
	return b.get("damage",0.)>=maximum(b)*.4

static func locked(b):
	return b.has("raid") or b.has("invader")

static func valid(b):
	for name in ["damage","bilge","flame","board_end","retry_at","patch_at","worked","impact_at","surge_at"]:
		if not b.has(name): continue
		if not b[name] is float or not is_finite(b[name]) or b[name]<0.: return false
	if b.get("bilge",0.)>100. or b.get("damage",0.)>maximum(b) or b.get("flame",0.)>12.: return false
	if b.has("raid") and (not b.raid is int or not b.has("board_end") or b.has("invader")): return false
	if b.has("invader") and not b.invader is int: return false
	if b.has("haul") and (not b.haul is Array or not Wreck.item_ok(b.haul)): return false
	if b.has("timber") and (not b.timber is Vector3i or b.timber.y!=0 or b.timber.x<0 or b.timber.z<0): return false
	return true

# Positive references are peer IDs. -1, -2 and -3 are faction docks.
static func boat(s,owner):
	if owner>0: return s.players.get(owner,{}).get("boat",{})
	if owner<0 and -owner<=s.camps.size(): return s.camps[-owner-1].get("craft",{})
	return {}

static func captain(s,owner):
	if owner>0: return s.players.get(owner)
	return s.life.get(boat(s,owner).get("trip",{}).get("pilot"))

static func afloat(s):
	var ids=[]
	for id in s.players:
		if s.players[id].has("boat") and not s.players[id].boat.packed: ids.append(id)
	for k in s.camps.size():
		if s.camps[k].get("craft",{}).get("built",false): ids.append(-1-k)
	return ids

static func enemy(r,from,to):
	var s=r.state
	if from==to: return false
	if from>0 and to>0:
		return s.players.has(from) and s.players.has(to) and r.Helm.armed(s.players[from]) and r.Helm.armed(s.players[to])
	if from<0 and to<0: return r.Standing.foes(s,-from-1,-to-1)
	return r.Standing.hostile(s,-mini(from,to)-1)

static func clear_link(s,owner):
	var b=boat(s,owner)
	var actor=captain(s,owner)
	if b.has("raid") and actor!=null:
		actor.pos=b.pos
		actor.erase("boarding")
		if owner<0: actor.flood="ROWING"
		b.retry_at=s.time+5.
		if b.get("trip",{}).get("group")=="raids" and b.trip.stage!="back": b.trip.stage="empty"
	b.erase("raid")
	b.erase("board_end")
	b.erase("invader")

static func release(s,owner):
	var b=boat(s,owner)
	if not locked(b): return
	var other=b.get("raid",b.get("invader"))
	clear_link(s,owner)
	clear_link(s,other)

static func grapple(r,owner,to):
	var s=r.state
	var b=boat(s,owner)
	var target=boat(s,to)
	var a=captain(s,owner)
	if a==null or a.hp<=0 or not enemy(r,owner,to): return false
	if locked(b) or locked(target) or b.has("rider") or b.get("retry_at",0.)>s.time: return false
	if target.is_empty() or target.get("packed",false) or not target.get("built",true): return false
	if to>0 and not target.pilot: return false
	if b.pos.distance_to(target.pos)>REACH or not r.Helm.clear(r,b.pos,target.pos): return false
	if not r.Life.Fleet.navigable(r,r.map.cell(b.pos)): return false
	if b.get("damage",0.)>=maximum(b) or target.get("damage",0.)>=maximum(target): return false
	b.raid=to
	b.board_end=s.time+BOARD_TIME
	target.invader=owner
	a.pos=target.pos
	a.boarding=true
	for deck in [b,target]:
		deck.erase("bite")
		deck.rowing=false
	r.cue("metal",a.pos)
	if to>0: r.message(s.players[to],"BOARDED / MELEE TO REPEL")
	return true

static func raid(r,owner):
	var s=r.state
	var b=boat(s,owner)
	var to=b.raid
	var target=boat(s,to)
	var a=captain(s,owner)
	if target.get("invader")!=owner or a==null or a.hp<=0 or not enemy(r,owner,to):
		release(s,owner)
		return
	if s.time<b.board_end: return
	var room=b.cargo.size()<r.Helm.capacity(b) if owner>0 else not b.has("crate") and not b.has("haul")
	var item=Wreck.take_load(s,target) if room else null
	if item!=null:
		if owner>0:
			if item is int and item==0: s.cells+=1
			else: b.cargo.append(item)
		else:
			Wreck.stow(b,item)
			# The original supply is still in the world. Do not tow it as well.
			b.trip.group="raids"
			b.trip.target=0
			b.trip.stage="back"
	if owner>0: r.message(a,"CARGO TAKEN" if item!=null else "HULL SABOTAGED")
	if to>0: r.message(s.players[to],"CARGO LOST" if item!=null else "HULL SABOTAGED")
	release(s,owner)
	if item==null: strike(r,target,25.,0)

static func order(r,p,n):
	var s=r.state
	var b=p.get("boat",{})
	if n==13: return Wreck.recover(r,p)
	if b.is_empty(): return "BUILD A HULL FIRST"
	if n==12:
		var id=s.players.find_key(p)
		if b.has("raid"):
			release(s,id)
			return "RETURNED TO DECK"
		if not b.pilot or b.has("rider"): return "NEED AN EMPTY RESCUE SEAT"
		if s.time<b.get("retry_at",0.): return "GRAPPLE RECOVERING"
		var candidates=afloat(s)
		candidates.sort_custom(func(x,y):return b.pos.distance_to(boat(s,x).pos)<b.pos.distance_to(boat(s,y).pos))
		for other in candidates:
			if grapple(r,id,other): return "BOARDING / HOLD THE DECK"
		return "NO ENEMY HULL IN REACH"
	if b.has("raid"): return "RETURN WITH G FIRST"
	if not b.packed and (p.pos.distance_to(b.pos)>54. or not r.Helm.clear(r,p.pos,b.pos)): return "MOVE TO YOUR HULL"
	if s.time<b.get("patch_at",0.): return "CREW BUSY"
	if n==10:
		if health(b)==maximum(b): return "HULL SOUND"
		if p.bag[5]<1: return "PATCH COSTS 1 WOOD"
		p.bag[5]-=1
		patch(r,b)
		return "PATCHED / %d HP"%health(b)
	if not pump(r,b): return "DECK DRY"
	return "DOUSED AND BAILED"

static func patch(r,b):
	b.damage=maxf(0.,b.damage-32.)
	b.patch_at=r.state.time+1.2
	b.worked=r.state.time+.75
	r.cue("metal",b.pos)

static func pump(r,b):
	if b.get("flame",0.)<=0. and b.get("bilge",0.)<=0.: return false
	b.flame=0.
	b.bilge=maxf(0.,b.get("bilge",0.)-45.)
	b.patch_at=r.state.time+1.
	b.worked=r.state.time+.75
	return true

static func strike(r,b,amount,element):
	if b.is_empty() or b.get("packed",false) or not b.get("built",true): return
	var loss=amount*(.7 if b.get("rig",0)==3 else 1.)
	b.damage=minf(maximum(b),b.get("damage",0.)+loss)
	if element in [2,5]: b.flame=12.
	if element==1: b.flame=0.
	if r.state.time>=b.get("impact_at",0.):
		b.impact_at=r.state.time+.24
		r.cue("metal",b.pos,.8)

# Shots that miss the crew can still hit the exposed sides or an empty hull.
static func aim(r,p,dir,reach,melee):
	var s=r.state
	var owner=s.players.find_key(p)
	var hit=null
	for other in afloat(s):
		if not enemy(r,owner,other): continue
		var b=boat(s,other)
		var diff=b.pos-p.pos
		var d=diff.length()
		if d>=reach or diff.dot(dir)<0. or absf(diff.cross(dir))>20.: continue
		if not r.Helm.clear(r,p.pos,b.pos): continue
		if melee and d>=42.: continue
		hit=b
		reach=d
	return hit

static func contact(r,actor,amount,element,melee=false):
	var s=r.state
	if actor.has("boarding"):
		if melee:
			var owner=-1-actor.kind if actor.has("kind") else s.players.find_key(actor)
			release(s,owner)
			if owner>0: r.message(actor,"REPELLED")
		return
	if r.Helm.aboard(actor): strike(r,actor.boat,amount,element)
	elif actor.has("sailor"): strike(r,s.camps[actor.kind].craft,amount,element)

static func service(r,camp,b):
	var s=r.state
	if b.has("raid") or b.get("patch_at",0.)>s.time: return
	var crew=s.life.get(b.get("trip",{}).get("pilot"))
	if crew==null:
		for a in s.life.values():
			if a.kind==s.camps.find(camp) and a.pos.distance_to(b.pos)<56. and not a.has("flood"):
				crew=a
				break
	if crew==null: return
	if b.get("flame",0.)>0. or b.get("bilge",0.)>=40.:
		pump(r,b)
	elif camp.stock.x>0 and b.get("damage",0.)>=16.:
		camp.stock.x-=1
		patch(r,b)
	else: return
	r.Action.mark(crew,s.time,34,.48,Vector2.DOWN)

static func advance(r,dt):
	var s=r.state
	for owner in afloat(s):
		var b=boat(s,owner)
		if b.has("raid"): raid(r,owner)
		var c=r.map.cell(b.pos)
		if s.get("fires",{}).has(c): b.flame=12.
		if s.has("surges") and s.time>=b.get("surge_at",0.) and r.Current.velocity(s,c).length()>120.:
			b.surge_at=s.time+2.
			strike(r,b,18.,0)
		if b.get("flame",0.)>0.:
			var rain=r.sky.rain
			b.flame=maxf(0.,b.flame-dt*(1.+rain*14.))
			b.damage=minf(maximum(b),b.get("damage",0.)+dt*4.*(1.-rain))
		if leaking(b) and W.depth(s,c)>=W.WET:
			b.bilge=minf(100.,b.get("bilge",0.)+dt*(3.+6.*b.damage/maximum(b)))
		if health(b)<=0 or b.get("bilge",0.)>=100.:
			release(s,owner)
			Wreck.sink(r,owner,b)
		elif owner<0 and (b.get("damage",0.)>=16. or b.get("flame",0.)>0. or b.get("bilge",0.)>=40.):
			service(r,s.camps[-owner-1],b)
