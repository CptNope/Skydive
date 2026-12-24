extends SubViewport
# All distances in this viewport are in map cells. Combat remains on the shared ground plane.
const F=preload("res://scripts/forest.gd")
const Gear=preload("res://scripts/gear.gd")
const Life=preload("res://scripts/life.gd")
var cam=Camera3D.new()
var static_root=Node3D.new()
var structures=Node3D.new()
var terrain=Node3D.new()
var current_map
var revision=-1
var built=-1
var sprites=[]
var shadows=[]
var tracers=[]
var index=0
var shade_count=0
var art
var materials={}
var points={}
var cabins={}
var backs={}
var boxes={}
var shadow_tex
var view=1
var heading=Vector2.UP
var focus=Vector2.ZERO

func setup(textures):
	art=textures
	size=Vector2i(640,360)
	own_world_3d=true
	transparent_bg=true
	add_child(cam)
	add_child(static_root)
	add_child(terrain)
	add_child(structures)
	cam.current=true
	cam.near=0.025
	cam.far=72
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("ef9664")
	env.fog_enabled=true
	env.fog_light_color=Color("d78166")
	env.fog_density=0.012
	cam.environment=env
	var im=Image.create(24,24,false,Image.FORMAT_RGBA8)
	for y in 24:
		for x in 24:
			if Vector2(x-12,y-12).length()<11: im.set_pixel(x,y,Color("0a142595"))
	shadow_tex=ImageTexture.create_from_image(im)

func point(v,h=0.0):
	return Vector3(v.x/32.,h,v.y/32.)

func mat(color):
	if not materials.has(color):
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(color)
		materials[color]=m
	return materials[color]

func cube(parent,pos,dims,color):
	var obj=MeshInstance3D.new()
	if not boxes.has(dims):
		var shape=BoxMesh.new()
		shape.size=dims
		boxes[dims]=shape
	obj.mesh=boxes[dims]
	obj.material_override=mat(color)
	obj.position=pos
	parent.add_child(obj)
	return obj

func plane(parent,pos,dims,tex,alpha=false):
	var obj=MeshInstance3D.new()
	var m=StandardMaterial3D.new()
	m.albedo_texture=tex
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha: m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh=PlaneMesh.new()
	mesh.size=dims
	obj.mesh=mesh
	obj.material_override=m
	parent.add_child(obj)
	obj.position=pos
	return obj

func billboard(parent):
	var sp=Sprite3D.new()
	sp.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	sp.pixel_size=1./32.
	sp.shaded=false
	parent.add_child(sp)
	return sp

func clear_node(node):
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func bake_ground(map):
	clear_node(terrain)
	cube(terrain,Vector3(24.5,-0.18,24.5),Vector3(120,0.25,120),"2b3937")
	var img=Image.create(F.N*32,F.N*32,false,Image.FORMAT_RGBA8)
	var tiles=[]
	for i in 6:
		var image=art["tile"+str(i)].get_image()
		image.convert(Image.FORMAT_RGBA8)
		tiles.append(image)
	for c in map.terrain:
		img.blit_rect(tiles[map.terrain[c]],Rect2i(c.x%2*32,c.y%2*32,32,32),c*32)
	plane(terrain,Vector3(F.N*0.5,0,F.N*0.5),Vector2(F.N,F.N),ImageTexture.create_from_image(img))
	for i in 4:
		var v=Vector2.from_angle(i*PI*0.5)
		cube(terrain,Vector3(F.N*0.5+v.x*25,-0.72,F.N*0.5+v.y*25),Vector3(1 if i%2==0 else 51,1.5,51 if i%2==0 else 1),"272638")

func cabin(p,parent):
	p.z-=0.5
	cube(parent,p+Vector3(0,0.72,0),Vector3(3,1.44,2),"77473b")
	for i in 6:
		cube(parent,p+Vector3(0,0.2*i+0.1,0),Vector3(3.01,0.04,2.01),"4d3031")
	for s in [-1,1]:
		for j in [-1,1]:
			cube(parent,p+Vector3(j*0.94,0.83,s*1.02),Vector3(0.64,0.6,0.05),"282331")
			cube(parent,p+Vector3(j*0.94,0.83,s*1.05),Vector3(0.48,0.41,0.02),"eb9650")
			cube(parent,p+Vector3(j*0.94,0.83,s*1.07),Vector3(0.07,0.5,0.02),"583b39")
			cube(parent,p+Vector3(j*1.46,0.75,s*0.96),Vector3(0.14,1.5,0.14),"462c2b")
		cube(parent,p+Vector3(0,0.49,s*1.02),Vector3(0.6,1,0.06),"342739")
		cube(parent,p+Vector3(0,0.49,s*1.06),Vector3(0.46,0.89,0.04),"593534")
	for i in 6:
		cube(parent,p+Vector3(0,1.4+i*0.13,0),Vector3(3.26,0.15,2.37-i*0.39),"39404e" if i%2==0 else "46495a")
	cube(parent,p+Vector3(1,1.95,0),Vector3(0.35,0.94,0.33),"6b3838")

