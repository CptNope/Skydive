extends SceneTree
# Bake the twelve built-in looks into individual sheets and a pixel-art catalog.
# Run from the root after Godot has imported art. No gameplay or user data is read.
const Looks=preload("res://scripts/looks.gd")
const Sprites=preload("res://scripts/sprites.gd")
var wardrobe=Sprites.new()
var board=Image.create(420,238,false,Image.FORMAT_RGBA8)
var font:Image
const CHARS="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,:!?/-+[]<>()#=%'_"

func text(x,y,title,hex):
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
		print("Pass a single output directory after --")
		quit(1)
		return
	var target=args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://"+args[0]).simplify_path()
	if DirAccess.make_dir_recursive_absolute(target)!=OK:
		quit(1)
		return
	wardrobe.setup()
	font=load("res://art/type.png").get_image()
	board.fill(Color("111421"))
	text(12,10,"SKYDIVE  /  SURVIVOR WARDROBE","ffb75b")
	text(326,10,"12 FIELD LOOKS","81e9ba")
	for i in Looks.PRESETS.size():
		var style=Looks.PRESETS[i]
		var atlas=wardrobe.compose(style,style[3]-2)
		if atlas.save_png(target.path_join("%02d-"%(i+1)+Looks.NAMES[i].to_lower().replace(" ","-")+".png"))!=OK:
			quit(1)
			return
		var x=12+66*(i%6)
		var y=27+69*int(i/6)
		var c=Looks.dye(Looks.COAT[style[5]],2)
		board.fill_rect(Rect2i(x,y,64,51),Color("202436").lerp(c,.09))
		board.fill_rect(Rect2i(x,y,64,1),c)
		board.fill_rect(Rect2i(x+19,y+43,26,3),Color("141422"))
		board.blend_rect(atlas,Rect2i(0,0,40,40),Vector2i(x+12,y+7))
		text(x+32-Looks.NAMES[i].length()*3,y+54,Looks.NAMES[i],"ffe9cb")
	text(12,169,"WARDEN     GROWER     RAIDER","81e9ba")
	text(245,169,"WALKER     RUNNER     BRUTE","ff8161")
	for i in 6:
		var index=i%3
		var style=Looks.nonplayer(index,i,i>=3)
		var atlas=wardrobe.compose(style,style[3]-2,index if i>=3 else -1)
		var x=(10 if i<3 else 242)+66*index
		board.blend_rect(atlas,Rect2i(0,0,40,40),Vector2i(x,185))
		if atlas.save_png(target.path_join(["warden","grower","raider","walker","runner","brute"][i]+".png"))!=OK:
			quit(1)
			return
	board.resize(1260,714,Image.INTERPOLATE_NEAREST)
	if board.save_png(target.path_join("roster.png"))!=OK:
		quit(1)
		return
	print("Exported 18 actor sheets and roster to ",target)
	quit()
