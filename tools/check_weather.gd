extends SceneTree
const Run=preload("res://scripts/run.gd")
const Front=preload("res://scripts/front.gd")
const Water=preload("res://scripts/water.gd")
const Season=preload("res://scripts/season.gd")
var errors=0

func check(ok,note):
	if not ok:
		push_error(note)
		errors+=1

func _initialize():
	var r=Run.new(47310)
	r.join(1)
	var s=r.state
	var p=s.players[1]
	var original=r.rng.state
	var season=Season.new()
	var cell=r.map.cell(p.pos)
	for time in [4.,32.,64.,87.,147.,169.]:
		s.time=time
		var w=Front.read(s)
		var client=bytes_to_var(var_to_bytes(r.Salvage.snapshot(s)))
		check(Front.read(client)==w,"Client drift at "+str(time))
		season.sync(s,true)
		if time==32.: check(Front.sight(w)<140.,"Fog did not limit pursuit")
		if time==64.: check(w.rain>.5 and w.storm==0.,"Steady rain")
		if time==87.: check(w.storm>.9 and w.rain>.9,"No thunderstorm")
		if time==147.:
			check(season.coat("pine0",cell)=="frost_pine0","Missing winter foliage")
			check(Front.traction(w,s,cell)<.85,"Snow did not slow movement")
			s.builds[cell]=[3,20]
			check(Front.traction(w,s,cell)==1.,"Covered plank floor")
			s.builds.erase(cell)
			season.sync(s,false)
			check(season.coat("pine0",cell)=="pine0","Reduced effects")
		if time==169.: check(w.melt>.85 and w.snow==0.,"No thaw")
	check(original==r.rng.state,"Weather consumed simulation RNG")
	s.time=62.875
	s.plots[cell]=[0,89.,false,16.]
	s.time+=.125
	r.hydrology.advance(s,r.map,.125)
	check(s.plots[cell][1]<89.,"Dry plot missed rain without a canal")
	s.plots.clear()
	r.structure(cell,6)
	Water.ensure(s)
	for time in [87.,169.]:
		s.water.depth.fill(0)
		s.time=time
		for j in 24:
			s.time+=.125
			r.hydrology.advance(s,r.map,.125)
		check(Water.depth(s,cell)>0,"No channel recharge at "+str(time))
	s.time=78.+posmod(-s.seed,13)
	Front.lightning(r,Front.read(s))
	check(s.has("bolt"),"No strike target")
	if s.has("bolt"):
		var b=s.bolt
		check(not b.spent and b.at-s.time>2. and Front.flash(s)==0.,"Missing warning")
		check(r.Salvage.snapshot(s).bolt==b,"Network lost strike")
		var copy=Run.new(8)
		check(copy.unpack(bytes_to_var(var_to_bytes(r.pack()))) and copy.state.bolt==b,"Save lost warning")
		r.join(2)
		var safe=s.players[2]
		safe.pos=b.pos+Vector2(Front.RADIUS+2.,0.)
		safe.shield=0.
		var before=safe.hp
		p.pos=b.pos
		p.shield=0.
		p.hurt=0.
		r.undead(p.pos,0)
		var id=r.serial
		s.mobs[id].hp=14.
		var hp=p.hp
		s.time=b.at
		Front.lightning(r,Front.read(s))
		check(p.hp<hp and s.mobs[id].hp<14. and s.mobs[id].hit>1.,"Missed impact")
		check(safe.hp==before,"Strike outside warning circle")
		check(Front.flash(s)>.9,"Dark impact")
		hp=s.mobs[id].hp
		p.hurt=0.
		var health=p.hp
		Front.lightning(r,Front.read(s))
		check(health==p.hp and hp==s.mobs[id].hp,"Double impact")
		s.time+=3.1
		Front.lightning(r,Front.read(s))
		check(not s.has("bolt"),"Stale hazard")
	print("Weather failures ",errors)
	quit(1 if errors else 0)
