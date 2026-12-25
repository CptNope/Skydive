extends SceneTree
# Local headless regression. Only this process's temporary save is used.
const Run=preload("res://scripts/run.gd")
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Sprites=preload("res://scripts/sprites.gd")
var errors=0

func check(value,note):
	if not value:
		errors+=1
		push_error(note)

# E takes whole bags, but only once nothing else is asking for it.
func with_e():
	var run=Run.new(47310)
	run.join(1)
	var s=run.state
	var p=s.players[1]
	s.life.clear()
	run.ecology.minds.clear()
	run.ecology.population=9999.
	run.timer=9999.
	s.loot.clear()
	for i in 3: s.drops[900+i]=[p.pos+Vector2(10*i,0),3,Salvage.roll(s.seed,i+1,3,1),0.]
	s.drops[950]=[p.pos+Vector2(60,0),3,Salvage.roll(s.seed,9,3,1),0.]
	s.loot[run.map.cell(p.pos)]=2
	var kits=p.kits
	run.controls[1]=[Vector2.ZERO,Vector2.RIGHT,8]
	run.tick(.01)
	check(p.kits==kits+1 and s.drops.size()==4,"A bag got in the way of a medkit")
	var total=p.total
	run.tick(.01)
	check(s.drops.size()==3 and not s.drops.has(900) and p.total>total,"E did not take the nearest bag")
	for i in 5: run.tick(.01)
	check(s.drops.keys()==[950],"Holding E did not sweep up the rest, or reached too far")

