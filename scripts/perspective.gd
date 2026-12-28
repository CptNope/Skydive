extends SubViewport
# All distances in this viewport are in map cells. Combat remains on the shared ground plane.
const F=preload("res://scripts/forest.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Action=preload("res://scripts/action_clock.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Life=preload("res://scripts/life.gd")
var valley=preload("res://scripts/valley.gd").new()
var lighting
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
var trees={}
var flames={}
var standards={}
var water_batch=MultiMesh.new()
var river_material:ShaderMaterial
var surface_step=-1
var water_revision=-1
var surface_cell=Vector2i(-1,-1)
var tufts=[]
var tuft_cell=Vector2i(-100,-100)
var last_wind=-1
var last_storm=false
var cabins={}
var boxes={}
var shadow_tex
var view=1
var heading=Vector2.UP
var focus=Vector2.ZERO
var quality=0
var decor={}
var footprints={}
var rubble={}
var palette_tick=-1
var visible_cells=[]
var props=[]
var last_cull=[]
var scene_keys={}

# All markers and touch targets live in 640x360 HUD space.
func screen_point(at):
	return cam.unproject_position(at)*(640./size.x)

# Conservative horizontal frustum with padding for billboard edges and
# the third-person boom. Skip work before constructing textures and meshes.
func in_view(delta,pad=42.):
	if view==1: return absf(delta.x-delta.y)<580.+pad and absf(delta.x+delta.y)<494.+pad
	var forward=heading.dot(delta)
	if view==3: forward+=96.
	return forward>=-pad and absf(heading.cross(delta))<forward*1.31+pad

func clear_scenery():
	clear_node(static_root)
	points.clear()
	trees.clear()
	cabins.clear()
	decor.clear()
	footprints.clear()
	rubble.clear()
	scene_keys.clear()
	props.clear()
	last_cull.clear()
	tuft_cell=Vector2i(-100,-100)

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
	water_batch=MultiMesh.new()
	water_batch.transform_format=MultiMesh.TRANSFORM_3D
	water_batch.use_custom_data=true
	var tile=PlaneMesh.new()
	tile.size=Vector2.ONE
	water_batch.mesh=tile
	# Preallocate the maximum 39 x 39 window once per map.
	water_batch.instance_count=39*39
	water_batch.visible_instance_count=0
	var water=MultiMeshInstance3D.new()
	water.multimesh=water_batch
	river_material=valley.river_material()
	water.material_override=river_material
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(water)
	surface_step=-1
	cube(terrain,Vector3(24.5,-0.18,24.5),Vector3(120,0.25,120),"2b3937")
	valley.ground(self,map,F.N)
	for i in 4:
		var v=Vector2.from_angle(i*PI*0.5)
		cube(terrain,Vector3(F.N*0.5+v.x*25,-0.72,F.N*0.5+v.y*25),Vector3(1 if i%2==0 else 51,1.5,51 if i%2==0 else 1),"272638")

func scenery(map):
	# Harvesting one tree used to recreate the entire district.
	for c in scene_keys.keys():
		if map.objects.get(c)==scene_keys[c]: continue
		decor[c].queue_free()
		decor.erase(c)
		if footprints.has(c): footprints[c].queue_free()
		footprints.erase(c)
		points.erase(c)
		cabins.erase(c)
		trees.erase(c)
		scene_keys.erase(c)
	for c in map.objects:
		if scene_keys.has(c): continue
		scene_keys[c]=map.objects[c]
		var pos=point(map.pos(c))
		var key=map.objects[c]
		if key=="hut":
			var frame=Node3D.new()
			static_root.add_child(frame)
			cabins[c]=frame
			decor[c]=frame
			valley.lodge(self,frame,pos-Vector3(0,0,.5))
			continue
		var sp=billboard(static_root)
		sp.pixel_size=1./128.
		if key=="rock": sp.texture=valley.part("stone",160,128,posmod(hash(c),4))
		elif key=="radio": sp.texture=valley.tex("mast")
		else:
			trees[c]=key
			sp.texture=valley.tree(key,c)
		sp.position=pos+Vector3.UP*(sp.texture.get_height()/256.-.058)
		points[c]=sp
		decor[c]=sp
		footprints[c]=plane(static_root,pos+Vector3.UP*0.012,Vector2(1.32,0.85),shadow_tex,true)
	# Store the world coordinates and both nodes together. Avoid repeated
	# dictionary lookups and cell conversion for every camera turn.
	props.clear()
	last_cull.clear()
	for c in points: props.append([c,map.pos(c),points[c],footprints[c]])
	for c in rubble.keys():
		if not map.scars.has(c):
			rubble[c].queue_free()
			rubble.erase(c)
	for c in map.scars:
		if rubble.has(c): continue
		rubble[c]=plane(static_root,point(map.pos(c),.01),Vector2.ONE,valley.tex("rubble"),true)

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
	valley.truck(vehicle,p)
	for x in [-.6,.72]:
		for z in [-.4,.4]:
			cube(vehicle,p+Vector3(x,.23,z),Vector3(.32,.32,.14),"141326")
			cube(vehicle,p+Vector3(x,.23,z),Vector3(.2,.2,.17),"756d79")
	plane(vehicle,p+Vector3.UP*.013,Vector2(2.5,1.3),shadow_tex,true)

func homes(map,s):
	clear_node(structures)
	flames.clear()
	standards.clear()
	surface_step=-1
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
						valley.block(structures,p+Vector3(.37*side,1.145,.37*z),"panel1",.24,.29)
				cube(structures,p+Vector3.UP*1.5,Vector3(.06,1.08,.06),"653c35")
				var flag=billboard(structures)
				flag.position=p+Vector3(.26,1.86,0)
				flag.pixel_size=1./160.
				standards[c]=flag
		if k in [11,12]: continue
		var tex=art["build"+str(k)]
		if k in [0,1,2,7]:
			valley.block(structures,p+Vector3.UP*.5,"panel"+str(k),.995,1.)
			if tile.size()>2 and k in [0,1]:
				for side in 4:
					var yaw=side*PI*.5
					var front=p+Vector3(sin(yaw),0,cos(yaw))*.51
					valley.face(structures,"banner"+str(tile[2]),front+Vector3.UP*.58,.46,.65,yaw)
		elif k==10:
			for side in [-1,1]:
				cube(structures,p+Vector3(0.46*side,0.5,0),Vector3(0.08,1,0.08),"da9c59")
		elif k==4:
			var flame=billboard(structures)
			flame.texture=tex
			flame.position=p+Vector3.UP*.64
			flame.pixel_size=1./128.
			flames[c]=flame
		elif k!=6:
			if k in [3,5,9]: tex=valley.tex("panel"+str(k))
			plane(structures,p+Vector3.UP*.021,Vector2.ONE,tex,true)

func show_sprite(tex,p,h,flip=false,color=Color.WHITE,scale_factor=1.,region=Rect2()):
	if sprites.size()<=index: sprites.append(billboard(self))
	var sp=sprites[index]
	sp.visible=true
	sp.region_enabled=region.size.x>0
	if sp.region_enabled: sp.region_rect=region
	sp.texture=tex if tex is Texture2D else art[tex]
	sp.flip_h=flip
	sp.position=point(p,h)
	sp.modulate=color*lighting.tint(p)
	sp.pixel_size=scale_factor/32.
	if region.size.x>Sprites.CELL: sp.pixel_size*=Sprites.CELL/region.size.x
	index+=1

func shade(p):
	if shadows.size()<=shade_count:
		shadows.append(plane(self,Vector3.ZERO,Vector2(0.86,0.56),shadow_tex,true))
	shadows[shade_count].visible=true
	shadows[shade_count].position=point(p,0.062)
	shade_count+=1

func set_view(p,mode,dir,map,close=false):
	view=mode
	heading=dir
	focus=p
	cam.far=72. if mode==1 or quality==0 else (32. if quality==1 else 25.)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL if mode==1 else Camera3D.PROJECTION_PERSPECTIVE
	cam.environment.fog_density=0.003 if mode==1 else 0.024
	if mode==1:
		cam.size=6.45 if close else 11.6
		cam.position=point(p)+Vector3(13,15,13)
		cam.look_at(point(p,0.3))
	else:
		cam.fov=54 if close and mode==3 else 72
		var distance=0.
		if mode==3: distance=clampf(map.trace(p,-dir,103.)-9.,0.,94.)
		cam.position=point(p-dir*distance,0.67+distance/(95. if close else 67.))
		cam.look_at(point(p+dir*(98. if mode==3 else 256.),0.46))
	var cull=[p,mode,dir,quality]
	if cull==last_cull: return
	last_cull=cull
	for c in cabins:
		var v=map.pos(c)-p
		cabins[c].visible=not (mode==1 and v.dot(Vector2.ONE)>0 and v.length()<125 and absf(v.x-v.y)<87)
	visible_cells.clear()
	var far_sq=[5308416.,1081600.,672400.][quality]
	for prop in props:
		var c:Vector2i=prop[0]
		var delta:Vector2=prop[1]-p
		var d=delta.length_squared()
		var show=d<far_sq and in_view(delta,100.)
		if mode==1 and delta.dot(Vector2.ONE)>0 and d<8836. and absf(delta.x-delta.y)<44: show=false
		var sp:Sprite3D=prop[2]
		if show!=sp.visible:
			sp.visible=show
			if show:
				sp.modulate=lighting.tint(delta+p)
				if trees.has(c): last_wind=-1
		var shadow=show and (quality==0 or d<(115600. if quality==1 else 40000.))
		var foot:MeshInstance3D=prop[3]
		if foot.visible!=shadow: foot.visible=shadow
		if show: visible_cells.append(c)

func landscape(game,p):
	var season=game.season
	var s=game.state
	var map=game.map
	var cell=map.cell(p)
	# Keep a local patch of tufts. Pool billboards and avoid walking the
	# entire district to draw blades that are a pixel tall in the distance.
	if cell!=tuft_cell:
		tuft_cell=cell
		tufts.clear()
		for y in range(cell.y-11,cell.y+12):
			for x in range(cell.x-11,cell.x+12):
				var c=Vector2i(x,y)
				var k=map.terrain.get(c,5)
				if k>2: continue
				var offset=season.tuft(map,null,c,k)
				if offset!=Vector2.ZERO: tufts.append([c,k,map.pos(c)+offset])
	for blade in tufts:
		var c=blade[0]
		var v=blade[2]-p
		if v.length_squared()>[115600,62500,28900][quality] or not in_view(v,28.): continue
		if quality==2 and posmod(hash(c),2)==1: continue
		if season.Fire.charred(s,c) or s.builds.has(c) or s.plots.has(c) or s.loot.has(c) or game.Water.depth(s,c)>0: continue
		var distance=cam.position.distance_to(point(blade[2],.4))
		var scale=smoothstep(.6,1.6,distance)
		if scale<=.2: continue
		if posmod(hash(c),5)<3-quality:
			valley.brush(self,c,blade[2]+Vector2(6,2),season,scale)
		show_sprite(season.grass(c,blade[1],true),blade[2],.14*scale,false,Color.WHITE,.25*scale)
	if last_wind!=season.wind or last_storm!=season.storm:
		last_wind=season.wind
		last_storm=season.storm
		for c in visible_cells:
			if trees.has(c):
				points[c].texture=valley.tree(trees[c],c,season)
			elif map.objects.get(c)=="rock":
				points[c].texture=valley.part(season.coat("stone",c),160,128,posmod(hash(c),4))
	for c in flames:
		flames[c].texture=valley.fire(c,season)
	for c in standards:
		standards[c].texture=valley.pennant(s.builds[c][2],c,season)
	water_planes(game,cell)
	for c in s.plots:
		show_sprite(valley.crop(c,s,season),map.pos(c),.53,false,Color.WHITE,.25)
		var wetness=game.Water.moisture(s,c)
		if wetness!=0: show_sprite(game.river.drops[int(wetness<0)],map.pos(c),1.08,false,Color.WHITE,.72)
	for burst in season.fragments(s):
		var h=(burst[2].y-burst[1].get_height()*.5)/32.
		show_sprite(burst[1],burst[0],h)

# One draw for the river. The shader animates ripples independently of the
# simulation, so turns and wind changes do not rebuild the instance list.
func water_planes(game,cell):
	var s=game.state
	var tick=floori(s.time*game.Water.HZ)
	river_material.set_shader_parameter("flow_frame",float(game.season.flow))
	river_material.set_shader_parameter("storm",game.season.storm)
	river_material.set_shader_parameter("front",game.lighting.surface)
	if surface_step==tick and surface_cell==cell and water_revision==game.map.build_rev: return
	surface_step=tick
	surface_cell=cell
	water_revision=game.map.build_rev
	var used=0
	if s.has("water"):
		var depths:PackedByteArray=s.water.depth
		for y:int in range(maxi(0,cell.y-19),mini(F.N,cell.y+20)):
			for x:int in range(maxi(0,cell.x-19),mini(F.N,cell.x+20)):
				var c=Vector2i(x,y)
				var d:int=depths[y*F.N+x]
				if d==0 and not s.builds.has(c): continue
				if not game.river.present(s,c): continue
				var flow=game.Water.stream(s,c) if d>=game.Water.WET else 0
				var flags=game.Water.source(s,c)+4*int(game.Water.cut(s,c))
				var data=Color(d,game.river.border(s,c,d==0),flow,flags)
				water_batch.set_instance_transform(used,Transform3D(Basis.IDENTITY,Vector3(x+.5,.019,y+.5)))
				water_batch.set_instance_custom_data(used,data)
				used+=1
	water_batch.visible_instance_count=used

func supply(at,k,t):
	var h=.38+sin(t*4)*.04
	show_sprite(valley.item(k),at,h,false,Color.WHITE,.235)

func refresh(game,mode,dir):
	lighting=game.lighting
	var map=game.map
	var s=game.state
	var hero=s.players[game.local_id]
	var p=game.shown[str(game.local_id)+"players"]
	if quality!=game.rendering.level:
		quality=game.rendering.level
		size=game.rendering.SIZES[quality]
		surface_step=-1
		palette_tick=-1
	if current_map!=map:
		clear_scenery()
		parked=null
		clear_node(vehicle)
		current_map=map
		revision=-1
		built=-1
		bake_ground(map)
	if revision!=map.revision:
		revision=map.revision
		scenery(map)
		last_wind=-1
	if built!=map.build_rev:
		built=map.build_rev
		homes(map,s)
	var truck=s.get("truck",{})
	if truck.get("at",null)!=parked:
		parked=truck.get("at",null)
		pickup(parked)
	set_view(p,mode,dir,map,game.close_camera)
	valley.climate(lighting.surface)
	var depth=maxf(lighting.haze,lighting.snow*.52)
	var mist=lighting.mist.lerp(Color("d9ebff"),lighting.snow*.38)
	cam.environment.fog_light_color=Color("d78166").lerp(Color("273555"),lighting.night).lerp(mist,maxf(lighting.haze,lighting.snow))
	cam.environment.fog_density=(.003 if mode==1 else .024)*(1.+lighting.rain*.7)+depth*(.008 if mode==1 else .143)
	var tick=floori(s.time*[60.,20.,12.][quality])
	if tick!=palette_tick or not s.shots.is_empty() or lighting.flash>.01:
		palette_tick=tick
		for c in visible_cells:
			var at=map.pos(c)
			points[c].modulate=lighting.tint(at) if at.distance_squared_to(p)<225000 else lighting.ambient
		for c in standards: standards[c].modulate=lighting.tint(map.pos(c))
		for key in materials:
			materials[key].albedo_color=Color(key)*lighting.ambient
	index=0
	shade_count=0
	landscape(game,p)
	game.fire_art.spatial(game,self,p)
	for c in lighting.torches:
		var pos=map.pos(c)+Vector2(11,18)
		if pos.distance_to(p)<530: torch(pos,1.1,c.x)
	for c in s.loot:
		var at=map.pos(c)
		if at.distance_squared_to(p)>422500. or not in_view(at-p): continue
		shade(at)
		supply(at,s.loot[c],game.elapsed)

	for c in truck.get("cans",[]):
		if c==null or map.pos(c).distance_to(p)>650: continue
		shade(map.pos(c))
		supply(map.pos(c),8,game.elapsed)
	if truck.get("run",-1.)>=0.:
		for i in 4:
			var t=fposmod(game.elapsed*.8+i*.25,1.)
			show_sprite("loot4",Vector2(parked)*32.+Vector2(-6.-t*18.,17),.35+t*.9,false,Color(.5,.48,.55,1),.25+t*.3,Rect2(9,8,3,3))
	for c in s.builds:
		var tile=s.builds[c]
		if tile[0] in [11,12]:
			if map.pos(c).distance_to(p)<=650:
				shade(map.pos(c))
				show_sprite(game.supply_art.texture(tile[0],s.cisterns[c]),map.pos(c),.59,false,Color.WHITE,.39)
			continue
		if tile.size()<=2 or tile[3]>=2: continue
		var at=map.pos(c)
		if at.distance_to(p)<=650: show_sprite(valley.camp(tile[2],tile[3]),at,.62,false,Color.WHITE,.25)
	for id in game.visible_drops:
		if not s.drops.has(id): continue
		var bag=s.drops[id]
		var at=bag[0]
		if at.distance_squared_to(p)>422500. or not in_view(at-p): continue
		shade(at)
		var tier=Salvage.highest(bag[2])
		show_sprite(valley.item(10+tier),at,.34,false,Color.WHITE,.25)
	var look=Vector2(-1,-1).normalized() if mode==1 else dir
	var across=Vector2(-look.y,look.x)
	for wreck in s.get("wrecks",{}).values():
		if p.distance_to(wreck.pos)<=650: show_sprite(game.vessels.wreck(wreck,s.time),wreck.pos,.24,false,Color.WHITE,.85)
	for craft in game.Helm.visible(s):
		if p.distance_to(craft.pos)>650 or (mode==2 and game.Helm.aboard(s.players[game.local_id]) and craft.pos==p): continue
		for front in [false,true]:
			var hull=game.vessels.texture(craft,front,s.time)
			show_sprite(hull,craft.pos+look*(-6. if front else 6.),.28,false,Color.WHITE,.85)
			if front:
				var fx=game.vessels.effects(craft,s.time)
				if fx!=null: show_sprite(fx,craft.pos-look*7.,.39,false,Color.WHITE,.85)
	for dead in s.get("falls",[]):
		if dead.pos.distance_to(p)>650: continue
		var fade=clampf((Action.LINGER-game.motion_time()+dead.down_at)*4.,0.,1.)
		moving_actor(game,dead,dead.group,0,dead.pos,mode,dir,Color(1,1,1,fade))
	for group in ["mobs","players","life"]:
		for id in s[group]:
			var a=s[group][id]
			var pos=game.shown[str(id)+group]
			if a.has("boarding"): pos=a.pos+across*12.
			elif a.has("ferried"): pos=a.pos+across*12.
			elif game.Helm.aboard(a): pos=a.pos-across*4.
			elif a.has("aboard"): pos=s.camps[a.aboard].craft.pos+across*10.
			elif a.has("sailor") and a.flood!="TO SHORE": pos=s.camps[a.kind].craft.pos-across*8.
			if pos.distance_squared_to(p)>422500. or not in_view(pos-p,90.): continue
			if group=="players" and id==game.local_id and (mode==2 or cam.position.distance_to(point(p,0.67))<0.8): continue
			shade(pos)
			if group=="life" and a.kind==5:
				show_sprite(valley.item(9),pos,.45,a.left,Color.WHITE,.34)
				continue
			var color=Color.WHITE
			if group=="players" and a.shield>0: color=Color("87efeb")
			if group=="mobs":
				if a.ice>0: color=Color("96eeff")
				if (a.hit>0 and a.hit<=.12) or a.burn>0: color=Color(2,.75,.65)
			moving_actor(game,a,group,id,pos,mode,dir,color)
	for i in range(index,sprites.size()): sprites[i].visible=false
	for i in range(shade_count,shadows.size()): shadows[i].visible=false
	for i in s.shots.size():
		var shot=s.shots[i]
		var a=point(shot[0],0.46)
		var b=point(shot[1],0.46)
		if tracers.size()<=i: tracers.append(cube(self,Vector3.ZERO,Vector3.ONE,"ffcc77"))
		var obj=tracers[i]
		obj.visible=true
		var tracer=shot[3] if shot.size()>3 else "ffcc77"
		obj.material_override=mat(tracer)
		obj.material_override.albedo_color=Color(tracer)
		obj.position=(a+b)/2
		obj.rotation.y=atan2(b.x-a.x,b.z-a.z)
		obj.scale=Vector3(0.025,0.025,maxf(0.01,a.distance_to(b)))
	for i in range(s.shots.size(),tracers.size()): tracers[i].visible=false

func moving_actor(game,a,group,id,pos,mode,dir,color):
	var aim=a.aim if a.hp<=0 else game.motion_aim(a,group,id)
	var forward=aim.rotated(PI/4 if mode==1 else -dir.angle()-PI/2)
	var angle=Sprites.facing(forward)
	var f=game.motion_frame(a,group,id)
	# Cull before compositing layered poses. In isometric view the hero
	# and all actors within the visible district use the same pixel density.
	var at=point(pos,.48)
	if cam.is_position_behind(at): return
	if not Rect2(-96,-100,832,560).has_point(screen_point(at)): return
	var close_up=(mode==1 and quality==0) or pos.distance_squared_to(focus)<=[65536.,36864.,16384.][quality]
	var texture=game.motion.texture(a,group,angle,f,close_up)
	var factor=1.62 if a.has("boss") else (1.3 if group=="mobs" and a.kind==2 else 1.)
	var pivot=game.Wildlife.PIVOT if group=="life" and a.kind in [3,4] else game.Poses.PIVOT
	var lift=(pivot.y-game.Poses.HEIGHT*.5)/64.
	if mode==1: factor*=1.12
	show_sprite(texture,pos,lift*factor,angle==1 and forward.x<0,color,(.25 if close_up else .5)*factor)
	sprites[index-1].modulate=color*lighting.tint(pos,true)
	if group=="players" and lighting.torch_on(a,game.state):
		var side=Vector2(dir.y,-dir.x) if mode!=1 else Vector2(.707,-.707)
		torch(pos+side*7.7,.92,id)

func torch(at,h,offset):
	show_sprite(lighting.flame(offset),at,h,false,Color.WHITE,.155)
	sprites[index-1].modulate=Color.WHITE
