extends SceneTree
# The daily district: dates, seeds, results, sharing and the whole trip through the menus.
const Vault=preload("res://scripts/vault.gd")
const Daily=preload("res://scripts/daily.gd")
const Records=preload("res://scripts/records.gd")
const Run=preload("res://scripts/run.gd")
var errors=0
var g

func check(ok,reason):
	if not ok:
		errors+=1
		if errors<40: push_error(reason)

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func draw():
	g.queue_redraw()
	await process_frame
	await process_frame

func dates():
	check(Daily.date_of(1798243199)=="2026-12-25" and Daily.date_of(1798243200)=="2026-12-26","The day changes at the wrong time: %s"%Daily.date_of(1798243200))
	check(Daily.seed_of("2026-12-25")==20261225 and Daily.day("2026-12-05")=="5 DEC","Seed or name")
	check(Daily.before("2028-03-01")=="2028-02-29" and Daily.before("2027-01-01")=="2026-12-31","The day before")
	check(Daily.left(1798243200)=="24H 00M" and Daily.left(1798243140)=="0H 01M" and Daily.left(1798243199.5)=="0H 01M","Time left: %s"%Daily.left(1798243199.5))
	for date in ["2026-12-25","2028-02-29"]: check(Daily.valid(date),date+" refused")
	for date in ["2026-02-30","2027-02-29","2026-13-01","26-1-1","","x",5,null]: check(not Daily.valid(date),"Accepted %s"%[date])

# Nobody can get a district that cannot be finished, or yesterday's again.
func districts():
	var seen={}
	var date="2026-12-25"
	for i in 420:
		var r=Run.new(Daily.seed_of(date))
		var home=r.map.cell(Run.SPAWN)
		var t=r.state.truck
		check(not t.is_empty(),date+" has no truck")
		for c in r.map.targets+t.get("cans",[])+([t.at+Vector2i.DOWN] if not t.is_empty() else []):
			check(not r.map.graph.get_point_path(home,c).is_empty(),"%s: cannot reach %s"%[date,c])
		seen[[r.map.sites,t.get("at")]]=true
		date=Daily.before(date,-1)
	check(seen.size()==420,"Only %d different districts in 420 days"%seen.size())
	var a=Run.new(20261225)
	var b=Run.new(20261225)
	for r in [a,b]:
		r.join(1)
		for i in 200: r.tick(.05)
	check(var_to_bytes(a.state)==var_to_bytes(b.state) and a.bags[0].order==b.bags[0].order,"Two players start with different worlds")

func state(result,time,date):
	var r=Run.new(5)
	r.join(1)
	r.state.result=result
	r.state.time=float(time)
	if date!="": r.state.daily=date
	return r.state

func results():
	var book=Records.new()
	var add=func(s,id):return book.finish(s,s.players[1],id)
	var day="2026-12-25"
	var said=add.call(state("SIGNAL LOST",100,day),"a")
	check(said.rows[0][2]=="FIRST TRY" and said.career=="TRY 1   STREAK 1 DAY" and book.days[day]==[1,false,100],"First: %s %s"%[said,book.days])
	said=add.call(state("SIGNAL LOST",80,day),"b")
	check(said.rows[0][2]=="TODAY 01:40" and book.days[day]==[2,false,100],"Shorter: %s"%[said.rows[0]])
	said=add.call(state("EXTRACTED",900,day),"c")
	check(said.rows[0][2]=="BEST TODAY" and said.rows[0][3] and book.days[day]==[3,true,900],"Escape beats a loss")
	add.call(state("SIGNAL LOST",9999,day),"d")
	check(book.days[day]==[4,true,900],"A long loss beat an escape")
	said=add.call(state("DROVE OUT",700,day),"e")
	check(book.days[day]==[5,true,700] and book.daily_note(day)=="ESCAPED 11:40","Faster escape: %s"%[book.days[day]])
	add.call(state("DROVE OUT",710,day),"e")
	check(book.days[day][0]==5,"A reloaded try counted twice")
	add.call(state("EXTRACTED",300,""),"f")
	check(book.days.size()==1 and book.best.radio_time==300,"An ordinary run changed the daily result")
	add.call(state("SIGNAL LOST",50,"2026-12-24"),"g")
	add.call(state("SIGNAL LOST",50,"2026-12-22"),"h")
	check(book.streak(day)==2 and book.streak("2026-12-26")==2 and book.streak("2026-12-27")==0,"Streaks: %d %d %d"%[book.streak(day),book.streak("2026-12-26"),book.streak("2026-12-27")])
	check(Records.new().days==book.days,"Days were not remembered")
	for i in 80: add.call(state("SIGNAL LOST",50,Daily.before("2027-06-01",i)),"n%d"%i)
	check(book.days.size()==Records.DAYS and book.days.has("2027-06-01"),"%d days kept"%book.days.size())
	add.call(state("SIGNAL LOST",50,"2026-99-99"),"z")
	check(not book.days.has("2026-99-99"),"A made-up date was kept")
	var file=FileAccess.open(Vault.root+"records.cfg",FileAccess.WRITE)
	file.store_string('[best]\nruns=3\n[daily]\ndays={"2026-12-25": [1, true, 5], "2026-02-31": [1, true, 5], "2026-12-24": [0, 1, 2], 4: 5, "2026-12-23": "x"}\n')
	file.close()
	var again=Records.new()
	check(again.days=={"2026-12-25":[1,true,5]} and again.best.runs==3,"Damaged days: %s"%[again.days])
	DirAccess.remove_absolute(Vault.root+"records.cfg")

