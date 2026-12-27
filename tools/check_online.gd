extends SceneTree
# Four complete games in one process, talking through a running relay.
#   npx wrangler dev --port 8787
#   godot --headless --path . --script res://tools/check_online.gd -- ws://127.0.0.1:8787
const Vault=preload("res://scripts/vault.gd")
var errors=0
var games=[]
var relay=""

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func until(test,seconds=6.):
	var stop=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<stop:
		if test.call(): return true
		await process_frame
	return test.call()

func add(label):
	var holder=Node.new()
	holder.name=label
	root.add_child(holder)
	set_multiplayer(MultiplayerAPI.create_default_interface(),holder.get_path())
	var game=load("res://Main.tscn").instantiate()
	holder.add_child(game)
	game.relay=relay
	# Real players have one each. These four share a folder.
	game.player_token=label.md5_text()
	games.append(game)
	return game

func press(game,key,letter=""):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	if letter!="": e.unicode=letter.unicode_at(0)
	game._input(e)

func play():
	var host=add("Host")
	host.roll_seed=47310
	host.start_run("ONLINE")
	check(await until(func():return host.screen=="play"),"Room did not open: "+host.status)
	var code=host.room_code
	check(host.Room.is_code(code) and host.invite().ends_with("/?room="+code),"Room code")
	for i in 3:
		var guest=add("Guest%d"%i)
		guest.page("join")
		# W and S are letters here, not menu keys.
		for l in code.to_lower(): press(guest,OS.find_keycode_from_string(l.to_upper()),l)
		check(guest.address==code and guest.selected==0,"Typed code became "+guest.address)
		check(await until(func():return guest.buttons.size()==2),"Join buttons missing")
		press(guest,KEY_ENTER)
		check(await until(func():return guest.screen=="play"),"Guest %d could not join: %s"%[i,guest.status])
	var guests=games.slice(1)
	check(host.state.players.size()==4,"Host sees %d players"%host.state.players.size())
	if errors: return
	for p in host.state.players.values(): p.shield=900.
	check(await until(func():return guests.all(func(g):return g.state.players.size()==4)),"Guests do not see the squad")

	# Movement. The headless driver has no keyboard, so send the command itself.
	var g=guests[0]
	var before=host.state.players[g.local_id].pos
	# Otherwise the game's own idle commands compete with these.
	g.set_physics_process(false)
	for i in 12:
		g.steer.rpc_id(1,Vector2.LEFT,Vector2.LEFT,0)
		await create_timer(.05).timeout
	check(host.state.players[g.local_id].pos.distance_to(before)>20.,"Guest did not move on the host")
	# Two commands in one relay frame. The tap in the first must survive.
	g.steer.rpc_id(1,Vector2.ZERO,Vector2.RIGHT,512)
	g.steer.rpc_id(1,Vector2.ZERO,Vector2.RIGHT,0)
	check(await until(func():return host.state.players[g.local_id].recover>0.),"A quick dodge was lost")
	g.set_physics_process(true)
	g.request_action.rpc_id(1,0,0,false,[])
	check(await until(func():return host.state.players[g.local_id].job==1),"Guest action")
	check(await until(func():return guests.all(func(k):return k.state.players[g.local_id].job==1)),"Action did not reach every guest")

	# A guest keeps one stored item and clears out the rest of the worst quality.
	var theirs=host.state.players[g.local_id]
	var pack=host.run.bags[theirs.slot]
	for item in [[1,2,3,4,0,1],[2,2,3,4,0,1],[3,2,3,4,0,1]]: pack.deposit(theirs,item)
	theirs.page=0
	pack.refresh(theirs)
	check(await until(func():return g.state.players[g.local_id].get("spare",[])==theirs.spare and g.state.players[g.local_id].stock==theirs.stock),"Guest did not see their items")
	g.open_book(1)
	var held=theirs.stock[0][0].duplicate()
	g.keep_item(0)
	check(await until(func():return g.state.players[g.local_id].stock[0][2]),"Guest could not keep an item")
	var stored=theirs.total
	var gone=theirs.spare.duplicate()
	# The list on the host has moved on, so this must be refused.
	g.request_action.rpc_id(1,1,host.Run.CLEAR,false,[gone[0],gone[1]+1])
	await create_timer(.6).timeout
	check(theirs.total==stored,"Cleared out from an old list")
	g.clear_out()
	check(g.sure() and theirs.total==stored,"Guest was not asked first")
	g.clear_out()
	check(await until(func():return theirs.total==stored-gone[1]) and pack.stacks.has(held),"Guest could not clear out")
	g.open_book(0)
	g.use_set(0)
	check(await until(func():return theirs.sets[0]==host.Gear.outfit(theirs) and g.state.players[g.local_id].sets==theirs.sets),"Guest could not save a loadout")
	var job=theirs.job
	g.inventory_action(0)
	check(await until(func():return g.state.players[g.local_id].job!=job),"Guest could not change job")
	g.page("play")
	g.use_set(0)
	check(await until(func():return theirs.job==job),"Guest could not wear a loadout")

	# The truck is solid for guests too, and they can work on it.
	var truck=host.state.truck
	check(g.state.truck.at==truck.at and g.map.blocked.has(truck.at),"Guest has no truck")
	var was=theirs.pos
	theirs.pos=host.Truck.middle(truck)+Vector2(0,32)
	theirs.bag[0]=maxi(theirs.bag[0],3)
	g.set_physics_process(false)
	for i in 6:
		g.steer.rpc_id(1,Vector2.ZERO,Vector2.RIGHT,8)
		await create_timer(.05).timeout
	g.steer.rpc_id(1,Vector2.ZERO,Vector2.RIGHT,0)
	check(await until(func():return g.state.truck.parts>0 and g.state.truck.seen),"Guest could not fix the truck")
	g.set_physics_process(true)
	theirs.pos=was

	# A steady minute of play decides how far the free allowance goes.
	var frames=games.map(func(k):return k.peer.frames_out)
	var ticks=host.frame_id
	var start=Time.get_ticks_msec()
	await create_timer(10.).timeout
	var seconds=(Time.get_ticks_msec()-start)/1000.
	var total=0.
	for i in 4: total+=(games[i].peer.frames_out-frames[i])/seconds
	print("Relay messages per second: %.1f for four players. World updates: %.1f per second"%[total,(host.frame_id-ticks)/seconds])
	check(total<76.,"Too many relay messages")
	check((host.frame_id-ticks)/seconds>8.,"World updates too slow")
	for k in guests: check(host.state.time-k.state.time<1.,"A guest fell behind by %.2f seconds"%(host.state.time-k.state.time))
	var raw=var_to_bytes(host.Salvage.snapshot(host.state))
	print("World update size: %.1f KB"%(raw.compress(FileAccess.COMPRESSION_ZSTD).size()/1024.))

	await rejoin(host,guests,code)
	# Leaving, a wrong code, then the host losing the relay.
	guests[2].reset_net()
	guests[2].page("menu")
	check(await until(func():return host.state.players.size()==3),"Departed guest stayed")
	guests[2].address="ZZZZZ"
	guests[2].connect_to_game()
	check(await until(func():return guests[2].screen=="join"),"Wrong code did not return")
	check(guests[2].status=="NO ROOM WITH THAT CODE","Wrong code said: "+guests[2].status)
	var time=host.state.time
	host.peer.socket.close(-1)
	check(await until(func():return host.mode=="SOLO" and host.state.time>time+.5),"Host did not carry on alone")
	check(host.save_text.begins_with("ROOM LOST") and host.save_failed,"Host was not told about the lost room: "+host.save_text)
	check(host.state.players.size()==1 and Vault.valid(host.run.pack()),"The run cannot be saved after losing the room")
	check(await until(func():return guests[0].screen=="join",45.),"Guest was not released")
	print("Guest message: ",guests[0].status)

