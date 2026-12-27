extends RefCounted
const Action=preload("res://scripts/action_clock.gd")
# Simulation only. All timers and encounters are kept in the replicated save data.
const G = preload("res://scripts/gear.gd")
const RADIUS = 88.
const WARNING = 1.4
# Cinderhorn's attacks. Each marks a different shape on the ground, and each has
# a different way out. He stands still from the warning until it lands.
enum {SLAM,CHARGE,BREATH}
const WINDUP = [WARNING,1.3,1.6]
const DAMAGE = [28,24,22]
const REST = 2.4
const HEALTH = 60.
const LANE = 26.
const RUN = 260.
const RUSH = .45
const FLAME = 165.
const ARC = .62
const WARN = ["LEAVE THE RING","STEP ASIDE","GET BEHIND HIM"]
const VOICE = [["roar",.72],["boar",.55],["roar",1.3]]

static func init(s):
	s.merge({"event":{},"wins":0,"ready_at":0.0,"hits":[],"pulse":[],"headline":"","until":0.0})
	for p in s.players.values():
		init_player(p)

static func init_player(p):
	p.merge({"dash":0.0,"roll":Vector2.ZERO,"recover":0.0})

static func announce(r,text):
	r.state.headline=text
	r.state.until=r.state.time+2.6
	r.ecology.news(r,text)

static func start(r,p):
	var s=r.state
	if not s.event.is_empty(): return
	if s.hold>=0:
		r.message(p,"RESCUE ALREADY CALLED")
		return
	if r.Truck.running(s):
		r.message(p,"THE TRUCK IS RUNNING")
		return
	if s.ready_at>s.time:
		r.message(p,"BEACON READY IN %dS"%ceili(s.ready_at-s.time))
		return
	var fire
	var best=66.
	for c in s.builds:
		if s.builds[c][0]!=4: continue
		var d=p.pos.distance_to(r.map.pos(c))
		if d<best:
			best=d
			fire=c
	if fire==null:
		r.message(p,"BUILD A CAMPFIRE WITH B THEN 5")
		return
	s.builds[fire][1]=24
	r.cue("radio",p.pos)
	s.event={"cell":fire,"wave":0,"when":s.time+4.0,"boss":-1,"expires":s.time+100.0,"windup":0.,"next":0.,"target":Vector2.ZERO,
		"attack":SLAM,"seen":[],"from":Vector2.ZERO,"aim":Vector2.RIGHT,"reach":0.,"rush":{},"blast":[]}
	announce(r,"BEACON LIT / DEFEND THE FIRE")

static func wave(r):
	var s=r.state
	var e=s.event
	var focus=r.map.pos(e.cell)
	e.wave+=1
	var count=3+e.wave*2+2*(s.players.size()-1)
	var phase=r.rng.randf()*TAU
	var spawned=0
	for i in range(count*8):
		var angle=phase+i*2.39996
		var at=focus+Vector2.from_angle(angle)*r.rng.randf_range(215.,290.)
		if not r.map.open(at): continue
		if s.players.values().any(func(p):return at.distance_to(p.pos)<108.): continue
		var boss=e.wave==3 and spawned==0
		var kind=2 if boss else (1 if spawned%4==0 else (2 if e.wave>=2 and spawned%4==3 else 0))
		r.undead(at,kind,boss)
		var a=s.mobs[r.serial]
		a.assault=true
		if boss:
			e.boss=r.serial
			e.next=s.time+2.
			a.boss=true
			r.cue("roar",at,.85)
			a.hp=(HEALTH+s.wins*6.)*(1+0.6*(s.players.size()-1))
			a.max_hp=a.hp
		spawned+=1
		if spawned>=count: break
	if spawned==0:
		e.wave-=1
		e.when=s.time+1.
		return
	e.when=s.time+12.
	announce(r,"CINDERHORN / WATCH THE GROUND" if e.wave==3 else "DEFEND THE FIRE / WAVE %d OF 3"%e.wave)

static func finish(r,won):
	var s=r.state
	s.event={}
	s.ready_at=s.time+40.
	for m in s.mobs.values():
		m.erase("assault")
	if won:
		s.wins+=1
		for p in s.players.values():
			var pack=r.bags[p.slot]
			G.xp(p,30)
			var weapon=G.roll(r.rng,p.lv)
			weapon[4]=4 if s.wins%3==0 else 3
			pack.deposit(p,weapon)
			p.search=""
			p.page=pack.order.find(weapon)/G.ROWS
			pack.refresh(p)
			p.reserve+=48
			p.bag[0]+=5
			p.recent=[weapon.duplicate()]
			var piece=pack.award(p,r.rng,r.rng.randi_range(1,4),weapon[4],true)
			r.message(p,G.TIERS[weapon[4]]+" "+G.title(weapon)+" / "+piece)
			p.notice=5.
		announce(r,"BEACON SECURED / I TO INSPECT")
	else:
		announce(r,"BEACON LOST / REGROUP")

