extends RefCounted
const Front=preload("res://scripts/front.gd")
const ICE=Color("b3ddff")
const ARC=Color("788fff")
var cloud

# Horizontally seamless banks. Only the offsets and tints change per frame.
func vapor():
	if cloud: return cloud
	var noise=FastNoiseLite.new()
	noise.seed=14591
	noise.frequency=.032
	noise.fractal_octaves=5
	var sheet=Image.create(256,96,false,Image.FORMAT_RGBA8)
	for x in 256:
		var a=x*TAU/256.
		for y in 96:
			var edge=smoothstep(0.,32.,y)*(1.-smoothstep(59.,95.,y))
			var n=noise.get_noise_3d(41.*cos(a),y,41.*sin(a))
			var gain=roundf(smoothstep(-.65,.57,n)*edge*14.)/14.
			sheet.set_pixel(x,y,Color(1.,1.,1.,gain))
	cloud=ImageTexture.create_from_image(sheet)
	return cloud

func bank(d,y,height,scroll,color):
	if color.a<.003: return
	var x=floorf(fposmod(scroll,768.))
	d.draw_texture_rect(vapor(),Rect2(x-768,y,768,height),false,color)
	if x<640.: d.draw_texture_rect(cloud,Rect2(x,y,768,height),false,color)

func horizon(d):
	if not d.fx.effects or d.view_mode==1: return
	var w=Front.read(d.state)
	var t=d.state.time
	var cloudiness=maxf(maxf(w.rain,w.snow),maxf(w.storm,w.fog))
	if cloudiness<.015: return
	var pan=d.look.angle()*768./PI
	var sky=d.lighting.mist.lerp(Color("344469"),maxf(w.storm,w.rain))
	d.box(0,0,640,164,Color(sky,cloudiness*.52))
	for j in 4:
		var col=sky.lightened(.16*j).lerp(ICE,d.lighting.flash)
		bank(d,65-j*35,130+j*15,pan+t*(10+j*9)+123*j,Color(col,cloudiness*.84))

func air(d,w):
	var light=d.lighting
	var t=d.state.time
	var screen=d.spatial() and d.view_mode>1
	var pan=d.look.angle()*768./PI if screen else -d.camera.x*.34
	var haze=maxf(w.fog,.44*w.snow+.18*w.rain)
	if haze>.01:
		var color=light.mist.lerp(Color("dceaff"),w.snow*.48)
		d.draw_texture_rect(d.fx.edge,Rect2(0,0,640,360),false,Color(color,haze*.87))
		for j in 4:
			var y=(64. if screen else -90.)+j*(39 if screen else 86)+sin(j+t*.29)*14.
			var falloff=.17 if screen else .31
			bank(d,y,167+18*j,pan+157*j+t*(5+7*j),Color(color,haze*falloff))
	if w.rain>.01 or w.snow>.01: shower(d,w,pan)

