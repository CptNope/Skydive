extends SceneTree
# Factions remember the squad. Simulation only, no player saves or ports.
const Run=preload("res://scripts/run.gd")
const Standing=preload("res://scripts/standing.gd")
const Vault=preload("res://scripts/vault.gd")
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

# A quiet district with one survivor and only the named faction members.
func scene(kinds=[]):
	var r=Run.new(47310)
	r.join(1)
	r.state.life.clear()
	r.ecology.minds.clear()
	r.ecology.population=99999.
	r.ecology.raid=99999.
	r.timer=99999.
	var actors=[]
	for k in kinds: actors.append(r.ecology.add(r,k,Run.SPAWN+Vector2(30,0)))
	return [r,r.state.players[1],actors]

func press_e(r,p):
	p.trade=0.
	r.controls[1]=[Vector2.ZERO,Vector2.RIGHT,8]
	r.tick(.01)
	r.controls[1]=Run.IDLE

func trading():
	for row in [[-20,40,1],[0,60,2],[30,80,3],[70,100,4]]:
		var q=scene([0])
		var r=q[0]
		var p=q[1]
		r.state.loot.clear()
		r.state.plots.clear()
		r.state.standing[0]=row[0]
		p.bag[3]=1
		var ammo=p.reserve
		press_e(r,p)
		check(p.reserve==ammo+row[1] and p.bag[3]==0 and r.state.standing[0]==row[0]+6,"Warden price at %d"%row[0])
		q=scene([1])
		r=q[0]
		p=q[1]
		r.state.loot.clear()
		r.state.plots.clear()
		r.state.standing[1]=row[0]
		p.bag[0]=1
		p.bag[3]=0
		r.state.food=3
		press_e(r,p)
		check(p.bag[3]==row[2] and r.state.food==2 and r.state.standing[1]==row[0]+6,"Grower price at %d"%row[0])
	var q=scene([2])
	var r=q[0]
	var p=q[1]
	r.state.loot.clear()
	p.bag[0]=9
	press_e(r,p)
	check(p.bag[0]==9,"A hostile Raider traded")
	r.state.standing[2]=0
	var guns=p.total
	press_e(r,p)
	check(p.bag[0]==5 and p.total==guns+1 and r.state.standing==[-2,-2,5],"Raider deal")
	print("Checked prices at four levels and the cost of dealing with Raiders")

func offences():
	var q=scene()
	var r=q[0]
	var p=q[1]
	var s=r.state
	var c=r.map.cell(p.pos)+Vector2i(1,0)
	s.loot.clear()
	var near=r.map.cell(p.pos)
	s.plots[near]=[0,-1.,true]
	press_e(r,p)
	check(s.standing==[0,-4,-30],"Taking a Grower crop")
	s.plots[near]=[0,-1.,false]
	press_e(r,p)
	check(s.plots.is_empty() and s.standing[1]==-4,"Blamed for harvesting an own crop")
	s.plots[c]=[0,99.,true]
	r.strike_cell(c,4.,true,p)
	check(s.standing[1]==-8 and not s.plots.has(c),"Trampling a crop")
	r.structure(c,0)
	s.builds[c].append_array([0,2])
	r.strike_cell(c,999.,false,null,p)
	check(s.standing[0]==-10,"Shooting down a Warden wall")
	r.structure(c,0)
	s.builds[c].append_array([0,2])
	r.hit_build(c,999.)
	check(s.standing[0]==-10,"Blamed for damage by the infected")
	r.structure(c,0)
	r.strike_cell(c,999.,true,p)
	check(s.standing[0]==-10,"Blamed for removing an own wall")
	var a=r.ecology.add(r,0,p.pos+Vector2(25,0))
	r.strike_cell(r.map.cell(a.pos),4.,true,p)
	check(s.standing[0]==-22 and Standing.tier(s,0)=="WARY","Hitting a Warden")
	r.strike_cell(r.map.cell(a.pos),4.,true,p)
	check(Standing.hostile(s,0),"Second hit was forgiven")
	# Killing Raiders pleases the others.
	s.standing=[0,0,-30]
	var id=r.ecology.next_id+1
	r.ecology.add(r,2,p.pos+Vector2(60,0))
	r.ecology.hit(r,id,999.,p)
	check(s.standing==[2,2,-34],"Killing a Raider")
	# Anger cools, goodwill stays.
	s.standing=[50,-50,-50]
	for i in 1300: r.tick(.1)
	check(s.standing[0]==50 and s.standing[1]>-42 and s.standing[1]<-37,"Forgiveness was %s"%[s.standing])
	print("Checked theft, vandalism, attacks, false blame and forgiveness")