static func update(r):
	var s=r.state
	while not s.hits.is_empty() and s.time-s.hits[0][0]>0.55: s.hits.pop_front()
	if s.event.is_empty(): return
	var e=s.event
	if s.builds.get(e.cell,[-1])[0]!=4 or s.time>=e.expires:
		finish(r,false)
		return
	if e.wave<3:
		if s.time>=e.when: wave(r)
		return
	if not s.mobs.has(e.boss):
		finish(r,true)
		return
	var a=s.mobs[e.boss]
	if not e.get("rush",{}).is_empty(): rush(r,e,a)
	elif e.windup>0:
		if s.time>=e.windup: land(r,e,a)
	elif s.time>=e.next:
		var target
		for p in s.players.values():
			if p.hp>0 and (target==null or a.pos.distance_to(p.pos)<a.pos.distance_to(target.pos)):
				target=p
		if target!=null: prepare(r,e,a,target)

# Saves from before the other attacks existed have none of the newer keys.
static func attack(e):
	return int(e.get("attack",SLAM))

static func busy(s):
	return not s.event.is_empty() and (s.event.windup>0 or not s.event.get("rush",{}).is_empty())

# An attack nobody has seen yet comes first, as soon as the range allows it.
static func prepare(r,e,a,target):
	var seen=e.get("seen",[]).duplicate()
	var gap=a.pos.distance_to(target.pos)
	var aim=a.pos.direction_to(target.pos) if gap>1. else Vector2.RIGHT
	var run=r.map.trace(a.pos,aim,RUN)-16.
	var able=[SLAM]
	if run>70. and gap>60.: able.append(CHARGE)
	# Match the outer edge of the warning and damage cone in danger().
	if gap<=FLAME: able.append(BREATH)
	var fresh=able.filter(func(k):return k not in seen)
	var kind=SLAM if fresh.is_empty() else fresh[0]
	if fresh.is_empty():
		var last=attack(e)
		var other=able.filter(func(k):return k!=last)
		if gap>130. and CHARGE in other: other=[CHARGE]
		kind=other[r.rng.randi_range(0,other.size()-1)] if not other.is_empty() else SLAM
	if kind not in seen: seen.append(kind)
	e.merge({"attack":kind,"seen":seen,"target":target.pos,"from":a.pos,"aim":aim,"reach":maxf(0.,run),"rush":{},"blast":[],"windup":r.state.time+WINDUP[kind]},true)
	a.left=aim.x<0
	r.cue(VOICE[kind][0],a.pos,VOICE[kind][1])

# Shared by the damage and the warning on screen, so they can never disagree.
static func danger(map,e,pos):
	if attack(e)==SLAM: return pos.distance_to(e.target)<=RADIUS
	var off=pos-e.from
	if attack(e)==CHARGE:
		var along=off.dot(e.aim)
		return absf(off.cross(e.aim))<=LANE and along>=-12. and along<=e.reach+22.
	var gap=off.length()
	if gap>FLAME: return false
	if gap<16.: return true
	return absf(e.aim.angle_to(off))<=ARC and map.trace(e.from,off/gap,gap)>=gap

static func land(r,e,a):
	var s=r.state
	var kind=attack(e)
	e.windup=0.
	e.next=s.time+REST
	if kind==CHARGE:
		a.running=true
		e.rush={"at":s.time,"hit":[]}
		r.cue("flee",a.pos,.6)
		return
	for id in s.players:
		if danger(r.map,e,s.players[id].pos): r.hurt(s.players[id],DAMAGE[kind])
	Action.mark(a,s.time,34,.52,e.get("aim",Vector2.RIGHT))
	if kind==SLAM: s.pulse=[e.target,s.time]
	e.blast=[kind,s.time]
	r.cue("heavy" if kind==SLAM else "thunder",e.target if kind==SLAM else a.pos,.71 if kind==SLAM else 1.35)

static func rush(r,e,a):
	var s=r.state
	var t=clampf((s.time-e.rush.at)/RUSH,0.,1.)
	var before=a.pos
	a.pos=e.from+e.aim*e.reach*t
	for id in s.players:
		var p=s.players[id]
		if id in e.rush.hit or Geometry2D.get_closest_point_to_segment(p.pos,before,a.pos).distance_to(p.pos)>LANE: continue
		e.rush.hit.append(id)
		r.hurt(p,DAMAGE[CHARGE])
	if t<1.: return
	e.rush={}
	e.next=s.time+REST
	a.running=false
	Action.mark(a,s.time,34,.46,e.aim)
	e.blast=[CHARGE,s.time]
	r.cue("heavy",a.pos,.9)
