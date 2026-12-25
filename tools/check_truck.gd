extends SceneTree
# The second way out: placement, fuel, repairs, the wait and leaving together.
# Simulation only, no player saves or ports.
const Run=preload("res://scripts/run.gd")
const T=preload("res://scripts/truck.gd")
const Forest=preload("res://scripts/forest.gd")
const Display=preload("res://scripts/display.gd")
const Vault=preload("res://scripts/vault.gd")
const STEP=.05
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		if errors<40: push_error(reason)

func alone(r):
	for group in ["life","mobs","drops"]: r.state[group].clear()
	r.ecology.minds.clear()
	r.ecology.population=99999.
	r.ecology.raid=99999.
	r.timer=99999.
	r.state.job_at=[99999.,99999.,99999.]
	r.state.case_at=99999.

func scene(players=1):
	var r=Run.new(47310)
	for i in players: r.join(i+1)
	alone(r)
	for p in r.state.players.values(): p.bag=[40,0,0,0,0,0,0]
	return r

func beside(r): return T.middle(r.state.truck)+Vector2(0,32)

# Hold E for a moment, then let go.
func press(r,id=1,ticks=3):
	r.controls[id]=[Vector2.ZERO,Vector2.RIGHT,8]
	for i in ticks: r.tick(STEP)
	r.controls[id]=Run.IDLE
	r.tick(STEP)

func ready(players=1):
	var r=scene(players)
	r.state.truck.fuel=3
	r.state.truck.parts=T.SCRAP
	r.state.truck.seen=true
	for p in r.state.players.values(): p.pos=beside(r)
	return r

func places():
	var none=0
	for n in 200:
		var r=Run.new(10000+n)
		var t=r.state.truck
		if t.is_empty():
			none+=1
			continue
		var home=r.map.cell(Run.SPAWN)
		check(t.at.distance_to(Forest.CENTER)>=16. and r.map.blocked.has(t.at) and r.map.blocked.has(t.at+Vector2i.RIGHT),"District %d: truck in the wrong place"%r.state.seed)
		var goals=r.map.targets+t.cans+[t.at+Vector2i.DOWN,t.at+Vector2i(1,1)]
		for c in goals: check(c!=null and not r.map.blocked.has(c) and not r.map.graph.get_point_path(home,c).is_empty(),"District %d: cannot reach %s"%[r.state.seed,c])
		for k in 3: check(maxi(absi(t.cans[k].x-r.state.camps[k].at.x),absi(t.cans[k].y-r.state.camps[k].at.y))<=4 and not r.state.loot.has(t.cans[k]),"District %d: can %d is not by its camp"%[r.state.seed,k])
		# A guest builds the same forest from the seed and the shared state.
		var guest=Forest.new(r.state.seed)
		guest.apply_changes(r.state)
		check(guest.blocked.has(t.at) and guest.blocked.size()==r.map.blocked.size(),"District %d: a guest can walk through the truck"%r.state.seed)
		check(Run.new(10000+n).state.truck==t,"District %d moved its truck"%r.state.seed)
	check(none<=2,"%d of 200 districts have no truck"%none)
	print("Placed trucks in %d of 200 districts"%(200-none))

func walk(r,goal,near):
	var p=r.state.players[1]
	var route=[]
	for i in 3600:
		p.shield=900.
		p.hp=100
		if p.pos.distance_to(goal)<near: return true
		if i%10==0: route=Array(r.map.graph.get_point_path(r.map.cell(p.pos),r.map.cell(goal)))
		while route.size()>1 and p.pos.distance_to(route[0])<7: route.pop_front()
		if route.is_empty(): return false
		r.controls[1]=[p.pos.direction_to(route[0]),Vector2.RIGHT,2]
		r.tick(STEP)
	return false

# A whole escape on foot in a living district.
func escape(world_seed):
	var r=Run.new(world_seed)
	r.join(1)
	var s=r.state
	var p=s.players[1]
	p.bag[0]=30
	for k in 3:
		if not walk(r,r.map.pos(s.truck.cans[k]),14.): return "could not walk to can %d"%k
		press(r)
		if s.truck.fuel!=k+1: return "could not take can %d: %s"%[k,p.msg]
	if not walk(r,beside(r),20.): return "could not walk to the truck"
	r.controls[1]=[Vector2.ZERO,Vector2.RIGHT,8]
	for i in 40: r.tick(STEP)
	if s.truck.parts!=T.SCRAP or s.truck.run>=0.: return "holding E: parts %d, run %.1f"%[s.truck.parts,s.truck.run]
	r.controls[1]=Run.IDLE
	r.tick(STEP)
	press(r)
	if s.truck.run<0.: return "did not start: "+p.msg
	for i in 1200:
		if s.result!="": break
		p.shield=900.
		s.truck.hp=T.HEALTH
		r.controls[1]=Run.IDLE
		r.tick(STEP)
	return "" if s.result=="DROVE OUT" else "result was '%s'"%s.result

