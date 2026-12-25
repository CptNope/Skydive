extends RefCounted
# How each faction feels about the squad, from -100 to 100. The host changes it.
# Everyone can read it, because it travels in the world state.
const F=preload("res://scripts/forest.gd")
const NAMES=["WARDENS","GROWERS","RAIDERS"]
# Raiders start out hostile. Nobody else does.
const START=[0,0,-30]
const VENDETTA=-60
const FRIENDLY=25
const ALLIED=60
const ROUNDS=[40,60,80,100]
const CROPS=[1,2,3,4]
const GUN_PRICE=4
const FORGIVE=12.

static func init(s):
	s.merge({"standing":START.duplicate(),"grudge_at":0.,"forgive_at":FORGIVE})

static func of(s,k):
	return s.get("standing",START)[k]

static func hostile(s,k):
	return k<3 and of(s,k)<=[-30,-30,-10][k]

static func tier(s,k):
	var v=of(s,k)
	if v<=VENDETTA: return "VENDETTA"
	if hostile(s,k): return "HOSTILE"
	if v<=-10: return "WARY"
	if v<FRIENDLY: return "NEUTRAL"
	return "FRIENDLY" if v<ALLIED else "ALLIED"

# Better standing, better price. Index 0 is for wary traders.
static func rate(s,k):
	return maxi(0,["WARY","NEUTRAL","FRIENDLY","ALLIED"].find(tier(s,k)))

static func offer(s,k):
	if hostile(s,k): return "SHOOTS ON SIGHT" if of(s,k)>VENDETTA else "SENDS WAR PARTIES"
	var crops=CROPS[rate(s,k)]
	return ["CROP / %d ROUNDS"%ROUNDS[rate(s,k)],"SCRAP / %d CROP%s (%d)"%[crops,"" if crops==1 else "S",s.food],"%d SCRAP / RANDOM GUN"%GUN_PRICE][k]

# Who shoots at whom. Kinds 3 and 4 are wildlife and 5 is a player's sentry.
static func foes(s,k,other):
	if k==5: return other<3 and hostile(s,other)
	if other==5: return hostile(s,k)
	if other>=3: return k==2
	return (k==2)!=(other==2)

static func change(r,k,amount):
	var s=r.state
	var before=tier(s,k)
	s.standing[k]=clampi(s.standing[k]+amount,-100,100)
	var after=tier(s,k)
	if after==before: return
	var text="%s / %s"%[NAMES[k],after]
	r.Beacon.announce(r,text)
	if after=="VENDETTA": s.grudge_at=maxf(s.grudge_at,s.time+20.)

static func struck(r,k,killed):
	if hostile(r.state,k):
		if not killed: return
		change(r,k,-4)
	else: change(r,k,-25 if killed else -12)
	if killed:
		for other in 3:
			if (other==2)!=(k==2): change(r,other,2)

static func defended(r,at):
	for k in 3:
		if at.distance_to(r.map.pos(r.state.camps[k].at))<210.: change(r,k,2)

static func traded(r,k):
	change(r,k,5 if k==2 else 6)
	if k==2:
		change(r,0,-2)
		change(r,1,-2)

# Where allies are needed, or null. Growers stay with their crops.
static func rally(r,k):
	var s=r.state
	if k==1 or of(s,k)<ALLIED: return null
	if not s.event.is_empty(): return r.map.pos(s.event.cell)
	var t=s.get("truck",{})
	if t.get("run",-1.)>=0.: return Vector2(t.at)*32.+Vector2(32,48)
	return F.BASE if s.hold>0. else null

static func quarry(s,pos):
	var best=null
	for p in s.players.values():
		if p.hp>0 and (best==null or p.pos.distance_to(pos)<best.pos.distance_to(pos)): best=p
	return best

static func update(r):
	var s=r.state
	if s.time>=s.forgive_at:
		s.forgive_at=s.time+FORGIVE
		# Anger cools slowly if you leave people alone. Goodwill does not fade.
		for k in 3:
			if s.standing[k]<[-20,-20,-30][k]: change(r,k,1)
	if s.time<s.grudge_at: return
	for k in 3:
		if of(s,k)>VENDETTA: continue
		var party=0
		for id in s.life:
			if party==3: break
			if s.life[id].kind!=k: continue
			r.ecology.minds[id].vendetta=s.time+55.
			party+=1
		if party==0: continue
		s.grudge_at=s.time+r.rng.randf_range(75.,110.)
		var text=NAMES[k]+" ARE COMING FOR YOU"
		r.Beacon.announce(r,text)
		return
