extends RefCounted
# Simulation only. All timers and encounters are kept in the replicated save data.
const G = preload("res://scripts/gear.gd")
const RADIUS = 88.
const WARNING = 1.4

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
	s.event={"cell":fire,"wave":0,"when":s.time+4.0,"boss":-1,"expires":s.time+100.0,"windup":0.,"next":0.,"target":Vector2.ZERO}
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
			e.next=s.time+4.
			a.boss=true
			r.cue("roar",at,.85)
			a.hp=(32.+s.wins*6.)*(1+0.6*(s.players.size()-1))
			a.max_hp=a.hp
		spawned+=1
		if spawned>=count: break
	if spawned==0:
		e.wave-=1
		e.when=s.time+1.
		return
	e.when=s.time+12.
	announce(r,"CINDERHORN / DODGE THE RING" if e.wave==3 else "DEFEND THE FIRE / WAVE %d OF 3"%e.wave)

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
	if e.windup>0:
		if s.time>=e.windup:
			s.pulse=[e.target,s.time]
			r.cue("heavy",e.target,.71)
			for p in s.players.values():
				if p.pos.distance_to(e.target)<=RADIUS: r.hurt(p,28)
			e.windup=0.
			e.next=s.time+4.5
	elif s.time>=e.next:
		var target
		for p in s.players.values():
			if p.hp>0 and (target==null or a.pos.distance_to(p.pos)<a.pos.distance_to(target.pos)):
				target=p
		if target!=null:
			e.target=target.pos
			e.windup=s.time+WARNING