func deals():
	for row in [[0,30,0,30],[60,2,0,2],[25,0,0,0],[0,8,1,0],[0,7,2,7],[-15,40,1,32],[-40,40,2,40]]:
		var r=scene()
		var s=r.state
		var p=s.players[1]
		s.standing=[row[0] if row[0] else 30,0,0]
		if row[0]==0 and row[2]!=0: s.standing[0]=0
		var trust=s.standing[0]
		p.bag[0]=row[1]
		p.pos=r.map.pos(s.truck.cans[0])
		var how=T.deal(s,p,0)
		check(how==row[2],"Trust %d with %d scrap gave deal %d"%[trust,row[1],how])
		check(["GIFT","BUY","STEAL"][how] in T.prompt(s,p),"Prompt: "+T.prompt(s,p))
		press(r)
		check(s.truck.fuel==1 and s.truck.cans[0]==null and p.bag[0]==row[3],"Deal %d left %d scrap and %d fuel"%[how,p.bag[0],s.truck.fuel])
		check([s.standing[0]==trust,s.standing[0]>trust,s.standing[0]<=trust+T.THEFT][how],"Deal %d moved trust from %d to %d"%[how,trust,s.standing[0]])
		press(r)
		check(s.truck.fuel==1,"One can filled the tank twice")

func repairs():
	var r=scene()
	var s=r.state
	var p=s.players[1]
	p.pos=beside(r)
	p.bag[0]=5
	press(r)
	check(s.truck.parts==5 and p.bag[0]==0 and s.truck.seen,"First parts")
	press(r)
	check(s.truck.parts==5 and p.msg=="NEEDS 7 MORE SCRAP","Without scrap: "+p.msg)
	p.bag[0]=20
	press(r)
	check(s.truck.parts==T.SCRAP and p.bag[0]==13,"The rest of the parts")
	press(r)
	check(s.truck.run<0. and p.msg.begins_with("FUEL 0 OF 3"),"Without fuel: "+p.msg)
	# Nobody can dig up, build on or blow up the truck and its fuel.
	for c in [s.truck.at,s.truck.at+Vector2i.RIGHT]:
		for i in 20: r.strike_cell(c,9.,true,p)
		p.action=0.
		r.build(1,c,0,false)
		check(r.map.blocked.has(c) and not s.builds.has(c),"The truck was dug up or built over")
	p.pos=r.map.pos(s.truck.cans[1])+Vector2(40,0)
	p.bag=[90,90,90,90,90,90,90]
	r.build(1,s.truck.cans[1],0,false)
	check(not s.builds.has(s.truck.cans[1]),"A wall was built over the fuel")

func waiting():
	var r=ready()
	var s=r.state
	var p=s.players[1]
	press(r)
	check(s.truck.run>T.WARM-1.,"Start")
	# The clock stops when everyone walks off.
	p.pos=Run.SPAWN
	var left=s.truck.run
	for i in 100: r.tick(STEP)
	check(is_equal_approx(s.truck.run,left) and T.words(s,p)=="GO TO THE TRUCK","It warmed up alone")
	# Only one way out at a time.
	s.cells=3
	press(r)
	check(s.hold<0. and p.msg=="THE TRUCK IS RUNNING","Radio while the truck runs: "+p.msg)
	r.Beacon.start(r,p)
	check(s.event.is_empty(),"Beacon while the truck runs")
	p.pos=beside(r)
	# It breaks down, costs scrap and can start again.
	T.hurt(r,25.)
	p.bag[0]=9
	press(r)
	check(is_equal_approx(s.truck.hp,T.HEALTH-25.+T.PATCH) and p.bag[0]==8,"Patch: %.0f health, %d scrap"%[s.truck.hp,p.bag[0]])
	T.hurt(r,T.HEALTH)
	check(s.truck.run<0. and s.truck.parts==T.SCRAP-T.STALL and s.truck.fuel==3,"Breakdown")
	press(r)
	check(s.truck.parts==T.SCRAP and s.truck.run<0. and p.bag[0]==4,"Repair after a breakdown")
	press(r)
	check(s.truck.run>T.WARM-1. and s.truck.hp==T.HEALTH,"Start again")
	s.hold=-1.
	for i in int(T.WARM/STEP)+20:
		if s.result=="": r.tick(STEP)
	check(s.result=="DROVE OUT","Alone it should leave at once: '%s'"%s.result)
	# With the rescue on its way, the truck stays put.
	r=ready()
	r.state.hold=20.
	press(r)
	check(r.state.truck.run<0.,"Started during a rescue")

