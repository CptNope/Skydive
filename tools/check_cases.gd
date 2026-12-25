extends SceneTree
# Camp attacks and the choices that follow. Simulation only.
const Run=preload("res://scripts/run.gd")
const C=preload("res://scripts/cases.gd")
const Vault=preload("res://scripts/vault.gd")
const Display=preload("res://scripts/display.gd")
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

# Finished camps and nobody around.
func scene(players=1,world_seed=47310):
	var r=Run.new(world_seed)
	for i in players: r.join(i+1)
	var s=r.state
	s.life.clear()
	r.ecology.minds.clear()
	r.ecology.population=99999.
	r.ecology.raid=99999.
	r.timer=99999.
	s.loot.clear()
	s.job_at=[99999.,99999.,99999.]
	s.case_at=99999.
	for k in 3:
		var camp=s.camps[k]
		camp.stock=Vector3i(8,8,8)
		for i in camp.layout.size():
			var c=camp.at+camp.layout[i]
			if s.builds.has(c) or r.map.blocked.has(c): continue
			var role=mini(i,2)
			r.structure(c,[3,3,0][role])
			s.builds[c].append_array([k,role])
		C.Settlement.recount(r,k)
	return r

func force(r,by,victim,why,what=0) -> Array:
	var s=r.state
	for i in 400:
		s.case={}
		s.case_last=[-1,-1]
		var before=[s.camps.duplicate(true),s.food]
		if C.open(r) and s.case.by==by and s.case.victim==victim and s.case.why==why and s.case.what==what: return before
		s.camps=before[0]
		s.food=before[1]
		s.case_id+=1
	check(false,"Never saw %s"%[[by,victim,why,what]])
	return []

func press_e(r,id=1):
	r.state.players[id].trade=0.
	r.controls[id]=[Vector2.ZERO,Vector2.RIGHT,8]
	r.tick(.01)
	r.controls[id]=Run.IDLE

func solve(r):
	for clue in r.state.case.clues.duplicate():
		r.state.players[1].pos=r.map.pos(clue[0])
		press_e(r)

func reasons():
	var r=scene()
	var s=r.state
	var has=func(by,victim,why):return C.motives(s).any(func(m):return m[0]==by and m[1]==victim and m[2]==why)
	s.food=0
	check(C.motives(s).all(func(m):return m[2]==C.GREED and m[0]==2),"Equal camps had other motives: %s"%[C.motives(s)])
	s.camps[0].stock=Vector3i(2,8,8)
	check(has.call(0,1,C.SHORT) and not has.call(1,0,C.SHORT),"A shortage was not a motive")
	s.food=9
	check(has.call(0,1,C.HUNGRY) and not has.call(1,0,C.HUNGRY),"Food was not a motive")
	s.standing=[30,0,-20]
	check(has.call(2,0,C.ALLIES) and not has.call(1,0,C.ALLIES),"Jealousy was not a motive")
	s.standing=[-40,0,-30]
	check(not has.call(2,0,C.GREED) and has.call(2,1,C.GREED),"A case nobody would hear")
	s.camps[1].stage=0
	check(C.motives(s).all(func(m):return m[1]!=1),"An empty camp was robbed")

func attack():
	var r=scene()
	var s=r.state
	s.camps[2].stock=Vector3i(1,8,8)
	var before=force(r,2,1,C.SHORT,0)
	if before.is_empty(): return
	check(s.camps[1].stock.x==before[0][1].stock.x-6 and s.camps[2].stock.x==before[0][2].stock.x+6,"Stolen wood did not change hands")
	check(s.camps[1].built<before[0][1].built,"Nothing was broken")
	check(s.camps[1].stage>0,"The workbench should survive")
	check(s.case.clues.size()==3 and s.case.clues.map(func(c):return c[1])==[0,1,2],"Clues")
	for a in s.case.clues:
		check(r.map.open(r.map.pos(a[0])) and not s.builds.has(a[0]),"A clue is out of reach")
		for b in s.case.clues: check(a==b or a[0].distance_squared_to(b[0])>=2,"Clues lie together")
	# Not in front of a player, whichever camera they use.
	for k in 3:
		s.case={}
		s.players[1].pos=r.map.pos(s.camps[k].at)+Vector2(0,300)
		for i in 60:
			if C.open(r): check(s.case.victim!=k,"Attacked in plain sight")
			s.case={}

