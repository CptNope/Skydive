extends SceneTree
# Recreate seven field encounters from their seed and export the exact contents.
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Effects=preload("res://scripts/effects.gd")
const LabelSheet=preload("res://tools/export_sheets.gd")
const IDS=[-21,-11,-9,21,23,2,4]
const SEED=47310
var board=Image.create(456,362,false,Image.FORMAT_RGBA8)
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
	var art={}
	Effects.new().monster(art)
	for f in 3: painter.boss_frames.append(art["horn"+str(f)].get_image())
	font=load("res://art/type.png").get_image()
	board.fill(Color("111421"))
	text(12,10,"SKYDIVE  /  FIELD LOOT","ffb75b")
	text(306,10,"DISTRICT 47310  /  L10","81e9ba")
	var manifest={"seed":SEED,"level":10,"encounters":[]}
	for i in 7:
		var kit=Salvage.roll(SEED,IDS[i],i,10)
		var g=Salvage.item(kit,0)
		var kind=clampi(i-3,0,2) if i>=3 else i
		var sheet=painter.resident(kind,absi(IDS[i]),i>=3,kit,i==6).get_image()
		var title=Salvage.NAMES[i]
		var filename=title.to_lower()+".png"
		if sheet.save_png(target.path_join(filename))!=OK:
			quit(1)
			return
		var entry={"source":title,"sheet":filename,"id":IDS[i],"items":[]}
		manifest.encounters.append(entry)
		var x=12+146*(i%3)
		var y=28+114*int(i/3)
		var tint=Gear.COLORS[g[4]]
		board.fill_rect(Rect2i(x,y,140,106 if i<6 else 96),Color("21263b"))
		board.fill_rect(Rect2i(x,y,140,1),Color(tint))
		board.fill_rect(Rect2i(x,y+16,140,48),Color("181c2e").lerp(Color(Gear.TINT[g[2]]),.09))
		text(x+6,y+5,title,"81e9ba" if i<3 else "ff927c")
		text(x+86,y+5,str(kit.size()/6)+" ITEMS","adbad1")
		for side in 3:
			var ox=x+7+side*43
			board.fill_rect(Rect2i(ox+7,y+57,26,3),Color("111421"))
			board.blend_rect(sheet,Rect2i(side*40,0,40,40),Vector2i(ox,y+21))
		var gun=painter.forge.gun_image(g)
		board.blend_rect(gun,Rect2i(0,0,38,19),Vector2i(x+4,y+69))
		text(x+44,y+69,Gear.title(g),"ffedcf")
		text(x+44,y+81,Gear.TIERS[g[4]]+" / "+Gear.ELEMENTS[g[2]],tint)
		var slots=[]
		for idx in range(kit.size()/6):
			var piece=Salvage.item(kit,idx)
			var slot=Gear.SLOTS[Gear.slot(piece)]
			var part=Gear.title(piece)
			var effect=Gear.ELEMENTS[piece[2]]
			var tier=Gear.TIERS[piece[4]]
			var mod=Gear.mod_name(piece)
			entry.items.append({"slot":slot,"name":part,"maker":Gear.MAKERS[piece[1]][0],"element":effect,"mod":mod,"tier":tier,"level":piece[5],"record":piece})
			if idx>0: slots.append(["","CHEST","HEAD","PACK","FEET"][Gear.slot(piece)])
			if i==6:
				var line=y+23+17*idx
				text(169,line,part,Gear.COLORS[piece[4]])
				text(273,line,effect,Gear.TINT[piece[2]])
				text(320,line,mod,"bdcce4")
				text(399,line,tier,Gear.COLORS[piece[4]])
		if i!=6: text(x+6,y+94," ".join(slots),"9aacc8")
	text(169,261,"CINDERHORN  /  RECOVERED EQUIPMENT","ffb75b")
	board.fill_rect(Rect2i(169,271,275,1),Color("3b415b"))
	board.resize(1368,1086,Image.INTERPOLATE_NEAREST)
	var file=FileAccess.open(target.path_join("manifest.json"),FileAccess.WRITE)
	if file==null or board.save_png(target.path_join("encounters.png"))!=OK:
		quit(1)
		return
	file.store_string(JSON.stringify(manifest,"  "))
	file.close()
	print("Exported seven equipped actors and their loot")
	quit()
