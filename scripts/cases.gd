extends RefCounted
# Camps get hit when nobody is watching. The squad can work out who did it and
# why, then tell the victim or be paid to keep quiet. The host runs everything
# and the open case travels in the world state.
const F=preload("res://scripts/forest.gd")
const Standing=preload("res://scripts/standing.gd")
const Contracts=preload("res://scripts/contracts.gd")
const Settlement=preload("res://scripts/settlement.gd")
enum {CASING,TRACKS,MOTIVE}
enum {SHORT,HUNGRY,ALLIES,GREED}
const FIRST=130.
const LASTS=270.
const UNSEEN=430.   # Off screen from above. Up close in first person, trees and fog hide most of it.
const TOLD=8
const SNITCH=-10
const HUSH=10
const HUSH_SCRAP=6
const TITLES=["WARDENS","GROWERS","RAIDERS"]
const LEFT=["BLUE WARDEN SHELL CASINGS","A GROWER SEED POUCH","RED RAIDER WAR PAINT"]
const GOODS=["WOOD","STONE","SCRAP"]

static func init(s):
	s.merge({"case":{},"case_at":FIRST,"case_id":0,"case_last":[-1,-1],"strikes":[]})

# A guest may be connected to a host that has no cases.
static func of(s):
	return s.get("case",{})

static func found(case,type):
	return case.clues.any(func(c):return c[1]==type and c[2])

static func who(case):
	return found(case,CASING) or found(case,TRACKS)

static func solved(case):
	return who(case) and found(case,MOTIVE)

static func reason(case):
	match int(case.why):
		SHORT: return "LOW ON "+GOODS[case.what]
		HUNGRY: return "SHORT OF FOOD"
		ALLIES: return "YOU ARE TOO CLOSE"
	return "PLAIN GREED"

static func unseen(r,k):
	var at=r.map.pos(r.state.camps[k].at)
	return not r.state.players.values().any(func(p):return p.pos.distance_to(at)<UNSEEN)

# Every motive is true of the district at that moment.
static func motives(s):
	var all=[]
	for by in 3:
		for victim in 3:
			if by==victim or s.camps[victim].stage<1: continue
			# Someone must be willing to hear what the squad learns.
			if Standing.hostile(s,by) and Standing.hostile(s,victim): continue
			for m in 3:
				if s.camps[victim].stock[m]-s.camps[by].stock[m]>=4: all.append([by,victim,SHORT,m])
			if victim==1 and s.food>=6: all.append([by,victim,HUNGRY,0])
			if Standing.of(s,victim)>=Standing.FRIENDLY and Standing.of(s,by)<0: all.append([by,victim,ALLIES,0])
			if by==2: all.append([by,victim,GREED,0])
	return all

static func open(r):
	var s=r.state
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([s.seed,s.case_id,"case"])
	var all=motives(s)
	var fresh=all.filter(func(m):return m[0]!=s.case_last[0] and m[2]!=s.case_last[1])
	if not fresh.is_empty(): all=fresh
	all=all.filter(func(m):return unseen(r,m[1]))
	if all.is_empty(): return false
	var pick=all[rng.randi_range(0,all.size()-1)]
	var spots=ground(r,pick[1])
	if spots.size()<3: return false
	var clues=[]
	for type in 3:
		var spot=spots.pop_at(rng.randi_range(0,spots.size()-1))
		# Keep the clues apart, so finding one does not hand over the rest.
		var apart=spots.filter(func(c):return c.distance_squared_to(spot)>=9)
		if apart.size()>=3: spots=apart
		clues.append([spot,type,false])
	s.case_id+=1
	s.case_last=[pick[0],pick[2]]
	s.case={"by":pick[0],"victim":pick[1],"why":pick[2],"what":pick[3],"clues":clues,"until":s.time+LASTS}
	strike(r,pick[0],pick[1],pick[2],pick[3])
	r.Beacon.announce(r,TITLES[pick[1]]+" CAMP WAS HIT / BY WHOM?")
	return true

# Open tiles a short walk from the cabin that can be reached on foot.
static func ground(r,k):
	var s=r.state
	var at=s.camps[k].at
	var spots=[]
	for x in range(-6,7):
		for y in range(-6,7):
			var c=at+Vector2i(x,y)
			if Vector2(x,y).length()<3.2 or Vector2(x,y).length()>6.5: continue
			if not r.map.terrain.has(c) or not r.map.open(r.map.pos(c)) or not Settlement.clear_site(r,c): continue
			if r.map.graph.get_point_path(r.map.cell(r.SPAWN),c).is_empty(): continue
			spots.append(c)
	return spots