func _initialize():
	with_e()
	var run=Run.new(47310)
	run.join(1)
	var s=run.state
	var hero=s.players[1]
	var pos=hero.pos
	var cell=run.map.cell(pos)
	s.loot[cell]=0
	var npc=run.ecology.add(run,2,pos)
	var npc_id=run.ecology.next_id
	check(npc.kit==Salvage.roll(s.seed,-npc_id,2,1),"Gear should be deterministic per actor")
	for source in 7:
		var examples=[]
		for n in 10:
			var kit=Salvage.roll(s.seed,n+1,source,7)
			var parts=Salvage.worn(kit)
			check(kit.size()>=12 and kit.size()<=30 and kit.size()%6==0,"Invalid loadout size")
			check(Gear.slot(Salvage.item(kit,0))==0 and not parts[0].is_empty(),"Missing weapon or chest")
			check(not examples.has(kit),"Unexpected repeated outfit")
			examples.append(kit)
	var store=run.bags[0]
	var old_total=hero.total
	run.ecology.hit(run,npc_id,100,hero)
	check(hero.total==old_total,"Raider granted a second gun on death")
	check(s.drops[-npc_id][2]==npc.kit,"NPC drop changed the roll")
	for k in [0,1]:
		var civilian=run.ecology.add(run,k,pos)
		var id=run.ecology.next_id
		run.ecology.hit(run,id,100)
		check(s.drops[-id][2]==civilian.kit,"NPC lost gear on environmental death")
	for k in [3,4,5]:
		var wild=run.ecology.add(run,k,pos)
		var id=run.ecology.next_id
		run.ecology.hit(run,id,100)
		check(not wild.has("kit") and not s.drops.has(-id),"Non-humanoid generated equipment")
	for k in 3:
		run.undead(pos,k)
		var z=s.mobs[run.serial]
		if k==0:
			z.burn=.5
			z.hp=.001
			run.mob_tick(run.serial,z,.1)
		else: run.zap(run.serial,99,null)
		check(s.drops[run.serial][2]==z.kit,"Infected gear changed on death")
	check(s.drops.size()==6 and s.loot[cell]==0,"Overlapping drops or a fuse were overwritten")
	print("Checked 70 loadouts, NPC deaths, burn, wildlife and overlapping drops")
	var painter=Sprites.new()
	painter.setup()
	for source in 6:
		var infected=source>=3
		var kit=Salvage.roll(s.seed,37,source,10)
		var atlas=painter.resident(source%3,37,infected,kit)
		check(atlas==painter.resident(source%3,37,infected,kit.duplicate()),"Repeated kit missed actor cache")
		var altered=kit.duplicate()
		altered[0]=(kit[0]+1)%8
		var other=painter.resident(source%3,37,infected,altered)
		check(atlas.get_image().get_data()!=other.get_image().get_data(),"Weapon change invisible")
		altered=kit.duplicate()
		altered[6]=8+(kit[6]-8+1)%3
		other=painter.resident(source%3,37,infected,altered)
		check(atlas.get_image().get_data()!=other.get_image().get_data(),"Chest change invisible")
	print("Checked equipment pixels and texture caching across six actor types")

	var id=-npc_id
	var original=s.drops[id][2].duplicate()
	var weapon=Salvage.item(original,0)
	var chest=Salvage.item(original,1)
	var copies=store.stacks.get(weapon,0)
	hero.pos+=Vector2(70,0)
	check(not Salvage.collect(run,1,id,0,original),"Remote loot accepted")
	hero.pos=pos
	hero.hp=0
	check(not Salvage.collect(run,1,id,-1,original),"Downed pickup accepted")
	hero.hp=100
	check(not Salvage.collect(run,1,id,999,original),"Invalid item index")
	check(Salvage.collect(run,1,id,0,original),"Weapon pickup failed")
	check(store.stacks.get(weapon,0)==copies+1,"Exact weapon missing in storage")
	check(not Salvage.collect(run,1,id,0,original),"Stale index accepted")
	var rest=s.drops[id][2].duplicate()
	check(Salvage.item(rest,0)==chest,"Remaining gear shifted incorrectly")
	run.undead(pos,1)
	var path="user://drop-check-%d-%d.tmp"%[OS.get_process_id(),Time.get_ticks_usec()]
	var resumed=Run.new(7)
	check(run.save_run(path) and resumed.read_run(path),"Unable to restore solo state")
	check(resumed.state.drops==s.drops and resumed.state.mobs[run.serial].kit==s.mobs[run.serial].kit,"Gear changed after save/load")
	check(Salvage.collect(resumed,1,id,-1,rest),"Could not empty saved bag")
	check(resumed.state.players[1].worn[0]==chest,"Exact chest piece was not equipped")
	check(not resumed.state.drops.has(id) and not Salvage.collect(resumed,1,id,-1,rest),"Double pickup")
	s.erase("drops")
	for a in s.life.values()+s.mobs.values(): a.erase("kit")
	check(run.save_run(path) and resumed.read_run(path),"Legacy save load")
	Run.Vault.erase(path)
	check(resumed.state.drops.is_empty() and resumed.state.mobs[run.serial].has("kit") and resumed.state.life[1].has("kit"),"Missing legacy defaults")
	print("Checked individual pickup, storage, range, stale requests, partial saves and migration")

	run=resumed
	s=run.state
	for player in range(2,5): run.join(player)
	for n in 500:
		run.undead(pos+Vector2(n%23,n%41),n%3)
		run.zap(run.serial,200,null)
	for n in 50: run.spawn()
	var view=Salvage.snapshot(s)
	check(s.drops.size()==500 and view.drops.size()<=128,"Network view discarded or leaked distant drops")
	check(var_to_bytes(view).size()<131072,"Snapshot too large")
	var key=view.drops.keys()[0]
	var contents=view.drops[key][2]
	check(Salvage.collect(run,1,key,-1,contents),"Host pickup failed")
	check(not Salvage.collect(run,2,key,-1,contents),"Second survivor was credited for the same bag")
	print("Checked 500 bags and four players. Snapshot bytes ",var_to_bytes(view).size(),". Failures ",errors)
	var defense=Run.new(47310)
	defense.join(1)
	var world=defense.state
	world.builds[cell]=[4,24]
	defense.Beacon.start(defense,world.players[1])
	for wave in 3: defense.Beacon.wave(defense)
	var boss=world.event.boss
	var kit=world.mobs[boss].kit.duplicate()
	check(kit.size()==24 and kit[4]>=3,"Cinderhorn loadout")
	defense.zap(boss,1000,world.players[1])
	defense.Beacon.update(defense)
	check(world.wins==1 and world.drops[boss][2]==kit,"Boss gear lost on beacon success")
	print("Checked Cinderhorn and beacon reward. Total failures ",errors)
	quit(1 if errors else 0)
