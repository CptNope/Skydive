extends SceneTree
# Faction jobs. Simulation only, no player saves or ports.
const Run=preload("res://scripts/run.gd")
const C=preload("res://scripts/contracts.gd")
const Vault=preload("res://scripts/vault.gd")
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

# A quiet district. Nothing happens unless a test does it.
func scene(players=1,world_seed=47310):
	var r=Run.new(world_seed)
	for i in players: r.join(i+1)
	r.state.life.clear()
	r.ecology.minds.clear()
	r.ecology.population=99999.
	r.ecology.raid=99999.
	r.timer=99999.
	r.state.loot.clear()
	r.state.job_at=[99999.,99999.,99999.]
	return r

func job(r,k,type,what,need):
	r.state.jobs[k]={"type":type,"what":what,"need":need,"have":0,"until":r.state.time+300.}
	return r.state.jobs[k]

func press_e(r,id=1):
	r.state.players[id].trade=0.
	r.controls[id]=[Vector2.ZERO,Vector2.RIGHT,8]
	r.tick(.01)
	r.controls[id]=Run.IDLE

func posting():
	var r=scene()
	var s=r.state
	s.job_at=C.FIRST.duplicate()
	while s.time<45.: r.tick(.05)
	check(not s.jobs[0].is_empty() and not s.jobs[1].is_empty(),"Friendly factions posted nothing")
	check(s.jobs[2].is_empty(),"Hostile Raiders posted a job")
	s.standing[2]=0
	r.tick(.2)
	check(not s.jobs[2].is_empty(),"Raiders at peace posted nothing")
	# A job disappears when the faction turns, or when its time is up.
	s.standing[0]=-40
	r.tick(.2)
	check(s.jobs[0].is_empty() and s.feed[0].contains("WITHDREW"),"A hostile faction kept its job open")
	var trust=s.standing[1]
	s.time=s.jobs[1].until+.1
	r.tick(.2)
	check(s.jobs[1].is_empty() and s.standing[1]==trust,"An ignored job was not simply replaced")
	s.time+=11.
	r.tick(.2)
	check(not s.jobs[1].is_empty(),"No new job after the old one ran out")
	# Peace with the Raiders ends a Warden hunt for them.
	job(r,0,C.HUNT,2,2)
	s.standing[0]=0
	r.tick(.2)
	check(s.jobs[0].is_empty(),"Wardens still wanted friendly Raiders dead")
	# Wood or stone, whichever the camp lacks, and never the same thing twice.
	for k in 3:
		s.standing=[0,0,0]
		var before=-1
		for i in 12:
			s.camps[k].stock=Vector3i(9,1,0) if i%2 else Vector3i(1,9,0)
			C.post(r,k)
			var j=s.jobs[k]
			check(j.need>0 and C.title(j).length()<=20,"Bad job "+str(j))
			if j.type==C.BRING and j.what>=5: check(j.what==(6 if i%2 else 5),"Asked for what it had plenty of")
			if k: check(j.type*10+j.what!=before,"Faction %d repeated itself"%k)
			before=j.type*10+j.what

func deliveries():
	var r=scene(2)
	var s=r.state
	var a=s.players[1]
	var b=s.players[2]
	r.ecology.add(r,0,a.pos+Vector2(20,0))
	b.pos=a.pos+Vector2(4,0)
	var j=job(r,0,C.BRING,5,10)
	a.bag=[0,0,0,1,0,4,0]
	b.bag=[0,0,0,0,0,30,0]
	check(C.carrying(s,a,0)==4 and C.carrying(s,b,0)==10,"Wrong amount offered")
	var stock=s.camps[0].stock.x
	press_e(r)
	check(j.have==4 and a.bag[5]==0 and a.bag[3]==1 and s.camps[0].stock.x==stock+4,"First delivery")
	# With nothing left to give, the same key trades as before.
	var ammo=a.reserve
	press_e(r)
	check(a.reserve==ammo+60 and a.bag[3]==0,"A delivery job blocked trading")
	var before=[a.reserve,b.reserve,a.total,b.total,s.standing[0]]
	press_e(r,2)
	check(b.bag[5]==24 and s.camps[0].stock.x==stock+10,"Took more than the job needed")
	check(s.jobs[0].is_empty() and s.jobs_done[0]==1,"The job did not finish")
	check(a.reserve==before[0]+40 and b.reserve==before[1]+40,"The whole squad was not paid")
	check(s.standing[0]==before[4]+C.TRUST,"Trust did not rise")
	for p in [a,b]: check(p.worn.any(func(g):return not g.is_empty() and g[4]>=1) or p.total>1,"No gear was paid")
	# Wood given to a faction becomes real buildings.
	check(s.camps[0].stock.x>=10,"The camp cannot use what it was given")

