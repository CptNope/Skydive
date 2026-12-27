extends SceneTree
# The daily leaderboard page without a service: names, which try is kept, what
# the service may say, and every button. online/check_board.mjs tests the service.
const Vault=preload("res://scripts/vault.gd")
const Daily=preload("res://scripts/daily.gd")
const Board=preload("res://scripts/board.gd")
const Run=preload("res://scripts/run.gd")
var errors=0
var g
var b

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

func names():
	var all={}
	for i in Board.NAMES:
		var name=Board.called(i)
		all[name]=true
		check(name.length()<=16,"%s is too long"%name)
		for letter in name: check(letter in g.CHARS,"No letter for %s"%name)
	check(all.size()==576 and Board.FIRST.size()==24 and Board.SECOND.size()==24,"%d names"%all.size())
	var service=FileAccess.get_file_as_string("res://online/board.js")
	check(service.contains("const NAMES = %d;"%Board.NAMES) and service.contains("const TOP = %d;"%Board.TOP),"The game and the service disagree")
	var one=b.secret("2026-12-25")
	check(one.length()==64 and one!=b.secret("2026-12-26") and not g.player_token in one,"The ID does not change every day")

func over(result,time,kills,ticket,date):
	var r=Run.new(5)
	r.join(1)
	r.state.merge({"result":result,"time":float(time),"daily":date},true)
	if ticket!="": r.state.ticket=ticket
	r.state.players[1].kills=kills
	b.finished(r.state,r.state.players[1])

func keeping():
	var day=Daily.today()
	over("SIGNAL LOST",50.9,3,"a",day)
	check(b.best=={"date":day,"route":0,"time":50,"kills":3,"ticket":"a","sent":-1},"First: %s"%[b.best])
	over("SIGNAL LOST",40,9,"b",day)
	check(b.best.ticket=="a","A shorter loss replaced a longer one")
	over("EXTRACTED",900,9,"",day)
	check(b.best.ticket=="a","A run that cannot be posted replaced one that can")
	over("EXTRACTED",900,9,"c",day)
	check(b.best.ticket=="c" and b.best.route==1,"An escape did not replace a loss")
	over("DROVE OUT",800,9,"d",day)
	check(b.best.route==2 and b.best.time==800,"A faster escape was not kept")
	over("DROVE OUT",300,1,"e","")
	check(b.best.ticket=="d","An ordinary run reached the board")
	var again=Board.new()
	again.setup(g)
	check(again.best==b.best and again.name_id==b.name_id,"The result was not remembered: %s"%[again.best])
	again.free()
	for bad in [{"date":"x"},{"date":day,"ticket":5},{"date":day,"ticket":"","route":3,"time":5,"kills":0,"sent":-1},[]]: check(not Board.valid(bad),"Accepted %s"%[bad])

func answers():
	var day=Daily.today()
	b.show_day(day)
	var row=[1.,5.,2.,700.,64.,0.]
	b.take(200,{"date":day,"open":true,"total":14.,"escaped":3.,"top":[row,[2.,900.,1.,5.,5.,0.],"x",[1,2],[3.,6.,0.,90.,1.,"me"]],"mine":[12.,7.,0.,50.,3.,1.]},b.asked,-1)
	check(b.rows==[[1,5,2,700,64,0]] and b.mine==[12,7,0,50,3,1] and b.total==14 and b.escaped==3,"Rows: %s %s"%[b.rows,b.mine])
	b.take(200,{"date":day,"open":true,"total":0,"escaped":0,"top":[],"mine":null},b.asked-1,-1)
	check(b.total==14,"An old answer replaced a newer one")
	b.take(200,{"date":"2020-01-01","top":[]},b.asked,-1)
	check(b.note==Board.AWAY,"An answer about another day was shown")
	for said in [[0,{}],[500,{}],[429,{"error":"SLOW DOWN"}],[400,{"error":"BAD RESULT"}],[400,{"error":"NO START STAMP"}],[200,{"date":day,"top":5}]]:
		b.take(said[0],said[1],b.asked,-1)
		check(b.note!="" and b.note.length()<=51,"No reason for %s"%[said])
	b.take(410,{"error":"CLOSED"},b.asked,-1)
	check(not b.open and not b.items()[0] in ["PLAY","TRY AGAIN"] and not b.can_post(),"A finished day can be played")