func detective():
	var r=scene(2)
	var s=r.state
	if force(r,2,0,C.GREED).is_empty(): return
	var p=s.players[1]
	check(C.ear(s,0)==0 and C.ear(s,2)==0,"There was something to tell too early")
	p.pos=r.map.pos(s.case.clues[C.CASING][0])
	press_e(r)
	check(C.who(s.case) and not C.solved(s.case),"One clue should name the attacker only")
	press_e(r)
	check(s.case.clues.filter(func(c):return c[2]).size()==1,"The same clue counted twice")
	p.pos=r.map.pos(s.case.clues[C.MOTIVE][0])
	press_e(r)
	check(C.solved(s.case) and C.ear(s,0)==1 and C.ear(s,2)==2 and C.ear(s,1)==0,"Who and why should be enough")
	# Tell the Wardens.
	p.pos=Run.SPAWN
	s.standing=[0,0,-5]
	r.ecology.add(r,0,p.pos+Vector2(20,0))
	var ammo=s.players.values().map(func(a):return a.reserve)
	press_e(r)
	check(s.case.is_empty() and s.standing==[8,0,-15],"Trust after telling: %s"%[s.standing])
	check(s.players.values().map(func(a):return a.reserve)==ammo.map(func(n):return n+40),"The squad was not paid")
	check(s.strikes.size()==1 and s.strikes[0].slice(0,2)==[0,2],"The Wardens will not hit back: %s"%[s.strikes])
	var built=s.camps[2].built
	s.time+=31.
	r.tick(.2)
	check(s.strikes.is_empty() and s.camps[2].built<built,"The revenge never came")
	check(s.feed.any(func(l):return l.contains("WARDENS HIT BACK AT THE RAIDERS")),"Nobody heard about the revenge")

func silence():
	var r=scene()
	var s=r.state
	s.standing=[0,0,0]
	if force(r,2,0,C.GREED).is_empty(): return
	solve(r)
	var p=s.players[1]
	p.pos=Run.SPAWN
	r.ecology.add(r,2,p.pos+Vector2(20,0))
	var scrap=p.bag[0]
	press_e(r)
	check(p.bag[0]==scrap+6 and s.standing==[0,0,10],"Hush money: %s"%[s.standing])
	check(s.strikes.size()==1 and s.strikes[0].slice(0,2)==[0,1],"The Wardens should blame the Growers: %s"%[s.strikes])
	# Ignoring a case costs no trust, but someone still gets the blame.
	if force(r,2,0,C.GREED).is_empty(): return
	s.strikes.clear()
	s.time=s.case.until+.1
	r.tick(.2)
	check(s.case.is_empty() and s.standing==[0,0,10] and s.strikes.size()==1 and s.case_at>=s.time+149.,"A cold trail")
	# Player's own hits never open a case, and hostile victims cannot be told.
	s.standing=[-40,0,0]
	if force(r,2,0,C.GREED).is_empty(): return
	solve(r)
	s.life.clear()
	r.ecology.minds.clear()
	p.pos=Run.SPAWN
	r.ecology.add(r,0,p.pos+Vector2(20,0))
	p.shield=9.
	press_e(r)
	check(not s.case.is_empty(),"Told someone who shoots on sight")

func saves():
	var r=scene()
	if force(r,2,0,C.GREED).is_empty(): return
	r.state.case.clues[1][2]=true
	r.state.strikes=[[0,2,400.]]
	var other=Run.new(1)
	check(other.unpack(bytes_to_var(var_to_bytes(r.pack()))) and other.state.case==r.state.case and other.state.strikes==r.state.strikes,"A case changed in the save")
	var old=bytes_to_var(var_to_bytes(r.pack()))
	for key in ["case","case_at","case_id","case_last","strikes"]: old[1].erase(key)
	check(other.unpack(old) and C.of(other.state).is_empty(),"Older world did not load")
	other.tick(.2)
	check(C.of({}).is_empty() and C.ear({},0)==0,"An older host broke the guest")

func text():
	for by in 3:
		check(C.LEFT[by].length()<=36,"Too wide")
		for why in 4: for what in 3:
			var line=C.reason({"why":why,"what":what})
			check(386+6*line.length()<=575,"Too wide: "+line)
		for l in "[E] TELL THEM THE %s DID IT"%C.TITLES[by]: check(l in Display.CHARS,"No letter "+l)

# Half an hour with a player who never helps. Camps must survive their feuds.
func soak():
	var r=Run.new(31337)
	r.join(1)
	var p=r.state.players[1]
	var seen={}
	var count=0
	var last={}
	while r.state.time<1800.:
		p.hp=100
		p.shield=9.
		r.tick(.05)
		var case=r.state.case
		if not case.is_empty() and last.is_empty():
			count+=1
			seen[case.why]=true
		last=case
	check(count>=3 and seen.size()>=2,"Only %d cases, motives %s"%[count,seen.keys()])
	check(r.state.camps.all(func(c):return c.stage>=2),"A camp was ground down: %s"%[r.state.camps.map(func(c):return c.stage)])
	check(Vault.valid(r.pack()),"World broke")
	print("%d cases with %d kinds of motive in 30 minutes"%[count,seen.size()])

func _initialize():
	reasons()
	attack()
	detective()
	silence()
	saves()
	text()
	soak()
	print("Case failures ",errors)
	quit(1 if errors else 0)
