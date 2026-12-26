extends RefCounted
# One district a day, the same for everyone. The day changes at midnight UTC, so
# the date alone decides the seed and nothing has to be fetched.
const Vault=preload("res://scripts/vault.gd")
const MONTHS=["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"]
const LINK="https://cptnope.itch.io/skydive"

static func date_of(unix):
	return Time.get_date_string_from_unix_time(int(unix))

static func today():
	return date_of(Time.get_unix_time_from_system())

static func valid(date):
	if not date is String or RegEx.create_from_string("^20\\d\\d-(0[1-9]|1[0-2])-\\d\\d$").search(date)==null: return false
	var year=int(date.left(4))
	var month=int(date.substr(5,2))
	var last=[31,29 if year%4==0 else 28,31,30,31,30,31,31,30,31,30,31][month-1]
	return int(date.right(2)) in range(1,last+1)

# The date a world belongs to, or "" for an ordinary one.
static func of(s):
	var date=s.get("daily","")
	return date if valid(date) else ""

# Ordinary districts use five digits, so the two never meet.
static func seed_of(date):
	return int(date.replace("-",""))

static func day(date):
	return "%d %s"%[int(date.substr(8,2)),MONTHS[int(date.substr(5,2))-1]]

static func before(date,days=1):
	return date_of(Time.get_unix_time_from_datetime_string(date)-86400*days)

static func left(unix):
	var minutes=int(ceilf((86400-fmod(unix,86400.))/60.))
	return "%dH %02dM"%[minutes/60,minutes%60]

static func count(n,word):
	return "%d %s%s"%[n,word,"" if n==1 else "s"]

# Plain words that read well in any chat.
static func share(s,p,won,how,date=""):
	var time=Vault.clock(s.time)
	var jobs=0
	for n in s.get("jobs_done",[0,0,0]): jobs+=n
	var facts=[count(p.kills,"kill")] if p.kills>0 else []
	if jobs>0: facts.append(count(jobs,"job"))
	if s.get("wins",0)>0: facts.append("beat Cinderhorn" if s.wins==1 else "beat Cinderhorn %d times"%s.wins)
	var head="Skydive daily, %s"%day(date).capitalize() if date!="" else "Skydive"
	var line=("Escaped by %s in %s"%[how,time] if won else "Survived %s"%time)
	return "%s: %s\n%s"%[head,", ".join([line]+facts),LINK]
