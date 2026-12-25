extends RefCounted
# Each faction posts one job at a time for the whole squad. There is nothing to
# accept and no penalty for ignoring one. The host runs them. Jobs travel in the
# world state, so everyone can read them.
const Standing=preload("res://scripts/standing.gd")
const Gear=preload("res://scripts/gear.gd")
enum {BRING,GUARD,HUNT,STEAL}
const LASTS=300.
const BREAK=45.
const TRUST=12
const CAMP=210.
const FIRST=[25.,40.,25.]
# What each faction asks for, in turn. BRING with -1 asks for whichever building
# material its camp is short of. Other numbers are a material or an animal.
const ASKS=[
	[[BRING,-1],[GUARD,0],[HUNT,2]],
	[[GUARD,0],[BRING,-1],[HUNT,4]],
	[[BRING,2],[GUARD,0],[STEAL,0],[BRING,-1],[HUNT,3]],
]
const PREY=["","","RAIDERS","DEER","BOARS"]
const PAY=["GEAR+AMMO","KIT+CROPS","GUN+SCRAP"]

static func init(s):
	s.merge({"jobs":[{},{},{}],"job_at":FIRST.duplicate(),"jobs_done":[0,0,0],"jobs_seen":[0,0,0]})

# A guest may be connected to a host that has no jobs.
static func of(s,k):
	return s.get("jobs",[{},{},{}])[k]

static func title(job):
	match int(job.type):
		BRING: return "BRING "+Gear.MATERIALS[job.what]
		GUARD: return "KILL ZOMBIES AT CAMP"
		HUNT: return "HUNT "+PREY[job.what]
	return "TAKE GROWER CROPS"

static func post(r,k):
	var s=r.state
	var asks=ASKS[k]
	# The seed decides where the rotation starts, so districts differ.
	var ask=asks[(s.jobs_seen[k]+posmod(s.seed,asks.size()))%asks.size()]
	s.jobs_seen[k]+=1
	# Wardens do not hunt Raiders the squad has made peace with.
	if k==0 and ask[0]==HUNT and not Standing.hostile(s,2): ask=[GUARD,0]
	var what=ask[1]
	var extra=mini(s.jobs_done[k],4)
	var need=[10+2*extra,6+extra,2+extra/2 if what==2 else 3+extra/2,3+extra/2][ask[0]]
	if ask[0]==BRING:
		if what<0: what=5 if s.camps[k].stock.x<=s.camps[k].stock.y else 6
		else: need=3+extra/2
	s.jobs[k]={"type":ask[0],"what":what,"need":need,"have":0,"until":s.time+LASTS}
	r.ecology.news(r,Standing.NAMES[k]+": "+title(s.jobs[k]))

static func close(s,k,wait):
	s.jobs[k]={}
	s.job_at[k]=s.time+wait

static func update(r):
	var s=r.state
	for k in 3:
		var job=s.jobs[k]
		if job.is_empty():
			if s.time>=s.job_at[k] and not Standing.hostile(s,k): post(r,k)
		elif Standing.hostile(s,k):
			close(s,k,BREAK)
			r.ecology.news(r,Standing.NAMES[k]+" WITHDREW THEIR JOB")
		elif job.type==HUNT and job.what==2 and not Standing.hostile(s,2): close(s,k,5.)
		elif s.time>=job.until: close(s,k,10.)

static func progress(r,k,amount=1):
	var job=r.state.jobs[k]
	job.have=mini(job.need,job.have+amount)
	if job.have>=job.need: finish(r,k)

# The squad killed something infected.
static func killed(r,at):
	for k in 3:
		var job=r.state.jobs[k]
		if not job.is_empty() and job.type==GUARD and at.distance_to(r.map.pos(r.state.camps[k].at))<CAMP: progress(r,k)

# The squad killed an animal or a faction member.
static func hunted(r,kind):
	for k in 3:
		var job=r.state.jobs[k]
		if not job.is_empty() and job.type==HUNT and job.what==kind: progress(r,k)

static func stole(r):
	var job=r.state.jobs[2]
	if not job.is_empty() and job.type==STEAL: progress(r,2)

# How much this survivor could hand to a member of faction k right now.
static func carrying(s,p,k):
	var job=of(s,k)
	if job.is_empty() or job.type!=BRING: return 0
	return mini(p.bag[job.what],job.need-job.have)

static func deliver(r,p,k):
	var count=carrying(r.state,p,k)
	if count<1: return false
	var job=r.state.jobs[k]
	p.bag[job.what]-=count
	r.message(p,"GAVE %d %s"%[count,Gear.MATERIALS[job.what]])
	# The camp builds and crafts with what it is given.
	if job.what==5: r.state.camps[k].stock.x+=count
	if job.what==6: r.state.camps[k].stock.y+=count
	r.cue("click",p.pos)
	progress(r,k,count)
	return true

# Everyone in the squad is paid, whoever did the work. Better trust, better gear.
static func finish(r,k):
	var s=r.state
	close(s,k,BREAK)
	s.jobs_done[k]+=1
	pay(r,k)
	r.Beacon.announce(r,Standing.NAMES[k]+" / JOB DONE")
	Standing.change(r,k,TRUST)
	if k==2:
		Standing.change(r,0,-2)
		Standing.change(r,1,-2)

static func pay(r,k):
	var s=r.state
	var rank=Standing.rate(s,k)
	for p in s.players.values():
		var bag=r.bags[p.slot]
		match k:
			0:
				p.reserve+=40
				r.message(p,bag.award(p,r.rng,r.rng.randi_range(1,4),rank))
			1:
				p.kits+=1
				p.bag[3]+=3
				r.message(p,"+1 MEDKIT / +3 CROPS")
			2:
				p.bag[0]+=4
				r.message(p,bag.add_gun(p,r.rng,rank))
		Gear.xp(p,10)
		r.cue("radio",p.pos)
