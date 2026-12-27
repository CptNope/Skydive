extends SceneTree
const Run=preload("res://scripts/run.gd")
const Fire=preload("res://scripts/wildfire.gd")
const Art=preload("res://scripts/fire_art.gd")
const W=preload("res://scripts/water.gd")
const ORIGIN=Vector2i(24,33)
var errors=0

func check(ok,note):
	if not ok:
		errors+=1
		push_error(note)

func clearing():
	var r=Run.new(47310)
	r.join(1)
	r.state.life.clear()
	r.state.mobs.clear()
	for y in range(-5,6):
		for x in range(-7,8):
			var c=ORIGIN+Vector2i(x,y)
			r.map.objects.erase(c)
			r.map.owners.erase(c)
			r.map.blocked.erase(c)
			r.map.terrain[c]=0
			r.state.builds.erase(c)
			r.state.loot.erase(c)
	return r

func advance(r,n,wind=.62,rain=0.):
	for j in n:
		r.state.time+=.25
		var w={"wind":wind,"rain":rain,"melt":0.,"snow":0.,"pack":0.}
		Fire.advance(r,w,.25)

func direction():
	for signum in [-1,1]:
		var r=clearing()
		var s=r.state
		var axis=Vector2i.RIGHT*signum
		var tree=ORIGIN+axis
		var wall=tree+axis
		r.map.prop(tree,"fir0")
		r.structure(wall,0)
		r.structure(wall+axis,1)
		check(Fire.ignite(r,ORIGIN),"Dry meadow")
		advance(r,3,signum*.65)
		check(s.fires.has(tree) and not s.fires.has(ORIGIN-axis),"Downwind neighbor first")
		check(not s.fires.has(wall),"More than one hop in one tick")
		advance(r,3,signum*.65)
		check(s.fires.has(wall),"Tree to timber")
		advance(r,38,signum*.65)
		check(not r.map.objects.has(tree) and not r.map.blocked.has(tree),"Standing tree after burnout")
		check(not s.builds.has(wall) and s.builds[wall+axis][1]==72,"Stone barrier")
		check(Fire.charred(s,ORIGIN) and not Fire.ignite(r,ORIGIN),"Spent fuel")
		check(Fire.charred(s,tree) and Fire.charred(s,wall),"Charred remains")

func weather():
	var r=clearing()
	var s=r.state
	s.bolt={"pos":r.map.pos(ORIGIN),"at":0.,"spent":false}
	r.Front.lightning(r,{"storm":1.})
	check(s.fires.has(ORIGIN),"Lightning ignition")
	advance(r,7,.9,1.)
	check(s.fires.is_empty() and not Fire.charred(s,ORIGIN),"Rain must douse before spreading")
	for k in [1,4,6,7,8]:
		r.structure(ORIGIN,k)
		check(not Fire.ignite(r,ORIGIN),"Nonfuel "+str(k))
	r.structure(ORIGIN,-1)
	check(Fire.ignite(r,ORIGIN),"Rekindle after rain")
	W.ensure(s)
	s.water.depth[W.index(ORIGIN)]=12
	advance(r,1)
	check(s.fires.is_empty() and not Fire.ignite(r,ORIGIN),"Flooding")
	s.water.depth.fill(0)
	r.structure(ORIGIN,6)
	r.structure(ORIGIN,9)
	Fire.ignite(r,ORIGIN)
	advance(r,20)
	check(W.kind(s,ORIGIN)==6 and W.cut(s,ORIGIN),"Lost channel under burned bridge")

func combat():
	var r=clearing()
	var s=r.state
	var p=s.players[1]
	p.pos=r.map.pos(ORIGIN)
	p.aim=Vector2.RIGHT
	var c=ORIGIN+Vector2i(3,0)
	r.map.prop(c,"fir0")
	p.gun[2]=2
	r.fight(p,false)
	check(s.get("fires",{}).has(c),"Ember contact")
	p.gun[2]=1
	r.fight(p,false)
	check(s.fires.is_empty(),"Frost suppression")
	for k in [3,5]:
		Fire.shot(r,p.pos,r.map.pos(c),k)
		check(s.fires.has(c),"Ignition "+str(k))
		Fire.douse(r,r.map.pos(c),12.)
	Fire.ignite(r,ORIGIN)
	Fire.ignite(r,ORIGIN+Vector2i.RIGHT)
	r.undead(p.pos,0)
	advance(r,4)
	check(p.hp<100 and s.mobs[r.serial].burn>0.,"Contact damage")
	r.fight(p,true)
	check(not s.fires.has(ORIGIN) and not s.fires.has(ORIGIN+Vector2i.RIGHT),"Smother nearby flames")

func continuity():
	var r=Run.new(47310)
	r.join(1)
	var s=r.state
	var home=r.map.sites[0]+Vector2i.UP
	check(Fire.ignite(r,home+Vector2i(-1,-1)) and s.fires.has(home),"Cabin footprint")
	advance(r,12)
	var copy=Run.new(1)
	var record=bytes_to_var(var_to_bytes(r.pack()))
	check(copy.unpack(record),"Save load")
	advance(r,28)
	advance(copy,28)
	check(not r.map.objects.has(home) and not r.map.blocked.has(home+Vector2i.RIGHT),"Cabin collapse")
	check(s.fires==copy.state.fires and s.ash==copy.state.ash,"Save divergence")
	var client=bytes_to_var(var_to_bytes(r.Salvage.snapshot(s)))
	check(client.ash==s.ash and client.fires==s.fires,"Missing guest fire state")
	record[1].ash.resize(2)
	check(not r.Vault.valid(record),"Invalid ash accepted")

func dry_storm():
	var r=clearing()
	var s=r.state
	s.players[1].pos=r.map.pos(ORIGIN)
	s.time=44.
	r.Front.lightning(r,r.Front.read(s))
	check(s.has("bolt"),"Missing dry strike warning")
	for j in 58:
		s.time+=.25
		var w=r.Front.read(s)
		r.Front.lightning(r,w)
		Fire.advance(r,w,.25)
		if j==12: check(s.get("fires",{}).size()>1,"Dry lightning failed to spread")
	s.time=68.
	advance(r,10,.75,.65)
	check(s.fires.is_empty(),"Rain failed to clear a dry front")
	for y in 10:
		for x in 10:
			Fire.ignite(r,ORIGIN+Vector2i(x-5,y-5))
	check(s.fires.size()==Fire.LIMIT,"Fire budget")
	check(Fire.valid(s),"Full burn state")
	var mask=r.Salvage.snapshot(s)
	check(var_to_bytes(mask).size()<131072,"Fire snapshot too large")

func _initialize():
	dry_storm()
	direction()
	weather()
	combat()
	continuity()
	var art=Art.new()
	check(art.cells.size()==96 and art.Sheet.get_size()==Vector2(1024,2112),"Atlas")
	print("Fire failures ",errors)
	quit(1 if errors else 0)