func shots(r,p,seconds):
	var before=p.hp
	for i in int(seconds*20):
		p.hurt=0.
		r.tick(.05)
		if p.hp<before: return true
	return false

func violence():
	for k in 3:
		for angry in [false,true]:
			var q=scene([k])
			var r=q[0]
			var p=q[1]
			var a=q[2][0]
			r.state.standing[k]=-40 if angry else 0
			# Past the opening truce with Raiders.
			r.state.time=120.
			check(shots(r,p,6.)==angry,"%s %s"%[Standing.NAMES[k],"did not attack" if angry else "attacked a neutral survivor"])
			# Bullets pass by friends and hit enemies.
			q=scene([k])
			r=q[0]
			p=q[1]
			a=q[2][0]
			r.state.standing[k]=-40 if angry else 0
			p.aim=p.pos.direction_to(a.pos)
			var hp=a.hp
			r.fight(p,false)
			check((a.hp<hp)==angry,"%s bullet rule"%Standing.NAMES[k])
	for angry in [false,true]:
		var q=scene([2])
		var r=q[0]
		r.state.standing[2]=-40 if angry else 0
		var sentry=r.ecology.add(r,5,Run.SPAWN+Vector2(60,30),30.)
		var hp=[q[2][0].hp,sentry.hp]
		for i in 60: r.tick(.05)
		check((q[2][0].hp<hp[0] or sentry.hp<hp[1])==angry,"Sentry and Raider at %s"%("war" if angry else "peace"))
	print("Checked who shoots at whom at peace and at war")

func consequences():
	# Allied Wardens walk from their cabin to a beacon defense.
	for standing in [0,80]:
		var r=Run.new(47310)
		r.join(1)
		r.timer=99999.
		r.ecology.raid=99999.
		var s=r.state
		var p=s.players[1]
		s.standing=[standing,0,-30]
		p.bag=[90,90,90,90,90,90,90]
		var c=r.map.cell(p.pos)+Vector2i(1,1)
		r.build(1,c,4,false)
		r.Beacon.start(r,p)
		check(not s.event.is_empty(),"Beacon did not start")
		var fire=r.map.pos(c)
		var nearest=0
		for i in 700:
			p.shield=900.
			s.event.when=s.time+4.
			s.event.expires=s.time+100.
			r.tick(.05)
			var here=0
			for a in s.life.values():
				if a.kind==0 and a.pos.distance_to(fire)<110: here+=1
			nearest=maxi(nearest,here)
		if standing: check(nearest>=3,"Only %d allied Wardens came"%nearest)
		else: check(nearest<3,"Neutral Wardens joined the defense")
		if standing: print("Allied Wardens at the beacon: ",nearest)
	# A vendetta sends a party across the map. Peace calls it off.
	var r=Run.new(47310)
	r.join(1)
	r.timer=99999.
	r.ecology.raid=99999.
	var s=r.state
	var p=s.players[1]
	for i in 8: Standing.struck(r,2,true)
	check(Standing.tier(s,2)=="VENDETTA" and s.standing[0]==16,"Eight dead Raiders: %s"%[s.standing])
	var start=s.time
	var arrived=-1.
	for i in 2400:
		p.shield=900.
		r.tick(.05)
		for id in s.life:
			if s.life[id].kind==2 and r.ecology.minds[id].get("vendetta",0.)>s.time and s.life[id].pos.distance_to(p.pos)<173.: arrived=s.time-start
		if arrived>0.: break
	check(arrived>20. and arrived<115.,"War party arrival: %.0f seconds"%arrived)
	check(s.feed.any(func(t):return t.contains("COMING FOR YOU")),"No warning")
	print("War party reached the survivor after %.0f seconds, with a warning"%arrived)
	s.standing[2]=0
	var hp=p.hp
	p.shield=0.
	check(not shots(r,p,5.) and p.hp>=hp,"Raiders kept attacking after peace")

func persistence():
	var path="user://faction-check-%d.tmp"%OS.get_process_id()
	var r=Run.new(47310)
	r.join(1)
	r.state.standing=[33,-44,12]
	var next=Run.new(1)
	check(r.save_run(path) and next.read_run(path) and next.state.standing==[33,-44,12],"Standing lost in a save")
	r.state.erase("standing")
	r.state.erase("grudge_at")
	r.state.erase("forgive_at")
	check(Standing.of(r.state,2)==-30,"Reading an older host")
	check(r.save_run(path) and next.read_run(path) and next.state.standing==Standing.START,"Older save")
	next.tick(.1)
	Vault.erase(path)
	print("Checked saves with and without faction memory")

func _initialize():
	trading()
	offences()
	violence()
	consequences()
	persistence()
	print("Faction failures ",errors)
	quit(1 if errors else 0)
