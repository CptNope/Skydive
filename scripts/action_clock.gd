extends RefCounted
const Field=preload("res://scripts/fieldwork.gd")
# All gameplay cues are timestamped by the host in simulation seconds. Clients
# pick the same frame from the snapshot, including when updates skip a frame.
const P=preload("res://scripts/poses.gd")
const DIE=.74
const LINGER=1.02
const MAX_FALLS=16

static func mark(a,start,first,span,aim):
	a.act=[start,first,span,aim]

static func facing(a,now,default_aim):
	if a.has("act") and now<a.act[0]+a.act[2]:
		return a.act[3]
	return default_aim

static func drop(s,a,group):
	if not a.has("kit") and not (group=="life" and a.kind in [3,4]): return
	if not s.has("falls"): s.falls=[]
	if s.falls.size()>=MAX_FALLS: s.falls.pop_front()
	var dead={"kind":a.kind,"kit":a.get("kit",PackedByteArray()).duplicate(),"pos":a.pos,"group":group,"down_at":s.time,"hp":0}
	if a.has("boss"): dead.boss=true
	dead.aim=facing(a,s.time,a.get("heading",Vector2.LEFT if a.left else Vector2.RIGHT))
	s.falls.append(dead)

static func frame(a,group,now,moving,id):
	if a.hp<=0: return 40+clampi(floori((now-a.get("down_at",now-DIE))*8./DIE),0,7)
	if a.has("act"):
		var act=a.act
		var age=now-act[0]
		if age>=0 and age<act[2]:
			var count=8 if act[1]>=Field.FIRST else 6
			return act[1]+mini(count-1,floori(age*count/act[2]))
	if group=="players" and a.reload>0.:
		var span=maxf(.01,a.get("load_span",1.15))
		return 26+clampi(floori((1.-a.reload/span)*8.),0,7)
	if a.has("mag"):
		var elapsed=now-a.mag[0]
		if elapsed>=0 and elapsed<a.mag[1]: return 26+mini(7,floori(8*elapsed/a.mag[1]))
	if group=="life":
		var task=Field.job(a,now,moving)
		if task>=0: return task
	if moving:
		var fast=a.get("running",false) or (group=="mobs" and a.kind==1)
		var rate=16. if fast else 11.
		if group=="mobs":
			rate*=.72 if a.kind!=1 else .93
			if a.get("ice",0.)>0: rate*=.4
		elif group=="life": rate*=.72
		var n=int(now*rate)+id
		return (12 if fast else 4)+posmod(-n if a.get("reverse",false) else n,8)
	return posmod(int(now*3.)+id,4)