func sharing():
	var s=state("DROVE OUT",741,"2026-12-25")
	s.players[1].kills=64
	s.jobs_done=[2,1,0]
	s.wins=1
	check(Daily.share(s,s.players[1],true,"truck",s.daily)=="Skydive daily, 25 Dec: Escaped by truck in 12:21, 64 kills, 3 jobs, beat Cinderhorn\n"+Daily.LINK,"Text: "+Daily.share(s,s.players[1],true,"truck",s.daily))
	s.wins=0
	s.jobs_done=[0,1,0]
	s.players[1].kills=1
	check(Daily.share(s,s.players[1],false,"")=="Skydive: Survived 12:21, 1 kill, 1 job\n"+Daily.LINK,"Text: "+Daily.share(s,s.players[1],false,""))

func trip():
	var today=Daily.today()
	g.page("menu")
	await draw()
	g.selected=g.title_items().find("DAILY CHALLENGE")
	check(g.daily_hint()[0]==Daily.day(today)+"  NOT PLAYED YET","Hint: %s"%[g.daily_hint()])
	press(KEY_ENTER)
	check(g.screen=="board" and g.board.items()[0]=="PLAY","The daily page did not open")
	await draw()
	press(KEY_ENTER)
	check(g.screen=="play" and g.state.seed==Daily.seed_of(today) and g.state.daily==today and g.run_name=="DAILY "+Daily.day(today),"The daily did not start")
	press(KEY_ESCAPE)
	check(not "INVITE FRIENDS" in g.menu_items() and "SAVE RUN" in g.menu_items(),"Pause menu: %s"%[g.menu_items()])
	g.go_online()
	check(g.peer==null,"A daily run went online")
	press(KEY_ESCAPE)
	g.state.time=100.
	g.autosave()
	g.state.result="SIGNAL LOST"
	g._physics_process(.05)
	g.elapsed+=1.
	await draw()
	check(g.screen=="end" and g.menu_items()==["TRY AGAIN","COPY RESULT","LEADERBOARD","MAIN MENU"] and g.records.days[today][0]==1,"End of a daily")
	g.choose(1)
	check(g.screen=="end" and g.copied in ["COPIED","COPY FAILED"] and g.ended.share.begins_with("Skydive daily, "),"Copy: %s"%g.copied)
	g.choose(0)
	check(g.screen=="play" and g.state.daily==today and g.state.time<1.,"Try again")
	# Loaded from the autosave it is still the daily. An ordinary run never is.
	g.reset_net()
	g.page("menu")
	g.open_saves()
	await draw()
	press(KEY_ENTER)
	check(g.screen=="play" and g.state.get("daily","")==today,"Loading lost the date")
	g.reset_net()
	g.start_run("SOLO")
	check(g.state.get("daily","")=="" and g.state.seed<100000,"An ordinary run became a daily")
	g.daily=today
	g.state.result="SIGNAL LOST"
	g._physics_process(.05)
	g.elapsed+=1.
	await draw()
	check(g.menu_items()[0]=="NEW RUN","Ordinary end: %s"%[g.menu_items()])
	g.choose(0)
	check(g.state.get("daily","")=="","New run after an ordinary run started the daily")

func _initialize():
	Vault.root="user://daily-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	DirAccess.remove_absolute(Vault.root+"records.cfg")
	dates()
	districts()
	results()
	sharing()
	g=load("res://Main.tscn").instantiate()
	g.board.off=true
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.guide.on=false
	await trip()
	g.page("menu")
	g.reset_net()
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg","records.cfg","board.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Daily failures ",errors)
	quit(1 if errors else 0)
