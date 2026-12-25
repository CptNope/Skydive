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

# Marked items survive scrapping, clearing out, being worn, tuning and a save.
func keeping():
	var r=Run.new(47310)
	r.join(1)
	var p=r.state.players[1]
	var store=r.bags[0]
	p.bag=[90,90,90,90,90,90,90]
	var seen={}
	for a in 20: for b in 6: for c in 6: for d in 8: for e in 5: seen[Gear.code([a,b,c,d,e,20])]=true
	check(seen.size()==20*6*6*8*5 and seen.keys().max()<1<<31 and Gear.code([19,5,5,7,4,20])!=Gear.code([19,5,5,7,4,19]),"Two rolls share a mark")
	store.order.clear()
	store.stacks.clear()
	p.total=0
	store.dirty=true
	var worn=[1,1,1,1,0,1]
	var field=[2,1,1,1,1,1]
	var relic=[3,1,1,1,3,1]
	for g in [worn,worn,worn,[4,1,1,1,0,1],field,field,relic,[5,1,1,1,4,1]]: store.deposit(p,g.duplicate())
	store.refresh(p)
	check(p.total==8 and p.spare==[0,4],"Lowest quality is %s"%[p.spare])
	r.action(1,1,Run.KEEP)
	check(p.stock[0]==[worn,3,true] and p.spare==[0,1],"Not kept: %s %s"%[p.stock[0],p.spare])
	var scrap=p.bag[0]
	r.action(1,1,0,true)
	check(p.total==8 and p.bag[0]==scrap,"A kept gun was scrapped")
	r.action(1,1,Run.CLEAR)
	check(p.total==7 and p.bag[0]==scrap+2 and store.stacks.has(worn),"Clear out took %d for %d"%[8-p.total,p.bag[0]-scrap])
	check(p.spare==[1,2],"Next quality is %s"%[p.spare])
	# Only what the search shows, and it can find kept items.
	p.search="KEPT"
	store.refresh(p)
	check(p.found==1 and p.spare.is_empty(),"Search for kept items")
	r.action(1,1,Run.CLEAR)
	check(p.total==7,"Cleared kept items from a search")
	p.search=""
	store.refresh(p)
	r.action(1,1,Run.CLEAR)
	check(p.total==5 and p.bag[0]==scrap+2+6 and p.spare.is_empty(),"Field items")
	r.action(1,1,Run.CLEAR)
	check(p.total==5 and store.stacks.has(relic),"Relic items must be scrapped by hand")
	# Wear one copy, tune it, and both rolls stay marked. Stored keys never change.
	r.action(1,1,0)
	check(p.gun==worn,"Equip a kept gun")
	r.action(1,5,10)
	check(p.gun[2]==2 and Gear.kept(p,p.gun) and Gear.kept(p,worn),"The mark did not follow a tuned gun")
	r.action(1,5,30)
	check(Gear.kept(p,p.gun) and p.keep.size()==2,"Marks after an upgrade: %d"%p.keep.size())
	var path="user://keep-check-%d.tmp"%OS.get_process_id()
	var copy=Run.new(7)
	check(r.save_run(path) and copy.read_run(path) and copy.state.players[1].keep==p.keep,"Marks were not saved")
	copy.action(1,1,Run.KEEP+copy.bags[0].order.find(worn))
	check(not Gear.kept(copy.state.players[1],worn),"Let go")
	# Saves from before marks, and nonsense, start with none.
	for bad in [null,"x",[1,2]]:
		if bad==null: p.erase("keep")
		else: p.keep=bad
		check(r.save_run(path) and copy.read_run(path) and copy.state.players[1].keep==PackedInt32Array(),"Old save with %s"%[bad])
	p.keep=PackedInt32Array()
	Run.Vault.erase(path)
	# A limit, and rows that do not exist.
	for i in 70:
		store.deposit(p,[i%8,i%6,i%5,i%7,1,1+i%20])
	store.refresh(p)
	for page in p.pages:
		p.page=page
		store.refresh(p)
		for i in p.stock.size(): r.action(1,1,Run.KEEP+i)
	check(p.keep.size()==Gear.MOST_KEPT,"%d kept"%p.keep.size())
	var before=p.keep.duplicate()
	r.action(1,1,Run.KEEP+50)
	check(p.keep==before,"A missing row changed a mark")
	# A very large collection must stay quick.
	p.keep=PackedInt32Array()
	for i in 15000: store.deposit(p,[i%20,(i/20)%6,(i/120)%6,(i/720)%8,(i/5760)%3,1+i%20])
	store.refresh(p)
	var at=Time.get_ticks_msec()
	store.clear_out(p)
	check(Time.get_ticks_msec()-at<1500,"Clearing out took %d ms"%(Time.get_ticks_msec()-at))
	check(store.order.size()==store.stacks.size() and store.stacks.values().reduce(func(a,b):return a+b,0)==p.total,"Counts drifted")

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
	Run.Vault.erase(path)
	print("Checked crafting, drops, refits, storage, damage links, save and migration")
	keeping()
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
