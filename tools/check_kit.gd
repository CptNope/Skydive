extends SceneTree
# The large field kit: every button, on the real game, with a mouse and by touch.
const Vault=preload("res://scripts/vault.gd")
const Kit=preload("res://scripts/bigkit.gd")
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
var errors=0
var g
var p

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func draw():
	g.queue_redraw()
	await process_frame
	await process_frame

func click(at,button=MOUSE_BUTTON_LEFT):
	if g.pads.device==2: g.pads.click(g,at,button)
	else:
		var e=InputEventMouseButton.new()
		e.position=at
		e.button_index=button
		e.pressed=true
		g._input(e)
	await draw()

func hit(what):
	for h in g.hot:
		if h[1]==what:
			await click(h[0].get_center())
			return
	check(false,"No button "+what)

func open(tab):
	g.open_book(tab)
	await draw()

func _initialize():
	Vault.root="user://kit-check/"
	DirAccess.make_dir_recursive_absolute(Vault.root)
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.guide.on=false
	g.prefs.large=true
	g.roll_seed=47310
	g.start_run("SOLO")
	p=g.state.players[1]
	widths()
	for device in [0,2]:
		g.pads.device=device
		await pages(device==2)
	g.pads.device=0
	g.page("menu")
	g.reset_net()
	for name in ["settings.cfg","guide.cfg"]: DirAccess.remove_absolute(Vault.root+name)
	DirAccess.remove_absolute(Vault.root)
	print("Kit failures ",errors)
	quit(1 if errors else 0)

# Twelve pixels a letter. The list is 330 wide and the panel beside it 290.
func widths():
	var item=[0,0,0,0,0,20]
	for frame in 20:
		for maker in 6:
			item[0]=frame
			item[1]=maker
			var text=Gear.title(item)
			check(text.length()<=22,"Gear name too wide: "+text)
			for mod in 8:
				for element in Gear.ELEMENTS.size():
					item[2]=element
					item[3]=mod
					var line=Gear.ELEMENTS[element]+" / "+Gear.mod_name(item)
					check(line.length()<=23,"Element line too wide: "+line)
	for r in Gear.RECIPES: check(r[0].length()<=12,"Recipe too wide: "+r[0])
	for i in Kit.Looks.FIELDS.size():
		check(Kit.Looks.FIELDS[i].length()<=8,"Field too wide")
		for text in Kit.Looks.OPTIONS[i]: check(text.length()<=17,"Look too wide: "+text)
	for list in Kit.HINTS:
		for text in list: check(text.length()<=52,"Hint too wide: "+text)
	for job in [[0,5],[0,6],[0,2],[1,0],[2,2],[2,3],[2,4],[3,0]]:
		check((Kit.Contracts.title({"type":job[0],"what":job[1]})+" 10/18").length()<=27,"Job too wide")

