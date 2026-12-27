extends "res://scripts/near_pixels.gd"
# Detailed world actors. Decode only the current exposure, then insert
# the actual item records between the body and the animated foreground.
const P=preload("res://scripts/poses.gd")
const Field=preload("res://scripts/fieldwork.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Ink=preload("res://scripts/motion_art.gd")
const LIMIT=128
var survivor=preload("res://scripts/survivor_ink.gd").new()
var banks={}
var tiles={}
var weapons={}
var ink=Ink.new()
var work=Field.new()
var maker=Forge.new()

func player(a,actor,angle,f):
	var supplies=int(a.kits>0)+2*int(a.reserve>0)
	var key=[actor,angle,f,a.style,a.job,a.gun,a.worn,supplies]
	if tiles.has(key): return tiles[key]
	var pose=Field.pose(actor,angle,f) if f>=48 else P.pose(actor,angle,f)
	var layers=survivor.layers(a,actor,angle,f,pose,self)
	return remember(key,equipped(layers,pose,0,angle,f,a.worn,a.gun,true))

func texture(a,group,angle,f):
	var id=(6 if a.has("boss") else a.kind+3) if group=="mobs" else (a.kind+4 if a.kind>=3 else a.kind)
	var kit=a.kit if id<7 else null
	var key=[id,angle,f,kit]
	if tiles.has(key): return tiles[key]
	return remember(key,render(id,angle,f,kit))

func remember(key,im):
	var tex=ImageTexture.create_from_image(im)
	if tiles.size()>=LIMIT: tiles.erase(tiles.keys()[0])
	tiles[key.duplicate(true)]=tex
	return tex

func render(id,angle,f,kit):
	if not banks.has(id): banks[id]=load("res://art/near/%d.res"%id)
	var cells=banks[id].read(angle,f)
	if id>=7: return cells[0]
	var pose=Field.pose(id+9,angle,f) if f>=48 else P.pose(id+9,angle,f)
	return equipped(cells,pose,id,angle,f,Salvage.worn(kit),Salvage.item(kit,0))

func equipped(cells,pose,id,angle,f,worn,item,player_body=false):
	begin(cells[0],BASE.x,BASE.y)
	view=angle
	side=angle==1
	back=angle==2
	var rib=pose.rib*2
	# Roll the armor and helmet with their own bones on the way down.
	var falling=f>=40 and f<48
	var target=image
	if not worn[3].is_empty():
		for foot in pose.feet: greave(foot*2,worn[3])
	if falling:
		begin(Image.create(112,112,false,Image.FORMAT_RGBA8),56,56)
		rib=Vector2i.ZERO
	if not worn[2].is_empty() and not back: pack(rib,worn[2])
	if not worn[0].is_empty(): jacket(rib,worn[0],id)
	if back and not worn[2].is_empty(): pack(rib,worn[2])
	if falling:
		var chest=image
		begin(target,BASE.x,BASE.y)
		stamp_part(chest,pose.rib*2,Vector2i(56,56),pose.roll)
	image.blend_rect(cells[1],Rect2i(Vector2i.ZERO,CELL),Vector2i.ZERO)
	# In profile the upper arm crosses the breastplate. Put its trim
	# on the moving pauldron too so a chest swap remains visible.
	if side and not falling and not worn[0].is_empty():
		var shoulder=pose.arms[0][0]*2
		var chest_item=worn[0]
		material(chest_item)
		bevel(shoulder.x-9,shoulder.y-7,18,10,paint)
		bar(shoulder.x-6,shoulder.y-3,10,2,rank)
		bar(shoulder.x+3,shoulder.y-5,3,4,charge)
	if not worn[1].is_empty():
		if falling:
			begin(Image.create(72,72,false,Image.FORMAT_RGBA8),36,36)
			headgear(Vector2i.ZERO,worn[1],id)
			var helmet=image
			begin(target,BASE.x,BASE.y)
			stamp_part(helmet,pose.head*2,Vector2i(36,36),pose.pitch)
		else: headgear(pose.head*2+Vector2i(0,4),worn[1],id)
	if f>=48:
		ink.origin=BASE
		ink.canvas=image
		work.paint(ink,pose,angle,f,maker.dawn,false,true)
		hand(pose.wrists[0]*2)
		if f>=104 or (side and f<64): hand(pose.wrists[1]*2)
	elif f>=34 and f<40:
		if id<3: knife(pose,f)
	elif f<46 and not item.is_empty(): firearm(item,pose,f,player_body)
	return image

func material(g):
	paint=ramp(Color(Gear.MAKERS[g[1]][4]))
	charge=Color(Gear.TINT[g[2]])
	rank=Color(Gear.COLORS[g[4]])

func trim_plate(x,y,g):
	for j in g[4]+1: bar(x+j*3,y,2,2,rank)
	match g[3]:
		0,2:
			for j in 2: stud(x+j*8,y+6)
		1,3:
			for j in 3: bar(x+4*j,y+4,2,4,INK if g[3]==1 else paint[4])
		4,6:
			for j in 2: bar(x-1,y+4+j*3,13,2,charge if g[3]==4 else HIDE[2])
		5,7:
			for j in 3: line(x+j*4,y+7,x+j*4+2,y+4,paint[5] if g[3]==7 else IRON,2)

func jacket(at,g,id):
	material(g)
	var w=(11 if side else 14)+int(id>=5)*4
	var x=at.x
	var y=at.y
	var height=[20,24,29][g[0]-8]
	if g[0]==10:
		for s in [1,-1]:
			line(x+(w-3)*s,y+4,x+(w+1)*s,y+28,INK,6)
			line(x+(w-3)*s,y+4,x+(w+1)*s,y+28,paint[3],4)
	bevel(x-w,y-9,w*2,height,paint)
	poly([x-w+2,y-5,x-3,y,x+w-2,y-5,x+6,y+6,x-6,y+6],paint[1])
	path([x-w+3,y-5,x-2,y,x+w-3,y-5],paint[5],2)
	line(x-w+3,y-4,x-w+4,y+6,paint[4],2)
	trim_plate(x-6,y+4,g)
	bar(x-3,y-4,7,7,INK)
	bar(x-2,y-3,5,4,charge)
	bar(x-1,y-3,2,2,SUN)
	if side: stud(x+w-4,y+3)

func pack(at,g):
	material(g)
	var x=at.x+(-19 if side else (0 if back else -16))
	var y=at.y-2
	var w=13 if back else 10
	bevel(x-w,y-9,w*2+1,27,paint)
	if g[0]==14:
		line(x-w+4,y,x-w,y-24,INK,4)
		line(x-w+4,y,x-w,y-24,LIT,2)
		bar(x-w-1,y-25,3,3,charge)
		bevel(x-w+2,y-5,16,12,STEEL)
		bar(x-w+5,y-2,9,4,charge)
	elif g[0]==15:
		for s in [-1,1]:
			bevel(x+s*6-6,y-11,12,29,STEEL)
			bar(x+s*6-3,y-6,6,16,charge.darkened(.38))
			bar(x+s*6-2,y-5,2,13,charge)
	else:
		bevel(x-w-2,y-12,w*2+4,12,HIDE)
		for j in [-6,4]: bar(x+j,y-10,3,20,paint[1])
	trim_plate(x-6,y+7,g)

func headgear(at,g,id):
	material(g)
	var x=at.x
	var y=at.y
	var band=-12 if id in [1,3] else -10
	var radius=19
	bevel(x-radius,y+band-6,radius*2,10,paint)
	trim_plate(x-6,y+band-5,g)
	if g[0]==12:
		for s in [-1,1]:
			bevel(x+radius*s-4,y+band,9,17,paint)
			bar(x+radius*s-2,y+band+5,4,6,charge)
	elif g[0]==13:
		line(x-radius+1,y+band+3,x+radius-1,y+band+3,charge,2)
		bar(x+8,y+band+1,5,2,SUN)
	else:
		stud(x-radius+4,y+band)
		stud(x+radius-4,y+band)
	bar(x-2,y+band-4,4,4,charge)

func greave(at,g):
	material(g)
	var rise=5 if g[0]==18 else 0
	var x=at.x
	var y=at.y
	bevel(x-9,y-10-rise,20,15+rise,paint)
	bar(x-7,y-5,16,3,paint[1])
	bar(x-5,y-5,7,2,charge)
	bar(x-7,y+1,15,2,rank)
	if g[0]==19: line(x-7,y-7,x,y-3,SUN,2)

func hand(at):
	disc(at.x,at.y,7,INK)
	disc(at.x,at.y,5,HIDE[1])
	for j in 3:
		bar(at.x-5+j*4,at.y-3,3,7,HIDE[3])
		bar(at.x-5+j*4,at.y-3,3,2,HIDE[5])

func knife(p,f):
	var a=p.wrists[0]*2
	var d=Vector2.from_angle(deg_to_rad(p.blade))
	var l=Vector2(-d.y,d.x)
	var guard=a+Vector2i(d*13)
	var tip=a+Vector2i(d*49)
	line(a.x,a.y,tip.x,tip.y,INK,13)
	line(guard.x,guard.y,tip.x,tip.y,LIT,9)
	line(guard.x+int(l.x*3),guard.y+int(l.y*3),tip.x,tip.y,SUN,3)
	var v=Vector2i(l*11)
	line(guard.x-v.x,guard.y-v.y,guard.x+v.x,guard.y+v.y,GOLD,5)
	hand(a)
	if f in [36,37,38]:
		for j in 24:
			var at=p.rib*2+Vector2i(d.rotated(-.05*j)*76.)
			bar(at.x,at.y,4,2,SUN)

func firearm(g,p,f,player_body=false):
	var at=p.wrists[0]*2
	var tilt=p.angle
	var shooting=f>=20 and f<26
	var loading=f>=26 and f<34
	var slung=back and not shooting
	if f>=40:
		tilt=[25,39,55,41,9,0][f-40]
	elif slung:
		at=p.rib*2+Vector2i(21,6)
		tilt=-71 if not loading else -48
		if player_body:
			# Carry the stock low on the pack. The reload dips the
			# barrel to the side and exposes the magazine hand.
			at=p.rib*2+Vector2i(2 if loading else 0,14)
			tilt=[-56,-48,-39,-31,-26,-34,-46,-53][f-26] if loading else -46+[-3,0,2,0][f%4]
	elif f<20:
		if side: tilt=clampi(tilt+10,-20,38)
		else:
			at=p.wrists[1]*2
			tilt=10 if f<12 else -14
	elif back and shooting:
		at=p.rib*2+Vector2i(21,-9)
		tilt=-52+(f-20)*3
	# Use the actual maker image and fitting at high resolution. The item
	# is cached so a burst doesn't repaint the same metalwork each frame.
	held(g,at,tilt)
	if f>=40: return
	if slung and not (player_body and loading): return
	hand(at)
	var core=Color(Gear.TINT[g[2]])
	if loading and f>=27 and f<=32:
		var wrist=p.wrists[1]*2
		bevel(wrist.x-6,wrist.y-21,14,25,STEEL)
		bar(wrist.x-4,wrist.y-21,10,4,GOLD)
		bar(wrist.x-4,wrist.y-14,10,2,core)
	if (loading or shooting) and not back: hand(p.wrists[1]*2)
	if shooting:
		var d=Vector2.from_angle(deg_to_rad(tilt))
		var tip=at+Vector2i(d*(int(Forge.LENGTH[g[0]]*2.6)-22)+d.rotated(PI/2)*-12)
		if f<23:
			for j in 8:
				var ray=Vector2i(d.rotated(j*.785+f)*([13,20,9][f-20]-j%3*3))
				line(tip.x,tip.y,tip.x+ray.x,tip.y+ray.y,core,4)
				line(tip.x,tip.y,tip.x+ray.x/2,tip.y+ray.y/2,SUN,3)
			disc(tip.x,tip.y,5,SUN)
		if f>20:
			var shell=at+Vector2i(-7-(f-20)*5,[-8,-29,-36,-32,-18,1][f-20])
			bar(shell.x,shell.y,8,5,INK)
			bar(shell.x+1,shell.y+1,6,3,GOLD)

# Rotate the item cutout once per pitch. Use a fixed-point row walk
# over packed RGBA pixels to avoid thousands of per-pixel Image calls.
var turned={}
func held(g,at,degrees):
	var id=[g,degrees]
	if not turned.has(id):
		if not weapons.has(g):
			maker.zoom=3
			var raw=maker.gun_image(g)
			raw.resize(99,49,Image.INTERPOLATE_NEAREST)
			if weapons.size()>=48: weapons.erase(weapons.keys()[0])
			weapons[g.duplicate()]=raw
		var sprite:Image=weapons[g]
		var cut=sprite.get_used_rect().grow(1).intersection(Rect2i(0,0,99,49))
		var piece=sprite.get_region(cut)
		var pivot=Vector2i(22,36)-cut.position
		var stamp=rotate_item(piece,pivot,degrees)
		if turned.size()>=160: turned.erase(turned.keys()[0])
		turned[id.duplicate(true)]=stamp
	var layer=turned[id]
	image.blend_rect(layer[0],Rect2i(Vector2i.ZERO,layer[0].get_size()),origin+at+layer[1])

func rotate_item(src:Image,pivot:Vector2i,degrees:int):
	if degrees==0: return [src,-pivot]
	var theta=deg_to_rad(degrees)
	var xform=Transform2D(theta,Vector2.ZERO)
	var area=Rect2i((xform*Rect2(-pivot,src.get_size())).grow(1.))
	var width=src.get_width()
	var height=src.get_height()
	var input=src.get_data().to_int32_array()
	var output=PackedInt32Array()
	output.resize(area.size.x*area.size.y)
	var dx:int=roundi(cos(theta)*65536)
	var dy:int=roundi(sin(theta)*65536)
	var start:Vector2=Vector2(pivot)+Vector2(area.position.x+.5,area.position.y+.5).rotated(-theta)
	var row_x:int=roundi(start.x*65536)
	var row_y:int=roundi(start.y*65536)
	var offset:int=0
	for j in area.size.y:
		var x:int=row_x
		var y:int=row_y
		for i in area.size.x:
			if x>=0 and y>=0 and (x>>16)<width and (y>>16)<height:
				output[offset]=input[(y>>16)*width+(x>>16)]
			x+=dx
			y-=dy
			offset+=1
		row_x+=dy
		row_y+=dx
	return [Image.create_from_data(area.size.x,area.size.y,false,Image.FORMAT_RGBA8,output.to_byte_array()),area.position]
