extends RefCounted
# Host decisions live in the same minds that own scavenging and trade jobs.
# Only the target and the timed throw need to travel with an actor.
const Fire=preload("res://scripts/wildfire.gd")
const SIDES=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const REACH=86.
const THROW=.82
var relay=preload("res://scripts/relay.gd").new()
var danger={}
var claimed={}

func prepare(r):
	danger.clear()
	claimed.clear()
	var s=r.state
	if not s.has("fires"): return
	var wind=signi(int(r.sky.wind*20.))
	for c in s.fires:
		# A downwind cell can be alight before an animal reaches it.
		for y in range(-4,5):
			for x in range(-4,5):
				var q=c+Vector2i(x,y)
				var risk=20-x*x-y*y+wind*x
				if risk>0: danger[q]=maxi(danger.get(q,0),risk)
	relay.update(r,self)

static func path_to(parent,goal):
	var path=[]
	while parent[goal]!=goal:
		path.push_front(goal)
		goal=parent[goal]
	return path

# A bounded search around the animal, not a straight dash into the
# nearest trunk. Prefer a safe exit, then the lowest available exposure.
func escape(r,start):
	var parent={}
	parent[start]=start
	var queue=[start]
	var best=start
	var i=0
	while i<queue.size() and i<112:
		var c=queue[i]
		i+=1
		if danger.get(c,0)<danger.get(best,0): best=c
		if not danger.has(best): break
		for side in SIDES:
			var q=c+side
			if parent.has(q) or not r.map.terrain.has(q) or r.map.blocked.has(q) or r.state.fires.has(q): continue
			parent[q]=c
			queue.append(q)
	return path_to(parent,best)

static func follow(r,a,path,speed,step):
	while not path.is_empty() and a.pos.distance_to(r.map.pos(path[0]))<2.: path.pop_front()
	if path.is_empty(): return false
	var next=path[0]
	if r.map.blocked.has(next) or r.state.fires.has(next): return false
	var goal=r.map.pos(next)
	var delta=a.pos.move_toward(goal,speed*step)-a.pos
	var pos=r.map.slide(a.pos,delta)
	if a.pos.is_equal_approx(pos): return false
	if a.kind in [3,4]: a.heading=a.pos.direction_to(pos)
	a.left=pos.x<a.pos.x
	a.pos=pos
	return true

func flee(r,a,b,step):
	var s=r.state
	var here=r.map.cell(a.pos)
	if not danger.has(here):
		if b.has("flight"):
			b.erase("flight")
			b.plan=0.
			b.route.clear()
			a.erase("fleeing")
		return false
	if not b.has("flight"):
		a.alert_at=s.time
		a.fleeing=true
		b.flight=[]
		b.erase("graze_until")
		if b.get("alarm_until",0.)<=s.time:
			r.cue("flee" if a.kind==3 else "boar",a.pos)
			b.alarm_until=s.time+4.
	var path=b.flight
	if path.is_empty() or s.fires.has(path[0]) or r.map.blocked.has(path[0]):
		b.flight=escape(r,here)
	a.gait=2
	if not follow(r,a,b.flight,92.*r.Water.pace(s,here),step): b.flight.clear()
	return true

func pick(r,a,id):
	var s=r.state
	var home=s.camps[a.kind].at
	var near=r.map.cell(a.pos)
	var best=INF
	var target=null
	for c in s.fires:
		if claimed.has(c) and claimed[c]!=id: continue
		var distance=c.distance_squared_to(near)
		var base=c.distance_squared_to(home)
		if distance>25 and base>25: continue
		var stored=s.builds.get(c,[])
		var own=stored.size()>=4 and stored[2]==a.kind
		var risk=0 if own or (base<=4 and s.fires[c][0]==Fire.HOUSE) else (12 if base<=12 else 26)
		var score=risk+sqrt(float(distance))+.28*base
		if distance<=1: score-=35.
		if score<best:
			target=c
			best=score
	return target

static func clear_throw(r,from,c):
	var point=r.map.pos(c)
	var d=from.distance_to(point)
	if d>REACH: return false
	# A cabin occupies six cells. A throw can land on any exposed face.
	var aim=from.direction_to(point)
	for i in range(0,int(d),6):
		var q=r.map.cell(from+aim*i)
		if r.map.blocked.has(q) and Fire.root(r.map,q)!=c: return false
	return true

func respond(r,id,a,b,_speed,step):
	if a.kind in [3,4]: return flee(r,a,b,step)
	if a.kind>=3: return false
	if relay.assigned.has(id):
		a.running=a.duty in ["CARRYING","TO WATER","IN LINE"]
		return true
	var here=r.map.cell(a.pos)
	if r.state.get("fires",{}).has(here):
		if b.has("hunt"): r.Life.Scavenge.stop(a,b)
		if b.has("job"): r.Life.Settlement.cancel(a,b)
		b.route.clear()
		b.plan=0.
		a.running=follow(r,a,escape(r,here),92.,step)
		return true
	return false

static func throw_water(r,a,target):
	var s=r.state
	if Fire.douse(r,r.map.pos(target),43.)==0: return
	if not s.has("spray"): s.spray=[]
	s.spray.append([target,s.time])
	if s.spray.size()>12: s.spray.pop_front()
	r.cue("swing",a.pos,.76)
