extends Node
# The daily leaderboard. Reading it sends nothing about the player beyond an ID
# that changes every day. A result is only sent when the player posts it, under
# a name built from the words below, so nobody can type anything.
const Vault=preload("res://scripts/vault.gd")
const Daily=preload("res://scripts/daily.gd")
const Records=preload("res://scripts/records.gd")
# Posted as one number. Add nothing here without changing online/board.js too.
const FIRST=["DUSTY","RUSTY","QUIET","LUCKY","SLEEPY","MIGHTY","SWIFT","BRAVE","CLEVER","STEADY","MUDDY","FROSTY",
	"SUNNY","STORMY","HUNGRY","GRUMPY","NIMBLE","SILVER","COPPER","MIDNIGHT","ROAMING","PATIENT","MOSSY","HUMBLE"]
const SECOND=["FOX","OWL","BEAR","WOLF","DEER","HERON","BADGER","OTTER","RAVEN","MOOSE","LYNX","MARTEN",
	"FALCON","TROUT","FINCH","RANGER","SCOUT","PILOT","HIKER","MEDIC","TINKER","CAMPER","LOOKOUT","DRIVER"]
const NAMES=576
const ROUTES=["","radio","truck"]
const HOW=["LOST","RADIO","TRUCK"]
const TOP=10
const TIMEOUT=10.
# Every line fits one row of large text, which is 51 letters.
const SAID={"CLOSED":"THIS DAY IS OVER. PLAY TODAY'S MAP.","SLOW DOWN":"TOO MANY REQUESTS. WAIT A MINUTE.",
	"NO START STAMP":"THIS RUN CANNOT BE POSTED","BAD RESULT":"THE BOARD DID NOT ACCEPT THIS RUN"}
const AWAY="CANNOT REACH THE BOARD. YOU CAN STILL PLAY."

var g
var off=false        # Tests play without a service.
var name_id=0
var best={}          # The best finished try that can still be posted, and the name it went out with.
var date=""          # The day on screen.
var rows=[]          # [rank, name, route, seconds, kills, is it me]
var mine=[]
var total=0
var escaped=0
var open=true
var note=""
var waiting=false
var asked=0

func setup(game):
	g=game
	name_id=absi(("name "+g.player_token).hash())%NAMES
	var config=ConfigFile.new()
	if config.load(Vault.root+"board.cfg")!=OK: return
	var n=config.get_value("board","name",name_id)
	if n is int and n>=0 and n<NAMES: name_id=n
	var run=config.get_value("board","best",{})
	if valid(run): best=run

func store():
	var config=ConfigFile.new()
	config.set_value("board","name",name_id)
	config.set_value("board","best",best)
	return config.save(Vault.root+"board.cfg")==OK

static func valid(run):
	if not run is Dictionary or not Daily.valid(run.get("date")) or not run.get("ticket") is String: return false
	for k in ["route","time","kills","sent"]:
		if not run.get(k) is int: return false
	return run.route>=0 and run.route<=2 and run.time>0 and run.kills>=0

static func called(n):
	return FIRST[n/24]+" "+SECOND[n%24]

# ---- The run ----

# The stamp proves when a run began. It says nothing about who asked for it.
func start(s):
	if off: return
	ask(s.daily+"/start",true,"",func(code,said):
		if code==200 and said.get("ticket") is String and said.ticket.length()<=64: s.ticket=said.ticket)

func finished(s,p):
	var day=Daily.of(s)
	if day=="": return
	var run={"date":day,"route":maxi(0,ROUTES.find(Records.ROUTES.get(s.result,""))),"time":maxi(1,int(s.time)),"kills":p.kills,"ticket":s.get("ticket",""),"sent":-1}
	# Keep the better try, and never swap one that can be posted for one that cannot.
	if best.get("date","")==day and best.ticket!="":
		if run.ticket=="" or not Records.beats([run.route>0,run.time],[0,best.route>0,best.time]): return
	best=run
	store()

# ---- The page ----

func has_result():
	return best.get("date","")==date

func can_post():
	return has_result() and open and best.ticket!="" and best.sent!=name_id and not waiting

func items():
	var all=[]
	if open: all.append("TRY AGAIN" if g.records.days.has(date) else "PLAY")
	if has_result(): all.append("POST MY RESULT" if best.sent<0 else ("POSTED" if best.sent==name_id else "UPDATE MY NAME"))
	return all+["YESTERDAY" if date==Daily.today() else "TODAY","NAME: "+called(name_id),"BACK"]

