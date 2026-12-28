extends "res://tools/check_helm.gd"
const Hull=R.Hull

func step_hull(r,t):
	r.state.time+=t
	Hull.advance(r,t)

func damage():
	var r=launch()
	var p=r.state.players[1]
	var b=p.boat
	r.sky.rain=0.
	Hull.strike(r,b,41.,2)
	step_hull(r,2.)
	check(b.flame>0 and b.damage==49. and b.bilge>9.,"Dry deck did not burn or leak")
	order(r,11)
	check(b.flame==0. and b.bilge==0.,"Bail")
	step_hull(r,1.3)
	var wood=p.bag[5]
	order(r,10)
	check(p.bag[5]==wood-1 and not Hull.leaking(b) and b.damage==17.,"Patch")
	order(r,10)
	check(p.bag[5]==wood-1,"Patch spam")
	Hull.strike(r,b,2.,2)
	r.sky.rain=1.
	step_hull(r,1.)
	check(b.flame==0. and b.damage==19.,"Rain did not cool hull")
	r.state.bolt={"pos":b.pos}
	R.Front.strike(r)
	check(b.flame>0 and Hull.leaking(b),"Lightning")
	var data=bytes_to_var(var_to_bytes(r.pack()))
	data[1].players[1].boat.bilge=101.
	check(not R.Vault.valid(data),"Bad bilge accepted")

func sink():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	s.drops[100][0]=p.pos
	var kit=s.drops[100][2]
	order(r,7)
	steer(r,Vector2.RIGHT,.7)
	order(r,9)
	var a=s.life.values()[2]
	check(a.has("ferried"),"Missing rider")
	Hull.strike(r,p.boat,65.,0)
	step_hull(r,16.)
	check(not p.has("boat") and not a.has("ferried") and s.wrecks.size()==1,"Foundering")
	var copy=R.new(1)
	check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Wreck save")
	s=copy.state
	p=s.players[1]
	s.time+=2.
	order(copy,13)
	check(s.drops[100][2]==kit and s.wrecks[1].cargo.is_empty(),"Gear not raised")
	var wood=p.bag[5]
	order(copy,13)
	order(copy,13)
	check(s.wrecks.is_empty() and p.bag[5]==wood+2 and s.drops.size()==1,"Duplicate salvage")

func duel():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	r.join(2)
	var q=s.players[2]
	q.pos=r.map.pos(SHORE)
	order(r,1,2)
	q.pos+=Vector2(32,0)
	q.boat.pos=q.pos
	q.boat.cargo.append(2)
	order(r,0)
	order(r,12)
	r.fight(p,false)
	check(not Hull.locked(p.boat) and not q.boat.has("damage"),"Friendly hit")
	order(r,0,2)
	r.fight(p,false)
	check(q.boat.damage>0.,"No PvP hull damage")
	order(r,12)
	check(p.pos==q.pos and p.has("boarding"),"No deck transfer")
	r.fight(q,true)
	check(not Hull.locked(q.boat) and p.pos==p.boat.pos,"Melee failed")
	step_hull(r,6.)
	order(r,12)
	step_hull(r,4.)
	check(q.boat.cargo.is_empty() and p.boat.cargo==[2],"No prize")
	step_hull(r,6.)
	order(r,12)
	var record=r.park(2)
	check(not Hull.locked(p.boat) and p.pos==p.boat.pos and not Hull.locked(record.player.boat),"Ghost boarding")

func crew():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	var camp=s.camps[0]
	s.standing[0]=-70
	s.drops.clear()
	s.loot.clear()
	s.life.values()[2].pos=r.map.pos(camp.at)
	camp.stock.x+=6
	var boarded=false
	for i in 175:
		s.time+=.1
		Fleet.update(r,.1)
		Hull.advance(r,.1)
		if not p.boat.has("invader"): continue
		boarded=true
		var b=camp.craft
		check(s.life[b.trip.pilot].pos==p.pos,"Enemy did not board")
		r.fight(p,true)
		check(not Hull.locked(b),"Could not repel crew")
		var wood=camp.stock.x
		Hull.strike(r,b,38.,2)
		step_hull(r,.1)
		step_hull(r,1.4)
		check(b.flame==0. and camp.stock.x==wood-1,"NPC repair")
		order(r,12)
		check(p.has("boarding"),"Could not board hostile ship")
		Hull.strike(r,b,100.,0)
		step_hull(r,.1)
		check(not camp.has("craft") and not p.has("boarding") and s.wrecks.size()==1,"Sinking during raid")
		break
	check(boarded,"NPC raid not dispatched")

func recovery():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	var camp=s.camps[0]
	s.life.values()[2].pos=r.map.pos(camp.at)
	s.drops.clear()
	s.loot.clear()
	p.boat.cargo.append(2)
	steer(r,Vector2.RIGHT,.6)
	Hull.strike(r,p.boat,110.,0)
	step_hull(r,.1)
	p.pos=r.map.pos(SHORE)
	for i in 350:
		s.time+=.1
		Fleet.update(r,.1)
		Hull.advance(r,.1)
		if s.wrecks.is_empty() and camp.get("craft",{}).get("recovered",0)==2: break
	check(s.wrecks.is_empty() and camp.stock.x==2 and s.loot.values().count(2)==1,"Crew salvage")

func rivals():
	var r=launch()
	var s=r.state
	var raider=r.ecology.add(r,2,r.map.pos(Vector2i(22,21)))
	var warden=s.life.values()[0]
	warden.pos=r.map.pos(Vector2i(23,21))
	for a in [raider,warden]:
		a.sailor=true
		a.flood="ROWING"
		var j={"stage":"back" if a==warden else "out","group":"drops","target":100,"pilot":s.life.find_key(a),"item":-1,"walk":[],"until":s.time+32.}
		s.camps[a.kind].craft={"kind":0,"built":true,"dock":SHORE,"pos":a.pos,"trip":j}
	var boat=s.camps[2].craft
	Fleet.step(r,s.camps[2],.1)
	check(boat.has("raid") and raider.pos==warden.pos,"Rival crew ignored returning tow")
	var copy=R.new(2)
	check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Mid-raid save")
	check(not Hull.locked(copy.state.camps[2].craft) and not copy.state.life[s.life.find_key(raider)].has("boarding"),"Raid survived reload")
	step_hull(r,4.)
	check(boat.has("haul") and not s.drops.has(100) and boat.trip.stage=="back","Tow not captured")
	Hull.strike(r,boat,100.,0)
	step_hull(r,.1)
	check(s.wrecks[1].cargo.size()==1 and s.wrecks[1].cargo[0][0]==100,"Lost tow on sinking")
	var data=bytes_to_var(var_to_bytes(r.pack()))
	data[1].wrecks[1].cargo.append(data[1].wrecks[1].cargo[0])
	check(not R.Vault.valid(data),"Duplicated gear accepted")

func _initialize():
	rivals()
	damage()
	sink()
	duel()
	crew()
	recovery()
	print("Wreck failures ",errors)
	quit(1 if errors else 0)
