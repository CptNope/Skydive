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
	for i in 12:
		g.steer.rpc_id(1,Vector2.LEFT,Vector2.LEFT,0)
		await create_timer(.05).timeout
	check(host.state.players[g.local_id].pos.distance_to(before)>20.,"Guest did not move on the host")
	# Two commands in one relay frame. The tap in the first must survive.
	g.steer.rpc_id(1,Vector2.ZERO,Vector2.RIGHT,512)
	g.steer.rpc_id(1,Vector2.ZERO,Vector2.RIGHT,0)
	check(await until(func():return host.state.players[g.local_id].recover>0.),"A quick dodge was lost")
	g.request_action.rpc_id(1,0,0,false,[])
	check(await until(func():return host.state.players[g.local_id].job==1),"Guest action")
	check(await until(func():return guests.all(func(k):return k.state.players[g.local_id].job==1)),"Action did not reach every guest")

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
	check(host.parked.size()==1,"Survivor was not kept")
	# A stranger takes the free place and must not receive the gear.
	var mine=g.player_token
	g.player_token="stranger".md5_text()
	if not await connected(g,code): return
	var other=host.state.players[g.local_id]
	check(other.lv==1 and other.bag!=before[0] and host.parked.size()==1,"A stranger received the survivor")
	g.reset_net()
	g.page("menu")
	check(await until(func():return host.state.players.size()==3),"Stranger stayed")
	g.player_token=mine
	if not await connected(g,code): return
	check(g.local_id!=old and owned(host.run,host.state.players[g.local_id])==before,"Returned with different gear")
	check(not host.parked.has(mine),"The survivor could be claimed twice")
	check(await until(func():return g.state.players[g.local_id].lv==7),"Guest does not see the restored survivor")
	# A second live copy with the same ID starts fresh and leaves the first alone.
	guests[1].reset_net()
	guests[1].page("menu")
	check(await until(func():return host.state.players.size()==3),"Guest stayed")
	guests[1].player_token=mine
	if not await connected(guests[1],code): return
	check(host.state.players[guests[1].local_id].lv==1 and owned(host.run,host.state.players[g.local_id])==before,"A second copy took over a live survivor")
	var slots=host.state.players.values().map(func(a):return a.slot)
	slots.sort()
	check(slots==[0,1,2,3] and host.run.bags.size()==4,"Player places were mixed up: %s"%[slots])
	print("Dropped, reclaimed once, refused a stranger and a duplicate")

func _initialize():
	relay=OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "ws://127.0.0.1:8787"
	Vault.root="user://online-check-%d/"%OS.get_process_id()
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(Vault.root))
	await process_frame
	await play()
	for game in games:
		game.mixer.silence()
		game.reset_net()
		game.page("menu")
	await create_timer(.4).timeout
	for game in games: game.queue_free()
	for i in 3: await process_frame
	for i in 4: Vault.erase(Vault.path(i))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Vault.root))
	print("Online failures ",errors)
	quit(1 if errors else 0)
