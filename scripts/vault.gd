extends RefCounted
# Solo saves on disk. A write goes to a side file, is read back and only then
# replaces the slot, so an interrupted save cannot cost the player a run.
#
# Version 2 layout, little endian:
#   "SKYD"  u32 version  u32 head size  u32 body size  sha256(head + body)
#   head    encoded Dictionary shown in the slot list
#   body    encoded Array built by Run.pack(): 14 values, plus a squad for co-op
# A world with a squad is written as version 3, so older games report a newer file
# and leave it alone. Solo runs stay on version 2.
# Version 1 files hold the same Array through FileAccess.store_var().
const Fire=preload("res://scripts/wildfire.gd")
const Water=preload("res://scripts/water.gd")
const Forest=preload("res://scripts/forest.gd")
const MAGIC=0x44594b53
const VERSION=3
const SQUAD=14
const PREFIX=48
const AUTO=0
const SLOTS=3
const NAME_SIZE=18
const TYPES=[TYPE_INT,TYPE_DICTIONARY,TYPE_INT,TYPE_FLOAT,TYPE_INT,TYPE_DICTIONARY,TYPE_DICTIONARY,TYPE_ARRAY,TYPE_DICTIONARY,
	TYPE_DICTIONARY,TYPE_INT,TYPE_FLOAT,TYPE_FLOAT,TYPE_FLOAT]
# Keys every revision has written. Later additions get defaults in Run.unpack().
const STATE={"seed":TYPE_INT,"time":TYPE_FLOAT,"players":TYPE_DICTIONARY,"mobs":TYPE_DICTIONARY,"loot":TYPE_DICTIONARY,"cells":TYPE_INT,
	"hold":TYPE_FLOAT,"result":TYPE_STRING,"kills":TYPE_INT,"life":TYPE_DICTIONARY,"builds":TYPE_DICTIONARY,"build_rev":TYPE_INT,"lost":TYPE_INT,
	"plots":TYPE_DICTIONARY,"version":TYPE_INT,"broken":TYPE_PACKED_BYTE_ARRAY}
const HERO={"pos":TYPE_VECTOR2,"gun":TYPE_ARRAY,"bag":TYPE_ARRAY,"slot":TYPE_INT,"clip":TYPE_INT,"reserve":TYPE_INT,"job":TYPE_INT,"trait":TYPE_INT}
static var root="user://"

# Slot 1 keeps the original filename, so existing saves appear without a move.
static func path(slot):
	if slot==AUTO: return root+"skydive-auto.sav"
	return root+("skydive.sav" if slot==1 else "skydive-%d.sav"%slot)

static func digest(bytes):
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish()

# Timers are reset with whole numbers in places, so int and float are equivalent.
static func fits(value,type):
	return value is int or value is float if type in [TYPE_INT,TYPE_FLOAT] else typeof(value)==type

static func matches(source,rules):
	for key in rules:
		if not fits(source.get(key),rules[key]): return false
	return true

static func valid(data):
	if not data is Array or data.size() not in [SQUAD,SQUAD+1] or data[0]!=1: return false
	for i in TYPES.size():
		if not fits(data[i],TYPES[i]): return false
	var s=data[1]
	if not matches(s,STATE) or s.broken.size()!=Forest.N*Forest.N: return false
	if s.has("water") and not Water.valid(s.water): return false
	if not preload("res://scripts/water_supply.gd").valid(s): return false
	if not preload("res://scripts/irrigation.gd").valid(s): return false
	if not preload("res://scripts/flood.gd").valid(s): return false
	if not preload("res://scripts/fleet.gd").valid(s): return false
	if not preload("res://scripts/wreck.gd").valid(s): return false
	if not Fire.valid(s): return false
	if s.players.size()!=1 or not s.players.get(1) is Dictionary: return false
	if not valid_hero(s.players[1],data[7],data[8]): return false
	if data.size()==SQUAD: return true
	if not data[SQUAD] is Dictionary: return false
	for owner in data[SQUAD]:
		var record=data[SQUAD][owner]
		if not owner is String or not record is Array or record.size()!=3 or not record[0] is Dictionary: return false
		if not record[1] is Array or not record[2] is Dictionary or not valid_hero(record[0],record[1],record[2]): return false
	return true

static func valid_hero(p,order,stacks):
	if not preload("res://scripts/helm.gd").valid(p): return false
	if not matches(p,HERO) or p.gun.size()!=6 or p.bag.size()!=7: return false
	if order.size()!=stacks.size(): return false
	for item in order:
		if not item is Array or item.size()!=6 or not stacks.has(item): return false
	return true

