extends RefCounted
# How a run went, and each player's own bests. Kept beside their saves, like the
# settings, and never sent to anyone.
const Vault=preload("res://scripts/vault.gd")
const Gear=preload("res://scripts/gear.gd")
const ROUTES={"EXTRACTED":"radio","DROVE OUT":"truck"}
const HOW={"EXTRACTED":"RESCUED BY RADIO","DROVE OUT":"ESCAPED BY TRUCK"}
const COUNTS=["runs","radio","truck"]
const MOST=["kills","jobs","bosses","level","longest"]
const FASTEST=["radio_time","truck_time"]
const Daily=preload("res://scripts/daily.gd")
const DAYS=60
const REMEMBER=40     # Finished runs, so reloading an old save does not count twice.

var best={}
var days={}           # Date to [tries, escaped, seconds] for the best try that day.
var finished={}       # Run ID to whether it ended in an escape.

func _init():
	for k in COUNTS+MOST+FASTEST: best[k]=0
	var config=ConfigFile.new()
	if config.load(Vault.root+"records.cfg")!=OK: return
	for k in best:
		var v=config.get_value("best",k,0)
		if v is int and v>=0 and v<10000000: best[k]=v
	var kept=config.get_value("daily","days",{})
	if kept is Dictionary and kept.size()<=DAYS:
		for date in kept:
			var row=kept[date]
			if Daily.valid(date) and row is Array and row.size()==3 and row[0] is int and row[0]>0 and row[1] is bool and row[2] is int and row[2]>=0: days[date]=row
	var past=config.get_value("best","finished",{})
	if not past is Dictionary or past.size()>REMEMBER: return
	for id in past:
		if id is String and past[id] is bool: finished[id]=past[id]

func store():
	var config=ConfigFile.new()
	for k in best: config.set_value("best",k,best[k])
	config.set_value("best","finished",finished)
	config.set_value("daily","days",days)
	return config.save(Vault.root+"records.cfg")==OK

func escapes():
	return best.radio+best.truck

static func tally(s,p):
	return {"kills":p.kills,"jobs":s.get("jobs_done",[0,0,0]).reduce(func(a,b):return a+b,0),"bosses":s.get("wins",0),"level":p.get("lv",1),"longest":int(s.time)}

# Everything the last screen says. Nothing is saved here.
func report(s,p):
	var now=tally(s,p)
	var route=ROUTES.get(s.result,"")
	var rows=[]
	var note=""
	var fresh=false
	if route!="":
		var old=best[route+"_time"]
		fresh=old==0 or now.longest<old
		note="FIRST ESCAPE" if escapes()==0 else ("NEW BEST" if fresh else "BEST "+Vault.clock(old))
	elif best.runs>0:
		fresh=now.longest>best.longest
		note="LONGEST YET" if fresh else "LONGEST "+Vault.clock(best.longest)
	var date=Daily.of(s)
	if date!="":
		var day=days.get(date,[])
		fresh=not day.is_empty() and beats([route!="",now.longest],day)
		note="FIRST TRY" if day.is_empty() else ("BEST TODAY" if fresh else ("ESCAPED " if day[1] else "TODAY ")+Vault.clock(day[2]))
	rows.append(["TIME",Vault.clock(s.time),note,fresh])
	for row in [["KILLS","kills"],["JOBS","jobs"],["CINDERHORN","bosses"],["LEVEL","level"]]:
		fresh=best.runs>0 and now[row[1]]>best[row[1]]
		rows.append([row[0],str(now[row[1]]),"NEW BEST" if fresh else ("BEST %d"%best[row[1]] if best[row[1]]>0 else ""),fresh])
	rows.append(["GUN",Gear.TIERS[p.gun[4]]+" "+Gear.title(p.gun),"",false])
	if s.players.size()>1:
		var mates=s.players.values()
		mates.sort_custom(func(a,b):return a.slot<b.slot)
		rows.append(["SQUAD KILLS","  ".join(mates.map(func(a):return "P%d %d"%[a.slot+1,a.kills])),"",false])
	return {"how":HOW.get(s.result,"NOBODY MADE IT OUT"),"won":route!="","rows":rows,"career":"","share":Daily.share(s,p,route!="",route,date)}

# An escape beats any loss. Then the faster escape, or the longer loss, wins.
static func beats(now,day):
	if now[0]!=day[1]: return now[0]
	return now[1]<day[2] if now[0] else now[1]>day[2]

# Days in a row up to today. A day that is not over yet does not break it.
func streak(today):
	var date=today if days.has(today) else Daily.before(today)
	var count=0
	while days.has(date):
		count+=1
		date=Daily.before(date)
	return count

func daily_note(today):
	if not days.has(today): return "NOT PLAYED YET"
	return ("ESCAPED " if days[today][1] else "BEST ")+Vault.clock(days[today][2])

# Compare first, then remember. A run counts once, however often it is reloaded,
# but going back and escaping after all still counts as an escape.
func finish(s,p,id):
	var said=report(s,p)
	var now=tally(s,p)
	var route=ROUTES.get(s.result,"")
	var date=Daily.of(s)
	if date!="":
		var mine=[route!="",now.longest]
		var day=days.get(date,[0,false,0])
		if day[0]==0 or beats(mine,day): day=[day[0],mine[0],mine[1]]
		if not finished.has(id): day[0]+=1
		days[date]=day
		while days.size()>DAYS: days.erase(days.keys().min())
	if not finished.has(id): best.runs+=1
	if route!="" and not finished.get(id,false): best[route]+=1
	var escaped=route!="" or finished.get(id,false)
	finished.erase(id)
	finished[id]=escaped
	while finished.size()>REMEMBER: finished.erase(finished.keys()[0])
	for k in MOST: best[k]=maxi(best[k],now[k])
	if route!="":
		var old=best[route+"_time"]
		best[route+"_time"]=maxi(1,now.longest) if old==0 else mini(old,maxi(1,now.longest))
	said.career="RUN %d   ESCAPES %d"%[best.runs,escapes()]
	if best.radio>0 and best.truck>0: said.career+="   RADIO %d   TRUCK %d"%[best.radio,best.truck]
	if days.has(date): said.career="TRY %d   STREAK %s"%[days[date][0],Daily.count(streak(date),"DAY").to_upper()]
	store()
	return said

# Two short lines for the title screen, once there is something to say.
func summary():
	if best.runs==0: return []
	var lines=["%d %s   %d %s"%[best.runs,"RUN" if best.runs==1 else "RUNS",escapes(),"ESCAPE" if escapes()==1 else "ESCAPES"]]
	var times=FASTEST.map(func(k):return best[k]).filter(func(t):return t>0)
	lines.append("FASTEST "+Vault.clock(times.min()) if not times.is_empty() else "LONGEST "+Vault.clock(best.longest))
	return lines
