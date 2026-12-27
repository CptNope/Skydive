extends SceneTree
# Export clean Dawn actors at gameplay and close-up resolutions.
const Sprites=preload("res://scripts/sprites.gd")
const Gear=preload("res://scripts/gear.gd")
const Looks=preload("res://scripts/looks.gd")
const CHARS="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:!?/-+[]<>()#=%'_"
const COLORS=["ffb357","88efcc","fc7b70"]
var board=Image.create(480,520,false,Image.FORMAT_RGBA8)
var font:Image

func label(x,y,title,hex):
	for letter in title:
		var off=CHARS.find(letter)*6
		for j in 8:
			for i in 6:
				if font.get_pixel(off+i,j).a>.5:
					board.set_pixel(x+i,y+j,Color(hex))
		x+=6

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		print("Supply one output directory after --")
		quit(1)
		return
	var folder=args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://"+args[0]).simplify_path()
	quit(export_all(folder))

func export_all(folder):
	var painter=Sprites.new()
	painter.setup()
	var names=Looks.OPTIONS[4].slice(7)+["WARDEN","GROWER NPC","RAIDER","WALKER","RUNNER","BRUTE","CINDERHORN"]
	var manifest={"columns":["front","right","back"],"left":"mirror right","walk_fps":9,
		"rows":["idle","breath","idle","walk1","walk2","walk3","walk4","down"],"actors":[],"sizes":{}}
	font=load("res://art/type.png").get_image()
	board.fill(Color("111421"))
	label(16,13,"SKYDIVE  /  DAWN","ffb357")
	label(244,13,"09 SURVIVORS","ffb357")
	label(328,13,"03 GROUPS","88efcc")
	label(394,13,"04 INFECTED","fc7b70")
	for forge in [painter.forge,painter.detail]:
		var size=40*forge.zoom
		var subdir=str(size)+"px"
		if DirAccess.make_dir_recursive_absolute(folder.path_join(subdir))!=OK: return 1
		manifest.sizes[subdir]={"cell":[size,size],"feet":[size/2,37*forge.zoom]}
		for i in names.size():
			var name=names[i]
			var file="%02d-"%(i+1)+name.to_lower().replace(" ","-")+".png"
			var sheet=painter.dawn.compose(i,forge,[],Gear.EMPTY)
			for y in 8:
				for x in 3:
					if sheet.get_region(Rect2i(x*size,y*size,size,size)).is_invisible():
						push_error("Empty cel in "+file)
						return 1
			if sheet.save_png(folder.path_join(subdir).path_join(file))!=OK: return 1
			if forge.zoom!=1: continue
			var key=painter.dawn.SHEETS[i/3]
			manifest.actors.append({"name":name,"file":file,"atlas":key,"row":i%3})
			var tint=COLORS[0 if i<9 else (1 if i<12 else 2)]
			var x=16+i%4*114
			var y=33+i/4*120
			board.fill_rect(Rect2i(x,y,106,112),Color("21253a").lerp(Color(tint),.045))
			board.fill_rect(Rect2i(x,y,106,1),Color(tint))
			board.fill_rect(Rect2i(x+24,y+93,58,3),Color("111421"))
			board.blend_rect(painter.dawn.source(key),Rect2i(0,i%3*96,96,96),Vector2i(x+5,y+1))
			label(x+53-name.length()*3,y+100,name,tint)
	var json=FileAccess.open(folder.path_join("frames.json"),FileAccess.WRITE)
	if json==null: return 1
	json.store_string(JSON.stringify(manifest,"\t")+"\n")
	json.close()
	board.resize(960,1040,Image.INTERPOLATE_NEAREST)
	if board.save_png(folder.path_join("roster.png"))!=OK: return 1
	print("Verified 768 cels across 32 Dawn sheets in ",folder)
	return 0
