extends RefCounted
const Fire=preload("res://scripts/wildfire.gd")
const Sheet=preload("res://art/weather/wildfire.png")
const Width=128
const Height=176
var cells=[]
var ground=Image.create(49,49,false,Image.FORMAT_R8)
var soot=ImageTexture.create_from_image(ground)
var last_map
var clock=-1
var breeze=0.
var blank=PackedByteArray()

func _init():
	blank.resize(Fire.W.SIZE)
	for i in 96:
		var t=AtlasTexture.new()
		t.atlas=Sheet
		t.region=Rect2i(i%8*Width,i/8*Height,Width,Height)
		t.filter_clip=true
		cells.append(t)

func sync(g):
	var s=g.state
	if s.is_empty(): return
	breeze=g.season.breeze
	var now=floori(s.time*Fire.HZ)
	if last_map==g.map and clock==now: return
	last_map=g.map
	clock=now
	ground.set_data(49,49,false,Image.FORMAT_R8,s.get("ash",blank))
	for c in s.get("fires",{}):
		var burn=s.fires[c]
		ground.set_pixelv(c,Color(.28+.62*minf(1.,burn[1]/10.),0,0))
	soot.update(ground)

func frame(g,c,tall,wind,offset):
	var step=int(g.state.time*14.) if g.fx.effects else 0
	var variant=int(tall)*2+int(absf(wind)>.24)
	return cells[variant*24+posmod(step+offset*7+c.x*13+c.y*17,24)]

func strength(b,c):
	var rise=.64+.36*minf(b[1]/4.,1.)
	return (.81+.19*posmod(hash(c),17)/16.)*rise*(.32+.68*b[2]/Fire.HEAT)

# Flame anchors are expressed in the same pixels as character feet.
func flat(g,c,p,b):
	var size=strength(b,c)
	match b[0]:
		Fire.HOUSE:
			tongue(g,c,p+Vector2(-31,-49),true,.41*size,0)
			tongue(g,c,p+Vector2(23,-51),true,.5*size,1)
			tongue(g,c,p+Vector2(5,-10),true,.44*size,2)
		Fire.TREE:
			tongue(g,c,p+Vector2(0,-47),true,.39*size,1)
			tongue(g,c,p+Vector2(-6,-4),true,.48*size,0)
		Fire.TIMBER: tongue(g,c,p,true,.41*size,0)
		_: tongue(g,c,p,false,.34*size,0)

func tongue(g,c,at,tall,scale_factor,offset):
	var tex=frame(g,c,tall,breeze,offset)
	var dims=tex.get_size()*scale_factor
	var corner=at-Vector2(.5,.94)*dims
	# A negative destination width flips the atlas region, keeping the pivot.
	if breeze<0: dims.x=-dims.x
	g.draw_texture_rect(tex,Rect2(corner,dims),false)

func spatial(g,world,p):
	var cam=world.cam
	var east=cam.global_transform.basis.x.x
	var wind=east*breeze
	var eye=Vector2(cam.position.x,cam.position.z)*32.
	for c in g.state.get("fires",{}):
		var at=g.map.pos(c)
		if at.distance_squared_to(p)>440000: continue
		if world.view!=1 and (at-eye).dot(world.heading)<-48.: continue
		var b=g.state.fires[c]
		var gain=strength(b,c)
		var toward=at.direction_to(eye)
		if world.view==2 and at.distance_to(eye)<13.: continue
		match b[0]:
			Fire.HOUSE:
				var roof=at-Vector2(0,16)
				flame(g,world,c,roof+Vector2(-28,0),1.91,.62*gain,wind,0)
				flame(g,world,c,roof+Vector2(19,0),1.84,.75*gain,wind,1)
				var side=Vector2(signf(toward.x)*51.,0.) if absf(toward.x)>.77 else Vector2(0.,signf(toward.y)*36.)
				flame(g,world,c,roof+side,.08,.62*gain,wind,2)
			Fire.TREE:
				flame(g,world,c,at+toward*7.,.92,.51*gain,wind,1)
				flame(g,world,c,at+toward*6.,.08,.57*gain,wind,0)
			Fire.TIMBER:
				var h=.77 if Fire.W.kind(g.state,c) in [0,2,10] else .05
				flame(g,world,c,at+toward*4.,h,.49*gain,wind,0)
			_: flame(g,world,c,at,.03,.37*gain,wind,0,false)

func flame(g,world,c,pos,h,k,wind,offset,tall=true):
	var tex=frame(g,c,tall,wind,offset)
	world.show_sprite(tex,pos,h+78.*k/32.,wind<0.,Color.WHITE,k)
	world.sprites[world.index-1].modulate=Color.WHITE

func status(g):
	var s=g.state
	if not s.has("fires") or s.fires.is_empty(): return
	var p=s.players[g.local_id]
	var near=INF
	for c in s.fires: near=minf(near,p.pos.distance_squared_to(g.map.pos(c)))
	if near>270400: return
	var scale_factor=2 if g.prefs.large else 1
	var caption="WIND "+("E" if breeze>=0. else "W")
	if absf(breeze)<.04: caption="CALM"
	if s.fires.has(g.map.cell(p.pos)): caption="BURN"
	g.box(543,105,87,11+6*scale_factor,g.DARK)
	g.center(587,109,caption,g.RED,scale_factor)