func hint():
	var on=items()[clampi(g.selected,0,items().size()-1)]
	if on.begins_with("NAME"): return "LEFT RIGHT CHANGES YOUR NAME, ENTER SHUFFLES IT"
	if note!="": return note
	if waiting: return "READING THE BOARD"
	if has_result() and open:
		if best.ticket=="": return "STARTED OFFLINE, SO THIS RUN CANNOT BE POSTED"
		if best.sent<0: return "EVERYONE WILL SEE THIS NAME, TIME AND KILL COUNT"
	if total==0: return "NOBODY HAS POSTED YET. BE THE FIRST." if open else "NOBODY POSTED THAT DAY"
	return ""

func show_day(day):
	date=day
	rows=[]
	mine=[]
	total=0
	escaped=0
	open=day==Daily.today() or day==Daily.of(g.state)
	note=""
	read_board()

func press(i):
	var item=items()[i]
	match item:
		"PLAY","TRY AGAIN": g.play_daily(date)
		"POST MY RESULT","UPDATE MY NAME": post()
		"YESTERDAY": show_day(Daily.before(Daily.today()))
		"TODAY": show_day(Daily.today())
		"BACK": g.back()
		_: if item.begins_with("NAME"): rename(randi_range(1,NAMES-1))
	# A button may have come or gone, so stay on the one that was pressed.
	if g.screen=="board" and item in ["YESTERDAY","TODAY"]: g.selected=items().find("TODAY" if item=="YESTERDAY" else "YESTERDAY")

func rename(step):
	name_id=posmod(name_id+step,NAMES)
	store()

# ---- The service ----

func secret(day):
	return ("skydive daily %s %s"%[day,g.player_token]).sha256_text()

func read_board():
	if off: return
	waiting=true
	asked+=1
	ask("%s?me=%s"%[date,secret(date).sha256_text()],false,"",take.bind(asked,-1))

func post():
	if off or not can_post(): return
	waiting=true
	note=""
	asked+=1
	ask(date,true,JSON.stringify({"key":secret(date),"ticket":best.ticket,"name":name_id,"route":best.route,"time":best.time,"kills":best.kills}),take.bind(asked,name_id))

# Answers to an earlier page are ignored, apart from the fact that a post arrived.
func take(code,said,turn,sent):
	if sent>=0 and code==200 and said.get("date")==best.get("date"):
		best.sent=sent
		store()
	if turn!=asked: return
	waiting=false
	if code!=200:
		note=SAID.get(said.get("error"),AWAY)
		if said.get("error")=="CLOSED": open=false
		return
	if said.get("date")!=date or not said.get("top") is Array:
		note=AWAY
		return
	rows=said.top.map(clean).filter(func(r):return not r.is_empty()).slice(0,TOP)
	mine=clean(said.get("mine"))
	total=number(said.get("total"))
	escaped=number(said.get("escaped"))
	open=said.get("open")==true
	note=""
	if sent>=0: note="POSTED. YOU ARE NUMBER %d OF %d."%[mine[0],total] if not mine.is_empty() else "THE BOARD IS FULL TODAY"

static func number(n):
	return clampi(int(n),0,999999) if n is float or n is int else 0

static func clean(row):
	if not row is Array or row.size()!=6 or row.any(func(n):return not (n is float or n is int)): return []
	var r=row.map(number)
	return r if r[1]<NAMES and r[2]<=2 else []

func ask(path,sending,body,done):
	var line=HTTPRequest.new()
	line.timeout=TIMEOUT
	line.body_size_limit=32768
	add_child(line)
	line.request_completed.connect(func(result,code,_headers,data):
		line.queue_free()
		var said=JSON.parse_string(data.get_string_from_utf8()) if result==HTTPRequest.RESULT_SUCCESS and not data.is_empty() else null
		done.call(code if said is Dictionary else 0,said if said is Dictionary else {}))
	# Plain text keeps browsers from asking the service for permission first.
	var error=line.request("http"+g.relay.trim_prefix("ws")+"/api/daily/"+path,["Content-Type: text/plain"] if sending else [],HTTPClient.METHOD_POST if sending else HTTPClient.METHOD_GET,body)
	if error!=OK:
		line.queue_free()
		done.call_deferred(0,{})
