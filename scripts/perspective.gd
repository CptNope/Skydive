extends SubViewport
# All distances in this viewport are in map cells. Combat remains on the shared ground plane.
const F=preload("res://scripts/forest.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Life=preload("res://scripts/life.gd")
var cam=Camera3D.new()
var static_root=Node3D.new()
var structures=Node3D.new()
var terrain=Node3D.new()
var vehicle=Node3D.new()
var parked=null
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
	add_child(vehicle)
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

# A pickup from boxes, two cells long and facing east like the flat drawing.
func pickup(at):
	clear_node(vehicle)
	if at==null: return
	var p=point(Vector2(at)*32.+Vector2(32,17))
	for part in [[0,.42,0,2.1,.12,.78,"49445c"],[-.55,.66,0,.95,.42,.86,"a8442f"],[-.55,.89,0,.96,.05,.88,"ef8e4f"],[-.55,.93,0,.78,.04,.68,"29243c"],
		[.18,.86,0,.62,.82,.86,"a8442f"],[.18,1.28,0,.6,.05,.88,"ef8e4f"],[.18,1.04,0,.46,.3,.89,"82d4d8"],[.5,1.02,0,.03,.3,.7,"c9f4ec"],
		[.78,.68,0,.58,.42,.84,"a8442f"],[.78,.9,0,.59,.05,.86,"cf6239"],[1.08,.7,.28,.03,.14,.16,"fff2cc"],[1.08,.7,-.28,.03,.14,.16,"fff2cc"],[1.08,.55,0,.04,.1,.7,"a9a3a3"],
		[-.7,1.02,.1,.36,.22,.4,"5a5568"]]:
		cube(vehicle,p+Vector3(part[0],part[1],part[2]),Vector3(part[3],part[4],part[5]),part[6])
	for x in [-.6,.72]:
		for z in [-.4,.4]:
			cube(vehicle,p+Vector3(x,.23,z),Vector3(.46,.46,.14),"141326")
			cube(vehicle,p+Vector3(x,.23,z),Vector3(.2,.2,.17),"756d79")
	plane(vehicle,p+Vector3.UP*.013,Vector2(2.5,1.3),shadow_tex,true)

func homes(map,s):
	clear_node(structures)
	for c in s.builds:
		var k=s.builds[c][0]
		var p=point(map.pos(c))
		var tile=s.builds[c]
		if tile.size()>2 and k in [0,1]:
			var trim=Life.COLORS[tile[2]]
			cube(structures,p+Vector3.UP*.78,Vector3(1.01,.12,1.01),trim)
			if k==1:
				for side in [-1,1]:
					for z in [-1,1]:
						cube(structures,p+Vector3(.37*side,1.18,.37*z),Vector3(.24,.29,.24),"9494a5")
				cube(structures,p+Vector3.UP*1.5,Vector3(.06,1.08,.06),"653c35")
				cube(structures,p+Vector3(.26,1.86,0),Vector3(.5,.33,.05),trim)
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

func show_sprite(tex,p,h,flip=false,color=Color.WHITE,scale_factor=1.,region=Rect2()):
	if sprites.size()<=index: sprites.append(billboard(self))
	var sp=sprites[index]
	sp.visible=true
	sp.region_enabled=region.size.x>0
	if sp.region_enabled: sp.region_rect=region
	sp.texture=tex if tex is Texture2D else art[tex]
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
	var truck=s.get("truck",{})
	if truck.get("at",null)!=parked:
		parked=truck.get("at",null)
		pickup(parked)
	set_view(p,mode,dir,map)
	index=0
	shade_count=0
	for c in s.loot:
		var at=map.pos(c)
		if at.distance_to(p)>650: continue
		shade(at)
		show_sprite("loot"+str(s.loot[c]),at,0.38+sin(game.elapsed*4)*0.04)

	for c in truck.get("cans",[]):
		if c==null or map.pos(c).distance_to(p)>650: continue
		shade(map.pos(c))
		show_sprite("loot8",map.pos(c),0.38+sin(game.elapsed*4)*0.04)
	if truck.get("run",-1.)>=0.:
		for i in 4:
			var t=fposmod(game.elapsed*.8+i*.25,1.)
			show_sprite("loot4",Vector2(parked)*32.+Vector2(-6.-t*18.,17),.35+t*.9,false,Color(.5,.48,.55,1),.25+t*.3,Rect2(9,8,3,3))
	for c in s.builds:
		var tile=s.builds[c]
		if tile.size()<=2 or tile[3]>=2: continue
		var at=map.pos(c)
		if at.distance_to(p)<=650: show_sprite("camp%d%d"%[tile[2],tile[3]],at,.82)
	for id in game.visible_drops:
		if not s.drops.has(id): continue
		var bag=s.drops[id]
		var at=bag[0]
		if at.distance_to(p)>650: continue
		shade(at)
		show_sprite(game.wardrobe.bags[Salvage.highest(bag[2])],at,.34)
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
			var color=Color.WHITE
			var factor=1.
			var flip=false
			var key
			var region=Rect2()
			var lift=0.45
			if group=="players" or (group=="life" and a.kind<3) or group=="mobs":
				var player=group=="players"
				var forward=a.aim if player else game.facing.get(str(id)+group,Vector2.LEFT if a.left else Vector2.RIGHT)
				if a.get("until",0.)>s.time: forward=a.firing
				forward=forward.rotated(PI/4 if mode==1 else -dir.angle()-PI/2)
				var angle=Sprites.facing(forward)
				flip=angle==1 and forward.x<0
				var row=Sprites.pose(s.time*(.63 if group=="life" else 1.),a.moving if player else game.walking_until.get(str(id)+group,0.)>s.time,id%17)
				lift=.53
				if player:
					key=game.wardrobe.player(a,true)
					if a.hp==0:
						row=7
						lift=.34
					if a.shield>0: color=Color("87efeb")
				else:
					key=game.wardrobe.resident(a.kind,id,group=="mobs",a.kit,a.has("boss"))
					if group=="mobs" and a.kind==2: factor=1.62 if a.has("boss") else 1.3
				region=Sprites.region(angle,row)
			else:
				flip=a.left
				key=["deer","boar","loot1"][a.kind-3]
			if group=="mobs":
				if a.ice>0: color=Color("96eeff")
				if a.hit>0 or a.burn>0: color=Color(2,0.75,0.65)
			shade(pos)
			show_sprite(key,pos,lift*factor,flip,color,factor,region)
	for i in range(index,sprites.size()): sprites[i].visible=false
	for i in range(shade_count,shadows.size()): shadows[i].visible=false
	for i in s.shots.size():
		var shot=s.shots[i]
		var a=point(shot[0],0.46)
		var b=point(shot[1],0.46)
		if tracers.size()<=i: tracers.append(cube(self,Vector3.ZERO,Vector3.ONE,"ffcc77"))
		var obj=tracers[i]
		obj.visible=true
		obj.material_override=mat(shot[3] if shot.size()>3 else "ffcc77")
		obj.position=(a+b)/2
		obj.rotation.y=atan2(b.x-a.x,b.z-a.z)
		obj.scale=Vector3(0.025,0.025,maxf(0.01,a.distance_to(b)))
	for i in range(s.shots.size(),tracers.size()): tracers[i].visible=false
