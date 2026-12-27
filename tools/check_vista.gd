extends SceneTree
const Motion=preload("res://scripts/motion.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Looks=preload("res://scripts/looks.gd")
const Canopy=preload("res://scripts/canopy.gd")
const Season=preload("res://scripts/season.gd")
var failures=0

func check(ok,what):
	if not ok:
		if failures<9: push_error(what)
		failures+=1

func _initialize():
	var sprites=Sprites.new()
	sprites.setup()
	var m=Motion.new(sprites)
	var a={"style":Looks.fresh(0),"kits":1,"reserve":22,"job":0,"gun":[0,1,2,3,4,1],"worn":[[],[],[],[]]}
	var n=0
	for v in 3:
		var signatures={}
		for f in 120:
			var tex=m.texture(a,"players",v,f,true)
			check(m.texture(a,"players",v,f,true)==tex,"cache miss")
			var im=tex.get_image()
			var bounds=im.get_used_rect()
			check(im.get_size()==Vector2i(256,224) and bounds.has_area(),"invisible actor")
			check(bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<256 and bounds.end.y<224,"clipped "+str([v,f,bounds]))
			signatures[hash(im.get_data())]=true
			n+=1
		check(signatures.size()>94,"frozen poses "+str(signatures.size()))
	for style in 16:
		a.style=Looks.DEFAULTS[style%4].duplicate()
		a.style[4]=style
		a.style[1]=style%8
		a.style[3]=style%10
		a.job=style%8
		a.gun[0]=style%8
		var tex=m.texture(a,"players",1,21,true)
		check(not tex.get_image().is_invisible(),"wardrobe "+str(style))
	for slot in 5:
		var before=m.texture(a,"players",1,8,true).get_image()
		if slot==0: a.gun[2]=5
		else: a.worn[slot-1]=[[8,11,14,17][slot-1],1,2,3,4,1]
		var after=m.texture(a,"players",1,8,true).get_image()
		check(hash(after.get_data())!=hash(before.get_data()),"hidden equipment "+str(slot))
	check(m.nearby.tiles.size()<=m.nearby.LIMIT,"cache overflow")
	var canopy=Canopy.new()
	var season=Season.new()
	var c=Vector2i(28,10)
	for key in canopy.LOCAL: check(not canopy.tex(key).get_image().is_invisible(),"empty "+key)
	for k in 3:
		check(canopy.camp(k,3).get_size()==Vector2(160,256),"watchtower")
		check(canopy.pennant(k,c,season).get_size()==Vector2(96,80),"banner")
		check(canopy.tex("banner"+str(k)).get_size()==Vector2(64,96),"crest")
	var tree=canopy.tree("fir1",c,season)
	check(tree.get_size()==Vector2(72,96),"tree dimensions")
	season.storm=true
	check(tree!=canopy.tree("fir1",c,season),"storm pose")
	check(canopy.item(14).region==Rect2(96,48,24,24),"bag")
	check(canopy.fire(c,season).get_size()==Vector2(40,48),"fire")
	print("Survivor poses ",n,", errors ",failures)
	quit(int(failures>0))
