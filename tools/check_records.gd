extends SceneTree
# The last screen and personal bests, on their own and through the real game.
const Vault=preload("res://scripts/vault.gd")
const Records=preload("res://scripts/records.gd")
const Run=preload("res://scripts/run.gd")
var errors=0
var g

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func draw():
	g.queue_redraw()
	await process_frame
	await process_frame

func done(result,time,kills=0,jobs=0):
	var r=Run.new(5)
	r.join(1)
	r.state.result=result
	r.state.time=float(time)
	r.state.players[1].kills=kills
	r.state.jobs_done=[jobs,0,0]
	return r.state

func add(book,state,id): return book.finish(state,state.players[1],id)

func bests():
	var book=Records.new()
	check(book.summary().is_empty(),"Something to show before the first run")
	var said=add(book,done("SIGNAL LOST",95,7),"a")
	check(not said.won and said.how=="NOBODY MADE IT OUT" and said.rows[0]==["TIME","01:35","",false] and said.rows[1][2]=="","First run: %s"%[said.rows])
	check(book.summary()==["1 RUN   0 ESCAPES","LONGEST 01:35"],"Title: %s"%[book.summary()])
	said=add(book,done("SIGNAL LOST",60,9,2),"b")
	check(said.rows[0][2]=="LONGEST 01:35" and said.rows[1]==["KILLS","9","NEW BEST",true] and said.rows[2][2]=="NEW BEST" and said.rows[3][2]=="","Second run: %s"%[said.rows])
	said=add(book,done("EXTRACTED",600,3),"c")
	check(said.won and said.rows[0][2]=="FIRST ESCAPE" and said.rows[1][2]=="BEST 9" and said.career=="RUN 3   ESCAPES 1","First escape: %s %s"%[said.rows,said.career])
	said=add(book,done("EXTRACTED",700),"d")
	check(said.rows[0][2]=="BEST 10:00" and not said.rows[0][3],"Slower: %s"%[said.rows[0]])
	said=add(book,done("DROVE OUT",800),"e")
	check(said.rows[0][2]=="NEW BEST" and said.how=="ESCAPED BY TRUCK" and said.career.ends_with("RADIO 2   TRUCK 1"),"First by truck: %s"%[said])
	said=add(book,done("EXTRACTED",500),"f")
	check(said.rows[0][2]=="NEW BEST" and book.best.radio_time==500 and book.best.truck_time==800 and book.best.longest==800,"Faster: %s"%[book.best])
	# Going back to an old save.
	var runs=book.best.runs
	add(book,done("EXTRACTED",650),"f")
	check(book.best.runs==runs and book.best.radio==3,"The same escape counted twice")
	add(book,done("DROVE OUT",900),"a")
	check(book.best.runs==runs and book.best.truck==2,"Escaping after all did not count")
	add(book,done("SIGNAL LOST",10),"a")
	add(book,done("DROVE OUT",900),"a")
	check(book.best.truck==2,"An escape counted again after a loss")
	check(Records.new().best==book.best and Records.new().finished==book.finished,"Not remembered")
	for i in 100: add(book,done("SIGNAL LOST",5),"x%d"%i)
	check(book.finished.size()==Records.REMEMBER and book.best.runs==runs+100,"The list of finished runs grew to %d"%book.finished.size())
	for bad in ['kills=-4\nruns="x"\nfinished=5','finished={1: true, "a": 3}','runs=99999999999','nonsense']:
		var file=FileAccess.open(Vault.root+"records.cfg",FileAccess.WRITE)
		file.store_string("[best]\n"+bad+"\n")
		file.close()
		var again=Records.new()
		check(again.best.values().all(func(v):return v==0) and again.finished.is_empty(),"Trusted a damaged file: "+bad)
	DirAccess.remove_absolute(Vault.root+"records.cfg")

# Finish real runs, with a stray click as they end.
func ending():
	g.roll_seed=47310
	g.start_run("SOLO")
	g._physics_process(.05)
	g.state.players[1].kills=12
	g.state.result="DROVE OUT"
	g._physics_process(.05)
	check(g.screen=="end" and g.ended.won and g.records.best.truck==1 and g.records.best.kills==12,"The run was not recorded: %s"%[g.records.best])
	g._physics_process(.05)
	check(g.records.best.runs==1,"Recorded on every frame")
	for large in [false,true]:
		g.prefs.large=large
		await draw()
		check(g.buttons.size()==3,"%d buttons"%g.buttons.size())
	press(KEY_ENTER)
	check(g.screen=="end","A key held at the end started a new run")
	g.elapsed+=1.
	press(KEY_RIGHT)
	check(g.selected==1,"Right does not move between the buttons")
	press(KEY_LEFT)
	press(KEY_ENTER)
	check(g.screen=="play" and g.state.result=="" and g.ended.is_empty(),"New run")
	# The same run from its autosave, finished once more.
	var id=g.run_id
	g.state.time=200.
	g.autosave()
	g.state.result="SIGNAL LOST"
	g._physics_process(.05)
	check(g.records.best.runs==2,"Second run")
	g.elapsed+=1.
	g.choose(g.menu_items().find("MAIN MENU"))
	await draw()
	check(g.screen=="menu","Main menu")
	g.open_saves()
	await draw()
	press(KEY_ENTER)
	check(g.screen=="play" and g.run_id==id,"Load the autosave: %s"%g.screen)
	g.state.result="EXTRACTED"
	g._physics_process(.05)
	check(g.records.best.runs==2 and g.records.best.radio==1,"Loading counted a run twice: %s"%[g.records.best])

func _initialize():
	Vault.root="user://records-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	DirAccess.remove_absolute(Vault.root+"records.cfg")
	bests()
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.guide.on=false
	await ending()
	g.page("menu")
	g.reset_net()
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg","records.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Record failures ",errors)
	quit(1 if errors else 0)
