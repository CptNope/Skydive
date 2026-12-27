extends SceneTree
const Run=preload("res://scripts/run.gd")
const W=preload("res://scripts/water.gd")
const River=preload("res://scripts/river_art.gd")
const Season=preload("res://scripts/season.gd")
const F=preload("res://scripts/forest.gd")
var errors=0

func check(ok,note):
	if not ok:
		push_error(note)
		errors+=1

func setup():
	var r=Run.new(47310,false) # Start dry to measure only the test channel.
	r.join(1)
	r.state.life.clear()
	r.ecology.minds.clear()
	r.ecology.population=100.
	r.state.loot.clear()
	r.state.players[1].bag=[80,10,10,10,10,80,80]
	return r

func place(r,c,tool):
	r.state.players[1].action=0.
	r.build(1,c,tool,false)

func advance(r,n):
	for i in n:
		r.state.time+=1./W.HZ
		r.hydrology.advance(r.state,r.map,1./W.HZ)

func channel(r,start):
	for i in 7: place(r,start+Vector2i(i,0),6)

func test_dam():
	var r=setup()
	var s=r.state
	var p=s.players[1]
	var origin=r.map.cell(p.pos)
	var head=origin+Vector2i(-3,1)
	var barrier=head+Vector2i(3,0)
	var end=head+Vector2i(6,0)
	var bed=origin+Vector2i(-2,2)
	place(r,Vector2i.ZERO,6)
	check(not s.has("water"),"Rejected dig created water")
	channel(r,head)
	check(s.water.depth.count(0)==W.SIZE and r.map.blocked.has(end),"Dry channel")
	place(r,barrier,7)
	check(W.cut(s,barrier) and W.kind(s,barrier)==7,"Dam footprint")
	place(r,head,6)
	var rng=r.rng.state
	advance(r,1)
	check(W.depth(s,head)>0 and W.depth(s,barrier-Vector2i.RIGHT)==0,"Water jumped cells")
	advance(r,31)
	check(W.depth(s,barrier-Vector2i.RIGHT)>15 and W.depth(s,end)==0,"Dam failed to retain flow")
	check(s.water.depth.count(0)==W.SIZE-3,"Steady supply spilled")
	check(rng==r.rng.state,"Flow used game random numbers")
	place(r,bed,5)
	p.pos=r.map.pos(bed)
	r.craft(p,10)
	var due=s.plots[bed][1]
	advance(r,16)
	check(W.moisture(s,bed)==1 and is_equal_approx(s.plots[bed][1],due-1.),"Irrigation growth")
	p.pos=r.map.pos(origin)
	r.hit_build(barrier,100.)
	check(W.kind(s,barrier)==6 and r.map.blocked.has(barrier),"Broken dam did not restore channel")
	advance(r,32)
	check(W.depth(s,end)>=3,"No water after breach")
	place(r,barrier,9)
	check(not r.map.blocked.has(barrier) and W.pace(s,barrier)==1.,"Bridge collision")
	advance(r,12)
	check(W.depth(s,barrier)>0,"Bridge blocked flow")
	r.hit_build(barrier,100.)
	place(r,barrier,8)
	check(W.depth(s,barrier)==0 and not W.cut(s,barrier) and not r.map.blocked.has(barrier),"Backfill")
	place(r,head,8)
	check(W.source(s,head)==0 and W.depth(s,head)==0,"Filled spring continued pumping")

func test_flood():
	var r=setup()
	var s=r.state
	var p=s.players[1]
	var origin=r.map.cell(p.pos)
	var head=origin+Vector2i(-2,1)
	var gate=head+Vector2i(2,0)
	for i in 5: place(r,head+Vector2i(i,0),6)
	place(r,gate,2)
	check(W.kind(s,gate)==2 and W.cut(s,gate),"Sluice not built")
	place(r,head,6)
	advance(r,20)
	check(W.depth(s,gate)==0 and W.depth(s,gate+Vector2i.RIGHT)==0,"Closed sluice leaked")
	p.pos=r.map.pos(origin)
	p.action=0.
	r.interact(p,.01)
	check(W.kind(s,gate)==10 and not r.map.blocked.has(gate),"Use did not open sluice")
	advance(r,16)
	check(W.depth(s,gate+Vector2i.RIGHT)>0,"Open sluice did not conduct")
	p.pos=r.map.pos(gate)
	place(r,gate,2)
	check(W.kind(s,gate)==10,"Closed through player")
	p.pos=r.map.pos(origin)
	place(r,gate,2)
	check(W.kind(s,gate)==2 and W.depth(s,gate)==0,"Build toggle did not close")
	place(r,head,6)
	check(W.source(s,head)==2,"Flood supply")
	advance(r,64)
	var wet=W.SIZE-s.water.depth.count(0)
	var damp=0
	for c in r.map.terrain:
		if W.flooded(s,c) and W.moisture(s,c)==-1 and W.pace(s,c)<.65: damp+=1
		if r.map.objects.has(c): check(W.depth(s,c)==0,"Water entered solid object")
	check(wet>15 and damp>0,"Flood failed to spread or slow movement")
	var garden=head+Vector2i.DOWN
	s.plots[garden]=[1,s.time+14.,false,20.]
	check(W.moisture(s,garden)==-1,"Deep flood did not inundate roots")
	var due=s.plots[garden][1]
	advance(r,4)
	check(s.plots[garden][1]>due,"Waterlogged growth did not slow")
	var data=bytes_to_var(var_to_bytes(r.pack()))
	var copy=Run.new(12)
	check(copy.unpack(data),"Water save rejected")
	advance(r,7)
	advance(copy,7)
	check(copy.state.water==s.water,"Flow diverged after loading")
	var snapshot=bytes_to_var(var_to_bytes(r.Salvage.snapshot(s)))
	check(snapshot.water==s.water and snapshot.plots==s.plots,"Guest state missing")
	place(r,head,6)
	advance(r,300)
	check(W.SIZE-s.water.depth.count(0)<wet and W.source(s,head)==0,"Shutoff did not drain")
	var bad=bytes_to_var(var_to_bytes(r.pack()))
	bad[1].water.depth.resize(1)
	check(not Run.new(1).unpack(bad),"Invalid depth grid accepted")
	var old=r.pack().duplicate(true)
	old[1].erase("water")
	check(copy.unpack(old) and W.depth(copy.state,head)>0 and copy.state.water.springs.is_empty(),"Old pond recovery")

func test_render():
	var r=setup()
	var c=r.map.cell(r.state.players[1].pos)+Vector2i.DOWN
	var season=Season.new()
	var river=River.new()
	season.sync(r.state,true)
	place(r,c,6)
	var dry=river.tile(r.state,c,season)
	place(r,c,6)
	advance(r,4)
	check(dry!=river.tile(r.state,c,season),"Water not drawn")
	check(River.present(r.state,c) and River.border(r.state,c,false)==15,"Banks")
	var s=r.state
	for n in W.SIZE:
		if not r.map.blocked.has(Vector2i(n%F.N,n/F.N)): s.water.depth[n]=5
	var bytes=var_to_bytes(r.Salvage.snapshot(s))
	check(bytes.size()<131072 and bytes.compress(FileAccess.COMPRESSION_ZSTD).size()<70400,"Water exceeded network budget")
	print("Full flood test snapshot ",bytes.size()," bytes before compression")

func _initialize():
	test_dam()
	test_flood()
	test_render()
	print("Water failures ",errors)
	quit(int(errors>0))
