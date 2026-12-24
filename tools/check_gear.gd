extends SceneTree
# Run after import with godot --headless --path . --script res://tools/check_gear.gd
const Run=preload("res://scripts/run.gd")
const Gear=preload("res://scripts/gear.gd")
const Sprites=preload("res://scripts/sprites.gd")
var fail_count=0
func check(ok,note):
	if not ok:
		fail_count+=1
		push_error(note)

func _initialize():
	var r=Run.new(47310)
	r.join(1)
	var p=r.state.players[1]
	var store=r.bags[0]
	var wardrobe=Sprites.new()
	wardrobe.setup()
	var empty=wardrobe.player(p,true)
	p.bag=[200,100,100,100,100,100,100]
	for recipe in [7,12,13,14]:
		r.craft(p,recipe)
	check(p.armor==50,"Armor craft should preserve the original shield points")
	for s in range(1,5):
		check(Gear.slot(p.worn[s-1])==s,"Incorrect auto equip slot")
	check(empty!=wardrobe.player(p,true),"Outfit cache did not refresh")
	var first=p.worn.duplicate(true)
	var total=p.total
	r.craft(p,12)
	check(p.worn==first and p.total==total+1,"Duplicate helmet should enter storage")
	p.search="HELMET"
	store.refresh(p)
	check(p.found==1,"Slot search failed")
	var incoming=p.stock[0][0].duplicate()
	r.action(1,1,0,false)
	check(p.worn[1]==incoming and p.total==total+1,"Helmet swap failed")
	r.action(1,5,2)
	check(p.worn[1].is_empty() and p.total==total+2,"Removal lost a stack")
	var costs=p.bag.duplicate()
	r.action(1,5,12)
	r.action(1,5,-10)
	r.action(1,5,37)
	check(costs==p.bag,"Invalid refit consumed supplies")
	p.search="HELMET"
	store.refresh(p)
	r.action(1,1,0)
	var stored=store.order.duplicate(true)
	for s in 5:
		var g=Gear.equipped(p,s)
		var previous=g.duplicate()
		r.action(1,5,10+s)
		r.action(1,5,20+s)
		check(g[2]==(previous[2]+1)%6 and g[3]==(previous[3]+1)%8,"Tune or refit failed")
		while g[4]<4:
			var rank=g[4]
			r.action(1,5,30+s)
			if rank==g[4]:
				check(false,"Upgrade did not advance")
				break
		costs=p.bag.duplicate()
		r.action(1,5,30+s)
		check(costs==p.bag,"Mythic overcharge")
	check(store.order==stored,"A refit mutated a stored key")
	for g in p.worn: g[2]=p.gun[2]
	Gear.update(p)
	var power=p.stats[0]
	for g in p.worn: g[2]=(p.gun[2]+1)%6
	Gear.update(p)
	check(is_equal_approx(power,p.stats[0]*1.08),"Element link power mismatch")
	var cache_cell=r.map.cell(p.pos)
	r.state.loot.clear()
	r.state.loot[cache_cell]=3
	total=p.total
	r.interact(p,.016)
	check(p.total==total+2 and p.recent.size()==2,"Cache did not supply two pieces")
	var equipped=p.worn.duplicate(true)
	var path="user://gear-check-%d-%d.tmp"%[OS.get_process_id(),Time.get_ticks_usec()]
	var copy=Run.new(7)
	check(r.save_run(path) and copy.read_run(path),"Save/load failed")
	check(copy.state.players[1].worn==equipped and store.order==copy.bags[0].order,"Save mismatch")
	p.erase("worn")
	check(r.save_run(path) and copy.read_run(path) and copy.state.players[1].worn==Gear.EMPTY,"Legacy save migration failed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Checked crafting, drops, refits, storage, damage links, save and migration")
	# Compare pixels across the entire three-angle strip, independent of texture IDs.
	for shape in 20:
		var g=[shape,0,0,0,0,1]
		var slot=Gear.slot(g)
		for field in [1,2,3,4]:
			var seen=[]
			for index in [0,6,6,8,5][field]:
				g[field]=index
				var gear=Gear.EMPTY.duplicate(true)
				if slot>0: gear[slot-1]=g
				var tex=wardrobe.fetch(p.style,0,-1,g if slot==0 else [],gear)
				var bytes=tex.get_image().get_region(Rect2i(0,0,120,40)).get_data()
				check(not seen.has(bytes),"Duplicate appearance for shape %d field %d index %d"%[shape,field,index])
				seen.append(bytes)
			g[field]=0
	check(wardrobe.cache.size()<=80,"Texture cache exceeded its cap")
	print("Checked 500 rendering cases. Failures ",fail_count)
	quit(1 if fail_count else 0)
