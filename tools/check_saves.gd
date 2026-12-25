extends SceneTree
# Works in its own folder under user://. Player saves are never opened.
const Run=preload("res://scripts/run.gd")
const Vault=preload("res://scripts/vault.gd")
const Gear=preload("res://scripts/gear.gd")
var errors=0
var folder="user://save-check-%d/"%OS.get_process_id()

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func put(path,bytes):
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

func world(seed_value,seconds=5.):
	var r=Run.new(seed_value)
	r.join(1)
	r.state.players[1].shield=900.
	while r.state.time<seconds: r.tick(.05)
	return r

func same(a,b,what):
	var left=a.pack()
	var right=b.pack()
	for i in left.size():
		check(left[i]==right[i],"%s: value %d changed"%[what,i])

# Both files were written by the save code of the named public revision.
func fixtures():
	for row in [["v1-prototype",[[25,27,4],[23,27,0],[22,27,1],[26,27,2],[26,28,3],[22,28,7]],4,17],
		["v1-settlements",[[25,27,4],[23,27,0],[22,27,1],[26,27,2],[26,28,3],[22,28,7],[18,42,3],[10,12,3],[39,21,3],[20,42,3],[12,12,3],[41,21,3],[17,43,0]],6,20]]:
		var path=folder+row[0]+".sav"
		put(path,FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://tools/fixtures/%s.bin"%row[0])))
		var r=Run.new(1)
		check(r.read_run(path),row[0]+" did not load")
		var p=r.state.players[1]
		check(r.state.seed==47310 and is_equal_approx(r.state.time,34.),row[0]+" seed or time")
		check(p.bag==[68,90,90,30,29,82,83] and p.gun==[0,0,0,0,1,1] and p.clip==16 and p.reserve==120,row[0]+" supplies")
		check(r.bags[0].order.size()==7 and r.bags[0].stacks.size()==7 and p.total==7,row[0]+" stored guns")
		check(r.state.builds.size()==row[1].size() and r.state.plots.size()==row[2],row[0]+" structure count")
		for b in row[1]:
			var c=Vector2i(b[0],b[1])
			check(r.state.builds.has(c) and r.state.builds[c][0]==b[2],row[0]+" structure %s"%c)
			check(r.map.blocked.has(c)==Run.Forest.TOOLS[b[2]][5],row[0]+" collision %s"%c)
		check(r.state.event.boss==row[3] and r.state.mobs.has(row[3]) and r.state.event.wave==3,row[0]+" boss fight")
		# Upgrade in place. The old file has to survive as the backup.
		check(r.save_run(path) and Vault.read(path+".bak").status=="ok",row[0]+" upgrade")
		var next=Run.new(1)
		check(next.read_run(path),row[0]+" reload")
		same(r,next,row[0])
		for i in 200:
			r.tick(.05)
			next.tick(.05)
		same(r,next,row[0]+" after ten more seconds")
		check(is_equal_approx(r.state.time,44.),row[0]+" did not resume")
		Vault.erase(path)
	print("Loaded, upgraded and resumed saves from two older revisions, boss fight included")

func interruptions():
	var path=folder+"slot.sav"
	var first=world(47310)
	var second=world(47310,9.)
	check(first.save_run(path,{"name":"FIRST"}),"First write")
	var good=FileAccess.get_file_as_bytes(path)
	# Stop at every kind of place inside the side file.
	check(Vault.stage(path,second.pack(),{"name":"SECOND"}),"Stage")
	var side=FileAccess.get_file_as_bytes(path+".tmp")
	var stops=range(0,96)+range(96,side.size(),211)+[side.size()-1]
	for n in stops:
		put(path+".tmp",side.slice(0,n))
		check(Vault.read(path+".tmp").status!="ok","Accepted %d of %d bytes"%[n,side.size()])
		var found=Vault.recover(path)
		check(found.source=="slot" and found.meta.name=="FIRST","Torn write at %d hid the old run"%n)
	check(FileAccess.get_file_as_bytes(path)==good,"Interrupted write touched the slot")
	# Stop between the two renames.
	check(Vault.stage(path,second.pack(),{"name":"SECOND"}) and Vault.rotate(path),"Rotate")
	var found=Vault.recover(path)
	check(not FileAccess.file_exists(path) and found.source=="tmp" and found.meta.name=="SECOND","Lost the run between renames")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
	check(Vault.recover(path).meta.name=="FIRST","Lost the backup between renames")
	check(second.save_run(path,{"name":"SECOND"}) and Vault.recover(path).source=="slot","Next save after an interruption")
	check(Vault.read(path+".bak").meta.name=="FIRST","Backup lost by the next save")
	# Damage in the finished slot falls back, and saving again keeps the good backup.
	var bytes=FileAccess.get_file_as_bytes(path)
	for i in range(0,bytes.size(),613):
		var bad=bytes.duplicate()
		bad[i]^=16
		put(path,bad)
		check(Vault.read(path).status!="ok","Accepted a flipped bit at %d"%i)
	bytes[bytes.size()/2]^=1
	put(path,bytes)
	check(Vault.recover(path).source=="bak" and Vault.recover(path).meta.name=="FIRST","No fallback from damage")
	check(second.save_run(path,{"name":"THIRD"}) and Vault.read(path+".bak").meta.name=="FIRST","Damaged slot replaced the backup")
	Vault.erase(path)
	print("Checked %d torn writes, both rename gaps and damaged slots"%stops.size())

func rejects():
	var path=folder+"bad.sav"
	var r=world(5)
	var before=var_to_bytes(r.pack())
	var cases=[PackedByteArray(),PackedByteArray([1,2,3]),"not a save at all".to_utf8_buffer()]
	for value in [null,7,[1,2],[1]+range(13),{"seed":4}]:
		var body=var_to_bytes(value)
		var length=PackedByteArray([0,0,0,0])
		length.encode_u32(0,body.size())
		cases.append(length+body)
	for bytes in cases:
		put(path,bytes)
		check(Vault.read(path).status=="damaged" and not r.read_run(path),"Accepted invalid data")
	for change in ["players","broken","seed","builds"]:
		var data=r.pack().duplicate()
		data[1]=data[1].duplicate()
		data[1].erase(change)
		check(not Vault.valid(data) and not Vault.write(path,data),"Accepted a run without "+change)
	check(var_to_bytes(r.pack())==before,"A rejected file changed the current run")
	check(not Run.new(1).read_run(folder+"missing.sav"),"Loaded a missing file")
	# A future file is reported and left alone, even with a readable backup.
	Vault.erase(path)
	r.save_run(path)
	r.save_run(path)
	var future=FileAccess.get_file_as_bytes(path)
	future.encode_u32(4,4)
	put(path,future)
	check(Vault.recover(path).status=="newer","Future version not reported")
	check(not r.save_run("user://no-such-folder-%d/x.sav"%OS.get_process_id()),"Reported success without a folder")
	Vault.erase(path)
	print("Rejected invalid, incomplete and future files")

func large():
	var path=folder+"large.sav"
	var r=world(47310)
	var p=r.state.players[1]
	for i in 15000: r.bags[0].deposit(p,Gear.roll(r.rng,1+i%20))
	for i in 40: r.bags[0].deposit(p,[7,5,5,7,4,20])
	r.bags[0].refresh(p)
	var start=Time.get_ticks_msec()
	check(r.save_run(path,{"name":"HOARD"}),"Large save")
	var wrote=Time.get_ticks_msec()-start
	start=Time.get_ticks_msec()
	var listed=Vault.recover(path,false)
	var peek=Time.get_ticks_msec()-start
	check(listed.meta.name=="HOARD" and listed.data.is_empty(),"Slot summary")
	var next=Run.new(1)
	check(next.read_run(path),"Large load")
	same(r,next,"Large inventory")
	check(next.bags[0].stacks[[7,5,5,7,4,20]]>=40,"Duplicate stack")
	var q=next.state.players[1]
	for search in ["LUNA SMG","MYTHIC","NOTHING LIKE THIS",""]:
		for pair in [[r,p],[next,q]]:
			pair[1].search=search
			pair[1].page=99999
			pair[0].bags[0].refresh(pair[1])
		check(p.stock==q.stock and p.found==q.found and p.pages==q.pages,"Search changed: "+search)
	print("Saved %d guns in %d distinct stacks. %d KB, write %d ms, list %d ms"%[p.total,r.bags[0].order.size(),FileAccess.get_file_as_bytes(path).size()/1024,wrote,peek])
	Vault.erase(path)

func gear_of(p,bag):
	return [p.bag.duplicate(),p.gun.duplicate(),p.worn.duplicate(true),p.lv,p.kits,p.reserve,p.style.duplicate(),bag.order.duplicate(true),bag.stacks.duplicate(true)]

# One guest is present and one has left when the host saves.
func squads():
	var path=folder+"squad.sav"
	var r=world(47310)
	var host=gear_of(r.state.players[1],r.bags[0])
	var expected={}
	for id in [52,53,54]:
		r.join(id)
		var p=r.state.players[id]
		p.bag=[id,1,2,3,4,5,6]
		p.lv=id-50
		for i in id-50: r.bags[p.slot].add_gun(p,r.rng)
		if id<54:
			r.owners[id]=("friend %d"%id).sha256_text()
			expected[r.owners[id]]=gear_of(p,r.bags[p.slot])
	r.park(53)
	var players=r.state.players.size()
	check(r.save_run(path,{"name":"SQUAD"}) and r.state.players.size()==players,"Saving changed the live squad")
	var raw=FileAccess.get_file_as_bytes(path)
	check(raw.decode_u32(4)==3 and Vault.recover(path,false).meta.squad==2,"Squad file version or count")
	var next=Run.new(1)
	check(next.read_run(path),"Squad world did not load")
	check(next.state.players.keys()==[1] and gear_of(next.state.players[1],next.bags[0])==host,"Host changed")
	check(next.parked.size()==2,"Squad size")
	for owner in expected:
		check(gear_of(next.parked[owner].player,next.parked[owner].bag)==expected[owner],"A friend's gear changed")
	# Playing alone in between must not forget them.
	for i in 40: next.tick(.05)
	check(next.save_run(path),"Second save")
	next=Run.new(1)
	check(next.read_run(path) and next.parked.size()==2,"Solo play lost the squad")
	var owner=expected.keys()[0]
	next.join(7)
	check(next.unpark(9,next.parked[owner]) and gear_of(next.state.players[9],next.bags[next.state.players[9].slot])==expected[owner],"Return after loading")
	for i in 40: next.tick(.05)
	# Visitors cannot grow the file without limit.
	for i in 30:
		next.join(100+i)
		next.owners[100+i]=str(i).sha256_text()
		next.park(100+i)
	check(next.parked.size()==Run.MAX_PARKED,"Unlimited visitors kept")
	var bad=r.pack()
	bad[Vault.SQUAD][expected.keys()[0]][0].erase("bag")
	check(not Vault.valid(bad),"Accepted a broken squad record")
	var solo=world(47310)
	check(solo.save_run(path) and FileAccess.get_file_as_bytes(path).decode_u32(4)==2,"Solo saves changed version")
	Vault.erase(path)
	print("Saved a squad of three, played on alone and returned a friend's gear")

# A save can be requested on any tick, including the ones that reset a timer.
func soak():
	for seed_value in [812,47310]:
		var r=world(seed_value,0.)
		var p=r.state.players[1]
		p.bag=[90,90,90,90,90,90,90]
		r.build(1,r.map.cell(p.pos)+Vector2i(1,1),4,false)
		var refused=0
		for i in 6000:
			p.shield=900.
			p.hp=100
			if i%1500==200: r.controls[1]=[Vector2.ZERO,Vector2.RIGHT,256]
			else: r.controls[1]=[Vector2.from_angle(i/90.)*.4,Vector2.from_angle(i/30.),1+(4 if i%200==0 else 0)]
			r.tick(.05)
			if not Vault.valid(r.pack()): refused+=1
		check(r.state.result=="" and is_equal_approx(r.state.time,300.),"Soak ended early")
		check(refused==0,"Seed %d could not be saved on %d ticks"%[seed_value,refused])
	print("Every tick of two five-minute runs could be saved")

func press(game,key,letter=""):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	if letter!="": e.unicode=letter.unicode_at(0)
	game._input(e)

# Drive the real controller through its keyboard handling.
func screens():
	Vault.root=folder
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	put(Vault.path(1),FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://tools/fixtures/v1-prototype.bin")))
	press(game,KEY_F9)
	check(game.screen=="saves" and game.save_rows.size()==4 and game.selected==1,"Load screen did not find the old save")
	press(game,KEY_ENTER)
	check(game.screen=="play" and game.state.seed==47310 and game.run_slot==1,"Old save did not load from the list")
	press(game,KEY_F5)
	var moving=game.state.time
	for i in 5: await physics_frame
	check(game.state.time>moving,"World stopped after F5")
	check(game.screen=="play" and Vault.read(Vault.path(1)).meta.run==game.run_id and Vault.read(Vault.path(1)+".bak").status=="ok","F5 did not update the old slot")
	game.reset_net()
	game.page("menu")
	# A new run must not replace that slot without a second confirmation.
	game.roll_seed=812
	game.start_run("SOLO")
	press(game,KEY_F5)
	check(game.screen=="saves" and game.save_rows[game.selected].slot==2,"First save did not suggest an empty slot")
	var frozen=game.state.time
	for i in 5: await physics_frame
	check(game.state.time==frozen,"World ran behind the save screen")
	press(game,KEY_N)
	for l in "Fort 9": press(game,KEY_A,l)
	press(game,KEY_ENTER)
	press(game,KEY_UP)
	press(game,KEY_ENTER)
	check(game.screen=="saves" and Vault.read(Vault.path(1)).meta.seed==47310,"Overwrote another run on the first press")
	press(game,KEY_DOWN)
	press(game,KEY_UP)
	press(game,KEY_ENTER)
	check(Vault.read(Vault.path(1)).meta.seed==47310,"Confirmation survived moving away")
	press(game,KEY_DOWN)
	press(game,KEY_ENTER)
	check(game.screen=="play" and game.run_slot==2 and Vault.read(Vault.path(2)).meta.name=="FORT 9","Named save")
	# Autosave on the clock and on leaving. It must resume into slot 2.
	game.state.players[1].shield=900.
	game.state.time=game.next_autosave
	await physics_frame
	await physics_frame
	var auto=Vault.read(Vault.path(0))
	check(auto.status=="ok" and auto.meta.seed==812 and auto.meta.name=="FORT 9","No timed autosave")
	game.state.time+=30.
	var left=game.state.time
	press(game,KEY_ESCAPE)
	game.choose(game.menu_items().find("MAIN MENU"))
	check(game.screen=="menu" and game.state.is_empty() and Vault.read(Vault.path(0)).meta.time>=left,"Leaving did not autosave")
	press(game,KEY_F9)
	check(game.save_rows[game.selected].slot in [0,2],"Newest run not selected")
	game.load_slot(0)
	check(game.run_slot==2 and game.run_name=="FORT 9","Autosave forgot its slot")
	# An autosave and a manual save can carry the same time. Prefer the manual one.
	var twin=game.run.pack()
	for slot in [0,2]: Vault.write(Vault.path(slot),twin,{"name":"TWIN","run":game.run_id,"slot":2,"saved":5000000000})
	game.reset_net()
	game.page("menu")
	press(game,KEY_F9)
	check(game.save_rows[game.selected].slot==2,"A tie selected the autosave")
	game.load_slot(2)
	# If another run now owns slot 2, F5 has to ask instead of replacing it.
	Vault.write(Vault.path(2),world(99).pack(),{"name":"OTHER","run":"other","slot":2,"saved":1})
	press(game,KEY_F5)
	check(game.screen=="saves" and Vault.read(Vault.path(2)).meta.name=="OTHER","F5 replaced a run it did not own")
	press(game,KEY_ESCAPE)
	# Defeat keeps the last playable autosave. A brand new run does not replace it.
	game.state.result="SIGNAL LOST"
	check(game.keep_run()=="","Autosaved a finished run")
	game.start_run("SOLO")
	check(game.keep_run()=="" and Vault.read(Vault.path(0)).meta.time>=left,"A new run replaced the autosave at once")
	game.reset_net()
	game.page("menu")
	put(Vault.path(3),"junk".to_utf8_buffer())
	press(game,KEY_F9)
	game.selected=3
	press(game,KEY_ENTER)
	check(game.screen=="saves" and game.status!="" and game.run==null,"Damaged slot did not explain itself")
	for i in 4: Vault.erase(Vault.path(i))
	game.mixer.silence()
	await create_timer(.3).timeout
	game.queue_free()
	for i in 3: await process_frame
	print("Checked load, first save, naming, overwrite confirmation, F5, autosave and defeat through the menus")

func _initialize():
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(folder))
	fixtures()
	interruptions()
	rejects()
	large()
	squads()
	soak()
	await screens()
	# The game keeps the list of learned tips beside the saves.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder+"guide.cfg"))
	check(DirAccess.get_files_at(folder).is_empty(),"Left files behind")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Save failures ",errors)
	quit(1 if errors else 0)