func owned(run,p):
	return [p.bag.duplicate(),p.gun.duplicate(),p.worn.duplicate(true),p.reserve,p.clip,p.kits,p.lv,p.xp,p.job,p.style.duplicate(),
		run.bags[p.slot].order.duplicate(true),run.bags[p.slot].stacks.duplicate(true)]

func connected(guest,code):
	guest.address=code
	guest.connect_to_game()
	var ok=await until(func():return guest.screen=="play")
	check(ok,"Could not connect: "+guest.status)
	return ok

func rejoin(host,guests,code):
	var g=guests[2]
	var p=host.state.players[g.local_id]
	p.bag=[11,12,13,14,15,16,17]
	for i in 3: host.run.bags[p.slot].add_gun(p,host.run.rng)
	p.lv=7
	p.job=3
	host.Gear.update(p)
	var before=owned(host.run,p)
	var old=g.local_id
	# The connection vanishes in the middle of play.
	g.peer.socket.close(-1)
	check(await until(func():return g.screen=="join" and not host.state.players.has(old),50.),"Drop not noticed")
	check(g.status.begins_with("CONNECTION LOST") and g.address==code,"No way back offered: "+g.status)
	check(host.run.parked.size()==1,"Survivor was not kept")
	# A stranger takes the free place and must not receive the gear.
	var mine=g.player_token
	g.player_token="stranger".md5_text()
	if not await connected(g,code): return
	var other=host.state.players[g.local_id]
	check(other.lv==1 and other.bag!=before[0] and host.run.parked.size()==1,"A stranger received the survivor")
	g.reset_net()
	g.page("menu")
	check(await until(func():return host.state.players.size()==3),"Stranger stayed")
	g.player_token=mine
	if not await connected(g,code): return
	check(g.local_id!=old and owned(host.run,host.state.players[g.local_id])==before,"Returned with different gear")
	check(not host.run.parked.has(mine.sha256_text()),"The survivor could be claimed twice")
	check(await until(func():return g.state.players[g.local_id].lv==7),"Guest does not see the restored survivor")
	# A second live copy with the same ID starts fresh and leaves the first alone.
	guests[1].reset_net()
	guests[1].page("menu")
	check(await until(func():return host.state.players.size()==3),"Guest stayed")
	guests[1].player_token=mine
	# A network hiccup must not make a live survivor look abandoned.
	host.last_input[g.local_id]=host.elapsed-30.
	g.set_physics_process(false)
	create_timer(.6).timeout.connect(func():g.set_physics_process(true))
	if not await connected(guests[1],code): return
	check(host.state.players.has(g.local_id) and host.state.players[guests[1].local_id].lv==1 and owned(host.run,host.state.players[g.local_id])==before,"A second copy took over a live survivor")
	var slots=host.state.players.values().map(func(a):return a.slot)
	slots.sort()
	check(slots==[0,1,2,3] and host.run.bags.size()==4,"Player places were mixed up: %s"%[slots])
	# A connection that stays open but never speaks again is dead, and its owner gets in.
	guests[1].reset_net()
	guests[1].page("menu")
	check(await until(func():return host.state.players.size()==3),"The copy stayed")
	old=g.local_id
	before=owned(host.run,host.state.players[old])
	g.set_physics_process(false)
	# Its last words may still be on the way.
	check(await until(func():return host.elapsed-host.last_input.get(old,-9.)>.7,10.),"The connection never went quiet")
	if not await connected(guests[1],code): return
	check(not host.state.players.has(old) and owned(host.run,host.state.players[guests[1].local_id])==before,"A silent connection kept the survivor")
	g.set_physics_process(true)
	print("Dropped, reclaimed once, refused a stranger and a duplicate")