# The damage is real. The attacker keeps what it takes, and the victim rebuilds.
static func strike(r,by,victim,why,what):
	var s=r.state
	var camp=s.camps[victim]
	if why==HUNGRY: s.food-=mini(5,s.food)
	else:
		for m in ([what] if why==SHORT else [0,1,2]):
			var taken=mini(6 if why==SHORT else 3,camp.stock[m])
			camp.stock[m]-=taken
			s.camps[by].stock[m]+=taken
	var broken=0
	for i in range(camp.layout.size()-1,0,-1):
		var c=camp.at+camp.layout[i]
		if broken==(2 if why==ALLIES else 1): break
		if not Settlement.own(s,c,victim): continue
		r.structure(c,-1)
		broken+=1
	Settlement.recount(r,victim)

static func near(r,p):
	var case=r.state.case
	if case.is_empty(): return -1
	for i in case.clues.size():
		if not case.clues[i][2] and p.pos.distance_to(r.map.pos(case.clues[i][0]))<=34.: return i
	return -1

static func examine(r,p,i):
	var case=r.state.case
	var clue=case.clues[i]
	clue[2]=true
	var text=LEFT[case.by]
	if clue[1]==TRACKS: text="TRACKS LEAD TO THE "+TITLES[case.by]
	if clue[1]==MOTIVE: text=["%s STORES RAIDED"%GOODS[case.what],"THE FOOD STORE WAS EMPTIED","A NOTE: PICK BETTER FRIENDS","EVERYTHING LOOSE WAS TAKEN"][case.why]
	r.Gear.xp(p,4)
	r.cue("click",p.pos)
	r.Beacon.announce(r,text)
	if solved(case): r.ecology.news(r,"CASE SOLVED: %s HIT THE %s"%[TITLES[case.by],TITLES[case.victim]])

# What a member of faction k would hear from the squad: 1 the truth, 2 an offer
# to keep quiet, 0 nothing.
static func ear(s,k):
	var case=of(s)
	if case.is_empty() or not solved(case): return 0
	return 1 if k==case.victim else (2 if k==case.by else 0)

static func talk(r,p,k):
	var s=r.state
	var side=ear(s,k)
	if side==0: return false
	var case=s.case
	# Close it first. Pay and trust announce things of their own.
	close(s)
	for a in s.players.values(): r.Gear.xp(a,10)
	if side==1:
		r.message(p,"YOU TOLD THE "+TITLES[case.victim])
		Contracts.pay(r,case.victim)
		Standing.change(r,case.victim,TOLD)
		Standing.change(r,case.by,SNITCH)
		s.strikes.append([case.victim,case.by,s.time+30.])
	else:
		for a in s.players.values(): a.bag[0]+=HUSH_SCRAP
		r.message(p,"+%d SCRAP / YOU SAW NOTHING"%HUSH_SCRAP)
		Standing.change(r,case.by,HUSH)
		blame(r,case)
	return true

# Nobody told them, so they guess, and there is only one other camp to accuse.
static func blame(r,case):
	r.state.strikes.append([case.victim,3-case.victim-case.by,r.state.time+30.])

static func close(s):
	s.case={}
	s.case_at=s.time+150.+float(posmod(hash([s.seed,s.case_id]),50))

static func update(r):
	var s=r.state
	for i in range(s.strikes.size()-1,-1,-1):
		var plan=s.strikes[i]
		if s.time<plan[2] or s.camps[plan[1]].stage<1 or not unseen(r,plan[1]): continue
		s.strikes.remove_at(i)
		strike(r,plan[0],plan[1],GREED,0)
		r.ecology.news(r,"%s HIT BACK AT THE %s"%[TITLES[plan[0]],TITLES[plan[1]]])
	if not s.case.is_empty():
		if s.time>=s.case.until:
			var case=s.case
			close(s)
			r.ecology.news(r,"TRAIL GONE COLD / %s ARE GUESSING"%TITLES[case.victim])
			blame(r,case)
	elif s.time>=s.case_at and s.hold<0 and s.event.is_empty():
		if not open(r): s.case_at=s.time+4.
