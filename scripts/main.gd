extends "res://scripts/display.gd"
const Run = preload("res://scripts/run.gd")
const PORT = 24771
const Room = preload("res://scripts/room.gd")
# Desktop builds and copies hosted on other sites use this public relay.
const RELAY = "wss://skydive.jca2016satx.workers.dev"
const ONLINE_STEP = .066
var unread = {}
# A private random ID lets a returning guest reclaim the same survivor. The host
# keeps it to itself and never puts it in the shared state.
var player_token = ""
# Reopening a saved world asks for the same code, so an old invite works again.
var run_room = ""
const AUTOSAVE = 120.
var run_id = ""
var next_autosave = AUTOSAVE
var saves_from = "menu"
var run
var peer
var net_time = 0.0
var last_input = {}
var buffered = 0
var connect_at = 0.0
var ready_ids = {}
var greeting = {}
const SILENCE = 3.
var roll_seed = 0
var frame_id = 0
var preset = -1
var received = -1
const MAX_COMPRESSED=70400
const MAX_DECODED=131072

func _ready():
	get_tree().auto_accept_quit=false
	# All commands and snapshots go through the host. Guests never RPC one another.
	multiplayer.server_relay=false
	randomize()
	load_art()
	add_child(mixer)
	add_child(lighting)
	overlook.material.set_shader_parameter("radiance",lighting.get_texture())
	world3d.valley.radiance=lighting.get_texture()
	overlook.material.set_shader_parameter("soot",fire_art.soot)
	world3d.valley.soot=fire_art.soot
	add_child(overlook)
	add_child(world3d)
	world3d.setup(art)
	world3d.render_target_update_mode=SubViewport.UPDATE_DISABLED
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)
	Input.joy_connection_changed.connect(_controller_changed)
	# Phones start with touch wording. Anything else switches at the first touch.
	if ["web_android","web_ios","mobile"].any(func(k):return OS.has_feature(k)): pads.device=2
	prefs.apply(self)
	if prefs.full and not web: prefs.show_full()
	player_token=read_token()
	add_child(board)
	board.setup(self)
	if web:
		read_page()
		portable=portable or bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches && navigator.maxTouchPoints > 0",true))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			roll_seed = int(arg.trim_prefix("--seed="))
		if arg.begins_with("--relay="): relay = arg.trim_prefix("--relay=")
		if arg.begins_with("--join="): address = arg.trim_prefix("--join=").to_upper()
	if "--host-online" in OS.get_cmdline_user_args():
		start_run("ONLINE")
	elif address!="127.0.0.1" and not web:
		connect_to_game()
	elif "--host-local" in OS.get_cmdline_user_args():
		start_run("LOOPBACK")
	elif "--join-local" in OS.get_cmdline_user_args():
		connect_to_game()
	elif "--solo" in OS.get_cmdline_user_args():
		start_run("SOLO")

# A controller that drops out must not leave the survivor standing there.
func _controller_changed(_id,connected):
	if connected or pads.device!=1 or not Input.get_connected_joypads().is_empty(): return
	pads.use(self,0)
	if screen in ["play","build"]: page("pause")

var closing=false
var wait_for_e_release=false

var relay=RELAY
var page_url=""
var last_keep=0.

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST: shutdown()
	# A browser tab closes without asking the game, so save when it loses focus.
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and web and elapsed-last_keep>20.:
		last_keep=elapsed
		keep_run()

# The browser build talks to the site that served it. Portals such as itch.io
# only serve files, so copies hosted there use the public relay.
func read_page():
	address=""
	var origin=str(JavaScriptBridge.eval("location.origin",true))
	var portal=["itch.zone","itch.io","github.io"].any(func(k):return origin.ends_with(k))
	if origin.begins_with("http") and not portal: relay="ws"+origin.trim_prefix("http")
	var room=str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('room')||''",true)).to_upper()
	if Room.is_code(room):
		address=room
		page("join")
		status="PRESS CONNECT TO JOIN YOUR SQUAD"

func read_token():
	var at="user://player.id"
	var text=FileAccess.get_file_as_string(at).strip_edges() if FileAccess.file_exists(at) else ""
	if text.length()==32 and text.is_valid_hex_number(): return text
	text=Crypto.new().generate_random_bytes(16).hex_encode()
	var file=FileAccess.open(at,FileAccess.WRITE)
	if file: file.store_string(text)
	return text

func invite():
	return "http"+relay.trim_prefix("ws")+"/?room="+room_code

func copy_invite():
	if copy(invite()): announce_save("INVITE LINK COPIED")
	else: announce_save("COULD NOT COPY THE LINK",false)

# itch.io does not allow the usual clipboard call in a frame, so the page has its own.
func copy(text):
	if web and str(JavaScriptBridge.eval("typeof window.skydiveCopy",true))=="function":
		return str(JavaScriptBridge.eval("window.skydiveCopy(%s)?'yes':'no'"%JSON.stringify(text),true))=="yes"
	DisplayServer.clipboard_set(text)
	return true

func copy_result():
	copied="COPIED" if copy(ended.share) else "COPY FAILED"
	copied_until=elapsed+2.

# The same district and date again, even if midnight has passed.
func play_daily(date):
	reset_net()
	mode="SOLO"
	daily=date
	new_world()

func open_board(date):
	page("board")
	board.show_day(date)

func shutdown():
	if closing: return
	closing=true
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	mixer.silence()
	keep_run()
	reset_net()
	page("menu")
	# Give the audio thread time to release its last buffers before teardown.
	await get_tree().create_timer(.30).timeout
	get_tree().quit()

func page(name):
	helm_open=false
	if name!="book":
		loot_id=0
		displayed_items=PackedByteArray()
	editing_search=false
	editing_name=false
	confirm_slot=-1
	binding=-1
	screen = name
	if not name in ["end","board"]: ended={}
	selected = 0
	status = ""
	buttons.clear()
	update_mouse()
	if web: JavaScriptBridge.eval("window.skydiveBusy=%s"%("false" if state.is_empty() or name=="end" else "true"),true)

func update_mouse():
	if helm_open:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		return
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if screen in ["play","build"] else Input.MOUSE_MODE_VISIBLE
	if screen=="play" and view_mode>=2 and pads.device==0:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func reset_net():
	if peer:
		peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer = null
	run = null
	state = {}
	drop_refresh=0.
	visible_drops.clear()
	close_bags.clear()
	mixer.reset()
	received = -1
	ready_ids.clear()
	greeting.clear()
	last_input.clear()
	unread.clear()
	run_room = ""
	room_code = ""
	mode = ""
	local_id = 1
	buffered = 0
	net_time = 0
	shown.clear()
	facing.clear()
	walking_until.clear()