func together():
	for case in [["both",[0,0],.3],["one away",[0,900],T.WAIT],["one down",[0,0],.3],["nobody",[900,900],INF]]:
		var r=ready(2)
		var s=r.state
		s.truck.run=.01
		for i in 2: s.players[i+1].pos=beside(r) if case[1][i]==0 else Run.SPAWN
		if case[0]=="nobody": s.truck.run=0.
		if case[0]=="one down":
			s.players[2].pos=Run.SPAWN
			s.players[2].hp=0
		var time=0.
		while s.result=="" and time<20.:
			r.tick(STEP)
			time+=STEP
		check(time>=20. if case[2]==INF else absf(time-case[2])<.5,"%s: left after %.1f seconds"%[case[0],time])
		check(s.result==("" if case[2]==INF else "DROVE OUT"),"%s: '%s'"%[case[0],s.result])

func attackers():
	var r=ready()
	var s=r.state
	press(r)
	s.players[1].pos=beside(r)+Vector2(0,75)
	s.players[1].shield=900.
	var id=0
	for i in 8:
		var at=T.middle(s.truck)+Vector2.from_angle(i*TAU/8)*150.
		if r.map.open(at):
			r.undead(at,0)
			id=r.serial
			break
	for i in 500: r.tick(STEP)
	check(id>0 and s.truck.hp<T.HEALTH and s.truck.hp>0.,"A zombie left the engine alone: %.0f"%s.truck.hp)

func saves():
	var path="user://truck-check-%d.tmp"%OS.get_process_id()
	var r=ready()
	press(r)
	for i in 100: r.tick(STEP)
	T.hurt(r,7.)
	var copy=Run.new(3)
	check(r.save_run(path) and copy.read_run(path) and copy.state.truck==r.state.truck and copy.map.blocked.has(r.state.truck.at),"Save while it runs")
	for run in [r,copy]:
		for i in 200: run.tick(STEP)
	check(is_equal_approx(copy.state.truck.run,r.state.truck.run),"The copy runs differently")
	check(Vault.read(path).meta.truck>0. and Vault.objective(Vault.read(path).meta)=="GUARD THE TRUCK","Slot list says "+Vault.objective(Vault.read(path).meta))
	# A district from before there were trucks gets one that is clear of everything built.
	r=scene()
	var at=r.state.truck.at
	r.state.erase("truck")
	r.map.park(r.state)
	check(not r.map.blocked.has(at),"The empty spot is still blocked")
	r.structure(at,0)
	check(r.save_run(path) and copy.read_run(path),"Old save")
	var t=copy.state.truck
	check(not t.is_empty() and t.at!=at and not copy.state.builds.has(t.at) and t.cans.size()==3,"Truck in an old district: %s"%[t])
	Vault.erase(path)

func wording():
	var r=scene(2)
	var s=r.state
	var p=s.players[1]
	var texts=[]
	var short=[]
	for fuel in 4:
		for parts in [0,5,12]:
			for run in [-1.,30.,0.]:
				for scrap in [0,99]:
					for hp in [T.HEALTH,20.]:
						for at in [Run.SPAWN,beside(r),r.map.pos(s.truck.cans[1])]:
							for time in [0.,3.5,6.5,9.5]:
								s.time=time
								s.truck.merge({"fuel":fuel,"parts":parts,"run":run,"hp":hp},true)
								p.bag[0]=scrap
								p.pos=at
								s.cells=fuel
								texts.append(T.words(s,p))
								short.append(T.words(s,p,true))
								var line=T.prompt(s,p)
								check(line.length()<=36,"Prompt too wide: "+line)
								for l in line: check(l in Display.CHARS,"No letter "+l)
	for text in texts: check(text.length()<=26,"Goal too wide: "+text)
	for text in short: check(text.length()<=16,"Large goal too wide: "+text)
	for text in texts+short:
		for l in text: check(l in Display.CHARS,"No letter "+l)
	s.erase("truck")
	check(T.words(s,p)=="" and T.prompt(s,p)=="" and not T.running(s) and not T.use(r,p),"A host without trucks")

func _initialize():
	places()
	for world_seed in [47310,10007,10042]:
		var why=escape(world_seed)
		check(why=="","District %d: %s"%[world_seed,why])
	deals()
	repairs()
	waiting()
	together()
	attackers()
	saves()
	wording()
	print("Truck failures ",errors)
	quit(1 if errors else 0)
