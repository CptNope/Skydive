extends "res://scripts/valley.gd"
# Small optical sizes for the overhead canvas. Share frame selection with
# the spatial cameras. The regular atlas still supplies flooring and rubble.
const LOCAL=["cabin","pickup","walls","pine0","pine1","pine2","brush","stone","hearth","garden","finds","mast"]

func tex(key):
	if key.trim_prefix("frost_") not in LOCAL: return super.tex(key)
	if not sheets.has(key): sheets[key]=load("res://art/overlook/"+key+".png")
	return sheets[key]

func part(key,w,h,col,row=0):
	if key.trim_prefix("frost_") in LOCAL and key!="walls":
		return super.part(key,w/4,h/4,col,row)
	return super.part(key,w,h,col,row)

func prop(g,key,p):
	var c=g.map.cell(p+g.camera)
	var pivot=Vector2(12,21)
	var sprite
	var large=null
	var tint=g.lighting.tint(p+g.camera)
	if key=="hut": tint=tint.lerp(Color.WHITE,g.lighting.night*.46)
	if key.begins_with("loot"):
		sprite=item(int(key.right(1)))
		p.y+=roundf(2*sin(g.elapsed*4))
	elif key.begins_with("fir"):
		sprite=tree(key,c,g.season)
		if g.overhead_scale()>1.: large=g.world3d.valley.tree(key,c,g.season)
		pivot=Vector2(36,93)
	elif key=="rock":
		sprite=part(g.season.coat("stone",c),160,128,posmod(hash(c),4))
		if g.overhead_scale()>1.: large=g.world3d.valley.part(g.season.coat("stone",c),160,128,posmod(hash(c),4))
		pivot=Vector2(20,29)
	elif key=="radio":
		sprite=tex("mast")
		pivot=Vector2(20,78)
	elif key=="hut":
		sprite=tex(g.season.coat("cabin",c))
		pivot=Vector2(60,92)
	elif key=="truck":
		sprite=tex("pickup")
		pivot=Vector2(36,49)
	else:
		sprite=g.art[key]
		pivot=Vector2(sprite.get_width()*.5,sprite.get_height()-5)
	if key in ["hut","truck"]:
		var dims=sprite.get_size()*.5
		var area=Rect2(p-pivot,dims)
		if g.screen!="watch" and area.has_point(Vector2(320,173)): tint.a=.46
		g.draw_texture_rect(sprite,area,false,tint)
	else:
		if g.screen!="watch" and Rect2(p-pivot,sprite.get_size()).has_point(Vector2(320,173)): tint.a=.46
		if large: g.draw_texture_rect(large,Rect2(p-pivot,sprite.get_size()),false,tint)
		else: g.draw_texture(sprite,p-pivot,tint)

func plants(g,p,c):
	var n=posmod(hash(c),10)
	if n<6:
		var sprite=part(g.season.coat("brush",c),160,80,g.season.phase(c)*3/4,n+int(g.season.storm)*6)
		g.draw_texture(sprite,p-Vector2(20,18),g.lighting.tint(p+g.camera))
	else:
		g.draw_texture(g.season.grass(c,g.map.terrain[c]),p-Vector2(18,17),g.lighting.tint(p+g.camera))

func construction(g,p,k,cell):
	var i=[0,1,2,7,10].find(k)
	if i>=0:
		g.draw_texture_rect(part("walls",64,96,i),Rect2(p-Vector2(16,32),Vector2(32,48)),false,g.lighting.tint(p+g.camera))
	elif k==4:
		g.draw_texture(fire(cell,g.season),p-Vector2(20,41))
	elif k in [3,5,9]:
		g.draw_texture_rect(tex("panel"+str(k)),Rect2(p-Vector2(16,16),Vector2(32,32)),false,g.lighting.tint(p+g.camera))
	elif k!=6:
		g.draw_texture_rect(g.art["build"+str(k)],Rect2(p-Vector2(16,16),Vector2(32,32)),false,g.lighting.tint(p+g.camera))
