extends ColorRect
# One screen quad behind the sorted overhead sprites, including build mode
# and the camp observer. R is terrain, G depth, B exposed edges + flags, A flow.
const F=preload("res://scripts/forest.gd")
const W=preload("res://scripts/water.gd")
const River=preload("res://scripts/river_art.gd")
const Floor=preload("res://scripts/overlook.gdshader")
var grid=Image.create(F.N,F.N,false,Image.FORMAT_RGBA8)
var land=PackedByteArray()
var district=ImageTexture.new()
var loaded
var tick=-1
var built=-1

func _init():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(640,360)
	show_behind_parent=true
	visible=false
	material=ShaderMaterial.new()
	material.shader=Floor
	material.set_shader_parameter("earth",preload("res://art/valley/earth.png"))
	material.set_shader_parameter("span",float(F.N))
	district=ImageTexture.create_from_image(grid)
	material.set_shader_parameter("district",district)

func refresh(g):
	visible=not g.state.is_empty() and not g.spatial() and g.screen!="board"
	if not visible: return
	var s=g.state
	if loaded!=g.map:
		loaded=g.map
		land.resize(F.N*F.N*4)
		land.fill(0)
		for c in g.map.terrain: land[4*W.index(c)]=g.map.terrain[c]
		built=-1
	var now=floori(s.time*W.HZ)
	if built!=g.map.build_rev or (s.has("water") and tick!=now):
		built=g.map.build_rev
		tick=now
		var bytes=land.duplicate()
		if s.has("water"):
			for i in W.SIZE:
				var d=s.water.depth[i]
				var c=Vector2i(i%F.N,i/F.N)
				if d==0 and not s.builds.has(c): continue
				if not River.present(s,c): continue
				bytes[4*i+1]=d
				bytes[4*i+2]=128+32*W.source(s,c)+16*int(W.cut(s,c))+River.border(s,c,d==0)
				bytes[4*i+3]=W.stream(s,c) if d>=W.WET else 0
		grid.set_data(F.N,F.N,false,Image.FORMAT_RGBA8,bytes)
		district.update(grid)
	material.set_shader_parameter("origin",g.camera+Vector2(0,1.-1./g.overhead_scale()))
	material.set_shader_parameter("zoom",1.5 if g.screen=="watch" and g.watch_zoom else g.overhead_scale())
	material.set_shader_parameter("frame",float(g.season.flow))
	material.set_shader_parameter("tempest",g.season.storm)
	material.set_shader_parameter("front",g.lighting.surface)
