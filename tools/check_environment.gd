extends SceneTree
const Run=preload("res://scripts/run.gd")
const Season=preload("res://scripts/season.gd")
const B=preload("res://scripts/breaks.gd")
var errors=0

func check(value,note):
	if not value:
		errors+=1
		push_error(note)

func sheets():
	var count=0
	for key in Season.SHEETS:
		var im=Season.SHEETS[key].get_image()
		var size=Season.CELLS[key]
		var rows={"meadow":18,"grass":18,"pines":6,"water":4,"banks":15,"fire":2,"crops":24,"collapse":B.TALL.size(),"debris":B.SMALL.size()}[key]
		var cols={"water":32,"banks":4,"crops":8}.get(key,16)
		check(im.get_size()==size*Vector2i(cols,rows),key+" dimensions")
		for j in rows:
			var seen={}
			for i in cols:
				var frame=im.get_region(Rect2i(Vector2i(i,j)*size,size))
				check(not frame.is_invisible(),"Empty %s %d %d"%[key,j,i])
				seen[hash(frame.get_data())]=true
				count+=1
			check(seen.size()>1,"Frozen %s %d"%[key,j])
	print("Checked ",count," atlas cells including four quadrants per water frame")

func _initialize():
	sheets()
	var r=Run.new(47310)
	r.join(1)
	var s=r.state
	var p=s.players[1]
	var season=Season.new()
	var c=r.map.cell(p.pos)
	var old_rng=r.rng.state
	s.time=20.
	season.sync(s,true)
	var calm=season.pine("fir1",c)
	var water=season.water(c)
	var fire=season.flame(c)
	s.time=84.
	season.sync(s,true)
	check(season.storm and calm!=season.pine("fir1",c) and water!=season.water(c) and fire!=season.flame(c),"Storm response")
	season.sync(s,false)
	fire=season.flame(c)
	calm=season.pine("fir1",c)
	water=season.water(c)
	s.time+=.4
	season.sync(s,false)
	check(calm==season.pine("fir1",c) and water==season.water(c) and fire==season.flame(c),"Screen effects off")
	check(r.rng.state==old_rng,"Visuals consumed simulation RNG")
	for span in [25.,20.,12.5,10.,16.]:
		var crop=[0,span,false,span]
		for stage in 11:
			check(B.growth(crop,span*(stage+.2)/11.,false)==stage,"Growing at %s"%span)
		check(B.growth(crop,span,false)==11,"Ripe")
	check(B.growth([0,16.,true],8.,false)==5 and B.growth([1,10.,false],5.,true)==5,"Legacy crops")
	r.structure(c,6)
	check(Season.banks(s,c)==15,"Isolated banks")
	r.structure(c+Vector2i.RIGHT,6)
	r.structure(c+Vector2i.UP,9)
	check(Season.banks(s,c)==12,"Adjacent water and bridge")
	r.hit_build(c,10)
	check(not s.has("breaks"),"An intact pond shattered")
	r.hit_build(c+Vector2i.UP,40)
	check(s.breaks[-1][2]=="build9" and s.builds[c+Vector2i.UP][0]==6,"Bridge returned to water")
	r.structure(c,4)
	r.hit_build(c,2)
	check(s.breaks.size()==1,"Partial hit")
	r.hit_build(c,24)
	check(s.breaks[-1][2]=="build4" and not s.builds.has(c),"Fire break")
	s.plots[c]=[1,s.time-.1,false]
	r.strike_cell(c,4,true,p)
	check(s.breaks[-1][2]=="plot12","Trampled sage")
	s.loot[c]=3
	r.strike_cell(c,4,true,p)
	check(s.breaks[-1][2]=="loot3" and s.loot[c]==4,"Loot conversion")
	for key in B.TALL+["rock"]:
		var at=r.map.objects.find_key(key)
		check(at!=null,"Missing "+key)
		if at==null: continue
		r.strike_cell(at,100.)
		check(s.breaks[-1][2]==key and r.map.scars.has(at),"Scenery "+key)
	var guard=r.ecology.add(r,5,p.pos,10.)
	r.ecology.hit(r,r.ecology.next_id,100.)
	check(s.breaks[-1][2]=="sentry" and guard.hp<=0,"Destroyed sentry")
	var snap=bytes_to_var(var_to_bytes(r.Salvage.snapshot(s)))
	season.sync(snap,true)
	check(season.fragments(snap).size()==s.breaks.size(),"Snapshot events missing")
	check(not r.pack()[1].has("breaks") and s.has("breaks"),"Temporary debris in save")
	for i in 60: B.emit(s,p.pos,"rock")
	check(s.breaks.size()==B.LIMIT,"Unbounded debris")
	season.sync(s,false)
	check(season.fragments(s).is_empty(),"Debris visible without effects")
	s.time+=1.1
	B.prune(s)
	check(not s.has("breaks"),"Old debris")
	print("Environment failures ",errors)
	quit(int(errors>0))
