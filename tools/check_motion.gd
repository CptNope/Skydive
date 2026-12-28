extends SceneTree
const Run=preload("res://scripts/run.gd")
const Action=preload("res://scripts/action_clock.gd")
const P=preload("res://scripts/poses.gd")
const Gear=preload("res://scripts/gear.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Motion=preload("res://scripts/motion.gd")
var errors=0

func check(ok,reason):
	if not ok:
		errors+=1
		push_error(reason)

func _initialize():
	var sprites=Sprites.new()
	sprites.setup()
	var painter=Motion.new(sprites)
	var run=Run.new(47310)
	run.join(1)
	run.join(2)
	var s=run.state
	var p=s.players[1]
	for k in 16:
		var atlas=Image.new()
		check(atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/motion/%02d.png"%k))==OK,"Source sheet")
		atlas.convert(Image.FORMAT_RGBA8)
		check(atlas.get_size()==Vector2i(1024,2016),"Sheet shape")
		for view in 3:
			for frame in 48:
				var original=atlas.get_region(P.rect(view,frame))
				check(not original.is_invisible(),"Empty body")
				check(original.get_data()==Motion.BODIES.read(k,view,frame).get_data(),"Body %d/%d/%d differs from source"%[k,view,frame])
	print("Checked 2,304 baked poses")
	for gun in 8:
		for mod in 8:
			for view in 3:
				for f in [12,15,20,21,22,26,29,35,36,45,47]:
					var image=painter.render(0,view,f,[gun,0,mod%6,mod,mod%5,3],Gear.EMPTY)
					var area=image.get_used_rect()
					check(area.position.x>0 and area.position.y>0 and area.end.x<P.WIDTH and area.end.y<P.HEIGHT,"Clipping gun %d mod %d view %d frame %d"%[gun,mod,view,f])
	var gun_image=Image.create(24,12,false,Image.FORMAT_RGBA8)
	gun_image.fill_rect(Rect2i(1,4,22,4),Color.RED)
	var pivot=Vector2i(5,5)
	var at=Vector2i(2,-6)
	painter.canvas=Image.create(P.WIDTH,P.HEIGHT,false,Image.FORMAT_RGBA8)
	painter.stamp(gun_image,at,pivot,-75)
	check(not painter.canvas.is_invisible(),"Rotated part is visible")
	var expected=painter.canvas.get_data()
	for i in 2:
		painter.canvas.fill(Color(0,0,0,0))
		painter.stamp(gun_image,at,pivot,-75,true)
		check(painter.canvas.get_data()==expected,"Cached gear retains pivot and pixels")
	check(painter.turns.size()<=painter.TURN_LIMIT,"Equipment cache stays bounded")
	print("Checked weapon clearance for eight frames and eight mods")
	run.player_tick(p,[Vector2.RIGHT,Vector2.RIGHT,0],.016)
	check(Action.frame(p,"players",s.time,p.moving,1) in range(4,12),"Walk")
	run.player_tick(p,[Vector2.RIGHT,Vector2.RIGHT,2],.016)
	check(Action.frame(p,"players",s.time,p.moving,1) in range(12,20),"Sprint")
	run.fight(p,false)
	check(Action.frame(p,"players",s.time,false,1)==20,"Shot")
	s.time+=1.
	p.delay=0.
	p.clip=1
	run.player_tick(p,[Vector2.ZERO,Vector2.RIGHT,4],.016)
	p.reload*=.5
	check(Action.frame(p,"players",s.time,false,1)==30,"Reload")
	run.fight(p,true)
	check(Action.frame(p,"players",s.time+.2,false,1)==36,"Slash")
	p.hurt=0.
	p.shield=0.
	run.hurt(p,500)
	check(Action.frame(p,"players",s.time+.7,false,1)==47,"Downed player")
	run.interact(s.players[2],2.)
	check(p.hp>0 and Action.frame(p,"players",s.time+1.,false,1)<40,"Revive")
	var npc=run.ecology.add(run,0,p.pos+Vector2(35,0))
	var id=run.ecology.next_id
	run.ecology.hit(run,id,500.)
	check(s.falls.size()==1 and s.drops[-id][2]==npc.kit,"Resident death and bag")
	run.undead(p.pos+Vector2.RIGHT*65,0)
	var z=s.mobs[run.serial]
	z.shoot_at=0.
	z.rounds=2
	p.shield=0.
	p.hurt=0.
	var hp=p.hp
	run.ranged_infected(run.serial,z,p,65.)
	check(p.hp<hp and Action.frame(z,"mobs",s.time,false,1)==20,"Armed infected shot")
	check(Action.frame(z,"mobs",s.time+.8,false,1) in range(26,34),"Infected reload")
	run.zap(run.serial,800.,null)
	check(s.falls.size()==2 and s.drops[run.serial][2]==z.kit,"Zombie death and bag")
	for i in 20: Action.drop(s,z,"mobs")
	check(s.falls.size()==Action.MAX_FALLS,"Bounded queue")
	s.time+=Action.LINGER
	run.tick(.016)
	check(s.falls.is_empty(),"Expired poses")
	print("Motion failures ",errors)
	quit(int(errors>0))
