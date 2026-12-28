extends SubViewport
# Render light once in map coordinates. Each camera reads this texture
# instead of rebuilding lights for each wall, tile or river mesh.
const F=preload("res://scripts/forest.gd")
const Sound=preload("res://scripts/sound.gd")
const Gear=preload("res://scripts/gear.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Halo=preload("res://scripts/light_field.gdshader")
const CAP=12
const RES=16
const FLAME=Color("ff8937")
const MOON=Color("425a99")
const TORCH=0
const HEARTH=1
const CORE=2
const FLASH=3
const IMPACT=4
const PORCH=5
var quality=0
var density=RES
var light_limit=CAP
var board=ColorRect.new()
var shapes=Node2D.new()
var mask=Image.create(F.N,F.N,false,Image.FORMAT_R8)
var blockers=ImageTexture.create_from_image(mask)
var lamps=PackedVector4Array()
var colors=PackedVector4Array()
var sources=[]
var silhouettes=[]
var night=0.
var rain=0.
var haze=0.
var snow=0.
var flash=0.
var mist=Color.WHITE
var surface=Vector4.ZERO
var steps={}
var prints=[]
const Water=preload("res://scripts/water.gd")
var gold=0.
var clock=0.
var ambient=Color.WHITE
var sky=Color.WHITE
var focus=Vector2.ZERO
var direction=Vector2.RIGHT
var reach=1.
var shade=1.
var enabled=true
var loaded
var generation=-1
var structure=-1
var parked
var torches=[]
var hearths=[]
var cabins=[]
var frames={}
var last_sample=-1
var last_count=0
var painter=preload("res://scripts/torch_ink.gd").new()

func _init():
	size=Vector2i(F.N*RES,F.N*RES)
	disable_3d=true
	canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	board.size=Vector2(size)
	board.color=Color.WHITE
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.material=ShaderMaterial.new()
	board.material.shader=Halo
	board.material.set_shader_parameter("obstacles",blockers)
	add_child(board)
	add_child(shapes)
	shapes.draw.connect(draw_shadows)
	lamps.resize(CAP)
	colors.resize(CAP)

static func torch_on(p,s):
	return p.hp>0 and p.get("torch",Sound.weather(s)[1]>.42)

func flame(offset=0):
	var frame=posmod(int(clock*15.)+offset,16) if enabled else 0
	var key=frame+16*int(rain>.46)
	if not frames.has(key): frames[key]=painter.fire_frame(frame,rain>.46)
	return frames[key]

func weather(s,on):
	enabled=on
	var front=Sound.Front.read(s)
	haze=front.fog if on else 0.
	snow=front.snow if on else 0.
	flash=Sound.Front.flash(s) if on else 0.
	surface=Vector4(front.rain,front.pack,front.melt,fmod(s.time,1024.)) if on else Vector4.ZERO
	var sky_time=Sound.weather(s)
	var phase=sky_time[0]
	night=sky_time[1] if on else 0.
	rain=sky_time[2] if on else 0.
	clock=s.time if on else 0.
	gold=(1.-absf(2.*night-1.))*(1.-rain)
	ambient=Color.WHITE.lerp(MOON,night).lerp(Color("e68666"),gold*.41)
	ambient=ambient.lerp(Color("364c75"),rain*.42)
	sky=Color.WHITE.lerp(Color("334681"),night).lerp(Color("ffa983"),gold*.55)
	sky=sky.lerp(Color("405476"),rain*.56)
	mist=Color("c2dace").lerp(Color("526981"),night)
	ambient=ambient.lerp(Color("bfd8ed"),.49*snow).lerp(mist,haze*.26)
	sky=sky.lerp(Color("aec8df"),.51*snow).lerp(mist,.52*haze)
	ambient+=Color(.73,.89,1.07,0)*flash
	sky+=Color(.88,.98,1.18,0)*flash
	var turn=TAU*phase/190.
	direction=Vector2.from_angle(turn+.7)
	reach=.54+gold*.92+.35*night
	shade=(.79-.34*night)*(1.-rain*.68)*(1.-.78*haze)*(1.-.6*snow) if on else 0.

func mark(c,code):
	if c.x>=0 and c.y>=0 and c.x<F.N and c.y<F.N:
		mask.set_pixelv(c,Color(code/255.,0,0))

func obstacles(map,s):
	var at=s.get("truck",{}).get("at",null)
	if loaded==map and generation==map.revision and structure==map.build_rev and parked==at: return
	loaded=map
	generation=map.revision
	structure=map.build_rev
	parked=at
	mask.fill(Color.BLACK)
	cabins.clear()
	torches.clear()
	hearths.clear()
	for c in map.objects:
		var kind=map.objects[c]
		if kind=="hut":
			cabins.append(Vector2(c)+Vector2(.5,0))
			for i in 3:
				for j in 2: mark(c+Vector2i(i-1,-j),3)
		elif kind=="rock": mark(c,4)
		elif kind.begins_with("fir"): mark(c,5)
		elif kind=="radio": mark(c,1)
	if at!=null:
		mark(at,2)
		mark(at+Vector2i.RIGHT,2)
	for c in s.builds:
		var b=s.builds[c]
		if b[0] in [0,1,2,7]: mark(c,2)
		if b[0]==4: hearths.append(c)
		if b[0] in [2,10] or (b.size()>3 and b[3]==3):
			torches.append(c)
	blockers.update(mask)

func flicker(a):
	return 1.+.054*sin(clock*10.7+a)+.049*sin(clock*16.3+2.*a)+.022*cos(clock*27.-a)

func offer(pos,radius,h,color,power,kind,priority):
	var distance=pos.distance_to(focus)
	if distance>16.+radius or power<=.001: return
	var score=priority+maxf(0.,1.-distance*.07)+power*.12-.19*distance
	var i=sources.size()
	while i>0 and sources[i-1][0]<score: i-=1
	if i>=light_limit: return
	sources.insert(i,[score,pos,radius,h,color,power,kind])
	if sources.size()>light_limit: sources.pop_back()

func fixed_lights():
	for c in hearths:
		var pos=Vector2(c)+Vector2(.5,.5)
		var fire=flicker(pos.x+pos.y)
		offer(pos,4.55*fire*(1.-rain*.1),.77,FLAME,(.85+night*1.12)*fire,HEARTH,2.1)
	for c in torches:
		var pos=Vector2(c)+Vector2(.85,1.06)
		offer(pos,2.85,1.22,Color("ffa243"),(.46+night*1.16)*flicker(c.x),TORCH,1.4)
	for cabin in cabins:
		for signum in [-1,1]:
			offer(cabin+Vector2(0,1.14*signum),2.48,.9,Color("ff9956"),.16+night*1.24,PORCH,.66)

func carried(g,s):
	for id in s.players:
		var p=s.players[id]
		if p.hp<=0: continue
		var pos=g.shown.get(str(id)+"players",p.pos)/32.
		if torch_on(p,s):
			offer(pos,4.1-.38*rain,1.07,Color("ffac50"),(.51+.98*night)*flicker(float(id)),TORCH,3.7)
		core(pos,p.aim,p.gun,2.55 if id==g.local_id else 1.85)
	for group in ["life","mobs"]:
		for id in s[group]:
			var a=s[group][id]
			if not a.has("kit") or a.kit.size()<6: continue
			var pos=g.shown.get(str(id)+group,a.pos)/32.
			if pos.distance_squared_to(focus)>100.: continue
			var aim=g.motion_aim(a,group,id)
			core(pos,aim,a.kit,.27)
			if a.has("boss") or a.get("burn",0.)>0:
				offer(pos,2.6,1.,Color("ff541e"),1.18*flicker(id),CORE,1.65)

func core(pos,aim,gun,priority):
	if gun.is_empty() or gun[2]==0: return
	var elem=gun[2]
	var pulse=1.+.13*sin(clock*(3.+elem)+pos.x)
	var power=(.5+.08*gun[4])*(.74+.41*night)*pulse
	if elem==3: power*=1.+.18*sin(clock*32.)
	offer(pos+aim*.36,1.56+gun[4]*.12,.56,Color(Gear.TINT[elem]),power*(.58 if priority<1. else 1.),CORE,priority)

func bursts(s):
	for shot in s.shots:
		var pos=shot[0]/32.
		var end=shot[1]/32.
		var h=1.-clampf((s.time-shot[2])/.115,0.,1.)
		var col=Color(shot[3]) if shot.size()>3 else FLAME
		offer(pos+pos.direction_to(end)*.53,3.95,.58,col.lerp(Color.WHITE,.19),h*3.6,FLASH,4.6)
		offer(end,2.42,.49,col,h*2.35,IMPACT,2.25)

func refresh(g):
	var s=g.state
	if s.is_empty():
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if loaded!=g.map or clock>s.time:
		steps.clear()
		prints.clear()
	var was_on=enabled
	if quality!=g.rendering.level:
		quality=g.rendering.level
		density=[RES,8,5][quality]
		light_limit=[CAP,8,5][quality]
		size=Vector2i.ONE*F.N*density
		board.size=Vector2(size)
		prints.clear()
		last_sample=-1
		was_on=true
	weather(s,g.fx.effects)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS if enabled else (SubViewport.UPDATE_ONCE if was_on else SubViewport.UPDATE_DISABLED)
	if not enabled and not was_on: return
	# A 30 Hz map keeps flames responsive without running the projection
	# at menu/display refresh rates. Never skip a new shot or a rebuild.
	var sample_id=floori(s.time*[30.,20.,12.][quality])
	if enabled and was_on and sample_id==last_sample and g.map==loaded and generation==g.map.revision and structure==g.map.build_rev and s.shots.is_empty() and last_count==0 and focus.distance_to((g.camera+Vector2(320,177))/32.)<.25:
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	last_sample=sample_id
	last_count=s.shots.size()
	focus=(g.camera+Vector2(320,177))/32.
	obstacles(g.map,s)
	sources.clear()
	silhouettes.clear()
	if surface.y<.22:
		steps.clear()
		prints.clear()
	else:
		tracks(g)
	if enabled:
		if flash>.015: offer(s.bolt.pos/32.,6.2,2.7,Color("aadfff"),flash*4.6,FLASH,15.)
		bursts(s)
		for c in s.get("fires",{}):
			var b=s.fires[c]
			var pos=Vector2(c)+Vector2(.5,.5)
			var size=.67 if b[0]==1 else (1.36 if b[0]==3 else 1.)
			var pulse=flicker(c.x*2.+c.y)
			var energy=(.96+.61*night)*size*pulse*b[2]/24.
			offer(pos,3.2*size*pulse,.86*size,Color("ff6b24"),energy,HEARTH,2.15)
		carried(g,s)
		fixed_lights()
		for i in sources.size():
			var e=sources[i]
			lamps[i]=Vector4(e[1].x,e[1].y,e[2],e[3])
			var col=e[4]*e[5]
			colors[i]=Vector4(col.r,col.g,col.b,e[6])
		if DisplayServer.get_name()!="headless" and quality==0: casters(g)
	var mat=board.material
	mat.set_shader_parameter("focus",focus)
	mat.set_shader_parameter("daylight",Vector3(ambient.r,ambient.g,ambient.b))
	mat.set_shader_parameter("shade",shade)
	mat.set_shader_parameter("cast_direction",direction)
	mat.set_shader_parameter("reach",reach)
	mat.set_shader_parameter("rainfall",rain)
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("count",sources.size())
	mat.set_shader_parameter("lamps",lamps)
	mat.set_shader_parameter("energies",colors)
	shapes.queue_redraw()

# For billboards, sample the incoming colors at their roots. The ground
# shader checks the same blockers more finely for each illuminated pixel.
func clear_ray(pos,src):
	var v=src-pos
	var n=ceili(v.length()*2.6)
	for i in range(1,n):
		var q=pos+v*(float(i)/n)
		var c=Vector2i(q.floor())
		if c==Vector2i(pos.floor()) or c==Vector2i(src.floor()): continue
		if c.x<0 or c.y<0 or c.x>=F.N or c.y>=F.N: return false
		var k=roundi(mask.get_pixelv(c).r*255.)
		if k in [2,3] or (k==5 and (q-Vector2(c)-Vector2(.5,.5)).length_squared()<.036): return false
	return true

func tint(at,actor=false):
	if not enabled: return Color.WHITE
	var pos=at/32.
	var lit=ambient.lerp(Color("aebded"),night*(.28 if actor else .055))
	if pos.distance_squared_to(focus)>260.: return lit
	for e in sources:
		var d=pos.distance_squared_to(e[1])
		if d>=e[2]*e[2] or not clear_ray(pos,e[1]): continue
		var k=1.-sqrt(d)/e[2]
		lit+=e[4]*(e[5]*k*k*.67)
	return Color(minf(1.62,lit.r),minf(1.45,lit.g),minf(1.36,lit.b))

func casters(g):
	for group in ["players","mobs","life"]:
		for id in g.state[group]:
			var a=g.state[group][id]
			if group=="life" and a.kind==5: continue
			var pos=g.shown.get(str(id)+group,a.pos)/32.
			if pos.distance_squared_to(focus)>132.25: continue
			var aim=g.motion_aim(a,group,id)
			var view=Sprites.facing(aim)
			var f=g.motion_frame(a,group,id)
			var tex=g.motion.texture(a,group,view,f,true)
			var beast=group=="life" and a.kind in [3,4]
			var factor=1.62 if a.has("boss") else (1.3 if group=="mobs" and a.kind==2 else 1.)
			var pivot=Vector2(128,188 if beast else 164)
			var mirror=-1. if view==1 and aim.x<0 else 1.
			var strength=0.
			var vector=Vector2.ZERO
			for e in sources:
				if e[6]==CORE: continue
				var v=pos-e[1]
				var dist=v.length()
				if dist<.29 or dist>=e[2]: continue
				var weight=e[5]*(1.-dist/e[2])
				if weight>strength and clear_ray(pos,e[1]):
					vector=v.normalized()*clampf(dist/e[3],.5,1.86)
					strength=weight
			if strength>.09: silhouettes.append([pos,tex,pivot,mirror,factor,vector,minf(.65,strength*.57)])
			silhouettes.append([pos,tex,pivot,mirror,factor,direction*reach,shade*.67/(1.+strength)])

# Local impressions in the shared ground light map. Never serialize a
# footprint, and never leave tracks across open water or raised decking.
func tracks(g):
	var s=g.state
	while not prints.is_empty() and clock-prints[0][0]>8.: prints.pop_front()
	for id in s.players:
		var p=s.players[id]
		var pos=g.shown.get(str(id)+"players",p.pos)
		var foot=steps.get(id,[pos,1.])
		steps[id]=foot
		var stride=pos-foot[0]
		if stride.length_squared()<121.: continue
		foot[0]=pos
		var c=g.map.cell(pos)
		if p.hp==0 or stride.length_squared()>2500. or Water.wet(s,c) or Water.kind(s,c) in [3,9]: continue
		var forward=stride.normalized()
		var point=pos+forward.orthogonal()*foot[1]*3.6
		foot[1]*=-1.
		prints.append([clock,point*(density/32.),forward])
		if prints.size()>160: prints.pop_front()

func draw_shadows():
	for mark in prints:
		var weight=.48*surface.y*(1.-smoothstep(1.,8.,clock-mark[0]))
		shapes.draw_line(mark[1]-mark[2]*1.6,mark[1]+mark[2]*1.6,Color(.04,.075,.13,weight),2.)
		shapes.draw_line(mark[1]+mark[2]*1.6,mark[1]+mark[2]*2.4,Color(.5,.59,.75,weight),2.)

	for s in silhouettes:
		var axis=s[5]
		var across=Vector2(-axis.y,axis.x).normalized()*s[3]
		var scale_factor=density*s[4]/128.
		shapes.draw_set_transform_matrix(Transform2D(across*scale_factor,-axis*scale_factor,s[0]*density))
		shapes.draw_texture(s[1],-s[2],Color(.018,.025,.054,s[6]))
	shapes.draw_set_transform_matrix(Transform2D.IDENTITY)

func night_sky(g):
	var stars=night*(1.-rain*.88)*(1.-snow)
	for i in 90:
		var x=posmod(i*101+i*i*7,640)
		var y=posmod(i*i*17+i*31,93)
		var flick=.66+.22*sin(clock*1.7+i)
		g.box(x,y,2 if i%11==0 else 1,1,Color(.79,.89,1.,stars*flick))
	# A cutout moon sits on the same horizon as the painted solar disc.
	var moon=Vector2(474,107)
	g.fx.glow(g,moon,73,Color("b4e0ff"),night*.28)
	g.draw_circle(moon,10,Color(.73,.86,1.,night*(1.-rain*.53)))
	g.draw_circle(moon-Vector2(3,3),8,Color(.22,.26,.47,night*.87))
