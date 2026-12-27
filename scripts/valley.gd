extends RefCounted
# Shared scenery for all cameras. Reuse regions across simulation ticks.
const W=preload("res://scripts/water.gd")
const Season=preload("res://scripts/season.gd")
const Ground=preload("res://scripts/meadow.gdshader")
const River=preload("res://scripts/stream.gdshader")
const Surface=preload("res://scripts/lit_panel.gdshader")
var floor_material
var soot
var radiance
var sheets={}
var frames={}
var surfaces={}

func tex(key):
	if not sheets.has(key):
		var folder="overlook" if key in ["camps","flags"] or key.begins_with("banner") else "valley"
		sheets[key]=load("res://art/"+folder+"/"+key+".png")
	return sheets[key]

func part(key,w,h,col,row=0):
	var id=Vector2i(col,row)
	if not frames.has(key): frames[key]={}
	var atlas=frames[key]
	if not atlas.has(id):
		var t=AtlasTexture.new()
		t.atlas=tex(key)
		t.region=Rect2i(col*w,row*h,w,h)
		t.filter_clip=true
		atlas[id]=t
	return atlas[id]

func tree(key,c,season=null):
	var frame=0 if season==null else (season.phase(c)*3/4+12*int(season.storm))
	var pine="pine"+key.right(1)
	return part(pine if season==null else season.coat(pine,c),288,384,frame%4,frame/4)

func ground(world,map,n):
	var grid=Image.create(n,n,false,Image.FORMAT_R8)
	for c in map.terrain: grid.set_pixelv(c,Color(map.terrain[c]/255.,0,0))
	var m=ShaderMaterial.new()
	m.shader=Ground
	m.set_shader_parameter("soot",soot)
	floor_material=m
	m.set_shader_parameter("radiance",radiance)
	m.set_shader_parameter("earth",tex("earth"))
	m.set_shader_parameter("terrain",ImageTexture.create_from_image(grid))
	m.set_shader_parameter("span",float(n))
	var obj=world.plane(world.terrain,Vector3(n*.5,0,n*.5),Vector2(n,n),null)
	obj.material_override=m

func water(obj,game,c):
	var s=game.state
	var d=W.depth(s,c)
	var m=obj.material_override
	if not m is ShaderMaterial:
		m=ShaderMaterial.new()
		m.shader=River
		m.set_shader_parameter("radiance",radiance)
		m.set_shader_parameter("earth",tex("earth"))
		obj.material_override=m
	m.set_shader_parameter("state",Vector4(d,game.river.border(s,c,d==0),W.stream(s,c) if d>=W.WET else 0,W.source(s,c)))
	m.set_shader_parameter("cell",Vector4(c.x,c.y,game.season.flow,int(W.cut(s,c))))
	m.set_shader_parameter("storm",game.season.storm)
	m.set_shader_parameter("front",game.lighting.surface)

func face(parent,key,p,w,h,yaw=0.,tilt=0.,shade=1.):
	var id=key+str(shade)
	if not surfaces.has(id):
		var m=ShaderMaterial.new()
		m.shader=Surface
		m.set_shader_parameter("pigment",tex(key))
		m.set_shader_parameter("tint",Vector3.ONE*shade)
		m.set_shader_parameter("radiance",radiance)
		m.set_shader_parameter("windows",key in ["lodge","lodge_end","bonnet"])
		surfaces[id]=m
	var obj=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(w,h)
	obj.mesh=quad
	obj.material_override=surfaces[id]
	parent.add_child(obj)
	obj.position=p
	obj.rotation=Vector3(tilt,yaw,0)

func block(parent,p,key,w,h):
	for j in 4:
		var a=j*PI*.5
		face(parent,key,p+Vector3(sin(a),0,cos(a))*w*.5,w,h,a,0.,[1.,.76,.94,.85][j])
	face(parent,key,p+Vector3.UP*h*.5,w,w,0.,-PI*.5)

func lodge(world,parent,p):
	for s in [-1,1]:
		var yaw=0. if s==1 else PI
		face(parent,"lodge",p+Vector3(0,.75,s),3.,1.5,yaw)
		face(parent,"lodge_end",p+Vector3(1.5*s,.75,0),2.,1.5,PI*.5*s,0.,.83)
		face(parent,"gable",p+Vector3(1.5*s,1.8125,0),2.,.625,PI*.5*s,0.,.83)
		face(parent,"shingles",p+Vector3(0,1.755,s*.6),3.42,1.43,yaw,-atan2(1.,.625),1. if s==1 else .83)
		world.cube(parent,p+Vector3(0,1.35,1.19*s),Vector3(3.44,.072,.08),"352337")
		for x in [-1,1]:
			var beam=world.cube(parent,p+Vector3(x*1.69,1.74,s*.6),Vector3(.065,.084,1.46),"984835")
			beam.rotation.x=s*atan(.625)
			world.cube(parent,p+Vector3(x*.94,.455,s*1.035),Vector3(.72,.045,.1),"793734")
		world.cube(parent,p+Vector3(0,.04,s*1.05),Vector3(.83,.08,.18),"704134")
	world.cube(parent,p+Vector3(0,2.137,0),Vector3(3.49,.073,.1),"536079")
	block(parent,p+Vector3(1.,2.07,.38),"brick",.36,.88)
	world.cube(parent,p+Vector3(1.,2.52,.38),Vector3(.43,.09,.45),"362636")

func brush(world,c,pos,season,scale):
	var f=season.phase(c)*3/4
	var row=posmod(hash(c),6)+6*int(season.storm)
	world.show_sprite(part(season.coat("brush",c),160,80,f,row),pos,.26*scale,false,Color.WHITE,.23*scale)

func fire(c,season):
	var i=posmod(int(season.now*14.)+c.x*5+c.y*3,16) if season.moving else 0
	return part("hearth",160,192,i%8,i/8+int(season.storm)*2)

func crop(c,s,season):
	var stage=Season.B.growth(s.plots[c],s.time,s.builds.has(c))
	return part("garden",144,144,season.phase(c)%8,s.plots[c][0]*12+stage)

func item(k):
	return part("finds",96,96,k%5,k/5)

func truck(parent,p):
	for s in [-1,1]:
		face(parent,"truck",p+Vector3(0,.665,.492*s),2.18,1.33,0.,0.,1. if s>0 else .85)
	for s in [-1,1]:
		face(parent,"windscreen",p+Vector3(.2+.345*s,.65,0),1.25,1.32,PI*.5*s)
	face(parent,"bonnet",p+Vector3(1.108,.65,0),.88,1.3,PI*.5)

func camp(k,role):
	return part("camps",160,256,role,k)

func pennant(k,c,season):
	return part("flags",96,80,season.phase(c)%8,k)

func climate(surface):
	if floor_material: floor_material.set_shader_parameter("front",surface)
	for m in surfaces.values(): m.set_shader_parameter("front",surface)