# Host saves with two guests, everyone leaves, and the world opens another night.
func another_night():
	var host=games[0]
	var guests=games.slice(1,3)
	for g in games:
		g.reset_net()
		g.page("menu")
	host.start_run("ONLINE")
	if not await until(func():return host.screen=="play"):
		check(false,"Second room did not open: "+host.status)
		return
	var code=host.room_code
	var seed_value=host.state.seed
	for g in guests:
		g.player_token=(g.get_parent().name+" night").md5_text()
		if not await connected(g,code): return
	for p in host.state.players.values(): p.shield=900.
	var kept=[]
	for i in 2:
		var p=host.state.players[guests[i].local_id]
		p.bag=[20+i,1,2,3,4,5,6]
		p.lv=4+i
		p.job=i+1
		host.Gear.update(p)
		host.run.bags[p.slot].add_gun(p,host.run.rng)
		kept.append(owned(host.run,p))
	press(host,KEY_F5)
	check(host.screen=="saves","Host could not open the save screen")
	var before=host.state.time
	await create_timer(.3).timeout
	check(host.state.time>before,"Co-op stopped while the host was saving")
	for i in 2:
		var p=host.state.players[guests[i].local_id]
		p.shield=900.
		kept[i]=owned(host.run,p)
	# An autosave a moment earlier must not be taken for the newest save.
	host.save_slot(Vault.AUTO)
	press(host,KEY_ENTER)
	check(host.screen=="play" and Vault.recover(Vault.path(1)).meta.squad==2,"World was not saved with its squad")
	press(guests[0],KEY_F5)
	check(guests[0].save_failed,"A guest was offered a save")
	for g in games:
		g.reset_net()
		g.page("menu")
	await create_timer(.6).timeout
	# Host Co-op, Host a saved world, Enter.
	host.page("host")
	host.choose(1)
	check(host.host_saved and host.save_rows[host.selected].slot==1,"Saved world not offered to host")
	press(host,KEY_ENTER)
	check(await until(func():return host.mode=="ONLINE"),"Saved world did not go online")
	check(host.room_code==code,"Old invite code was not reused")
	check(host.state.seed==seed_value and host.run.parked.size()==2 and host.run_slot==1,"Wrong world")
	host.state.players[1].shield=900.
	for i in 2:
		if not await connected(guests[i],code): return
		var p=host.state.players[guests[i].local_id]
		check(owned(host.run,p)==kept[i],"Guest %d returned with different gear"%i)
	check(host.run.parked.is_empty(),"Survivors left behind")
	print("Reopened a saved world on the same code with both survivors intact")
	# Invite friends into a solo run that is already going.
	for g in games:
		g.reset_net()
		g.page("menu")
	host.start_run("SOLO")
	host.state.players[1].shield=900.
	var solo_seed=host.state.seed
	host.page("pause")
	host.choose(host.menu_items().find("INVITE FRIENDS"))
	check(await until(func():return host.mode=="ONLINE" and host.room_code!=""),"Solo run did not open")
	if not await connected(guests[0],host.room_code): return
	check(guests[0].state.seed==solo_seed and host.state.players.size()==2,"Friend joined another world")
	# Everyone sees the ending and keeps their own record of it.
	host.state.players[1].kills=3
	host.state.players[guests[0].local_id].kills=8
	await create_timer(.4).timeout
	host.state.result="DROVE OUT"
	check(await until(func():return host.screen=="end" and guests[0].screen=="end"),"The ending did not reach the guest")
	check(guests[0].ended.won and guests[0].records.best.kills==8 and guests[0].records.best.truck==1 and host.records.best.kills==3,"Records: guest %s, host %s"%[guests[0].records.best,host.records.best])
	host.ended_at=-9.
	host.choose(0)
	check(await until(func():return guests[0].screen=="play" and guests[0].state.result=="" and guests[0].ended.is_empty()),"The guest did not follow into the next run")
	# No service: the solo run carries on.
	guests[0].reset_net()
	guests[0].page("menu")
	host.reset_net()
	host.start_run("SOLO")
	host.state.players[1].shield=900.
	host.relay="ws://127.0.0.1:1"
	host.go_online()
	check(await until(func():return host.peer==null,15.) and host.mode=="SOLO" and host.run!=null and host.save_failed,"A failed invite ended the solo run")
	for i in 30: await physics_frame
	check(host.save_failed and host.save_text!="AUTOSAVED","The failed invite was not explained: "+host.save_text)
	check(await until(func():return host.save_text=="AUTOSAVED",8.),"The run was not saved after losing the service")
	host.relay=relay
	print("Opened a solo run to a friend and survived an unreachable service")

