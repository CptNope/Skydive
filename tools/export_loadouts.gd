extends SceneTree
# Export eight examples with the actual in-game compositor and item renderer.
const Gear=preload("res://scripts/gear.gd")
const Looks=preload("res://scripts/looks.gd")
const Sprites=preload("res://scripts/sprites.gd")
const LabelSheet=preload("res://tools/export_sheets.gd")
const LOADOUTS=[
	[0,0,0,0,1,4],[1,5,4,4,2,8],[2,1,2,5,3,12],[3,4,3,3,4,19],
	[4,2,1,6,4,20],[5,3,5,2,0,3],[6,4,3,7,3,13],[7,1,2,1,2,10]]
var board=Image.create(432,318,false,Image.FORMAT_RGBA8)
var font:Image
func text(x,y,title,hex):
	for letter in title:
		var off=LabelSheet.CHARS.find(letter)*6
		for j in 8:
			for i in 6:
				if font.get_pixel(off+i,j).a>.5:
					board.set_pixel(x+i,y+j,Color(hex))
		x+=6

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		print("Choose an output directory with -- <folder>")
		quit(1)
		return
	var target=args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://"+args[0]).simplify_path()
	if DirAccess.make_dir_recursive_absolute(target)!=OK:
		quit(1)
		return
	var painter=Sprites.new()
	painter.setup()
	font=load("res://art/type.png").get_image()
	board.fill(Color("111421"))
	text(12,10,"SKYDIVE  /  FIELD ARMORY","ffb75b")
	text(306,10,"EQUIPMENT  /  01-08","81e9ba")
	var guns=Image.create(38*4,19*2,false,Image.FORMAT_RGBA8)
	for i in 8:
		var g=LOADOUTS[i]
		var style=Looks.PRESETS[[11,5,2,0,9,1,6,8][i]]
		var worn=[]
		for slot in 4:
			var item=g.duplicate()
			item[0]=8+3*slot+(i+slot)%3
			item[3]=(i+slot)%8
			if i in [0,5] and slot in [1,2]: item=[]
			worn.append(item)
		var atlas=painter.compose(style,style[3]-2,-1,g,worn,3)
		var gun=painter.forge.gun_image(g)
		var rect=Rect2i(0,0,38,19)
		guns.blit_rect(gun,rect,Vector2i((i%4)*38,int(i/4)*19))
		var name_file=Gear.FRAMES[i][0].to_lower()+".png"
		if atlas.save_png(target.path_join(name_file))!=OK:
			quit(1)
			return
		var x=12+103*(i%4)
		var y=28+144*int(i/4)
		var col=Color(Gear.TINT[g[2]])
		var tint=Color(Gear.COLORS[g[4]])
		board.fill_rect(Rect2i(x,y,99,134),Color("21263b"))
		board.fill_rect(Rect2i(x,y,99,1),tint)
		board.fill_rect(Rect2i(x,y+16,99,48),Color("181c2e").lerp(col,.1))
		text(x+5,y+5,Gear.title(g),"ffedcf")
		for side in [0,2]:
			var ox=x+5+side*24
			board.fill_rect(Rect2i(ox+7,y+57,26,3),Color("111421"))
			board.blend_rect(atlas,Rect2i(side*40,0,40,40),Vector2i(ox,y+21))
		var w=mini(38,painter.forge.LENGTH[g[0]]+4)
		gun.resize(76,38,Image.INTERPOLATE_NEAREST)
		board.blend_rect(gun,Rect2i(0,0,76,38),Vector2i(x+49-w,y+66))
		text(x+5,y+108,Gear.ELEMENTS[g[2]]+" / "+("TRIGGER" if g[3]==2 else Gear.MODS[g[3]]),Gear.TINT[g[2]])
		text(x+5,y+121,Gear.TIERS[g[4]]+"  L"+str(g[5]),Gear.COLORS[g[4]])
	board.resize(1296,954,Image.INTERPOLATE_NEAREST)
	if board.save_png(target.path_join("loadouts.png"))!=OK or guns.save_png(target.path_join("weapons.png"))!=OK:
		quit(1)
		return
	print("Exported equipped survivors and gun profiles")
	quit()
