extends "res://tools/check_fleet.gd"
const H=R.Helm

func order(r,n,id=1):
	r.state.time+=.2
	H.action(r,id,n)

func launch():
	var r=R.new(47310,false)
	r.join(1)
	inundate(r)
	var s=r.state
	var p=s.players[1]
	order(r,1)
	check(not p.has("boat") and p.bag[5]==8,"Built on land")
	p.pos=r.map.pos(SHORE)
	order(r,1)
	check(H.aboard(p) and p.bag[5]==5 and p.boat.pos==r.map.pos(Vector2i(20,21)),"Raft payment")
	order(r,2)
	order(r,2)
	check(p.boat.kind==1 and p.bag[5]==2 and p.bag[0]==5,"Paid twice for skiff")
	order(r,4)
	order(r,5)
	check(p.boat.paint==1 and p.boat.rig==1,"Fit out")
	return r

func steer(r,axis,dt):
	r.player_tick(r.state.players[1],[axis,Vector2.RIGHT,512],dt)

func passage():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	var gate=Vector2i(22,21)
	r.structure(gate,7)
	steer(r,Vector2.RIGHT,1.)
	check(r.map.cell(p.pos).x==21 and p.dash==0,"Crossed dam")
	r.structure(gate,6)
	s.water.depth[W.index(gate)]=22
	steer(r,Vector2.RIGHT,.11)
	check(r.map.cell(p.pos)==gate and p.pos==p.boat.pos,"Channel blocks skiff")
	order(r,6)
	steer(r,Vector2.RIGHT,.01)
	check(not p.boat.has("bite"),"Cast while rowing")
	order(r,5)
	order(r,6)
	s.time=p.boat.bite
	order(r,6)
	check(p.bag[2]==1 and p.boat.fish==1,"Missed fish")
	order(r,6)
	s.time=p.boat.bite+3.
	steer(r,Vector2.ZERO,.05)
	check(not p.boat.has("bite") and p.boat.fish==1,"Late fish")
	order(r,3)
	check(H.aboard(p),"Disembarked on water")
	steer(r,Vector2.RIGHT,1.)
	check(r.map.cell(p.pos).x==26,"Sailed over bank")
	order(r,3)
	check(not H.aboard(p) and p.boat.packed and r.map.cell(p.pos).x==27,"Portage")
	order(r,3)
	check(H.aboard(p) and p.pos==p.boat.pos,"Relaunch")

func supplies():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	var c=Vector2i(21,21)
	s.loot[c]=1
	s.loot[Vector2i(20,21)]=0
	s.drops[100][0]=p.pos
	var kit=s.drops[100][2]
	order(r,7)
	order(r,7)
	order(r,7)
	check(p.boat.cargo.size()==2 and not s.drops.has(100) and not s.loot.has(c) and s.loot.has(Vector2i(20,21)),"Cargo lost or fuse stowed")
	steer(r,Vector2.RIGHT,.70)
	order(r,9)
	var a=s.life.values()[2]
	check(a.has("ferried"),"No pickup")
	if not a.has("ferried"): return
	r.ecology.update(r,.1)
	steer(r,Vector2.RIGHT,.7)
	check(a.pos==p.pos,"Passenger left behind")
	var copy=R.new(1)
	check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))),"Save at sea")
	check(copy.state.players[1].boat==p.boat,"Cargo changed on save")
	copy.state.players[1].boat.rig=100
	check(not R.Vault.valid(copy.pack()),"Accepted bad rig")
	order(r,9)
	check(not a.has("ferried") and r.map.cell(a.pos).x==27 and p.boat.saved==1 and s.standing[0]==3,"Passenger not safe")
	order(r,3)
	check(not p.boat.packed,"Packed full hold")
	order(r,8)
	order(r,8)
	check(p.boat.cargo.is_empty() and s.drops[100][2]==kit and r.map.cell(s.drops[100][0]).x==27 and s.loot.values().count(1)==1,"Delivery failed")

func battle():
	var r=launch()
	r.join(2)
	var s=r.state
	var p=s.players[1]
	var q=s.players[2]
	q.pos=r.map.pos(Vector2i(27,21))
	q.aim=Vector2.LEFT
	order(r,2,2)
	q.boat.pos=r.map.pos(Vector2i(23,21))
	q.pos=q.boat.pos
	q.shield=0.
	q.armor=0
	order(r,0)
	r.fight(p,false)
	check(q.hp==100,"One-sided PvP")
	order(r,0,2)
	r.fight(p,false)
	check(q.hp<100,"No duel damage")
	var record=r.park(2)
	check(not q.boat.duel and r.unpark(3,record) and H.aboard(q),"Guest reconnect")
	order(r,0)
	q.hp=0
	steer(r,Vector2.RIGHT,.52)
	order(r,9)
	check(q.has("ferried"),"No co-op rescue")
	steer(r,Vector2.LEFT,.9)
	order(r,9)
	check(q.hp==35 and not q.has("ferried") and not H.aboard(q),"No safe revival")
	var raider=r.ecology.add(r,2,p.pos+Vector2(64,0))
	r.fight(p,false)
	check(raider.hp<8,"Faction immune")

func hostile_crew():
	var r=launch()
	var s=r.state
	var p=s.players[1]
	s.standing[0]=-70
	var camp=s.camps[0]
	# Let a real salvage crew launch, then remove the pilot's cooldown.
	for i in 100:
		s.time+=.1
		Fleet.update(r,.1)
		if not camp.get("craft",{}).get("built",false): continue
		if not camp.craft.has("trip") or camp.craft.trip.stage!="out": continue
		var id=camp.craft.trip.pilot
		var a=s.life[id]
		if W.depth(s,r.map.cell(a.pos))<W.WET: continue
		p.shield=0.
		p.armor=0
		r.ecology.minds[id].fire=0.
		r.ecology.update(r,.1)
		check(a.has("firing") and p.hp<100,"Hostile crew did not fire on pilot")
		return
	check(false,"No hostile launch")

func natural():
	var r=R.new(47310)
	r.join(1)
	var s=r.state
	var p=s.players[1]
	check(s.water.beds.size()>20,"No open water in test seed")
	p.pos=r.map.pos(s.water.beds.keys()[0])
	order(r,2)
	check(H.aboard(p),"Natural launch")
	for i in 60:
		r.controls[1]=[Vector2.RIGHT,Vector2.RIGHT,0]
		r.tick(1./60.)
	check(p.pos==p.boat.pos and Fleet.navigable(r,r.map.cell(p.pos)),"Live navigation")
	check(R.Vault.valid(r.pack()),"Live world failed to save")

func _initialize():
	hostile_crew()
	natural()
	passage()
	supplies()
	battle()
	print("Helm failures ",errors)
	quit(1 if errors else 0)