func scenery(map):
	clear_node(static_root)
	points.clear()
	cabins.clear()
	for c in map.objects:
		var pos=point(map.pos(c))
		var key=map.objects[c]
		if key=="hut":
			var frame=Node3D.new()
			static_root.add_child(frame)
			cabins[c]=frame
			cabin(pos,frame)
			continue
		var sp=billboard(static_root)
		sp.texture=art[key]
		sp.position=pos+Vector3.UP*(sp.texture.get_height()/64.-0.07)
		if key=="radio": sp.position.y+=0.1
		points[c]=sp
		plane(static_root,pos+Vector3.UP*0.012,Vector2(1.32,0.85),shadow_tex,true)
	for c in map.scars:
		cube(static_root,point(map.pos(c),0.005),Vector3(0.94,0.01,0.94),"473435")

func homes(map,s):
	clear_node(structures)
	for c in s.builds:
		var k=s.builds[c][0]
		var p=point(map.pos(c))
		var colors=["935433","696477","bc7236","ae7858","e97841","462c26","356782","776047","86533f","b4865d","b37946"]
		if k in [0,1,2,7]:
			cube(structures,p+Vector3.UP*0.5,Vector3(0.99,1,0.99),colors[k])
			for i in 4: cube(structures,p+Vector3.UP*(0.12+i*0.23),Vector3(1,0.037,1),"432e38")
			cube(structures,p+Vector3.UP,Vector3(1,0.09,1),"70924f" if k==7 else Color(colors[k]).lightened(0.25).to_html(false))
		elif k==10:
			for side in [-1,1]:
				cube(structures,p+Vector3(0.46*side,0.5,0),Vector3(0.08,1,0.08),"da9c59")
		else:
			cube(structures,p+Vector3.UP*0.02,Vector3(1,0.025,1),colors[k])
			if k==4:
				cube(structures,p+Vector3.UP*0.16,Vector3(0.4,0.3,0.4),"ff8142")
				cube(structures,p+Vector3.UP*0.32,Vector3(0.22,0.2,0.22),"ffdf74")
			if k in [3,5,9]:
				for i in 5: cube(structures,p+Vector3(0,0.04,i*0.2-0.4),Vector3(1,0.01,0.03),"624039")

func show_sprite(tex,p,h,flip=false,color=Color.WHITE,scale_factor=1.):
	if sprites.size()<=index: sprites.append(billboard(self))
	var sp=sprites[index]
	sp.visible=true
	sp.texture=art[tex]
	sp.flip_h=flip
	sp.position=point(p,h)
	sp.modulate=color
	sp.pixel_size=scale_factor/32.
	index+=1

func shade(p):
	if shadows.size()<=shade_count:
		shadows.append(plane(self,Vector3.ZERO,Vector2(0.86,0.56),shadow_tex,true))
	shadows[shade_count].visible=true
	shadows[shade_count].position=point(p,0.062)
	shade_count+=1

func set_view(p,mode,dir,map):
	view=mode
	heading=dir
	focus=p
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL if mode==1 else Camera3D.PROJECTION_PERSPECTIVE
	cam.environment.fog_density=0.003 if mode==1 else 0.024
	if mode==1:
		cam.size=11.6
		cam.position=point(p)+Vector3(13,15,13)
		cam.look_at(point(p,0.3))
	else:
		cam.fov=72
		var distance=0.
		if mode==3: distance=clampf(map.trace(p,-dir,103.)-9.,0.,94.)
		cam.position=point(p-dir*distance,0.67+distance/67.)
		cam.look_at(point(p+dir*(98. if mode==3 else 256.),0.46))
	for c in cabins:
		var v=map.pos(c)-p
		cabins[c].visible=not (mode==1 and v.dot(Vector2.ONE)>0 and v.length()<125 and absf(v.x-v.y)<87)
	for c in points:
		var delta=map.pos(c)-p
		var hide=mode==1 and delta.dot(Vector2.ONE)>0 and delta.length()<94 and absf(delta.x-delta.y)<44
		points[c].visible=not hide