func page():
	var day=Daily.today()
	b.best={}
	g.records.days.clear()
	g.page("menu")
	await draw()
	g.selected=g.title_items().find("DAILY CHALLENGE")
	press(KEY_ENTER)
	check(g.screen=="board" and b.date==day and b.items()==["PLAY","YESTERDAY","NAME: "+Board.called(b.name_id),"BACK"],"Opened: %s"%[b.items()])
	await draw()
	check(g.buttons.size()==4,"%d buttons"%g.buttons.size())
	press(KEY_DOWN)
	press(KEY_ENTER)
	check(b.date==Daily.before(day) and b.items()[g.selected]=="TODAY" and not "PLAY" in b.items(),"Yesterday: %s"%[b.items()])
	press(KEY_ENTER)
	check(b.date==day and b.items()[g.selected]=="YESTERDAY","Back to today")
	press(KEY_DOWN)
	var before=b.name_id
	press(KEY_RIGHT)
	check(b.name_id==(before+1)%576,"Next name")
	press(KEY_LEFT)
	press(KEY_LEFT)
	check(b.name_id==posmod(before-1,576),"Earlier name")
	press(KEY_ENTER)
	check(b.name_id!=posmod(before-1,576),"Shuffle")
	press(KEY_UP)
	before=b.name_id
	press(KEY_LEFT)
	check(b.name_id==before,"The name changed from another button")
	press(KEY_ESCAPE)
	check(g.screen=="menu" and g.title_items()[g.selected]=="DAILY CHALLENGE","Back to the title")
	# After a run the last screen leads here and back without losing what it said.
	g.play_daily(day)
	g.state.ticket="t"
	g.state.time=80.
	g.state.result="SIGNAL LOST"
	g._physics_process(.05)
	g.elapsed+=1.
	await draw()
	check(g.menu_items()==["TRY AGAIN","COPY RESULT","LEADERBOARD","MAIN MENU"] and g.buttons.size()==4,"Last screen: %s"%[g.menu_items()])
	var said=g.ended
	g.choose(2)
	check(g.screen=="board" and b.items().slice(0,2)==["TRY AGAIN","POST MY RESULT"] and b.can_post(),"After a run: %s"%[b.items()])
	var tries=g.records.days[day][0]
	for i in 3: g._physics_process(.05)
	check(g.screen=="board" and g.records.days[day][0]==tries,"The run finished twice")
	b.take(200,{"date":day,"open":true,"total":1,"escaped":0,"top":[[1,b.name_id,0,80,0,1]],"mine":[1,b.name_id,0,80,0,1]},b.asked,b.name_id)
	check(b.items()[1]=="POSTED" and not b.can_post() and b.hint().contains("NUMBER 1 OF 1"),"Posted: %s %s"%[b.items(),b.hint()])
	b.rename(1)
	check(b.items()[1]=="UPDATE MY NAME" and b.can_post(),"New name")
	press(KEY_ESCAPE)
	check(g.screen=="end" and g.ended==said and g.menu_items()[g.selected]=="LEADERBOARD","Back to the result")
	g.choose(2)
	g.choose(0)
	check(g.screen=="play" and g.state.daily==day and g.state.time<1. and not g.state.has("ticket"),"Try again from the board")
	# The stamp has to survive a save, or a resumed run could not be posted.
	g.state.ticket="kept"
	g.state.time=130.
	g.autosave()
	g.reset_net()
	g.open_saves()
	press(KEY_ENTER)
	check(g.state.get("ticket","")=="kept" and g.state.daily==day,"Loading lost the stamp")
	g.reset_net()
	g.start_run("SOLO")
	check(not g.state.has("ticket"),"An ordinary run asked for a stamp")

func hints():
	for text in Board.SAID.values()+[Board.AWAY,"POSTED. YOU ARE NUMBER 1000 OF 1000."]:
		check(text.length()<=51,"Too long: "+text)
		for letter in text: check(letter in g.CHARS,"No letter %s"%letter)

func _initialize():
	Vault.root="user://board-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	for name in ["board.cfg","records.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	g=load("res://Main.tscn").instantiate()
	b=g.board
	b.off=true
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.guide.on=false
	names()
	keeping()
	answers()
	await page()
	hints()
	g.page("menu")
	g.reset_net()
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg","records.cfg","board.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Board failures ",errors)
	quit(1 if errors else 0)
