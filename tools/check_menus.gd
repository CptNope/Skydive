extends SceneTree
# Every large menu and kit page: nothing runs off the screen, overlaps or loses a button.
const Vault=preload("res://scripts/vault.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Pads=preload("res://scripts/controls.gd")
const STATUS=["","NO ROOM WITH THAT CODE","CONNECTION LOST / CONNECT TO REJOIN","HOST UNAVAILABLE OR DISCONNECTED","SAVE FAILED  /  THE SLOT WAS NOT CHANGED","PRESS CONNECT TO JOIN YOUR SQUAD","ENTER A ROOM CODE OR IPV4 ADDRESS","AUTOSAVED  /  F9 TO RESUME","THIS SAVE COULD NOT BE READ"]
var errors=0
var g
var seen=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func draw():
	g.queue_redraw()
	await process_frame
	await process_frame

func inspect(what):
	seen+=1
	var words=g.ink.filter(func(w):return w[0].strip_edges()!="")
	check(not words.is_empty(),"Nothing on "+what)
	for i in words.size():
		var a=words[i][1]
		check(a.position.x>=0 and a.end.x<=641 and a.position.y>=0 and a.end.y<=361,"%s runs off: %s %s"%[what,words[i][0],a])
		for j in range(i+1,words.size()):
			# Glyphs are five by seven inside a six by eight cell.
			if a.grow(-2).intersects(words[j][1].grow(-2)): check(false,"%s overlaps: %s / %s"%[what,words[i][0],words[j][0]])
	for i in g.buttons.size():
		check(Rect2(0,0,640,361).encloses(g.buttons[i]),"%s button %d is off screen"%[what,i])
		for j in range(i+1,g.buttons.size()): check(not g.buttons[i].grow(-1).intersects(g.buttons[j]),"%s buttons %d and %d overlap"%[what,i,j])

# The same screen in both sizes must offer the same buttons in the same order.
func menu(what,compare=true):
	var count=0
	if compare:
		g.prefs.large=false
		await draw()
		count=g.buttons.size()
	g.prefs.large=true
	await draw()
	if compare: check(g.buttons.size()==count,"%s has %d buttons instead of %d"%[what,g.buttons.size(),count])
	inspect(what)

func _initialize():
	Vault.root="user://menus-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	g=load("res://Main.tscn").instantiate()
	g.board.off=true
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.ink=[]
	for device in 3:
		g.pads.device=device
		for web in [false,true]:
			g.web=web
			await titles("%s, %s"%[["keyboard","controller","touch"][device],"browser" if web else "desktop"])
	g.web=false
	await run_menus()
	await kit()
	await typing()
	g.pads.device=0
	g.ink=null
	g.page("menu")
	g.reset_net()
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["settings.cfg","guide.cfg","records.cfg","board.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Checked %d large screens. Menu failures %d"%[seen,errors])
	quit(1 if errors else 0)

func titles(who):
	for screen in ["menu","help","host","join","connecting","settings"]+[["keys"],["pads"],[]][g.pads.device]:
		g.page(screen)
		await menu(screen+", "+who)
		if screen in ["menu","host","join","settings"]:
			for text in STATUS:
				g.status=text
				await draw()
				inspect(screen+" with a message, "+who)
	# The daily hint, before and after today's best and longest results.
	g.page("menu")
	g.selected=g.title_items().find("DAILY CHALLENGE")
	for row in [null,[99,true,35999],[99,false,35999]]:
		g.records.days.clear()
		for i in 30: if row!=null: g.records.days[g.Daily.before(g.Daily.today(),i)]=row
		await draw()
		inspect("daily hint, "+who)
	g.records.days.clear()
	await boards(who)
	g.page("settings")
	for i in g.prefs.ROWS.size()+1:
		g.selected=i
		await draw()
		inspect("settings row %d, %s"%[i,who])
	g.open_saves()
	await menu("empty saves, "+who)

# Empty and full boards, the widest rows, every message and every button.
func boards(who):
	var b=g.board
	var today=g.Daily.today()
	var wide=b.FIRST.find("MIDNIGHT")*24+b.SECOND.find("LOOKOUT")
	b.name_id=wide
	for full in [false,true]:
		g.open_board(today)
		if full:
			g.records.days[today]=[99,true,35999]
			b.best={"date":today,"route":2,"time":80000,"kills":99999,"ticket":"t","sent":-1}
			for i in 10: b.rows.append([i+1,wide,i%3,86400,86430,0])
			b.mine=[1000,wide,2,86400,86430,1]
			b.total=1000
			b.escaped=1000
		for sent in [-1,wide,5]:
			if full: b.best.sent=sent
			for i in b.items().size():
				g.selected=i
				await menu("board, "+who)
		g.selected=0
		for text in b.SAID.values()+[b.AWAY,"POSTED. YOU ARE NUMBER 1000 OF 1000."]:
			b.note=text
			await menu("board with a message, "+who)
		b.open=false
		await menu("finished day, "+who)
	b.best={}
	g.records.days.clear()

func run_menus():
	for device in 3:
		g.pads.device=device
		g.roll_seed=47310
		g.start_run("SOLO")
		g.state.time=35999.
		g.state.kills=9999
		g.state.cells=2
		for kind in ["SOLO","ONLINE","CLIENT","LAN"]:
			g.mode=kind
			g.room_code="KZABC" if kind!="LAN" else ""
			g.page("pause")
			await menu("pause, "+kind)
			for result in ["EXTRACTED","DROVE OUT","SIGNAL LOST"]:
				g.state.result=result
				# Seven rows with the widest values, for a first run and a veteran.
				g.records.best.merge({"runs":g.state.kills%7*999,"radio":999,"truck":999,"kills":9999,"jobs":99,"bosses":99,"level":20,"longest":35999,"radio_time":35998,"truck_time":35997},true)
				g.page("end")
				g.ended=g.records.report(g.state,g.state.players[g.local_id])
				g.ended.career="RUN 9999   ESCAPES 1998   RADIO 999   TRUCK 999"
				await menu("end, "+kind)
			g.state.result=""
		g.mode="SOLO"
		g.state.daily="2026-12-25"
		g.state.result="DROVE OUT"
		g.page("end")
		g.copied="COPY FAILED"
		for shown in [0.,INF]:
			g.copied_until=shown
			await menu("end of a daily")
		g.copied_until=0.
		g.state.erase("daily")
		g.state.result=""
		g.room_code=""
		for i in 3:
			g.run_slot=i+1
			g.run_name=["","WWWWWWWWWWWWWWWWWW","FORT 9"][i]
			check(g.save_slot(i+1),"Could not save")
		check(g.save_slot(0),"Could not save")
		g.page("pause")
		g.open_saves()
		for i in 3:
			g.selected=i
			g.confirm_slot=g.save_rows[i].slot if i==1 else -1
			await menu("saving")
		g.editing_name=true
		await draw()
		inspect("naming a save")
		g.editing_name=false
		g.page("menu")
		g.reset_net()
		g.open_saves(device==1)
		for i in 5:
			g.selected=i
			await menu("loading")
		var file=FileAccess.open(Vault.path(2),FileAccess.WRITE)
		file.store_string("damaged")
		file.close()
		DirAccess.remove_absolute(Vault.path(2)+".bak")
		g.open_saves()
		await menu("a damaged save")

func kit():
	for device in 3:
		g.pads.device=device
		g.roll_seed=47310
		g.start_run("SOLO")
		var r=g.run
		var p=g.state.players[1]
		p.shield=9999.
		for i in 700: r.tick(.05)
		p.lv=20
		for i in 20: r.bags[p.slot].add_gun(p,r.rng,4)
		for i in 4: r.bags[p.slot].award(p,r.rng,i+1,4)
		p.bag=[999,999,999,999,999,999,999]
		g.state.standing=[-100,100,-60]
		for text in ["","SCRAPPED RELIC BISON SCATTERGUN"]:
			p.msg=text
			p.notice=9. if text!="" else 0.
			for tab in 6:
				g.open_book(tab)
				p.notice=9. if text!="" else 0.
				await draw()
				var rows=g.buttons.size()
				for i in maxi(1,rows):
					g.selected=i
					await draw()
					inspect("kit page %d row %d"%[tab,i])
		for why in 4:
			g.state.case={"by":1,"victim":0,"why":why,"what":2,"clues":[[Vector2i(20,20),0,true],[Vector2i(24,20),1,false],[Vector2i(28,20),2,true]],"until":9999.}
			g.open_book(3)
			await draw()
			inspect("a solved case")
		g.state.case={}
		g.state.drops.clear()
		for i in 12: g.state.drops[900+i]=[p.pos,6,Salvage.roll(1,i+1,6,20),0.]
		g.page("play")
		g.drop_refresh=0.
		g.drop_markers()
		g.open_fallen()
		await draw()
		inspect("a bag")
		g.page("menu")
		g.reset_net()

func typing():
	g.prefs.large=true
	g.pads.use(g,2)
	g.address=""
	g.page("join")
	await draw()
	for l in "KZABC":
		var at=Pads.letter_rect(Pads.Room.LETTERS.find(l),true).get_center()
		for down in [true,false]:
			var e=InputEventScreenTouch.new()
			e.position=at
			e.pressed=down
			g._input(e)
	check(g.address=="KZABC","Tapped "+g.address)
