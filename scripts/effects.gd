extends RefCounted
const F=preload("res://scripts/forest.gd")
const Beacon=preload("res://scripts/beacon.gd")
const SEA=Color("75e3e5")
const FIRE=Color("ff8749")
const ASH=Color("dfcda3")
const FAR=Vector2(-8000,-8000)

var halo=GradientTexture2D.new()
var edge=GradientTexture2D.new()
var effects=true

func setup(art):
	for texture in [halo,edge]:
		texture.gradient=Gradient.new()
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(0.5,0.5)
		texture.fill_to=Vector2(1.,0.5)
		texture.width=128
		texture.height=128
	halo.gradient.offsets=PackedFloat32Array([0.,0.33,0.69,1.0])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.5),Color(1,1,1,.12),Color(1,1,1,0)])
	edge.fill_to=Vector2.ONE
	edge.gradient.offsets=PackedFloat32Array([0.,0.5,0.8,1.0])
	edge.gradient.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,.08),Color(1,1,1,.58),Color.WHITE])
	monster(art)

func monster(art):
	# Pixel rows are mirrored to form the skull, antlers and ember ribs.
	var palette={"#":"141628","r":"73363c","o":"e85031","y":"ffc45b","b":"452337","w":"ffe6b5","s":"988477","g":"4d4559"}
	var rows=[
		"..#............",
		"..#s#......#...",
		"..#ss#....#w#..",
		"#..#ws#...#s#..",
		"#s##wws###ws#..",
		".#ssssswwss#...",
		"..####wsss#..##",
		".....##sw####ss",
		"......#sw##swww",
		"...#..##s#swwww",
		"..#o#..##sswsww",
		".#oy#..#rs####s",
		".#yo#..#rs#yyyo",
		"#yyo####rssoooo",
		"#yo##gg##ss#rss",
		"#or#gggg##s#sww",
		".##gssggg##s#s#",
		".#ggggbbrr##s#s",
		".#ggbb##ror####",
		".##bb#gg#byorr#",
		"..###ggg#broyyo",
		"..#ggggg#rr#oyy",
		".#ggbbb##gbbroo",
		".#gbbbr#.#ggg##",
		".#brrro#.#bbggg",
		".#royoo#.#bbbbb",
		".##orrr#..#gggg",
		".#s#ss##..#gbb#",
		".##.##...#gggb#",
		".........#gbbb#",
		"........##bbrr#",
		"........#rrooo#",
		"........#rrrbb#",
		".......##bbbbb#",
		".......########"]
	for f in 3:
		var image=Image.create(30,37,false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in 15:
				var ch=rows[y][x]
				if ch==".": continue
				for side in 2:
					var stride=int(y>27 and f==side+1)*2
					var flame=int(x<6 and y<17 and y>7 and f==side+1)
					image.set_pixel(x if side==0 else 29-x,y+stride-flame,Color(palette[ch]))
		art["horn"+str(f)]=ImageTexture.create_from_image(image)

func project(d,at,h=0.0):
	if not d.spatial():
		var pt=at-d.camera-Vector2(0,h*32.)
		return d.CENTRE+(pt-d.CENTRE)*d.overhead_scale()
	var world=d.world3d
	var q=world.point(at,h)
	if world.cam.is_position_behind(q): return FAR
	var pos=world.cam.unproject_position(q)
	if not pos.is_finite() or pos.length()>2600: return FAR
	return pos.round()

func glow(d,p,r,c,strength):
	if p.x< -r or p.x>640+r or p.y< -r or p.y>360+r: return
	d.draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,strength))

