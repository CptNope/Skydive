extends "res://scripts/motion_art.gd"
# Camera-space sprites. The action clock and item records are shared with
# other views. Only the active loadout is kept in the frame cache.
const Arsenal=preload("res://scripts/first_arsenal.gd")
const Field=preload("res://scripts/fieldwork.gd")
const WALK_X=[0,2,3,2,0,-2,-3,-2]
const WALK_Y=[0,2,4,1,0,2,4,1]
const RECOIL=[-2,-8,-10,-6,-3,-1]
const LOAD_X=[3,10,18,25,26,22,13,5]
const LOAD_Y=[1,-1,-3,-6,-6,-4,-1,2]
const HAND_X=[0,0,-35,-41,-22,4,21,9]
const HAND_Y=[0,24,59,49,33,28,18,6]
const SWIPE=[[251,160,-16],[251,137,-51],[204,128,-112],[139,128,-156],[102,144,-195],[93,166,-211]]
var work=Field.new()
var art=Arsenal.new()
var tiles={}
var source
var item_key=[]

func muzzle(p,f):
	var at=Arsenal.MUZZLES[p.gun[0]]
	if f<4: at.y+=[0,1,2,1][f]
	elif f<20:
		var step=(f-4)%8
		at+=Vector2i(WALK_X[step],WALK_Y[step])*(2 if f>=12 else 1)
		if f>=12: at+=Vector2i(-6,9)
	elif f<26: at+=Vector2i(-RECOIL[f-20]/2,RECOIL[f-20])
	elif f<34: at+=Vector2i(LOAD_X[f-26],LOAD_Y[f-26])
	else: at+=Vector2i((f-40)*3,(f-40)*14)
	return at

func blast(at,f):
	art.begin(canvas,at.x,at.y)
	var light=art.charge
	for i in 11:
		var ray=Vector2.from_angle(i*TAU/11+f)
		var tip=Vector2i(ray*([18,24,13][f-20]-i%3*4))
		art.line(0,0,tip.x,tip.y,light,2)
		art.line(0,0,tip.x*2/3,tip.y*2/3,WHITE,3)
		if i%2==0: art.bar(tip.x*5/4,tip.y*5/4,2,2,WHITE)
	art.disc(0,0,7,WHITE)

func action(p,f):
	var at=muzzle(p,f)
	var ftype=p.gun[0]
	if f>=20 and f<23:
		if ftype==6:
			for x in [-9,9]: blast(at+Vector2i(x,0),f)
		else: blast(at,f)
	# The receiver is a single crisp sprite. The free hand, magazine,
	# muzzle flash and ejected brass have independent trajectories.
	var grip=Arsenal.GRIPS[ftype]
	if f<27 or f>32:
		art.begin(canvas,at.x+grip.x,at.y+grip.y)
		art.line(1,6,10,-8,DARK,19)
		art.line(1,6,10,-8,art.HIDE[1],15)
		for j in 3:
			art.line(9+j*3,-3+j*3,13+j*3,-8+j*3,art.HIDE[3],3)
	canvas.blend_rect(source,Rect2i(Vector2i.ZERO,source.get_size()),at-Vector2i(32,40))
	art.begin(canvas,at.x,at.y)
	if f>=26 and f<34:
		var i=f-26
		grip+=Vector2i(HAND_X[i],HAND_Y[i])
		if i in [2,3,4,5,6]:
			var x=grip.x
			var y=grip.y-22
			if ftype in [2,5,7]:
				for j in 3: art.ammo(x+j*6,y+j,ftype==2)
			else:
				art.poly([x-6,y,x+12,y-4,x+17,y+26,x-3,y+30],DARK)
				art.poly([x-4,y+2,x+10,y-1,x+14,y+24,x-1,y+27],art.IRON)
				art.line(x-2,y+4,x+10,y+1,art.charge,2)
				for j in 3: art.line(x+j*4,y+6,x+2+j*4,y+19,art.NIGHT,2)
				art.line(x-3,y-1,x+8,y-3,GOLD,2)
	art.glove(grip.x,grip.y,f>=28 and f<=32)
	if f in [21,22,23,24] and ftype not in [3,5,6]:
		var n=f-21
		var x=68+n*16
		var y=[14,0,-3,13][n]
		var v=Vector2i(Vector2.from_angle(n*1.38-.7)*10)
		art.line(x,y,x+v.x,y+v.y,DARK,6)
		art.line(x,y,x+v.x,y+v.y,art.RUST,4)
		art.line(x,y-1,x+v.x,y+v.y-1,GOLD,2)
		art.bar(x-2,y-2,4,2,WHITE)

func blade(f):
	var k=SWIPE[f-34]
	var at=Vector2i(k[0],k[1])
	var d=Vector2.from_angle(deg_to_rad(k[2]))
	var n=Vector2(-d.y,d.x)
	art.begin(canvas,at.x,at.y)
	if f in [36,37,38]:
		for i in 57:
			var v=Vector2.from_angle(deg_to_rad(k[2]+i*1.45))
			var pt=Vector2i(160,179)+Vector2i(v*115)-at
			art.bar(pt.x,pt.y,4,3 if i<24 else 1,WHITE if i<32 else STEEL)
			if i%6<4: art.bar(pt.x,pt.y+5,4,1,art.charge)
	# Continuous full tang and a clipped point with a polished cutting edge.
	for data in [
		[DARK,[12,-10],[91,-10],[107,-6],[82,10],[12,10]],
		[art.IRON,[13,-8],[89,-8],[102,-5],[81,8],[13,8]],
		[art.LIT,[16,-7],[90,-7],[100,-5],[79,1],[16,1]],
		[art.ICE,[16,2],[78,2],[100,-5],[80,8],[16,8]],
		[WHITE,[16,6],[80,6],[100,-5],[81,8],[16,8]],
		[art.NIGHT,[20,-5],[72,-5],[68,-3],[20,-3]]]:
		var pts=[]
		for pair in data.slice(1):
			var pt=Vector2i(d*pair[0]+n*pair[1])
			pts.append_array([pt.x,pt.y])
		art.poly(pts,data[0])
	var guard=Vector2i(d*15)
	for width in [10,6,2]:
		var a=guard-Vector2i(n*16)
		var b=guard+Vector2i(n*16)
		art.line(a.x,a.y,b.x,b.y,DARK if width==10 else (GOLD if width==6 else WHITE),width)
	art.line(0,0,guard.x,guard.y,art.HIDE[2],10)
	art.glove(0,0,true)

func frame(p,f,forge):
	var key=[p.gun,p.worn[0],p.style]
	if item_key!=key:
		tiles.clear()
		art.equip(p)
		source=Image.create(184,148,false,Image.FORMAT_RGBA8)
		art.begin(source,32,40)
		art.weapon()
		item_key=key.duplicate(true)
	if tiles.has(f): return tiles[f]
	canvas=Image.create(320,180,false,Image.FORMAT_RGBA8)
	if f>=Field.FIRST:
		origin=Vector2i(147,122)
		var pose=Field.pose(0,1,f)
		var grip=work.paint(self,pose,1,f,forge.dawn,true)
		art.begin(canvas,origin.x+grip.x,origin.y+grip.y)
		art.glove(0,0,true)
	elif f>=34 and f<40: blade(f)
	else: action(p,f)
	tiles[f]=ImageTexture.create_from_image(canvas)
	return tiles[f]
