extends SceneTree
# Run after import with godot --headless --path . --script res://tools/check_gear.gd
const Run=preload("res://scripts/run.gd")
const Gear=preload("res://scripts/gear.gd")
const Display=preload("res://scripts/display.gd")
const Sprites=preload("res://scripts/sprites.gd")
var fail_count=0
func check(ok,note):
	if not ok:
		fail_count+=1
		push_error(note)

# What the page promises is what the workbench does, for every role and piece.
func previews():
	var r=Run.new(47310)
	r.join(1)
	var p=r.state.players[1]
	var seen={}
	for i in 1200:
		p.bag=[90,90,90,90,90,90,90]
		p.job=i%8
		p.trait=(i/8)%8
		p.gun=Gear.roll(r.rng,1+i%20)
		for s in 4: p.worn[s]=[] if r.rng.randf()<.2 else [8+s*3+i%3,i%6,r.rng.randi_range(0,5),i%8,r.rng.randi_range(0,4),1+i%20]
		Gear.update(p)
		var s=i%5
		var recipe=1+i%3
		var next=Gear.preview(p,s,recipe)
		var before=[Gear.dps(p),p.stats[2],Gear.equipped(p,s).duplicate(),p.gun.duplicate(),p.worn.duplicate(true)]
		if Gear.equipped(p,s).is_empty() or (recipe==3 and Gear.equipped(p,s)[4]==4):
			check(next.is_empty(),"Promised a change that cannot happen")
			continue
		check(p.gun==before[3] and p.worn==before[4],"Looking changed the gear")
		r.action(1,5,recipe*10+s)
		var now=Gear.equipped(p,s)
		var name=[Gear.ELEMENTS[now[2]],Gear.mod_name(now),Gear.TIERS[now[4]]][recipe-1]
		var change=""
		if p.stats[2]!=before[1]: change="MAG%+d "%(p.stats[2]-before[1])
		if absf(Gear.dps(p)-before[0])>=.05: change+="DPS%+.1f"%(Gear.dps(p)-before[0])
		check(now!=before[2] and next[0]==name and next[2]==change.strip_edges(),"Promised %s, got %s %s"%[next,name,change])
		if s>0 and recipe==3: check(next[1]=="+%d%% TO +%d%%"%[Gear.bonus(before[2]),Gear.bonus(now)],"Perk: "+next[1])
		for k in 3:
			check(next[k].length()<=15,"Too wide: "+next[k])
			for l in next[k]: check(l in Display.CHARS,"No letter "+l)
		seen[next[0]]=true
	check(seen.size()==6+16+4,"Only %d outcomes seen"%seen.size())

# Everything a player owns, worn or stored, as a count for each roll.
func owned(p,store):
	var all={}
	for g in store.stacks: all[Gear.code(g)]=store.stacks[g]
	for s in 5:
		var g=Gear.equipped(p,s)
		if not g.is_empty(): all[Gear.code(g)]=all.get(Gear.code(g),0)+1
	return all

