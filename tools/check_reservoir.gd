extends "res://tools/check_irrigation.gd"
# Same district and workers as the canal test. Let the weather change
# naturally through two storms, their recovery and a complete drought.
const Pond=I.R

func river_controls():
	var r=R.new(47310,false)
	r.join(1)
	var camp=district(r)
	var s=r.state
	var wall=Vector2i(24,21)
	r.structure(wall,7)
	s.plots[Vector2i(25,20)]=[1,999.,false]
	var built=false
	var jobs={}
	var protected_farm=false
	var resumed=false
	var discharged=false
	var saved=false
	var low=999
	var peak=0
	for frame in 6260:
		r.tick(.1)
		if not camp.get("works",{}).has("pond"): continue
		var f=camp.works
		var p=f.pond
		for a in s.life.values():
			if not a.has("labor"): continue
			jobs[a.labor[0]]=true
			if not saved and a.labor[0] in [Pond.OPEN,Pond.CLOSE]:
				var copy=R.new(1)
				check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Cannot load valve job")
				check(copy.state.water==s.water and copy.state.camps==s.camps,"Lost reservoir")
				check(copy.ecology.minds==r.ecology.minds,"Lost gate operator")
				for step in 16: copy.tick(.1)
				copy.state.camps[0].works.pond.pool=[Vector2i(-1,0)]
				check(not R.Vault.valid(copy.pack()),"Accepted invalid reservoir")
				saved=true
		if not p.has("inlet") or not Pond.managed(s,p.gate) or not Pond.managed(s,p.inlet): continue
		if not built:
			check(W.kind(s,p.dam)==7 and W.cut(s,p.dam),"Missing bank")
			check(camp.stock.z==12 and camp.stock.x==22,"Gate bill")
			check(p.pool.all(func(c):return W.kind(s,c)==6),"No dug pond")
			built=true
		if s.time>260. and s.time<310. and W.depth(s,Vector2i(28,22))>=40:
			peak=maxi(peak,W.depth(s,Vector2i(28,22)))
			if W.kind(s,p.inlet)==2 and W.depth(s,f.sump)<34 and W.depth(s,f.plot)<W.DEEP: protected_farm=true
		if protected_farm and s.time<440. and W.kind(s,p.inlet)==10: resumed=true
		if s.time>570. and s.time<620.:
			low=mini(low,W.depth(s,f.sump))
			if W.kind(s,p.gate)==10 and Pond.stored(s,p)<26 and W.moisture(s,f.plot)>0:
				discharged=true
	check(built and saved,"No managed storage")
	check([Pond.EXCAVATE,Pond.DAM,Pond.SLUICE,Pond.OPEN,Pond.CLOSE].all(func(j):return jobs.has(j)),"Missing worker actions")
	check(protected_farm and resumed,"Failed to isolate or reconnect after surge")
	check(discharged and low>=W.WET,"Drought release failed to keep the farm irrigated")
	check(W.kind(s,wall)==7 and s.plots.has(Vector2i(25,20)),"Changed protected cells")
	if not built: return
	var f=camp.works
	var p=f.pond
	print("Peak river ",peak," lowest drought sump ",low," harvests ",f.harvests)
	var player=s.players[1]
	player.action=0.
	for a in s.life.values(): a.pos=r.map.pos(camp.at)
	r.toggle_gate(player,p.gate)
	check(p.manual>s.time and Pond.order(s,f).is_empty(),"Ignored manual override")
	r.structure(p.gate,6)
	check(not Pond.managed(s,p.gate),"Destroyed gate still active")
	r.structure(p.gate,2)
	check(not Pond.managed(s,p.gate),"Claimed player replacement")

func budgets():
	var r=R.new(47310,false)
	r.join(1)
	var camp=district(r,false)
	var s=r.state
	for i in 1800: r.tick(.1)
	check(camp.get("works",{}).has("pond"),"Inland collection missing")
	if not camp.get("works",{}).has("pond"): return
	var p=camp.works.pond
	check(W.kind(s,p.dam)==7 and Pond.managed(s,p.gate),"No inland dam and sluice")
	check(Pond.stored(s,p)>0,"Pond failed to collect rain")
	s.time=200.
	var natural=Vector2i(28,20)
	s.water.beds={natural:true}
	s.water.springs[natural]=1
	s.water.depth.fill(0)
	for tick in 32: r.hydrology.step(s,r.map,tick)
	check(s.water.depth.count(0)==W.SIZE,"Water appeared in drought")
	var count=0
	for c in p.pool: s.water.depth[W.index(c)]=20
	r.structure(p.gate,10)
	for tick in 16: r.hydrology.step(s,r.map,tick)
	for depth in s.water.depth: count+=depth
	check(count<=20*p.pool.size() and Pond.stored(s,p)<count,"Release duplicated or trapped water")

func _initialize():
	river_controls()
	budgets()
	print("Reservoir failures ",errors)
	quit(1 if errors else 0)
