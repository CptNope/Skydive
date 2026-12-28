extends "res://tools/check_irrigation.gd"
const Fleet=R.Life.Fleet
const SHORE=Vector2i(19,21)
const STRAND=Vector2i(24,21)
func inundate(r,raft=false):
	var camp=district(r,false)
	var s=r.state
	camp.stock=Vector3i(3,2,0) if raft else Vector3i(6,2,2)
	W.ensure(s)
	for x in range(20,27):
		for y in range(18,25):
			s.water.depth[W.index(Vector2i(x,y))]=22
	s.life.values()[0].pos=r.map.pos(SHORE)
	s.life.values()[2].pos=r.map.pos(STRAND)
	s.loot[Vector2i(25,19)]=2
	s.drops[100]=[r.map.pos(Vector2i(25,23)),0,PackedByteArray([0,2,1,6,4,1]),999.]
	r.Flood.alarm(r,0,STRAND)
	return camp

func currents():
	var r=R.new(47310,false)
	r.join(1)
	var camp=district(r,false)
	var s=r.state
	W.ensure(s)
	var c=SHORE
	var at=r.map.pos(c)
	s.players[1].pos=at
	var npc=s.life.values()[0]
	npc.pos=at
	var deer=r.ecology.add(r,3,at)
	r.undead(at,0)
	var zombie=s.mobs.values()[0]
	s.drops[12]=[at,0,PackedByteArray([0,2,1,6,4,1]),999.]
	s.loot[c]=0
	s.time=.25
	s.water.depth[W.index(c)]=20
	R.Current.advance(r,.1)
	check(s.players[1].pos==at and s.loot.has(c),"Still water moved an actor or fuse")
	s.water.flow[W.index(c)]=2
	R.Current.advance(r,.1)
	for a in [npc,deer,zombie,s.players[1]]:
		check(a.pos.x>at.x,"Unmoved actor")
	check(s.drops[12][0].x>at.x and s.loot.get(c+Vector2i.RIGHT)==0 and s.loot.size()==1,"Lost loot")
	r.structure(c+Vector2i.RIGHT,7)
	check(r.map.cell(R.Current.drift(r,at,.6))==c,"Current crossed a bank")
	var wall=Vector2i(25,20)
	r.structure(wall,0)
	var wave={"dir":Vector2i.RIGHT,"reach":1,"power":23}
	s.water.depth[W.index(wall-Vector2i(2,0))]=50
	R.Flood.surge(r,wall-Vector2i.RIGHT,wave)
	check(not s.builds.has(wall) and s.recovery.has(wall),"Timber surge damage")
	r.structure(wall,1)
	wave.reach=1
	R.Flood.surge(r,wall-Vector2i.RIGHT,wave)
	check(s.builds[wall][1]>0 and s.builds[wall][1]<72,"Stone should resist the first impact")
	var hut=Vector2i(26,17)
	r.map.prop(hut,"hut")
	R.Current.impact(r,hut,26)
	check(not r.map.objects.has(hut) and s.recovery.has(hut),"Cabin did not collapse")
	check(R.Vault.valid(r.pack()),"Damage cannot save")

func rescue(raft,player):
	var r=R.new(47310,false)
	r.join(1)
	var camp=inundate(r,raft)
	var s=r.state
	var victim=s.life.values()[2]
	if player:
		victim.pos=r.map.pos(camp.at)
		victim=s.players[1]
		victim.pos=r.map.pos(STRAND)
		victim.adrift=0.
	var saved=false
	var cargo=false
	var made=false
	# Hold depth steady here to isolate construction and payload accounting.
	for step in 410:
		s.time+=.1
		r.ecology.update(r,.1)
		if not camp.has("craft"): continue
		var boat=camp.craft
		if boat.has("crate"): cargo=true
		if boat.get("built",false) and not made:
			made=true
			check(boat.kind==int(not raft) and camp.stock.x==0 and camp.stock.z==0,"Wrong craft or unpaid bill")
		if victim.has("aboard") and not saved:
			var copy=R.new(1)
			check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Boat save")
			check(copy.state.camps==s.camps and copy.state.life==s.life,"Crew or boat lost")
			copy.state.camps[0].craft.trip.route=[Vector2i(-1,9)]
			check(not R.Vault.valid(copy.pack()),"Off-map boat route accepted")
			saved=true
		if boat.get("recovered",0)>=2: break
	check(made and saved and camp.guard.saved>0 and not victim.has("aboard"),"Rescue incomplete")
	check(cargo and camp.get("craft",{}).get("recovered",0)==2,"Supplies never landed")
	check(s.loot.values().count(2)==1 and not W.wet(s,s.loot.find_key(2)),"Medkit duplicate or missing")
	check(not W.wet(s,r.map.cell(s.drops[100][0])) and s.drops[100][2]==PackedByteArray([0,2,1,6,4,1]),"Gear changed or lost")
	print("Raft" if raft else "Boat"," saved ",camp.guard.saved," recovered ",camp.get("craft",{}).get("recovered",0))

func high_water():
	var r=R.new(47310,false)
	r.join(1)
	var camp=inundate(r)
	var s=r.state
	var person=s.life.values()[2]
	var origin=person.pos
	r.structure(Vector2i(25,21),6)
	s.water.springs[Vector2i(25,21)]=2
	var drifted=false
	var boarded=false
	for i in 230:
		r.tick(.1)
		if person.has("aboard"): boarded=true
		elif not boarded and origin.distance_to(person.pos)>40.: drifted=true
		if camp.guard.saved>0: break
	check(drifted and boarded and camp.guard.saved>0,"Moving-water rescue failed")
	check(not person.has("aboard") and W.depth(s,r.map.cell(person.pos))<W.WET,"Passenger stranded")

func interrupted():
	var r=R.new(47310,false)
	r.join(1)
	var s=r.state
	var camp=inundate(r)
	camp.stock=Vector3i.ZERO
	Fleet.dispatch(r,0)
	check(not camp.has("craft"),"Craft ordered without materials")
	camp.stock=Fleet.RAFT
	s.life.values()[2].pos=r.map.pos(camp.at)
	s.players[1].pos=r.map.pos(STRAND)
	s.players[1].adrift=0.
	Fleet.dispatch(r,0)
	check(camp.get("craft",{}).get("trip",{}).get("group")=="players","Player priority")
	s.players[1].moving=true
	Fleet.update(r,.1)
	check(not camp.has("craft") and camp.stock==Fleet.RAFT,"Cannot decline a rescue")
	s.players[1].pos=r.map.pos(camp.at)
	Fleet.dispatch(r,0)
	for i in 200:
		s.time+=.1
		Fleet.update(r,.1)
		if camp.get("craft",{}).has("crate"): break
	check(camp.get("craft",{}).has("crate"),"No salvage on return leg")
	if not camp.get("craft",{}).has("crate"): return
	r.ecology.hit(r,camp.craft.trip.pilot,999.)
	for i in 90:
		s.time+=.1
		Fleet.update(r,.1)
		if not camp.craft.has("trip"): break
	check(not camp.craft.has("crate") and s.loot.values().count(2)==1,"Pilot loss lost or duplicated cargo")

func _initialize():
	currents()
	rescue(false,false)
	rescue(true,true)
	high_water()
	interrupted()
	print("Fleet failures ",errors)
	quit(1 if errors else 0)