func start_run(kind):
	reset_net()
	daily=""
	mode = kind
	if kind=="ONLINE":
		open_room(Room.fresh_code(),true)
		return
	if kind!="SOLO":
		peer = ENetMultiplayerPeer.new()
		if kind=="LOOPBACK":
			peer.set_bind_ip("127.0.0.1")
		if peer.create_server(PORT,3)!=OK:
			reset_net()
			page("host")
			status = "PORT 24771 UNAVAILABLE"
			return
		multiplayer.multiplayer_peer = peer
	new_world()

func open_room(code,hosting):
	peer=Room.new()
	peer.opened.connect(_room_opened.bind(hosting))
	if peer.open(relay,code,hosting)!=OK:
		if run:
			peer=null
			announce_save("ONLINE SERVICE UNAVAILABLE",false)
			return
		reset_net()
		page("host" if hosting else "join")
		status="ONLINE SERVICE UNAVAILABLE"
		return
	multiplayer.multiplayer_peer=peer
	connect_at=elapsed
	if not run: page("connecting")

func _room_opened(_id,hosting):
	room_code=peer.code
	if not hosting: return
	if run:
		mode="ONLINE"
		run_room=room_code
		announce_save("ROOM %s IS OPEN"%room_code)
	else: new_world()

func new_world():
	mixer.reset()
	var owners=run.owners if run else {}
	run = Run.new(Daily.seed_of(daily) if daily!="" else (roll_seed if roll_seed else randi_range(10000,99999)))
	state = run.state
	if daily!="": state.daily=daily
	elif "--armed-infected" in OS.get_cmdline_user_args(): state.armed_infected=true
	map = run.map
	shown.clear()
	facing.clear()
	walking_until.clear()
	run.join(1)
	run_room = room_code
	if daily!="": board.start(state)
	bind_run(0,"DAILY "+Daily.day(daily) if daily!="" else "",new_id())
	run.owners=owners
	for id in ready_ids:
		run.join(id)
		begin.rpc_id(id,Salvage.snapshot(state))
	page("play")
	print("Started ",mode," seed ",state.seed)

func new_id():
	return Crypto.new().generate_random_bytes(8).hex_encode()

func bind_run(slot,title,id):
	run_slot=slot
	run_name=title
	run_id=id
	next_autosave=state.time+AUTOSAVE

func save_slot(slot):
	return run.save_run(Vault.path(slot),{"name":run_name,"run":run_id,"slot":run_slot,"room":run_room,"saved":Time.get_unix_time_from_system()})

func announce_save(text,ok=true):
	save_text=text
	save_failed=not ok
	save_notice=elapsed+2.5

# A finished run is never written over the last playable autosave.
func autosave():
	next_autosave=state.time+AUTOSAVE
	var ok=save_slot(Vault.AUTO)
	announce_save("AUTOSAVED" if ok else "AUTOSAVE FAILED",ok)
	return ok

# Very short runs would only push a longer one out of the autosave.
func keep_run():
	if not run or state.result!="" or state.time<AUTOSAVE: return ""
	return "AUTOSAVED  /  F9 TO RESUME" if autosave() else "AUTOSAVE FAILED"

func open_saves(to_host=false):
	host_saved=to_host
	saves_from=screen
	save_rows.clear()
	var saving=not state.is_empty()
	for slot in range(1 if saving else Vault.AUTO,Vault.SLOTS+1):
		var row=Vault.recover(Vault.path(slot),false)
		row.slot=slot
		save_rows.append(row)
	page("saves")
	# Start on this run's slot, then an empty one. Loading starts on the newest.
	var best=-1
	for i in save_rows.size():
		var row=save_rows[i]
		if saving:
			if row.slot==run_slot:
				selected=i
				return
			if best<0 and row.status=="missing": best=i
		elif row.status=="ok" and (best<0 or row.meta.saved>=save_rows[best].meta.saved): best=i
	selected=maxi(0,best)

func quick_save():
	if run_slot>0:
		# Another window may have used the slot since this run was saved.
		var there=Vault.recover(Vault.path(run_slot),false)
		if there.status=="ok" and there.meta.run in ["",run_id]:
			var ok=save_slot(run_slot)
			announce_save("SAVED TO SLOT %d"%run_slot if ok else "SAVE FAILED / LAST SAVE KEPT",ok)
			if ok: tell_squad()
			return
		run_slot=0
	open_saves()

func tell_squad():
	if state.players.size()>1: run.ecology.news(run,"THE HOST SAVED THIS WORLD")

# Open the current run to friends without interrupting it.
func go_online():
	if not run or peer or Daily.of(state)!="": return
	announce_save("OPENING A ROOM")
	open_room(run_room if Room.is_code(run_room) else Room.fresh_code(),true)

func pick_save(i):
	if i>=save_rows.size():
		back()
		return
	var row=save_rows[i]
	if state.is_empty():
		var hosting=host_saved
		load_slot(row.slot)
		if hosting and run: go_online()
		return
	if row.status!="missing" and row.slot!=run_slot and confirm_slot!=row.slot:
		confirm_slot=row.slot
		return
	var previous=run_slot
	run_slot=row.slot
	if save_slot(row.slot):
		page(saves_from)
		announce_save("SAVED TO SLOT %d"%run_slot)
		tell_squad()
	else:
		run_slot=previous
		confirm_slot=-1
		status="SAVE FAILED  /  THE SLOT WAS NOT CHANGED"

func load_slot(slot):
	var found=Vault.recover(Vault.path(slot))
	var restored=Run.new(1)
	if found.status!="ok" or not restored.unpack(found.data):
		status={"missing":"THIS SLOT IS EMPTY","newer":"UPDATE THE GAME TO LOAD THIS RUN"}.get(found.status,"THIS SAVE COULD NOT BE READ")
		return
	reset_net()
	mode="SOLO"
	run=restored
	state=run.state
	mixer.reset(state.get("sound_id",0))
	map=run.map
	var meta=found.meta
	var id=meta.run if meta.run!="" else new_id()
	var home=slot
	if slot==Vault.AUTO:
		# Resume into the matching manual slot only while it holds this same run.
		home=meta.slot
		var there=Vault.recover(Vault.path(home),false) if home>0 else found
		if home==0 or there.status!="ok" or there.meta.run!=id: home=0
	bind_run(home,meta.name,id)
	run_room=meta.get("room","")
	page("play")
	if found.source!="slot": announce_save("RECOVERED FROM BACKUP" if found.source=="bak" else "RECOVERED INTERRUPTED SAVE")