func loadouts():
	var r=Run.new(47310)
	r.join(1)
	var p=r.state.players[1]
	var store=r.bags[0]
	p.bag=[90,90,90,90,90,90,90]
	for g in [[0,1,2,3,4,20],[19,5,5,7,0,1]]: check(Gear.uncode(Gear.code(g))==g,"Unpacked %s"%[Gear.uncode(Gear.code(g))])
	var vest=[8,1,1,1,1,3]
	var helm=[11,1,1,1,1,3]
	var rifle=[4,2,2,1,3,9]
	for g in [vest,helm,rifle]: store.deposit(p,g.duplicate())
	store.refresh(p)
	r.action(1,0,Run.SET)
	check(p.msg=="LOADOUT 1 IS EMPTY","Empty loadout said "+p.msg)
	r.action(1,0,Run.SET,true)
	var first=Gear.outfit(p)
	check(p.sets[0]==first and Gear.kept(p,p.gun),"Save the first loadout")
	# A second one, with other gear and another role.
	for g in [vest,helm,rifle]: r.action(1,1,store.order.find(g))
	r.action(1,0,0)
	r.action(1,0,2)
	r.action(1,0,Run.SET+1,true)
	var second=Gear.outfit(p)
	check(second!=first and p.worn[0]==vest and p.worn[1]==helm and p.gun==rifle,"Second loadout")
	var all=owned(p,store)
	var total=p.total
	p.clip=5
	var reserve=p.reserve
	p.cooldown=9.
	r.action(1,0,Run.SET)
	check(Gear.outfit(p)==first and p.worn[0].is_empty() and owned(p,store)==all and p.total==total+2,"Switch back: %s"%p.msg)
	check(p.clip==0 and p.reserve==reserve+5 and p.reload>0. and p.cooldown==9.,"Rounds or cooldown changed")
	# The same gun stays loaded, and wearing it twice does nothing.
	p.reload=0.
	p.clip=7
	r.action(1,0,Run.SET)
	check(p.clip==7 and p.reload==0. and p.msg.begins_with("ALREADY"),"Wearing the same loadout")
	# Loadout gear cannot be scrapped or let go, but it can be tuned and stays part of it.
	var at=store.order.find(rifle)
	p.page=at/Gear.ROWS
	store.refresh(p)
	r.action(1,1,at%Gear.ROWS,true)
	check(store.stacks.has(rifle) and p.msg=="PART OF LOADOUT 2","Scrapped part of a loadout: "+p.msg)
	r.action(1,1,Run.KEEP+at%Gear.ROWS)
	check(p.keep.is_empty() and p.msg=="PART OF LOADOUT 2","Marked twice: "+p.msg)
	r.action(1,0,Run.SET+1)
	r.action(1,5,10)
	check(p.gun[2]==3 and p.sets[1][3]==Gear.code(p.gun),"A tuned gun left its loadout")
	r.action(1,0,Run.SET)
	r.action(1,0,Run.SET+1)
	check(p.gun[2]==3 and p.msg=="LOADOUT 2","Switching to a tuned gun: "+p.msg)
	# If something is gone, the rest still changes.
	r.action(1,0,Run.SET)
	store.withdraw(p,helm)
	r.action(1,0,Run.SET+1)
	check(p.worn[0]==vest and p.worn[1].is_empty() and p.msg=="LOADOUT 2 / 1 MISSING","Missing helmet: "+p.msg)
	var path="user://set-check-%d.tmp"%OS.get_process_id()
	var copy=Run.new(7)
	check(r.save_run(path) and copy.read_run(path) and copy.state.players[1].sets==p.sets,"Loadouts were not saved")
	copy.action(1,0,Run.SET)
	check(Gear.outfit(copy.state.players[1])==p.sets[0],"Wear a loaded loadout")
	var good=p.sets
	for bad in [null,[],"x",[PackedInt32Array([1]),PackedInt32Array(),PackedInt32Array()],[PackedInt32Array([9,0,0,0,-1,-1,-1,-1]),PackedInt32Array(),PackedInt32Array()],[PackedInt32Array([0,0,0,-1,-1,-1,-1,-1]),PackedInt32Array(),PackedInt32Array()]]:
		if bad==null: p.erase("sets")
		else: p.sets=bad
		check(r.save_run(path) and copy.read_run(path) and copy.state.players[1].sets==Gear.no_sets(),"Old save with %s"%[bad])
	p.sets=good
	Run.Vault.erase(path)
	# Nothing is ever lost or doubled, whatever order things happen in.
	for i in 40: store.deposit(p,Gear.roll(r.rng,1+i%20) if i%2 else [8+i%12,i%6,i%4,i%5,i%5,1+i%20])
	store.refresh(p)
	for i in 1500:
		var count=0
		for n in owned(p,store).values(): count+=n
		var scrapped=0
		var before=p.total
		match r.rng.randi_range(0,5):
			0: r.action(1,0,Run.SET+r.rng.randi_range(0,2),true)
			1,2: r.action(1,0,Run.SET+r.rng.randi_range(0,2))
			3: r.action(1,1,r.rng.randi_range(0,7))
			4: r.action(1,1,-1)
			5: r.action(1,5,r.rng.randi_range(1,4))
		for n in owned(p,store).values(): scrapped-=n
		check(scrapped+count==0,"Step %d changed the number of items by %d"%[i,-scrapped-count])
		check(store.stacks.values().reduce(func(a,b):return a+b,0)==p.total,"Step %d lost count"%i)
		for s in 5: check(Gear.equipped(p,s).is_empty() or Gear.slot(Gear.equipped(p,s))==s,"Step %d put gear in the wrong place"%i)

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
	loadouts()
	previews()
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