static func describe(s):
	var event=s.get("event",{})
	var p=s.players[1]
	return {"seed":s.seed,"time":s.time,"kills":s.kills,"cells":s.cells,"lost":s.lost,"hold":s.hold,"level":p.get("lv",1),
		"wave":event.get("wave",0) if not event.is_empty() else -1,"boss":event.get("boss",-1)>=0,"truck":s.get("truck",{}).get("run",-1.)}

static func objective(meta):
	if meta.wave>=0: return "CINDERHORN" if meta.boss else "BEACON WAVE %d"%meta.wave
	if meta.get("truck",-1.)>=0.: return "GUARD THE TRUCK" if meta.truck>0. else "GET IN THE TRUCK"
	if meta.hold>0: return "RESCUE IN %dS"%ceili(meta.hold)
	if meta.hold==0: return "GET TO THE RADIO"
	if meta.lost>0: return "REPAIR A FUSE"
	return "RESTORE RADIO" if meta.cells==3 else "FUSES %d/3"%meta.cells

static func clock(seconds):
	var t=int(seconds)
	return "%d:%02d:%02d"%[t/3600,t/60%60,t%60] if t>=3600 else "%02d:%02d"%[t/60,t%60]

static func title(meta):
	return meta.name if meta.name!="" else "DISTRICT %d"%meta.seed

static func stamp(unix):
	var d=Time.get_datetime_dict_from_unix_time(int(unix)+Time.get_time_zone_from_system().bias*60)
	return "%s %d %02d:%02d"%[["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"][d.month-1],d.day,d.hour,d.minute]

static func outcome(status,meta={},data=[]):
	return {"status":status,"meta":meta,"data":data,"source":""}

# Statuses: ok, missing, damaged, newer. With full=false the body of a version 2
# file is hashed and left encoded, which keeps the slot list quick.
static func read(at,full=true):
	if not FileAccess.file_exists(at): return outcome("missing")
	var bytes=FileAccess.get_file_as_bytes(at)
	if bytes.size()<8: return outcome("damaged")
	if bytes.decode_u32(0)!=MAGIC:
		# Version 1 begins with the exact length of the value that follows.
		if bytes.decode_u32(0)!=bytes.size()-4: return outcome("damaged")
		var old=bytes_to_var(bytes.slice(4))
		if not valid(old): return outcome("damaged")
		var meta=describe(old[1])
		meta.merge({"name":"","run":"","slot":0,"saved":int(FileAccess.get_modified_time(at))})
		return outcome("ok",meta,old)
	var version=bytes.decode_u32(4)
	if version>VERSION and version<1000: return outcome("newer")
	if version not in [2,VERSION] or bytes.size()<PREFIX: return outcome("damaged")
	var head=bytes.decode_u32(8)
	var body=bytes.decode_u32(12)
	if bytes.size()!=PREFIX+head+body or digest(bytes.slice(PREFIX))!=bytes.slice(16,PREFIX): return outcome("damaged")
	var info=bytes_to_var(bytes.slice(PREFIX,PREFIX+head))
	if not info is Dictionary: return outcome("damaged")
	if not full: return outcome("ok",info)
	var data=bytes_to_var(bytes.slice(PREFIX+head))
	return outcome("ok",info,data) if valid(data) else outcome("damaged")

# A verified side file is always newer than the slot it was going to replace.
static func recover(at,full=true):
	var first=read(at,full)
	first.source="slot"
	if first.status in ["ok","newer"]: return first
	for suffix in ["tmp","bak"]:
		var next=read(at+"."+suffix,full)
		if next.status=="ok":
			next.source=suffix
			return next
	return first

static func stage(at,data,meta):
	var info=describe(data[1])
	info.squad=data[SQUAD].size() if data.size()>SQUAD else 0
	info.merge(meta,true)
	var head=var_to_bytes(info)
	var body=var_to_bytes(data)
	var payload=head+body
	var file=FileAccess.open(at+".tmp",FileAccess.WRITE)
	if not file: return false
	for number in [MAGIC,VERSION if data.size()>SQUAD else 2,head.size(),body.size()]: file.store_32(number)
	file.store_buffer(digest(payload))
	file.store_buffer(payload)
	file.flush()
	var clean=file.get_error()==OK
	file.close()
	return clean and read(at+".tmp").status=="ok"

# Never let a damaged slot push out the last good backup.
static func rotate(at):
	if read(at,false).status in ["missing","damaged"]: return true
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(at),ProjectSettings.globalize_path(at+".bak"))==OK

static func commit(at):
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(at+".tmp"),ProjectSettings.globalize_path(at))==OK

static func write(at,data,meta={}):
	return valid(data) and stage(at,data,meta) and rotate(at) and commit(at)

static func erase(at):
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(at+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(at+suffix))