func saves_input(event):
	if editing_name:
		if event is InputEventKey and event.pressed:
			match event.keycode:
				KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE:
					editing_name=false
					run_name=run_name.strip_edges()
				KEY_BACKSPACE: run_name=run_name.left(-1)
				KEY_DELETE: run_name=""
				_:
					if event.unicode>0 and run_name.length()<Vault.NAME_SIZE and char(event.unicode).to_upper() in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -":
						run_name+=char(event.unicode).to_upper()
			return
		if not (event is InputEventMouseButton and event.pressed): return
		editing_name=false
		run_name=run_name.strip_edges()
	var before=selected
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				if not event.echo: back()
				return
			KEY_UP,KEY_W: selected=posmod(selected-1,save_rows.size()+1)
			KEY_DOWN,KEY_S: selected=(selected+1)%(save_rows.size()+1)
			KEY_N:
				if not state.is_empty() and not event.echo: editing_name=true
			KEY_ENTER,KEY_KP_ENTER:
				if not event.echo:
					pick_save(selected)
					return
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var clicked=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
		if clicked and not state.is_empty() and name_rect.has_point(event.position):
			editing_name=true
			return
		for i in buttons.size():
			if buttons[i].has_point(event.position):
				selected=i
				if selected!=before: confirm_slot=-1
				if clicked:
					pick_save(i)
					return
				break
	if selected!=before:
		confirm_slot=-1
		status=""

func connect_to_game():
	reset_net()
	if Room.is_code(address):
		mode="CLIENT"
		open_room(address,false)
		return
	if web or not address.is_valid_ip_address():
		status = "ENTER THE FIVE-LETTER ROOM CODE" if web else "ENTER A ROOM CODE OR IPV4 ADDRESS"
		return
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(address,PORT)!=OK:
		_failed()
		return
	mode = "CLIENT"
	multiplayer.multiplayer_peer = peer
	connect_at = elapsed
	page("connecting")

func _connected():
	local_id = multiplayer.get_unique_id()
	hello.rpc_id(1,player_token)

func _failed():
	var why="HOST UNAVAILABLE OR DISCONNECTED"
	if peer is Room and peer.reason!="": why=peer.reason
	if peer is Room and run:
		keep_playing.call_deferred("ROOM LOST / CONTINUING SOLO" if mode=="ONLINE" else why)
		return
	var hosting=mode=="ONLINE"
	# The code stays in the field, so one press rejoins the same room.
	if Room.is_code(address) and not hosting and not state.is_empty() and why=="CONNECTION LOST": why="CONNECTION LOST / CONNECT TO REJOIN"
	reset_net()
	page("host" if hosting else "join")
	status = why

# Losing the relay must not cost the host a settlement. Carry on alone and keep
# the squad's survivors for the next room.
func keep_playing(why):
	if not run: return
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	peer=null
	for id in state.players.keys():
		if id!=1: run.park(id)
	ready_ids.clear()
	last_input.clear()
	room_code=""
	mode="SOLO"
	# Save soon, but let the message below be read before "AUTOSAVED" replaces it.
	next_autosave=minf(next_autosave,state.time+4.)
	announce_save(why,false)

func _left(id):
	if run:
		ready_ids.erase(id)
		last_input.erase(id)
		var known=run.owners.get(id,"")!=""
		var record=run.park(id)
		if record!=null and known and state.result=="":
			run.ecology.news(run,"P%d DISCONNECTED / GEAR KEPT"%(record.player.slot+1))

@rpc("any_peer","call_remote","reliable")
func hello(token:String):
	var id = multiplayer.get_remote_sender_id()
	if not run or ready_ids.has(id): return
	if token.length()!=32 or not token.is_valid_hex_number(): token=""
	var owner=token.sha256_text() if token!="" else ""
	var holder=run.owners.find_key(owner) if owner!="" else null
	if holder!=null:
		# Usually a connection that died without saying so. Two live copies on one
		# computer also share an ID, and the second one simply starts fresh. Wait for
		# the first to speak, because a slow network looks the same as a dead one.
		if greeting.has(id): return
		greeting[id]=true
		var asked=elapsed
		while run and run.owners.get(holder,"")==owner and last_input.get(holder,-9.)<=asked and elapsed-asked<SILENCE:
			await get_tree().process_frame
		greeting.erase(id)
		if not run or ready_ids.has(id) or id not in multiplayer.get_peers(): return
		if run.owners.get(holder,"")==owner:
			if last_input.get(holder,-9.)>asked: owner=""
			else: _left(holder)
	if run.state.players.size()>=4: return
	ready_ids[id] = []
	if owner=="" or not run.parked.has(owner) or not run.unpark(id,run.parked[owner]): run.join(id)
	run.parked.erase(owner)
	run.owners[id] = owner
	begin.rpc_id(id,Salvage.snapshot(state))
	print("Joined ",id," players ",state.players.size())

@rpc("authority","call_remote","reliable",1)
func begin(snapshot):
	if mode!="CLIENT":
		return
	if not snapshot.has("camps") or not snapshot.has("drops") or not snapshot.players.has(local_id) or not snapshot.players[local_id].has("worn") or not Looks.valid(snapshot.players[local_id].get("style",null)):
		reset_net()
		page("join")
		status="MATCH THE HOST GAME VERSION"
		return
	state = snapshot
	mixer.reset(state.get("sound_id",0))
	map = Forest.new(state.seed)
	map.apply_changes(state)
	shown.clear()
	facing.clear()
	walking_until.clear()
	page("play")
	print("Synced seed ",state.seed," players ",state.players.size())

# Keep snapshots ordered with begin(). Limit the reliable backlog independently
# per guest. A slow client skips simulation ticks and receives fresh state next.
func broadcast():
	if ready_ids.is_empty(): return
	var targets=[]
	for id in ready_ids:
		# A relayed round trip is longer, so allow more frames on the way.
		if ready_ids[id].size()<(4 if peer is Room else 2) and (peer is Room or peer.get_peer(id).get_state()==ENetPacketPeer.STATE_CONNECTED):
			targets.append(id)
	if targets.is_empty(): return
	var raw=var_to_bytes(Salvage.snapshot(state))
	if raw.size()>MAX_DECODED: return
	var data=raw.compress(FileAccess.COMPRESSION_ZSTD)
	if data.size()>MAX_COMPRESSED: return
	frame_id+=1
	for id in targets:
		if rpc_id(id,"sync",frame_id,raw.size(),data)==OK:
			ready_ids[id].append(frame_id)