func pages(touch):
	var who=" by touch" if touch else " with a mouse"
	p.bag=[40,20,9,20,9,20,20]
	await open(0)
	var job=p.job
	await click(g.buttons[0].get_center())
	check(p.job==posmod(job+1,8),"Next job"+who)
	await hit("less0")
	check(p.job==job,"Previous job"+who)
	# Loadouts: fill one, wear another, and ask before saving over.
	p.sets=g.Gear.no_sets()
	await click(g.buttons[3].get_center())
	check(p.sets[0]==g.Gear.outfit(p),"Fill a loadout"+who)
	await click(g.buttons[0].get_center())
	await click(g.buttons[4].get_center())
	await click(g.buttons[3].get_center())
	check(p.job==job and not p.sets[1].is_empty(),"Wear a loadout"+who)
	var kept=p.sets[1].duplicate()
	if touch:
		g.pads.click(g,g.buttons[4].get_center(),MOUSE_BUTTON_RIGHT)
		check(p.sets[1]==kept and g.asking(1),"Saved over without asking"+who)
		g.pads.click(g,g.buttons[4].get_center(),MOUSE_BUTTON_RIGHT)
		check(p.sets[1]==p.sets[0] and not g.asking(1),"Save over"+who)
	await hit("tab1")
	check(g.book_tab==1,"Open guns"+who)
	# Eleven spare guns make two pages.
	while p.pages<2: g.run.bags[p.slot].add_gun(p,g.run.rng)
	p.page=0
	g.run.bags[p.slot].refresh(p)
	await draw()
	await hit("page+")
	check(p.page==1,"Next page"+who)
	await hit("page-")
	check(p.page==0,"Previous page"+who)
	var total=p.total
	var gun=p.gun.duplicate()
	if touch:
		await click(g.buttons[1].get_center())
		check(g.selected==1 and p.gun==gun and p.total==total,"A tap equipped a gun straight away")
	else: g.selected=1
	var chosen=p.stock[1][0].duplicate()
	await hit("use")
	check(p.gun==chosen,"Equip"+who)
	var scrap=p.bag[0]
	total=p.total
	await hit("alt")
	check(p.total==total-1 and p.bag[0]>scrap,"Scrap"+who)
	# Keep one, fail to scrap it, then clear out the rest of the lowest quality.
	if p.spare.is_empty(): g.run.bags[p.slot].deposit(p,[1,2,3,4,0,1])
	g.run.bags[p.slot].refresh(p)
	await draw()
	var held=p.stock[g.selected][0].duplicate()
	await hit("keep")
	total=p.total
	await hit("alt")
	check(p.stock[g.selected][2] and p.total==total,"Scrapped a kept item"+who)
	if p.spare.is_empty(): g.run.bags[p.slot].deposit(p,[1,2,3,4,0,1])
	g.run.bags[p.slot].refresh(p)
	await draw()
	var spare=p.spare.duplicate()
	await hit("clear")
	check(p.total>=total and g.sure(),"Cleared out without asking"+who)
	await hit("clear")
	check(p.spare!=spare and g.run.bags[p.slot].stacks.has(held) and not g.sure(),"Clear out"+who)
	# Waiting too long, or finding something new, means asking again.
	g.run.bags[p.slot].deposit(p,[1,2,3,4,0,1])
	g.run.bags[p.slot].refresh(p)
	await draw()
	await hit("clear")
	g.run.bags[p.slot].deposit(p,[1,2,3,4,0,1])
	g.run.bags[p.slot].refresh(p)
	total=p.total
	await draw()
	await hit("clear")
	check(p.total==total and g.sure(),"A new find went with the rest"+who)
	g.elapsed+=5.
	await hit("clear")
	check(p.total==total,"An old question was still open"+who)
	g.clear_until=0.
	await hit("tab2")
	var kits=p.kits
	if touch:
		await click(g.buttons[5].get_center())
		check(g.selected==5 and p.kits==kits,"A tap crafted straight away")
	else: g.selected=5
	await draw()
	await hit("use")
	check(p.kits==kits+1,"Craft"+who)
	await hit("tab3")
	await hit("watch1")
	check(g.screen=="watch" and g.watch_kind==1,"Watch the Growers"+who)
	await open(4)
	var hair=p.style[1]
	await click(g.buttons[1].get_center())
	check(p.style[1]!=hair,"Change hair"+who)
	await hit("less1")
	check(p.style[1]==hair,"Change it back"+who)
	await hit("tab5")
	g.run.bags[p.slot].award(p,g.run.rng,1)
	await click(g.buttons[1].get_center())
	check(g.selected==1,"Choose a slot"+who)
	var before=p.worn[0].duplicate()
	await hit("tune")
	check(p.worn[0][2]!=before[2],"Tune"+who)
	await hit("refit")
	check(p.worn[0][3]!=before[3],"Refit"+who)
	if before[4]<4:
		await hit("upgrade")
		check(p.worn[0][4]==before[4]+1,"Upgrade"+who)
	await hit("remove")
	check(p.worn[0].is_empty(),"Remove"+who)
	await hit("close")
	check(g.screen=="play","Close"+who)
	# Two bags. Take one item, change bag, then take everything.
	g.state.drops.clear()
	for i in 2: g.state.drops[900+i]=[p.pos+Vector2(i*5,0),3,Salvage.roll(1,i+1,6,3),0.]
	g.drop_refresh=0.
	g.drop_markers()
	g.open_fallen()
	await draw()
	var first=g.loot_id
	var count=g.state.drops[first][2].size()/6
	await hit("use")
	check(g.state.drops[first][2].size()/6==count-1,"Take one"+who)
	g.drop_markers()
	await draw()
	await hit("bag+")
	check(g.loot_id!=first,"Next bag"+who)
	var second=g.loot_id
	await hit("all")
	check(not g.state.drops.has(second),"Take all"+who)
	g.page("play")
	g.state.drops.clear()