func shower(d,w,pan):
	var t=d.state.time
	var facing=d.world3d.cam.global_transform.basis.x.x if d.spatial() else 1.
	var wind=w.wind*facing
	var power=maxf(w.rain,w.snow)
	var freeze=w.snow>w.rain
	# Vary velocity by depth. Changing gusts curve each fall, instead of
	# multiplying absolute time by the instantaneous wind speed.
	for j in int(power*(385 if freeze else 329)*[1.,.6,.32][d.rendering.level]):
		var z=(j*73%101)*.01
		var gust=sin(t*1.6+j*.9)*7.+sin(t*.66)*13.
		var dx=(.39+z)*facing*signf(w.wind)*(t*(23. if freeze else 81.)+gust)
		var bias=pan*(.2+.43*z) if not d.spatial() or d.view_mode==1 else pan
		var x=fposmod(j*243.63+dx+bias+(sin(j+t*1.8)*13. if freeze else 0.),680.)-20.
		var speed=(23.+z*48.) if freeze else (215.+z*280.)
		var y=fposmod(j*j*7.319+t*speed,394.)-17.
		if freeze:
			var size=1+int(z>.51)+int(z>.93)
			var speck=Color(ICE.lerp(Color.WHITE,z),.39+z*.48+.1*sin(t*3.+j))
			d.box(x,y,size,size,speck)
			if size==3:
				d.box(x-1,y+1,5,1,speck)
				d.box(x+1,y-1,1,5,speck)
		else:
			var at=Vector2(x,y).round()
			var tip=Vector2((.19*signf(w.wind)*facing+.18*wind),1.)*(5.+z*12.)
			var color=Color(ICE,.1+z*.19+w.storm*.056)
			d.draw_line(at,at+tip.round(),color,1.)
			if z>.84: d.box(at.x+tip.x,at.y+tip.y,1,2,Color(ICE,.53))
	if not freeze:
		for j in int(77*power):
			var age=fposmod(t*2.5+j*.63,1.)
			var point=Vector2(fposmod(j*171.8+pan,640.),fposmod(j*j*19.713,166.)+180)
			if age>.42: continue
			for side in [-1,1]:
				d.box(point.x+side*age*11.,point.y-sin(age*7.)*3.,2,1,Color(ICE,.55-age))

func fork(d,base,tip,seed,energy,main):
	var last=base
	var steps=22 if main else 7
	for j in range(1,steps+1):
		var p=base.lerp(tip,float(j)/steps)
		if j<steps:
			p.x+=(sin(j*7.71+seed*4.)+cos(j*2.1+seed))*(11. if main else 5.)
			p.y+=cos(j*12.71+seed)*3.
		p=p.round()
		if main and j in [5,9,13,18]:
			var side=1. if j%2==0 else -1.
			if j==9: side=-1.
			fork(d,p,p+Vector2(side*(39.+j*3.),-67.+j*1.9),seed+j,energy*.76,false)
		if main:
			d.draw_line(last,p,Color(ARC,energy*.19),13.)
			d.draw_line(last,p,Color(ICE,energy*.35),6.)
		d.draw_line(last,p,Color(Color.WHITE if main else ICE,energy),2. if main else 1.)
		last=p

func hazard(d):
	var s=d.state
	if not s.has("bolt"): return
	var b=s.bolt
	var p=s.players[d.local_id]
	var age=s.time-b.at
	var at=d.fx.project(d,b.pos,.06)
	var nearby=Front.exposed(s,p.pos)
	if age<0.:
		var progress=clampf(-age/Front.WARNING,0.,1.)
		var ink=d.RED if nearby else Color("ffd365")
		d.fx.ring(d,b.pos,Front.RADIUS,ink)
		d.fx.ring(d,b.pos,Front.RADIUS*progress,Color(ink,.55))
		if at!=d.fx.FAR:
			d.fx.glow(d,at,72,ink,.18)
			d.center(at.x,at.y-21,"!",ink,2)
		if nearby and d.screen=="play":
			d.box(233,66,174,18,d.DARK)
			d.center(320,71,"LIGHTNING / MOVE  %.1f"%(-age),ink)
		return
	if age>=.63 or not d.fx.effects: return
	var power=1.-smoothstep(.055,.45,age)
	d.box(0,0,640,360,Color(ICE,.095*d.lighting.flash))
	if at==d.fx.FAR or at.x< -96 or at.x>736 or at.y<0 or at.y>495: return
	var seed=floorf(b.at)
	var high=Vector2(at.x+sin(seed)*99.,-15.)
	d.fx.glow(d,at,170,ARC,power*.7)
	d.fx.glow(d,at,76,ICE,power*.94)
	if power>.01: fork(d,at,high,seed,power,true)
	for i in 16:
		var spark=at+Vector2.from_angle(i*2.4)*age*(80+i*9)+Vector2(0,age*(age*260.-117.))
		d.box(spark.x,spark.y,2,3,Color(ICE,1.-age/.63))