func sky(d):
	var s=d.state
	var now=s.time
	var cycle=d.mixer.weather(s)
	var night=cycle[1]
	var storm=cycle[2]
	if not effects: return
	var lighting=d.lighting
	d.draw_texture_rect(edge,Rect2(0,0,640,360),false,Color(.045,.03,.15,.47+night*.19))
	var p=s.players[d.local_id]
	var origin=project(d,p.pos,.45) if d.view_mode<2 or not d.spatial() else Vector2(320,210)
	glow(d,origin,154,Color("ffe1ac"),.05+.065*night)
	for light in lighting.sources:
		var kind=light[6]
		var at=light[1]*32.
		var distance=at.distance_to(p.pos)
		if distance>540 and d.screen!="watch": continue
		if distance>48. and d.screen!="watch" and not lighting.clear_ray(p.pos/32.,light[1]): continue
		if distance<6. and kind==lighting.TORCH:
			if d.spatial() and d.view_mode==2: continue
			if not d.spatial(): at.x-=8.
			elif d.view_mode==1: at+=Vector2(5.5,-5.5)
			else: at+=Vector2(d.look.y,-d.look.x)*7.7
		var h=light[3]
		if kind==lighting.HEARTH: h=.47
		var q=project(d,at,h)
		if q==FAR: continue
		var scale_factor=1.
		if d.spatial():
			var top=project(d,at,h+.4)
			if top==FAR: continue
			scale_factor=clampf(q.distance_to(top)/17.,.43,2.8)
		else: scale_factor=d.overhead_scale()
		var r=light[2]*16.*scale_factor
		var energy=light[5]
		glow(d,q,r,light[4],minf(.33,energy*.134))
		glow(d,q,r*.35,light[4],minf(.3,energy*.111))
		if kind in [lighting.HEARTH,lighting.TORCH]:
			for j in 6:
				var age=fposmod(j*.167+now*.69,1.)
				var loc=q+Vector2(sin(age*7.+j*3.+now)*9.+age*storm*13.,-age*32.)*scale_factor
				d.box(loc.x,loc.y,1+int(scale_factor),2,Color(d.GOLD,1.-age))
	if not d.map.scars.has(F.CENTER) and p.pos.distance_to(F.BASE)<550:
		var pos=project(d,F.BASE,2.66)
		glow(d,pos,31,Color("ff893d"),.44+.24*sin(5*now))
	for c in d.map.targets:
		if s.loot.get(c,-1)!=0 or d.map.pos(c).distance_to(p.pos)>385: continue
		glow(d,project(d,d.map.pos(c),.24),34,d.GOLD,0.36+.10*cos(4*now))
	for shot in s.shots:
		var q=project(d,shot[0]+shot[0].direction_to(shot[1])*17,.42)
		var col=Color(shot[3]) if shot.size()>3 else FIRE
		glow(d,q,42,col,.44)
		var end=project(d,shot[1],.44)
		if end!=FAR and shot.size()>3:
			var t=clampf((now-shot[2])*9.,0.,1.)
			var element=d.Gear.TINT.find(shot[3])
			var fade=Color(col,1.-t*.8)
			match element:
				1:
					for n in 6:
						var ray=Vector2.from_angle(n*TAU/6.)
						d.draw_line(end+ray*3,end+ray*(5+t*9),fade,1.)
				2:
					for n in 7:
						var ember=end+Vector2(n*2-6,-t*(6+n%3*7))
						d.box(ember.x,ember.y,2,4,fade)
				3:
					if q!=FAR:
						var last=q
						for n in range(1,9):
							var point=q.lerp(end,n/8.)
							if n<8: point+=Vector2(3,-4)*(1 if n%2==0 else -1)
							d.draw_line(last,point,fade,1.)
							last=point
				4:
					if q!=FAR:
						for n in 4:
							var v=end.lerp(q,fmod(t+n*.25,1.))
							d.box(v.x,v.y,3,3,fade)
				5:
					d.draw_arc(end,3+t*16,0,TAU,12,fade,2.)
				_:
					for n in 5:
						var v=end+Vector2.from_angle(n*TAU/5.+now)*(3.+t*8.)
						d.box(v.x,v.y,2,2,fade)
	for j in 48:
		var x=fposmod(57*j+now*6+sin(now*0.7+j)*9-d.camera.x*.28,640.)
		var y=fposmod(89*j-now*(j%6+4)-d.camera.y*.25,360.)
		var shine=sin(now*2+j)*.28+.4
		d.box(x,y,1+j%2,1,Color(ASH.lerp(SEA,night),shine*(1.-storm)))
	for j in int(storm*132):
		var x=fposmod(j*163.-now*67.,640.)
		var y=fposmod(j*79.+now*(310.+17*(j%7)),360.)
		d.draw_line(Vector2(x,y),Vector2(x-1.7,y+6+j%7),Color(.76,.88,1.,.1+j%4*.035))

func ring(d,at,radius,col):
	var last=FAR
	for j in 49:
		var pos=project(d,at+Vector2.from_angle(j*TAU/48)*radius,.085)
		if pos!=FAR and last!=FAR and last.distance_to(pos)<260:
			d.draw_line(last,pos,col,2)
		last=pos

