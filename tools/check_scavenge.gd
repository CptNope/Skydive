extends SceneTree
const Run=preload("res://scripts/run.gd")
const Salvage=preload("res://scripts/salvage.gd")
const AI=preload("res://scripts/scavenge.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Forest=preload("res://scripts/forest.gd")
const START=[5,0,0,0,0,1, 8,0,0,0,0,1]
const BETTER=[7,4,3,3,4,19, 9,1,2,5,4,20, 12,2,1,1,3,14, 16,3,3,5,4,13, 19,1,2,0,2,14]
const AT=Forest.BASE+Vector2(64,64)
var errors=0

func check(ok,note):
	if not ok:
		errors+=1
		push_error(note)

func fixture(kind=0):
	var r=Run.new(47310)
	r.join(1)
	r.state.life.clear()
	r.ecology.minds.clear()
	r.ecology.population=100.
	r.ecology.raid=100.
	r.timer=100.
	r.state.players[1].pos=AT+Vector2(-260,0)
	var a=r.ecology.add(r,kind,AT-Vector2(0,112))
	a.kit=PackedByteArray(START)
	r.ecology.minds[r.ecology.next_id].plan=100.
	r.undead(AT,2)
	r.state.mobs[r.serial].kit=PackedByteArray(BETTER)
	r.zap(r.serial,999,null)
	return r

func test_trip(kind):
	var r=fixture(kind)
	var s=r.state
	var id=r.ecology.next_id
	var a=s.life[id]
	var renderer=Sprites.new()
	renderer.setup()
	var sheet=renderer.resident(kind,id,false,a.kit)
	var previous=a.kit
	var changes=0
	var searching=false
	for frame in 230:
		r.tick(.1)
		if a.has("searching"): searching=true
		if frame<19: check(a.kit==PackedByteArray(START),"Grace period")
		if previous!=a.kit:
			var other=renderer.resident(kind,id,false,a.kit)
			check(sheet.get_image().get_data()!=other.get_image().get_data(),"Visible upgrade missing")
			check(a.pos.distance_to(AT)<=AI.REACH,"Remote transfer")
			check(a.has("upgrade") and searching,"Missing search or equip feedback")
			check(a.kit.size()+s.drops[1][2].size()==START.size()+BETTER.size(),"Item count changed")
			previous=a.kit
			sheet=other
			changes+=1
			searching=false
			if changes==5: break
	check(changes==5 and a.kit==PackedByteArray(BETTER),"Did not equip every upgrade for faction "+str(kind))
	check(s.drops[1][2]==PackedByteArray(START),"Old loadout missing")
	check(AI.upgrade(AI.slots(a.kit),s.drops[1][2])==-1,"Downgrade")
	r.ecology.hit(r,id,1000.)
	check(s.drops[-id][2]==PackedByteArray(BETTER),"Upgraded gear lost on death")
	print(Salvage.NAMES[kind]," changed ",changes," pieces and left old items")

func _initialize():
	for kind in 3: test_trip(kind)
	for k in 3:
		for source in 7:
			var valid=source>=3 or (k<2 and source==2) or (k==2 and source<2)
			check(AI.enemy(k,source)==valid,"Faction relations")
	for k in [3,4,5]: check(not AI.enemy(k,4),"Wildlife or sentry eligible")
	var r=fixture()
	var s=r.state
	var id=r.ecology.next_id
	var a=s.life[id]
	var bag=s.drops[1]
	var p=s.players[1]
	p.pos=AT
	s.time=3.
	check(not AI.exchange(r,a,1),"Out of reach")
	a.pos=AT
	bag[1]=1
	check(not AI.exchange(r,a,1),"Allied bag")
	bag[1]=5
	var stale=bag[2].duplicate()
	check(AI.exchange(r,a,1),"First upgrade")
	check(not Salvage.collect(r,1,1,0,stale),"Stale pickup took replacement")
	var next=bag[2].duplicate()
	check(Salvage.collect(r,1,1,1,next),"Player claim")
	check(AI.exchange(r,a,1) and AI.slots(a.kit)[1]==START.slice(6),"NPC took player claim")
	var other=r.ecology.add(r,1,AT)
	other.kit=PackedByteArray(START)
	check(AI.exchange(r,other,1) and AI.slots(other.kit)[2].is_empty(),"Second NPC took same item")
	check(AI.exchange(r,other,1) and not AI.exchange(r,other,1),"Repeated exchange")
	check(Salvage.collect(r,1,1,-1,bag[2]) and not AI.exchange(r,a,1),"Empty bag")
	print("Checked rivals, allied bags, stale rows, two NPCs and a competing player")

	r=fixture()
	s=r.state
	a=s.life[id]
	a.pos=AT
	s.time=3.
	r.tick(.1)
	check(a.has("searching"),"Search never started")
	var path="user://npc-test-%d-%d.tmp"%[OS.get_process_id(),Time.get_ticks_usec()]
	var restored=Run.new(1)
	check(r.save_run(path) and restored.read_run(path),"Mid-search save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for i in 14: restored.tick(.1)
	check(AI.slots(restored.state.life[id].kit)[0]==BETTER.slice(0,6),"Resume search")
	r.undead(AT+Vector2(-30,0),2)
	r.tick(.1)
	check(not a.has("searching") and not r.ecology.minds[id].has("hunt"),"Combat did not interrupt")
	s.mobs.clear()
	s.drops[1].resize(3)
	for i in 45: r.tick(.1)
	check(a.kit!=PackedByteArray(START),"Legacy bag ignored")
	r=fixture()
	s=r.state
	a=s.life[id]
	s.time=3.
	r.tick(.1)
	r.structure(r.map.cell(AT),0)
	for i in 100: r.tick(.1)
	check(a.kit==PackedByteArray(START) and not a.has("searching"),"Looted through wall")
	print("Checked saves, combat interruption, legacy bags and construction. Failures ",errors)
	quit(1 if errors else 0)