@rpc("authority","call_remote","reliable",1)
func sync(frame:int,decoded:int,compressed:PackedByteArray):
	if mode!="CLIENT" or state.is_empty(): return
	ack_snapshot.rpc_id(1,frame)
	if frame<=received or decoded<1 or decoded>MAX_DECODED or compressed.size()>MAX_COMPRESSED: return
	var raw=compressed.decompress(decoded,FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=decoded: return
	var snapshot=bytes_to_var(raw)
	if snapshot is Dictionary and snapshot.seed==state.seed and snapshot.time>=state.time:
		received=frame
		state=snapshot
		map.apply_changes(state)

@rpc("any_peer","call_remote","reliable",1)
func ack_snapshot(frame:int):
	var id=multiplayer.get_remote_sender_id()
	if run and ready_ids.has(id): ready_ids[id].erase(frame)

@rpc("any_peer","call_remote","unreliable_ordered",2)
func steer(motion:Vector2,aim:Vector2,flags:int):
	var id = multiplayer.get_remote_sender_id()
	if run and ready_ids.has(id) and motion.is_finite() and aim.is_finite():
		# Two commands can arrive between ticks. Keep a tap from the first one.
		unread[id] = unread.get(id,0)|(flags&1023)
		run.controls[id] = [motion.limit_length(),aim.normalized(),unread[id]]
		last_input[id] = elapsed

func toggle_torch(id,automatic=false):
	if not run or not state.players.has(id): return
	var p=state.players[id]
	if p.hp<=0: return
	if automatic: p.erase("torch")
	else: p.torch=not lighting.torch_on(p,state)
	lighting.last_sample=-1

@rpc("any_peer","call_remote","reliable",3)
func request_torch(automatic:bool):
	var id=multiplayer.get_remote_sender_id()
	if run and ready_ids.has(id): toggle_torch(id,automatic)

func command():
	if helm_open: return [Vector2.ZERO,state.players[local_id].aim,0]
	if screen not in ["play","build"] or not DisplayServer.window_is_focused() and DisplayServer.get_name()!="headless":
		return Run.IDLE
	if pads.device: return pads.command(self)
	var motion = Vector2(int(prefs.down(KEY_D))-int(prefs.down(KEY_A)),int(prefs.down(KEY_S))-int(prefs.down(KEY_W)))
	var aim = (get_local_mouse_position()-(state.players[local_id].pos-camera-Vector2(0,12))).normalized()
	if screen=="play" and view_mode==1:
		var cursor=get_local_mouse_position()-Vector2(320,176)
		motion=motion.rotated(-PI/4)
		aim=Vector2(cursor.x,cursor.y/0.632).rotated(-PI/4).normalized()
	elif screen=="play" and view_mode>=2:
		look=look.rotated((int(prefs.down(KEY_RIGHT))-int(prefs.down(KEY_LEFT)))*0.046).normalized()
		motion=motion.rotated(look.angle()+PI/2)
		aim=look
	if aim==Vector2.ZERO:
		aim = Vector2.RIGHT
	var flags = buffered
	buffered = 0
	if screen=="play" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): flags |= 1
	if prefs.down(KEY_X): flags |= 128
	if prefs.down(KEY_SHIFT): flags |= 2
	if prefs.down(KEY_R): flags |= 4
	if not prefs.down(KEY_E): wait_for_e_release=false
	elif not wait_for_e_release: flags |= 8
	if prefs.down(KEY_Q): flags |= 16
	if prefs.down(KEY_SPACE) or (screen=="play" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)): flags |= 32
	return [motion.normalized(),aim,flags]