# A real daily run, from its start stamp to a place on the board.
func board():
	var game=games[0]
	var b=game.board
	var day=b.Daily.today()
	game.reset_net()
	game.page("menu")
	game.play_daily(day)
	var first=game.state
	check(await until(func():return first.has("ticket")),"No start stamp")
	game.state.time=5.
	game.state.players[1].kills=4
	game.state.result="SIGNAL LOST"
	check(await until(func():return game.screen=="end"),"The daily did not end")
	game.open_board(day)
	check(await until(func():return not b.waiting) and b.note=="" and b.open,"Reading: %s"%b.note)
	check(b.can_post(),"Cannot post: %s"%[b.best])
	b.press(1)
	check(await until(func():return not b.waiting) and b.best.sent==b.name_id,"Posting: %s"%b.note)
	check(not b.mine.is_empty() and b.mine.slice(1)==[b.name_id,0,5,4,1] and b.items()[1]=="POSTED","My place: %s"%[b.mine])
	var had=b.total
	b.rename(1)
	b.press(1)
	check(await until(func():return not b.waiting) and b.mine[1]==b.name_id and b.total==had,"A new name made a second entry: %s"%[b.mine])
	b.press(2)
	check(await until(func():return not b.waiting) and b.note=="" and b.total==0 and b.date==b.Daily.before(day),"Yesterday: %s"%b.note)
	b.best={"date":day,"route":2,"time":46,"kills":0,"ticket":first.ticket,"sent":-1}
	b.show_day(day)
	check(await until(func():return not b.waiting),"Reading again")
	b.post()
	check(await until(func():return not b.waiting) and b.best.sent==-1 and b.note!="","An impossible escape was accepted")
	game.relay="ws://127.0.0.1:1"
	b.show_day(day)
	check(await until(func():return not b.waiting,15.) and b.note==b.AWAY,"No service: %s"%b.note)
	game.play_daily(day)
	for i in 30: await physics_frame
	check(game.screen=="play" and not game.state.has("ticket"),"The daily needs the service")
	game.relay=relay
	print("Posted a daily result and played on without a service")

func _initialize():
	relay=OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "ws://127.0.0.1:8787"
	Vault.root="user://online-check-%d/"%OS.get_process_id()
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(Vault.root))
	await process_frame
	await play()
	if not errors: await another_night()
	if not errors: await board()
	for game in games:
		game.mixer.silence()
		game.reset_net()
		game.page("menu")
	await create_timer(.4).timeout
	for game in games: game.queue_free()
	for i in 3: await process_frame
	for i in 4: Vault.erase(Vault.path(i))
	for name in ["guide.cfg","records.cfg","board.cfg"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Vault.root+name))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Vault.root))
	print("Online failures ",errors)
	quit(1 if errors else 0)