func hunting():
	var r=scene()
	var s=r.state
	var p=s.players[1]
	var camp=r.map.pos(s.camps[1].at)
	var j=job(r,1,C.GUARD,0,2)
	r.undead(camp+Vector2(40,0),0)
	r.zap(r.serial,99.,p)
	check(j.have==1,"A kill at the camp did not count")
	r.undead(camp+Vector2(C.CAMP+60,0),0)
	r.zap(r.serial,99.,p)
	check(j.have==1,"A kill far away counted")
	r.undead(camp,0)
	r.zap(r.serial,99.,null)
	check(j.have==1,"The Growers' own kill counted")
	var kits=p.kits
	r.undead(camp,0)
	r.zap(r.serial,99.,p)
	check(s.jobs[1].is_empty() and p.kits==kits+1,"Growers did not pay")
	j=job(r,0,C.HUNT,2,2)
	for kind in [2,3]:
		r.ecology.add(r,kind,p.pos+Vector2(60,0))
		r.ecology.hit(r,r.ecology.next_id,99.,p)
	check(j.have==1,"Hunting counted %d"%j.have)
	r.ecology.add(r,2,p.pos+Vector2(60,0))
	r.ecology.hit(r,r.ecology.next_id,99.,null)
	check(j.have==1,"Someone else's kill counted")

func stealing():
	var r=scene()
	var s=r.state
	var p=s.players[1]
	s.standing=[0,0,0]
	var j=job(r,2,C.STEAL,0,2)
	var c=r.map.cell(p.pos)
	s.plots[c]=[0,0.,false]
	press_e(r)
	check(j.have==0,"The player's own crop counted as stolen")
	s.plots[c]=[0,0.,true]
	press_e(r)
	check(j.have==1 and s.standing[1]==-4,"Theft did not count or cost nothing")
	var scrap=p.bag[0]
	var guns=p.total
	s.plots[c]=[0,0.,true]
	press_e(r)
	check(s.jobs[2].is_empty() and p.bag[0]==scrap+4 and p.total>guns,"Raiders did not pay")
	check(s.standing==[-2,-10,12],"Trust after a Raider job was %s"%[s.standing])
	# Better trust, better pay.
	for row in [[0,1],[30,2],[70,3]]:
		for i in 8:
			s.standing[2]=row[0]
			job(r,2,C.STEAL,0,1)
			C.stole(r)
			check(p.recent[0][4]>=row[1],"At %d the gun was rank %d"%[row[0],p.recent[0][4]])

func saves():
	var r=scene()
	var j=job(r,1,C.BRING,6,12)
	j.have=5
	r.state.jobs_done=[1,2,3]
	var other=Run.new(1)
	check(other.unpack(bytes_to_var(var_to_bytes(r.pack()))),"World with jobs did not load")
	check(other.state.jobs==r.state.jobs and other.state.jobs_done==[1,2,3],"Jobs changed in the save")
	var old=bytes_to_var(var_to_bytes(r.pack()))
	for key in ["jobs","job_at","jobs_done","jobs_seen"]: old[1].erase(key)
	check(other.unpack(old),"Older world did not load")
	other.state.standing=[0,0,0]
	other.tick(.2)
	check(other.state.jobs.size()==3,"Older world has no jobs")
	check(C.of({},1).is_empty() and C.carrying({},r.state.players[1],1)==0,"An older host broke the guest")

# A normal district for twenty minutes, with the camps at work and under attack.
func soak():
	for world_seed in [31337]:
		var r=Run.new(world_seed)
		r.join(1)
		var p=r.state.players[1]
		var kinds={}
		r.state.standing=[0,0,0]
		while r.state.time<1200.:
			p.hp=100
			p.shield=9.
			r.tick(.05)
			for k in 3:
				var j=r.state.jobs[k]
				if not j.is_empty(): kinds["%d/%d/%d"%[k,j.type,j.what]]=true
		check(r.state.result=="" and Vault.valid(r.pack()),"World %d broke"%world_seed)
		check(kinds.size()>=9,"World %d offered only %s"%[world_seed,kinds.keys()])
		print("Seed %d offered %d kinds of job in 20 minutes"%[world_seed,kinds.size()])

func _initialize():
	posting()
	deliveries()
	hunting()
	stealing()
	saves()
	soak()
	print("Contract failures ",errors)
	quit(1 if errors else 0)
