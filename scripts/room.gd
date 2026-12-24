extends MultiplayerPeerExtension
# Carries the existing co-op RPCs through an online room (online/worker.js).
# Packets wait for one flush and identical ones share a copy, because the free
# relay counts messages rather than bytes.
signal opened(id)

const PROTOCOL="1"
const LETTERS="ABCDEFGHJKLMNPQRSTUVWXYZ"
const FLUSH=.055
const HEARTBEAT=10.
const WAIT=10.
var socket=WebSocketPeer.new()
var status=MultiplayerPeer.CONNECTION_CONNECTING
var id=0
var host=false
var code=""
var base=""
var reason=""
var target=0
var channel=0
var mode=MultiplayerPeer.TRANSFER_MODE_RELIABLE
var members={}
var inbox=[]
var outbox=[]
var last_flush=0.
var started=0.
var frames_out=0

static func now():
	return Time.get_ticks_msec()/1000.

static func fresh_code():
	var text=""
	for b in Crypto.new().generate_random_bytes(5): text+=LETTERS[b%LETTERS.length()]
	return text

static func is_code(text):
	if text.length()!=5: return false
	for l in text:
		if l not in LETTERS: return false
	return true

func open(address,room,hosting):
	base=address
	code=room
	host=hosting
	return connect_socket()

func connect_socket():
	started=now()
	socket=WebSocketPeer.new()
	socket.inbound_buffer_size=1<<20
	socket.outbound_buffer_size=1<<20
	socket.max_queued_packets=4096
	return socket.connect_to_url("%s/api/room/%s?role=%s&v=%s"%[base,code,"host" if host else "guest",PROTOCOL])

func fail(text):
	reason=text
	status=MultiplayerPeer.CONNECTION_DISCONNECTED
	members.clear()

func _poll():
	if status==MultiplayerPeer.CONNECTION_DISCONNECTED: return
	socket.poll()
	var ready=socket.get_ready_state()
	while socket.get_available_packet_count()>0 and status!=MultiplayerPeer.CONNECTION_DISCONNECTED:
		var data=socket.get_packet()
		if socket.was_string_packet(): control(data.get_string_from_utf8())
		else: unpack(data)
	if ready==WebSocketPeer.STATE_CLOSED:
		if socket.get_close_code()==4001 and host and id==0:
			# Extremely unlikely. Somebody else drew the same letters.
			code=fresh_code()
			connect_socket()
			return
		fail(socket.get_close_reason() if socket.get_close_code()>=4000 else "ONLINE SERVICE UNAVAILABLE" if id==0 else "CONNECTION LOST")
		return
	if id==0 and now()-started>WAIT:
		socket.close()
		fail("ONLINE SERVICE DID NOT ANSWER")
		return
	var wait=HEARTBEAT if outbox.is_empty() else FLUSH
	if ready==WebSocketPeer.STATE_OPEN and id>0 and now()-last_flush>=wait: flush()

func control(text):
	var message=JSON.parse_string(text)
	if not message is Dictionary: return
	var who=int(message.get("id",0))
	match message.get("t",""):
		"welcome":
			id=who
			status=MultiplayerPeer.CONNECTION_CONNECTED
			opened.emit(id)
			if not host:
				members[1]=true
				peer_connected.emit(1)
		"join":
			members[who]=true
			peer_connected.emit(who)
		"leave":
			inbox=inbox.filter(func(item):return item[0]!=who)
			if members.erase(who): peer_disconnected.emit(who)

func unpack(data):
	var at=0
	while at+8<=data.size():
		var from=data.decode_u32(at)
		var size=data.decode_u32(at+4)
		at+=8
		if at+size>data.size(): return
		if members.has(from): inbox.append([from,data.slice(at,at+size)])
		at+=size

func flush():
	last_flush=now()
	frames_out+=1
	var data=PackedByteArray()
	for item in outbox:
		var head=PackedByteArray()
		head.resize(5+4*item[0].size())
		head.encode_u8(0,item[0].size())
		for i in item[0].size(): head.encode_u32(1+4*i,item[0][i])
		head.encode_u32(1+4*item[0].size(),item[1].size())
		data.append_array(head)
		data.append_array(item[1])
	outbox.clear()
	socket.send(data,WebSocketPeer.WRITE_MODE_BINARY)

func _put_packet_script(buffer):
	if status!=MultiplayerPeer.CONNECTION_CONNECTED: return ERR_UNCONFIGURED
	var targets=[target] if target>0 else members.keys().filter(func(k):return k!=-target)
	for to in targets:
		if not members.has(to): continue
		# Merge with the copy queued just before for another player. Looking only
		# at the last entry keeps every player's packets in order.
		if not outbox.is_empty() and to not in outbox[-1][0] and outbox[-1][1]==buffer: outbox[-1][0].append(to)
		else: outbox.append([[to],buffer])
	return OK

func _get_packet_script():
	return inbox.pop_front()[1] if not inbox.is_empty() else PackedByteArray()

func _get_available_packet_count(): return inbox.size()
func _get_packet_peer(): return inbox[0][0] if not inbox.is_empty() else 0
func _get_packet_channel(): return 0
func _get_packet_mode(): return MultiplayerPeer.TRANSFER_MODE_RELIABLE
func _get_max_packet_size(): return 1<<19
func _get_connection_status(): return status
func _get_unique_id(): return id if id>0 else (1 if host else 0)
func _is_server(): return host
func _is_server_relay_supported(): return false
func _set_target_peer(value): target=value
func _set_transfer_channel(value): channel=value
func _get_transfer_channel(): return channel
func _set_transfer_mode(value): mode=value
func _get_transfer_mode(): return mode
func _set_refuse_new_connections(_value): pass
func _is_refusing_new_connections(): return false

func _disconnect_peer(who,_force):
	members.erase(who)

func _close():
	if status==MultiplayerPeer.CONNECTION_DISCONNECTED: return
	if not outbox.is_empty() and socket.get_ready_state()==WebSocketPeer.STATE_OPEN: flush()
	socket.close(1000)
	socket.poll()
	fail("")