func refresh(game,mode,dir):
	var map=game.map
	var s=game.state
	var hero=s.players[game.local_id]
	var p=game.shown[str(game.local_id)+"players"]
	if current_map!=map:
		current_map=map
		revision=-1
		built=-1
		bake_ground(map)
	if revision!=map.revision:
		revision=map.revision
		scenery(map)
	if built!=map.build_rev:
		built=map.build_rev
		homes(map,s)
	set_view(p,mode,dir,map)
	index=0
	shade_count=0
	for c in s.loot:
		var at=map.pos(c)
		if at.distance_to(p)>650: continue
		shade(at)
		show_sprite("loot"+str(s.loot[c]),at,0.38+sin(game.elapsed*4)*0.04)

	for c in s.plots:
		var crop=s.plots[c]
		var stage=2 if crop[1]<=s.time else (1 if crop[1]-s.time<=12 else 0)
		show_sprite("plot%d%d"%[crop[0],stage],map.pos(c),0.38)
	for group in ["mobs","players","life"]:
		for id in s[group]:
			var a=s[group][id]
			var pos=game.shown[str(id)+group]
			if pos.distance_to(p)>650: continue
			if group=="players" and id==game.local_id and (mode==2 or cam.position.distance_to(point(p,0.67))<0.8): continue
			var f=1+int(8*s.time)%2
			var color=Color.WHITE
			var factor=1.
			var flip=false
			var key=""
			if group=="players":
				key="actor%d_%d"%[a.slot,f if a.moving else 0]
				flip=a.aim.x<0
				if mode==3 and id==game.local_id:
					key=back_sprite(key,a)
					flip=false
				if a.hp==0: factor=0.52
				if a.shield>0: color=Color("87efeb")
			elif group=="mobs":
				flip=a.left
				key="actor%d_%d"%[a.kind+4,f]
				if a.kind==2: factor=1.35
				if a.has("boss"):
					key="horn"+str(f)
					factor=1.62
				if a.ice>0: color=Color("96eeff")
				if a.hit>0 or a.burn>0: color=Color(2,0.75,0.65)
			else:
				flip=a.left
				key=["actor1_","actor3_","actor0_","deer","boar","loot1"][a.kind]
				if a.kind<3:
					key+=str(f)
					color=Color(Life.COLORS[a.kind])
			shade(pos)
			show_sprite(key,pos,0.45*factor,flip,color,factor)
	for i in range(index,sprites.size()): sprites[i].visible=false
	for i in range(shade_count,shadows.size()): shadows[i].visible=false
	for i in s.shots.size():
		var shot=s.shots[i]
		var a=point(shot[0],0.46)
		var b=point(shot[1],0.46)
		if tracers.size()<=i: tracers.append(cube(self,Vector3.ZERO,Vector3.ONE,"ffcc77"))
		var obj=tracers[i]
		obj.visible=true
		obj.position=(a+b)/2
		obj.rotation.y=atan2(b.x-a.x,b.z-a.z)
		obj.scale=Vector3(0.025,0.025,maxf(0.01,a.distance_to(b)))
	for i in range(s.shots.size(),tracers.size()): tracers[i].visible=false

func back_sprite(key,p):
	var name_key=key+"back%d_%d_%d_%d"%[p.job,p.gun[0],p.gun[1],p.gun[2]]
	if art.has(name_key): return name_key
	var image=art[key].get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0,0,24,21),Color.TRANSPARENT)
	var jacket=["f69036","5bdad3","b593fd","efd949"][p.slot]
	var hat=[jacket,"565865","fff2d8","445465","a35e34","d9a647","bc3839","9a65bb"][p.job]
	var ink="191b28"
	var rows=[
		[6,1,12,13,ink],[4,4,16,7,ink],[6,4,12,5,hat],[8,2,8,3,hat],
		[7,8,10,2,"55303a"],[5,10,14,2,ink],[5,12,14,2,jacket],
		[3,14,18,7,ink],[4,14,16,5,jacket],[6,13,12,9,ink],
		[7,14,10,7,"754436"],[8,14,8,2,"bb7650"],[7,17,10,1,"362435"],
		[11,16,2,3,"d6a15a"],[18,9,4,9,ink],[19,10,2,6,Gear.MAKERS[p.gun[1]][4]],
		[19,8,2,2,Gear.TINT[p.gun[2]]]]
	for row in rows: image.fill_rect(Rect2i(row[0],row[1],row[2],row[3]),Color(row[4]))
	art[name_key]=ImageTexture.create_from_image(image)
	return name_key