func _physics_process(dt):
	if screen=="connecting" and elapsed-connect_at>(13 if peer is Room else 8):
		_failed()
	if state.is_empty() or (mode=="SOLO" and screen in ["pause","book","saves","settings","keys","pads"]):
		return
	if screen!="build" or (pads.building()==0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		touched_tiles.clear()
	if screen=="build" and elapsed>=next_build and pads.building()>0: construction(pads.building()==2)
	elif screen=="build" and elapsed>=next_build and pads.device==0 and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		construction(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	net_time -= dt
	if run:
		run.controls[1] = command()
		for id in last_input:
			if elapsed-last_input[id]>0.35:
				run.controls[id] = Run.IDLE
		run.tick(dt)
		unread.clear()
		if peer and net_time<=0:
			broadcast()
			net_time = ONLINE_STEP if peer is Room else 0.049
	elif net_time<=0:
		var cmd = command()
		steer.rpc_id(1,cmd[0],cmd[1],cmd[2])
		net_time = ONLINE_STEP if peer is Room else 0.032
	if screen=="watch" and (state.players[local_id].hurt>0 or state.players[local_id].hp<=0): page("play")
	if state.result!="" and not screen in ["end","board"]:
		ended=records.finish(state,state.players[local_id],run_id if run and run_id!="" else "%d %s"%[state.seed,room_code])
		if run: board.finished(state,state.players[1])
		page("end")
		ended_at=elapsed
	elif run and state.time>=next_autosave: autosave()

func back():
	match screen:
		"book": page("play")
		"play": page("pause")
		"pause": page("play")
		"saves": page(saves_from)
		"settings":
			page(settings_from)
			if settings_from=="pause": selected=menu_items().find("SETTINGS")
			elif settings_from=="menu": selected=title_items().find("SETTINGS")
		"keys","pads":
			page("settings")
			selected=6
		"connecting":
			var hosting=mode=="ONLINE"
			reset_net()
			page("host" if hosting else "join")
		"end":
			reset_net()
			page("menu")
		"board":
			page("menu" if state.is_empty() else "end")
			selected=(title_items() if state.is_empty() else menu_items()).find("DAILY CHALLENGE" if state.is_empty() else "LEADERBOARD")
		_: page("menu")

# Someone still firing when the run ends must not press a button by accident.
const SETTLE_IN=.8
var ended_at=-9.

func choose(i):
	if screen=="end" and elapsed<ended_at+SETTLE_IN: return
	match screen:
		"menu":
			match title_items()[i]:
				"PLAY SOLO": start_run("SOLO")
				"DAILY CHALLENGE": open_board(Daily.today())
				"LOAD RUN": open_saves()
				"HOST CO-OP": page("host")
				"JOIN CO-OP": page("join")
				"FIELD GUIDE": page("help")
				"SETTINGS": open_settings()
				"QUIT": shutdown()
		"host":
			var kinds=["ONLINE","SAVED"] if web else ["ONLINE","SAVED","LOOPBACK","LAN"]
			if i>=kinds.size(): back()
			elif kinds[i]=="SAVED": open_saves(true)
			else: start_run(kinds[i])
		"join":
			if i==0: connect_to_game()
			else: back()
		"board": board.press(i)
		"help":
			if i==1: guide.toggle()
			else: back()
		"pause","end":
			match menu_items()[i]:
				"RESUME": page("play")
				"NEW RUN":
					daily=""
					new_world()
				"TRY AGAIN": play_daily(state.daily)
				"COPY RESULT": copy_result()
				"LEADERBOARD": open_board(state.daily)
				"SAVE RUN","SAVE WORLD": open_saves()
				"INVITE FRIENDS": go_online()
				"SETTINGS": open_settings()
				"COPY INVITE LINK": copy_invite()
				_:
					var note=keep_run()
					reset_net()
					page("menu")
					status=note
		_: back()

@rpc("any_peer","call_remote","reliable",3)
func request_action(tab:int,index:int,alt:bool,expected:Array):
	var id = multiplayer.get_remote_sender_id()
	if run and ready_ids.has(id):
		if tab==4 and index==-1:
			run.dress(id,expected)
			return
		if tab==5:
			if index<0 or index>34 or index%10>4: return
			if Gear.equipped(state.players[id],index%10)!=expected: return
		if tab==1 and index>=0:
			var rows=state.players[id].stock
			if index==Run.CLEAR:
				if state.players[id].spare!=expected: return
			else:
				var row=index-Run.KEEP if index>=Run.KEEP else index
				if row>=rows.size() or rows[row][0]!=expected: return
		run.action(id,tab,index,alt)

@rpc("any_peer","call_remote","reliable",3)
func search_inventory(text:String):
	if not run or text.length()>24: return
	var id=multiplayer.get_remote_sender_id()
	if id==0: id=1
	if not state.players.has(id): return
	var p=state.players[id]
	p.search=text.to_upper().strip_edges()
	p.page=0
	run.bags[p.slot].refresh(p)

func submit_search():
	editing_search=false
	selected=0
	if run: search_inventory(search_text)
	else: search_inventory.rpc_id(1,search_text)

func inventory_action(index,alt=false):
	if book_tab==0 and index>=Run.SET:
		use_set(index-Run.SET,alt)
		return
	if run:
		run.action(1,book_tab,index,alt)
	else:
		var rows=state.players[local_id].stock
		var row=index-Run.KEEP if index>=Run.KEEP else index
		var expected=rows[row][0] if book_tab==1 and row>=0 and row<rows.size() else []
		if book_tab==1 and index==Run.CLEAR: expected=state.players[local_id].spare
		if book_tab==5: expected=Gear.equipped(state.players[local_id],index%10)
		request_action.rpc_id(1,book_tab,index,alt,expected)

func clear_out():
	var spare=state.players[local_id].get("spare",[])
	# The large page shows the search where the question would be.
	if spare.is_empty() or (prefs.large and state.players[local_id].search!=""): return
	if sure():
		clear_until=0.
		inventory_action(Run.CLEAR)
		return
	clearing=spare.duplicate()
	clear_until=elapsed+4.

# Saving over a loadout asks once. An empty one is simply filled.
func use_set(i,save=false):
	var p=state.players[local_id]
	# A guest may be connected to a host that has no loadouts.
	if not p.has("sets") or p.hp==0: return
	if p.sets[i].is_empty() and screen=="book": save=true
	if save and not p.sets[i].is_empty() and p.sets[i]!=Gear.outfit(p) and not asking(i):
		asked=i
		ask_until=elapsed+4.
		return
	ask_until=0.
	if run: run.action(1,0,Run.SET+i,save)
	else: request_action.rpc_id(1,0,Run.SET+i,save,[])

func keep_item(i):
	var rows=state.players[local_id].stock
	# A guest may be connected to a host that cannot keep items.
	if i>=0 and i<rows.size() and rows[i].size()>2: inventory_action(Run.KEEP+i)

func open_book(tab):
	clear_until=0.
	ask_until=0.
	book_tab = tab
	page("book")
	buffered=0
	var p=state.players[local_id]
	p.notice=0.
	if tab==1 and p.has("recent"):
		for i in p.stock.size():
			if p.stock[i][0] in p.recent: selected=i

func apply_style(style):
	if run:
		run.dress(1,style)
	else:
		request_action.rpc_id(1,4,-1,false,style)

func style_key(event):
	var k=event.keycode
	var p=state.players[local_id]
	if event.echo: return
	if k==KEY_V:
		preview_action=(preview_action+1)%(Poses.LABELS.size()+Field.LABELS.size())
		preview_since=elapsed
		return
	if k==KEY_R:
		preset=posmod(preset+1,Looks.PRESETS.size())
		apply_style(Looks.PRESETS[preset])
		status="LOOK %02d / "%(preset+1)+Looks.NAMES[preset]
	elif k>=KEY_F1 and k<=KEY_F3:
		var slot=k-KEY_F1
		if event.shift_pressed:
			status="SAVED TO F%d"%(slot+1) if Looks.favorite(slot,p.style) else "COULD NOT SAVE PRESET"
		else:
			var style=Looks.favorite(slot)
			if style!=null:
				apply_style(style)
				status="LOADED F%d"%(slot+1)
			else: status="EMPTY SLOT  /  SHIFT + F%d TO SAVE"%(slot+1)
	elif k==KEY_F10:
		var filename="look-%d-%d.png"%[int(Time.get_unix_time_from_system()),Time.get_ticks_msec()]
		var image
		if event.ctrl_pressed:
			filename=filename.replace("look-","field-")
			image=motion.work_sheet(motion.player_index(p),p.worn,int(p.kits>0)+2*int(p.reserve>0),p.style,p.job)
		elif event.shift_pressed:
			filename=filename.replace("look-","motion-")
			var actor=motion.player_index(p)
			image=motion.sheet(actor,p.gun,p.worn,int(p.kits>0)+2*int(p.reserve>0),p.style,p.job)
		else:
			image=wardrobe.player(p,true).get_image()
		var result=image.save_png("user://"+filename)
		status="EXPORTED USER://"+filename.to_upper() if result==OK else "PNG EXPORT FAILED"
	else: return
	style_until=elapsed+3.

func open_fallen():
	drop_refresh=0.
	drop_markers()
	if state.players[local_id].hp<=0 or close_bags.is_empty(): return
	loot_id=close_bags[0]
	displayed_items=state.drops[loot_id][2].duplicate()
	open_book(6)

func another_bag(step):
	if close_bags.size()<2: return
	loot_id=close_bags[posmod(close_bags.find(loot_id)+step,close_bags.size())]
	displayed_items=state.drops[loot_id][2].duplicate()
	selected=0
	buttons.clear()

@rpc("any_peer","call_remote","reliable",3)
func request_drop(id:int,index:int,expected:PackedByteArray):
	var sender=multiplayer.get_remote_sender_id()
	if not run or not ready_ids.has(sender) or expected.size()>30: return
	Salvage.collect(run,sender,id,index,expected)

func take_drop(index):
	if displayed_items.is_empty() or not state.drops.has(loot_id): return
	if run:
		Salvage.collect(run,1,loot_id,index,displayed_items)
	else:
		request_drop.rpc_id(1,loot_id,index,displayed_items)

var settings_from="menu"

func open_settings():
	settings_from=screen
	page("settings")

# Turn the player's own keys into the ones the game was written for. Menus keep
# the originals, apart from the keys that open and close a panel.
func own_key(event):
	if not prefs.custom() or editing_name or editing_search: return event
	var code=prefs.translate(event.keycode)
	if code==event.keycode or (screen not in ["play","build"] and not (screen in ["book","watch"] and code in prefs.CLOSERS)): return event
	event=event.duplicate()
	event.keycode=code
	return event

func pick_setting(i,step=1):
	if screen in ["keys","pads"]:
		status=""
		var count=prefs.ACTIONS.size() if screen=="keys" else prefs.PADS.size()
		if i<count: binding=i
		elif i==count: back()
		else:
			if screen=="keys": prefs.reset_keys()
			else: prefs.reset_buttons()
			prefs.store()
		return
	if i==prefs.ROWS.size(): back()
	elif i!=6: prefs.change(self,i,step)
	elif pads.device==2: status="NEEDS A KEYBOARD OR CONTROLLER"
	else: page("pads" if pads.device==1 else "keys")

# A controller button or trigger, while the list waits for one.
func bind_button(b):
	var row=binding
	binding=-1
	if b!=JOY_BUTTON_START and not prefs.bind_button(prefs.PADS[row][1],b): status="THAT BUTTON CANNOT BE USED"

func settings_input(event):
	var count=buttons.size()
	if event is InputEventKey and event.pressed:
		if binding>=0:
			if event.echo or (screen=="pads" and event.keycode!=KEY_ESCAPE): return
			var row=binding
			binding=-1
			if event.keycode==KEY_ESCAPE: return
			if not prefs.bind(prefs.ACTIONS[row][1],event.keycode,web): status="THAT KEY CANNOT BE CHANGED"
			return
		match event.keycode:
			KEY_ESCAPE:
				if not event.echo: back()
			KEY_UP,KEY_W: if count: selected=posmod(selected-1,count)
			KEY_DOWN,KEY_S: if count: selected=(selected+1)%count
			KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
				var step=1 if event.keycode in [KEY_RIGHT,KEY_D] else -1
				if screen in ["keys","pads"]: selected=clampi(selected+(9 if screen=="keys" else 7)*step,0,count-1)
				elif selected<prefs.ROWS.size() and selected!=6: prefs.change(self,selected,step)
			KEY_ENTER,KEY_KP_ENTER:
				if not event.echo: pick_setting(selected)
		return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	for i in count:
		if not buttons[i].has_point(event.position): continue
		if binding<0: selected=i
		if event is InputEventMouseButton and event.pressed:
			binding=-1
			if event.button_index==MOUSE_BUTTON_LEFT: pick_setting(i)
			elif event.button_index==MOUSE_BUTTON_RIGHT and screen=="settings" and i<prefs.ROWS.size() and i!=6: prefs.change(self,i,-1)
		return

func loot_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var count=maxi(1,displayed_items.size()/6)
		match event.keycode:
			KEY_Z,KEY_ESCAPE,KEY_TAB: page("play")
			KEY_DOWN,KEY_S: selected=(selected+1)%count
			KEY_UP,KEY_W: selected=posmod(selected-1,count)
			KEY_LEFT,KEY_A: another_bag(-1)
			KEY_RIGHT,KEY_D: another_bag(1)
			KEY_ENTER,KEY_KP_ENTER: take_drop(selected)
			KEY_E:
				wait_for_e_release=true
				take_drop(-1)
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var m=event.position
	var clicked=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if clicked:
		if Rect2(560,24,27,23).has_point(m): page("play")
		elif Rect2(393,53,182,23).has_point(m): another_bag(-1 if m.x<476 else 1)
		elif Rect2(65,259,107,30).has_point(m): take_drop(selected)
		elif Rect2(177,259,113,30).has_point(m): take_drop(-1)
	for i in buttons.size():
		if buttons[i].has_point(m):
			selected=i
			if clicked: take_drop(i)
			return

func watch_camp(index):
	watch_kind=posmod(index,3)
	buffered=0
	page("watch")

# The large field kit. Returns true when the press has been dealt with.
func big_press(event):
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if book_tab==1: inventory_action(-1,event.button_index==MOUSE_BUTTON_WHEEL_UP)
		return
	var what=""
	for h in hot:
		if h[0].has_point(event.position): what=h[1]
	if what!="" and event.button_index==MOUSE_BUTTON_LEFT:
		var n=int(what.right(1))
		if what.begins_with("tab"): open_book(n)
		elif what.begins_with("less"):
			selected=n
			inventory_action(n,true)
		elif what.begins_with("watch"): watch_camp(n)
		else:
			match what:
				"close": page("play")
				"page-","page+": inventory_action(-1,what=="page-")
				"bag-","bag+": another_bag(-1 if what=="bag-" else 1)
				"use":
					if book_tab==6: take_drop(selected)
					else: inventory_action(selected)
				"alt": inventory_action(selected,true)
				"keep": keep_item(selected)
				"clear": clear_out()
				"all": take_drop(-1)
				"tune","refit","upgrade": inventory_action({"tune":10,"refit":20,"upgrade":30}[what]+selected)
				"remove": inventory_action(selected)
		return
	for i in buttons.size():
		if not buttons[i].has_point(event.position): continue
		selected=i
		var right=event.button_index==MOUSE_BUTTON_RIGHT
		# A finger cannot hover, so a tap only picks a row that spends or replaces something.
		if pads.device==2 and book_tab in [1,2,6]: return
		if book_tab==5:
			if right: inventory_action(i)
		elif book_tab==6: take_drop(i)
		else: inventory_action(i,right)
		return

func big_mouse(event):
	if event is InputEventMouseButton and event.pressed: big_press(event)
	elif event is InputEventMouseMotion:
		for i in buttons.size():
			if buttons[i].has_point(event.position): selected=i

func book_input(event):
	if prefs.large and event is InputEventMouse:
		if editing_search and event is InputEventMouseButton and event.pressed: submit_search()
		big_mouse(event)
		return
	if book_tab==3:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
			watch_camp(watch_kind)
			return
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for k in 3:
				if Rect2(277,99+23*k,295,21).has_point(event.position):
					watch_camp(k)
					return
	if book_tab==6:
		loot_input(event)
		return
	if book_tab==4 and event is InputEventKey and event.pressed:
		if event.keycode in [KEY_R,KEY_F1,KEY_F2,KEY_F3,KEY_F10,KEY_V]:
			style_key(event)
			return
		if event.echo and event.keycode in [KEY_P,KEY_TAB]: return
	if book_tab==1:
		if event is InputEventMouseButton and event.pressed and Rect2(65,79,225,18).has_point(event.position):
			editing_search=true
			search_text=state.players[local_id].search
			if event.position.x>265:
				search_text=""
				submit_search()
			return
		if event is InputEventKey and event.pressed:
			if editing_search:
				match event.keycode:
					KEY_ESCAPE: editing_search=false
					KEY_ENTER,KEY_KP_ENTER: submit_search()
					KEY_BACKSPACE: search_text=search_text.left(-1)
					KEY_DELETE: search_text=""
					_:
						if event.unicode>0 and search_text.length()<24 and char(event.unicode).to_upper() in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ":
							search_text+=char(event.unicode).to_upper()
				return
			if event.keycode==KEY_SLASH:
				editing_search=true
				search_text=state.players[local_id].search
				return
			if event.keycode==KEY_DELETE:
				search_text=""
				submit_search()
				return
		if editing_search and event is InputEventMouseButton and event.pressed:
			submit_search()
			return
	if event is InputEventKey and event.pressed:
		var k=event.keycode
		if k in [KEY_ESCAPE,KEY_TAB,KEY_B,KEY_C,KEY_M,KEY_P,KEY_K]:
			page("play")
		elif book_tab==5 and k in [KEY_T,KEY_Y,KEY_U,KEY_X]:
			if not event.echo: inventory_action({KEY_T:10,KEY_Y:20,KEY_U:30,KEY_X:0}[k]+selected)
		elif k>=KEY_1 and k<=KEY_6:
			open_book(k-KEY_1)
		elif k==KEY_LEFT or k==KEY_RIGHT:
			if book_tab==1: inventory_action(-1,k==KEY_LEFT)
			elif book_tab==0 and selected>=Run.SET: selected=Run.SET+posmod(selected-Run.SET+(-1 if k==KEY_LEFT else 1),Gear.SETS)
			elif book_tab in [0,4]: inventory_action(selected,k==KEY_LEFT)
		elif buttons.size()>0:
			if k in [KEY_W,KEY_UP]: selected=posmod(selected-1,buttons.size())
			if k in [KEY_S,KEY_DOWN]: selected=(selected+1)%buttons.size()
			if k==KEY_ENTER and not event.echo:
				if book_tab==5: open_book(1)
				else: inventory_action(selected)
			if k==KEY_X and (book_tab==1 or (book_tab==0 and selected>=Run.SET)) and not event.echo: inventory_action(selected,true)
			if k==KEY_F and book_tab==1 and not event.echo: keep_item(selected)
			if k==KEY_G and book_tab==1 and not event.echo: clear_out()
	if event is InputEventMouseButton and event.pressed:
		var m=event.position
		if book_tab==5 and event.button_index==MOUSE_BUTTON_LEFT and Rect2(296,243,280,51).has_point(m):
			inventory_action(10*(1+int((m.x-296)/94))+selected)
			return
		if Rect2(563,20,25,24).has_point(m):
			page("play")
			return
		if Rect2(58,51,522,23).has_point(m):
			open_book(int((m.x-58)/87))
			return
		if book_tab==1 and event.button_index==MOUSE_BUTTON_LEFT:
			if KEEP_AT.has_point(m):
				keep_item(selected)
				return
			if CLEAR_AT.has_point(m):
				clear_out()
				return
			for i in buttons.size():
				if buttons[i].has_point(m) and m.x>=270:
					selected=i
					keep_item(i)
					return
		if book_tab==1 and (event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] or Rect2(63,263,225,18).has_point(m)):
			inventory_action(-1,event.button_index==MOUSE_BUTTON_WHEEL_UP or (event.button_index==MOUSE_BUTTON_LEFT and m.x<175))
			return
	if book_tab==5 and event is InputEventMouseMotion: return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		for i in buttons.size():
			if buttons[i].has_point(event.position):
				selected=i
				if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
					if book_tab==5:
						if event.button_index==MOUSE_BUTTON_RIGHT: inventory_action(i)
						return
					var reverse=event.button_index==MOUSE_BUTTON_RIGHT
					if book_tab==4 and i<9 and event.position.x>=542 and event.position.x<556: reverse=true
					inventory_action(i,reverse)
				break

var next_build=0.0
var touched_tiles={}

func construction(remove,fresh=false):
	var cell=map.cell(cursor()+camera)
	next_build=elapsed+0.21
	if fresh: touched_tiles.clear()
	if tool_index in [2,6] and not remove:
		# Dragging digs dry tiles. Changing a spring requires a new press.
		var toggle=Water.kind(state,cell) in [6,9] if tool_index==6 else Water.kind(state,cell) in [2,10]
		if touched_tiles.has(cell) or (not touched_tiles.is_empty() and toggle): return
		touched_tiles[cell]=true
	if run: run.build(1,cell,tool_index,remove)
	else: request_build.rpc_id(1,cell,tool_index,remove)

@rpc("any_peer","call_remote","reliable",3)
func request_build(cell:Vector2i,index:int,remove:bool):
	var id=multiplayer.get_remote_sender_id()
	if run and ready_ids.has(id): run.build(id,cell,index,remove)

@rpc("any_peer","call_remote","reliable",3)
func request_helm(number:int):
	var id=multiplayer.get_remote_sender_id()
	if run and ready_ids.has(id): Helm.action(run,id,number)

func helm_order(number):
	if run: Helm.action(run,local_id,number)
	elif peer: request_helm.rpc_id(1,number)

func boat_input(event):
	if screen!="play": return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_J or (helm_open and event.keycode==KEY_ESCAPE):
			helm_open=not helm_open
			buffered=0
			update_mouse()
			return true
		if event.keycode==KEY_Y and Helm.aboard(state.players[local_id]):
			helm_order(6)
			return true
		if helm_open and event.keycode in [KEY_R,KEY_D,KEY_G,KEY_S]:
			helm_order(10+[KEY_R,KEY_D,KEY_G,KEY_S].find(event.keycode))
			return true
		if helm_open and event.keycode>=KEY_0 and event.keycode<=KEY_9:
			helm_order(event.keycode-KEY_0)
			return true
	if helm_open and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 14:
			if order_rect(i).has_point(event.position): helm_order((i+1)%10 if i<10 else i)
		if Rect2(504,34,76,32).has_point(event.position):
			helm_open=false
			update_mouse()
	return helm_open

func cycle_tool(step):
	var tools=Forest.PLACEABLE
	tool_index=tools[posmod(tools.find(tool_index)+step,tools.size())]

func _input(event):
	if not web and prefs.wants_full(event):
		prefs.full=not prefs.full
		prefs.show_full()
		prefs.store()
		return
	if pads.handle(self,event): return
	if screen in ["settings","keys","pads"]:
		settings_input(event)
		return
	if event is InputEventKey and event.pressed and not pads.faking: event=own_key(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F6,KEY_F7,KEY_F8]:
		mixer.adjust(event.keycode)
		prefs.keep(self)
		sound_notice=elapsed+2.2
		return
	if boat_input(event): return
	if screen=="watch":
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_LEFT,KEY_A: watch_camp(watch_kind-1)
				KEY_RIGHT,KEY_D: watch_camp(watch_kind+1)
				KEY_Z: watch_zoom=not watch_zoom
				KEY_M: open_book(3)
				KEY_ESCAPE,KEY_TAB,KEY_V: page("play")
		if event is InputEventMouseButton and event.pressed and Rect2(580,0,60,37).has_point(event.position): page("play")
		return
	if screen=="play":
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_H:
			if run: toggle_torch(local_id,event.shift_pressed)
			elif peer: request_torch.rpc_id(1,event.shift_pressed)
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F4 and not event.alt_pressed and view_mode!=2:
			close_camera=not close_camera
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
			view_mode=(view_mode+1)%4
			if view_mode==2: look=state.players[local_id].aim.normalized()
			if look==Vector2.ZERO: look=Vector2.UP
			update_mouse()
			return
		if view_mode>=2 and event is InputEventMouseMotion:
			look=look.rotated(event.screen_relative.x*0.0032).normalized()
	if screen in ["play","build"] and event is InputEventKey and event.pressed and event.keycode==KEY_B and not event.echo:
		if screen=="play" and Helm.aboard(state.players[local_id]):
			helm_open=true
			update_mouse()
			return
		page("play" if screen=="build" else "build")
		buffered=0
		return
	if screen=="build":
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT: construction(event.button_index==MOUSE_BUTTON_RIGHT,true)
				MOUSE_BUTTON_WHEEL_UP: cycle_tool(-1)
				MOUSE_BUTTON_WHEEL_DOWN: cycle_tool(1)
		if event is InputEventKey and event.pressed:
			if event.keycode==KEY_ESCAPE: page("play")
			elif event.keycode==KEY_MINUS: tool_index=11
			elif event.keycode==KEY_EQUAL: tool_index=12
			elif event.keycode>=KEY_0 and event.keycode<=KEY_9: tool_index=posmod(event.keycode-KEY_1,10)
			elif event.keycode==KEY_E: buffered|=8
		return
	if screen=="book":
		book_input(event)
		return
	if screen=="saves":
		saves_input(event)
		return
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_F5 and screen in ["play","pause"] and not event.echo:
			if not run:
				announce_save("ONLY THE HOST CAN SAVE",false)
				return
			quick_save()
			return
		if event.keycode==KEY_F9 and screen=="menu" and not event.echo:
			open_saves()
			return
		if event.keycode==KEY_ESCAPE and not event.echo:
			back()
			return
		if screen=="play":
			if event.keycode==KEY_Z and not event.echo:
				open_fallen()
				return
			if event.keycode in [KEY_TAB,KEY_C,KEY_M,KEY_I,KEY_P,KEY_K] and not event.echo:
				open_book({KEY_TAB:0,KEY_B:0,KEY_I:1,KEY_C:2,KEY_M:3,KEY_P:4,KEY_K:5}[event.keycode])
				return
			if event.keycode in [KEY_1,KEY_2,KEY_3] and not event.echo: use_set(event.keycode-KEY_1)
			if event.keycode==KEY_L and not event.echo:
				fx.effects=not fx.effects
				prefs.keep(self)
			if event.keycode==KEY_G and not event.echo: buffered |= 256
			# Ctrl+W closes a browser tab, so the web build dodges with T alone.
			if (event.keycode==KEY_T or (event.keycode==KEY_CTRL and not web)) and not event.echo: buffered |= 512
			if event.keycode==KEY_F and not event.echo: buffered |= 64
			if event.keycode==KEY_X: buffered |= 128
			if event.keycode==KEY_Q: buffered |= 16
			if event.keycode==KEY_R: buffered |= 4
			if event.keycode==KEY_E: buffered |= 8
			if event.keycode==KEY_SPACE: buffered |= 32
			return
		if screen=="join":
			if event.keycode==KEY_BACKSPACE:
				address = address.left(-1)
			elif event.keycode==KEY_DELETE:
				address = ""
			elif event.unicode>0:
				var typed=char(event.unicode).to_upper()
				var letters=address!="" and address[0] in Room.LETTERS
				if typed in Room.LETTERS:
					if not letters: address=""
					if address.length()<5: address+=typed
				elif typed in "0123456789." and not web:
					if letters: address=""
					if address.length()<15: address+=typed
		if buttons.size()>0:
			var typing=screen=="join"
			if event.keycode==KEY_UP or (event.keycode==KEY_W and not typing): selected = posmod(selected-1,buttons.size())
			if event.keycode==KEY_DOWN or (event.keycode==KEY_S and not typing): selected = (selected+1)%buttons.size()
			if screen=="board" and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
				if board.items()[selected].begins_with("NAME"): board.rename(1 if event.keycode in [KEY_RIGHT,KEY_D] else -1)
			if screen=="end" and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]: selected = posmod(selected+(1 if event.keycode in [KEY_RIGHT,KEY_D] else -1),buttons.size())
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and not event.echo: choose(selected)
	if screen=="play":
		if event is InputEventMouseButton and event.pressed:
			if web and view_mode>=2 and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
				# Esc released the pointer. This click only takes it back.
				update_mouse()
				return
			if event.button_index==MOUSE_BUTTON_LEFT: buffered |= 1
			if event.button_index==MOUSE_BUTTON_RIGHT: buffered |= 32
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		for i in buttons.size():
			if buttons[i].has_point(event.position):
				selected = i
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					choose(i)
				break

var portable=OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

func _process(dt):
	rendering.tick(prefs.quality,portable or (web and pads.device==2),screen=="play")
	elapsed += dt
	finish_time=clampf(elapsed-ended_at,0.,1.1) if screen=="end" else 0.
	mixer.update(self,dt)
	guide.tick(dt,self)
	pads.tick(self)
	if not state.is_empty():
		season.sync(state,fx.effects,finish_time)
		update_camera(dt)
		drop_markers()
		if screen=="book" and book_tab==6 and (loot_id not in close_bags or state.players[local_id].hp<=0):
			page("play")
	fire_art.sync(self)
	lighting.refresh(self)
	overlook.refresh(self)
	if spatial():
		world3d.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		world3d.refresh(self,view_mode,look)
	else:
		world3d.render_target_update_mode=SubViewport.UPDATE_DISABLED
	queue_redraw()