# Ground shapes are lists of points, so every camera shows them the same way.
func ground_line(d,points,col,width=2.):
	var last=FAR
	for at in points:
		var pos=project(d,at,.085)
		if pos!=FAR and last!=FAR and last.distance_to(pos)<420: d.draw_line(last,pos,col,width)
		last=pos

func ground_fill(d,points,col):
	var shape=PackedVector2Array()
	for at in points:
		var pos=project(d,at,.06)
		if pos==FAR: return
		shape.append(pos)
	if not Geometry2D.triangulate_polygon(shape).is_empty(): d.draw_colored_polygon(shape,col)

static func circle(at,radius):
	return range(33).map(func(j):return at+Vector2.from_angle(j*TAU/32.)*radius)

static func lane(e,part):
	var side=e.aim.orthogonal()*Beacon.LANE
	var end=e.from+e.aim*(e.reach+22.)*part
	return [e.from+side,end+side,end-side,e.from-side,e.from+side]

static func cone(e,radius):
	var turn=e.aim.angle()
	return [e.from]+range(13).map(func(j):return e.from+Vector2.from_angle(turn+Beacon.ARC*(j/6.-1.))*radius)+[e.from]

func boss_warning(d,e,player):
	var s=d.state
	var kind=Beacon.attack(e)
	if not e.get("blast",[]).is_empty() and s.time-e.blast[1]<.45 and e.blast[0]!=Beacon.SLAM:
		var t=(s.time-e.blast[1])/.45
		if e.blast[0]==Beacon.CHARGE: ground_line(d,lane(e,1.),Color(ASH,1.-t),3.)
		else:
			ground_fill(d,cone(e,Beacon.FLAME*minf(1.,.35+t*2.)),Color(FIRE,.5*(1.-t)))
			for n in 34:
				var way=Vector2.from_angle(e.aim.angle()+Beacon.ARC*(fposmod(n*.618,1.)*2.-1.))
				var pos=project(d,e.from+way*Beacon.FLAME*minf(1.,(n%7+3)/9.*(t*1.8+.3)),.1+t*(n%5)*.16)
				if pos!=FAR: d.box(pos.x-2,pos.y-3,4,6,Color(d.GOLD if n%3 else d.RED,1.-t))
	if e.windup<=0: return
	var t=clampf(1.-(e.windup-s.time)/Beacon.WINDUP[kind],0.,1.)
	var danger=player.hp>0 and Beacon.danger(d.map,e,player.pos)
	var tint=Color(d.RED,.15+.2*t)
	match kind:
		Beacon.SLAM:
			ground_fill(d,circle(e.target,Beacon.RADIUS),tint)
			ring(d,e.target,Beacon.RADIUS,d.RED)
			ring(d,e.target,t*Beacon.RADIUS,d.GOLD)
		Beacon.CHARGE:
			ground_fill(d,lane(e,1.),tint)
			ground_line(d,lane(e,1.),d.RED)
			# Arrowheads run the way he will.
			for n in 5:
				var at=e.from+e.aim*(e.reach+22.)*fposmod(n/5.+s.time*.9,1.)
				var side=e.aim.orthogonal()*Beacon.LANE*.6
				ground_line(d,[at-e.aim*14.+side,at,at-e.aim*14.-side],d.GOLD,3.)
		Beacon.BREATH:
			ground_fill(d,cone(e,Beacon.FLAME),tint)
			ground_line(d,cone(e,Beacon.FLAME),d.RED)
			ground_line(d,cone(e,Beacon.FLAME*t),d.GOLD)
	if player.hp<=0 or not s.mobs.has(e.boss) or (not danger and player.pos.distance_to(s.mobs[e.boss].pos)>330.): return
	var words=Beacon.WARN[kind] if danger else "YOU ARE CLEAR"
	var col=d.GOLD if danger else d.MINT
	if d.prefs.large:
		d.BigHud.note(d,words,col)
		return
	var how=d.dodge_key()+"  /  DODGE" if danger and d.pads.device!=2 else ""
	# Low on the screen, clear of the fight, with the time left along the top.
	var y=274 if how=="" else 261
	d.box(238,y-5,164,291-y,d.DARK)
	d.box(238,y-5,164*(1.-t),2,d.RED if danger else d.MINT)
	d.center(320,y+2,words,col)
	if how!="": d.center(320,y+15,how,d.IVORY)

func action(d):
	var s=d.state
	var player=s.players[d.local_id]
	var e=s.event
	if not e.is_empty(): boss_warning(d,e,player)
	if s.pulse.size()>0 and s.time-s.pulse[1]<.42:
		var t=(s.time-s.pulse[1])/.42
		ring(d,s.pulse[0],88+t*21,Color(FIRE,1.-t))
		glow(d,project(d,s.pulse[0]),100,FIRE,.42*(1.-t))
	for id in s.mobs:
		var a=s.mobs[id]
		if a.has("boss"):
			var ready=not e.is_empty() and e.windup>0
			glow(d,project(d,a.pos,.83),78 if ready else 57,FIRE,.34+.14*sin(s.time*22.) if ready else .21)
	for v in s.hits:
		var t=(s.time-v[0])/.55
		var pos=project(d,v[1],.86)
		if not Rect2(-12,52,668,280).has_point(pos): continue
		var col=d.GOLD if v[4] else d.IVORY
		if t<0.6:
			for j in 7:
				var q=pos+Vector2.from_angle(j*TAU/7.)*(t*42+3)
				d.box(q.x,q.y+13+t*t*39,2,2,Color(col,1.-t))
		if v[3]!=player.slot: continue
		var label=("%.1f"%v[2]).trim_suffix(".0")
		var x=pos.x+sin(v[0]*71.)*11
		var y=pos.y-13-22*t
		d.center(x+1,y+1,label,d.DARK)
		d.center(x,y,label,col)
	if player.dash>0.:
		for i in 6:
			var a=project(d,player.pos-player.roll*(i*6+12),.25)
			if a!=FAR: d.box(a.x-3,a.y+i%2*4,7,2,Color(SEA,0.8-.12*i))
	if player.reload>0:
		if d.prefs.large:
			d.box(262,208,116,20,d.DARK)
			d.center(320,211,"RELOADING",d.GOLD,2)
		else:
			d.box(280,211,80,12,d.DARK)
			d.center(320,213,"RELOADING",d.GOLD)
	if player.hp<=28 and player.hp>0:
		d.draw_texture_rect(edge,Rect2(0,0,640,360),false,Color(.86,.08,.07,.35+sin(s.time*5)*.15))

func status(d):
	var s=d.state
	var e=s.event
	var phase=fmod(s.time,190.)
	var season="DAY"
	if phase>=32 and phase<67: season="DUSK"
	if phase>=67 and phase<122: season="NIGHT"
	if phase>=122 and phase<167: season="DAWN"
	if not e.is_empty(): season="SIEGE"
	if d.prefs.large:
		d.BigHud.status(d,s.players[d.local_id],season)
		return
	d.box(555,85,75,14,d.DARK)
	d.center(592,88,season,SEA if season=="NIGHT" else d.GOLD)
	if not e.is_empty():
		var hp=s.builds.get(e.cell,[4,0])[1]
		d.box(211,10,218,26,d.PANEL)
		var text="WAVE %d/3   FIRE %d/24   %dS"%[e.wave,hp,ceili(e.expires-s.time)]
		if e.wave==0: text="FIRST WAVE IN %dS"%ceili(e.when-s.time)
		d.center(320,15,text,d.IVORY)
		d.box(219,28,202,3,Color("493445"))
		d.box(219,28,202.*hp/24,3,FIRE)
		if s.mobs.has(e.boss):
			var a=s.mobs[e.boss]
			d.box(227,36,186,21,d.DARK)
			d.center(320,40,"CINDERHORN",d.GOLD)
			d.box(232,51,176*a.hp/a.max_hp,3,d.RED)
		d.marker(d.map.pos(e.cell),FIRE)
	var warned=not s.event.is_empty() and s.event.windup>0
	if warned: pass
	elif s.until>s.time:
		d.box(210,261,220,20,d.PANEL)
		d.center(320,267,s.headline,d.GOLD)
	var p=s.players[d.local_id]
	if d.pads.device==2: return
	d.box(10,278,151,18,d.PANEL)
	d.label(17,284,d.dodge_key()+" / DODGE",d.IVORY)
	var ready=p.recover<=0 and p.energy>=25
	d.label(109,284,"READY" if ready else ("TIRED" if p.energy<25 else "%.1fS"%p.recover),d.MINT if ready else d.RED)
