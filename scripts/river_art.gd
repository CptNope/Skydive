extends RefCounted
# Cache the same 32 px river tiles for CanvasItem and the ground planes.
const W=preload("res://scripts/water.gd")
const S=preload("res://scripts/season.gd")
const LIMIT=1536
var cache={}
var surface
var bank
var mud
var drops=[]

func _init():
	surface=S.SHEETS.water.get_image()
	bank=S.SHEETS.banks.get_image()
	for image in [surface,bank]: image.convert(Image.FORMAT_RGBA8)
	mud=Image.create(32,32,false,Image.FORMAT_RGBA8)
	var earth=[Color("372831"),Color("493032"),Color("593832"),Color("6a4137")]
	for y in 32:
		for x in 32:
			var n=hash(Vector2i(x/3,y/2))
			mud.set_pixel(x,y,earth[posmod(n,4)])
	for color in [Color("6ff9ff"),Color("ff9065")]:
		var icon=Image.create(11,12,false,Image.FORMAT_RGBA8)
		for y in 11:
			var r=[0,1,1,2,2,3,4,4,4,3,2][y]
			icon.fill_rect(Rect2i(4-r,y,2*r+3,2),Color("142033"))
			icon.fill_rect(Rect2i(5-r,y,2*r+1,1),color)
		icon.fill_rect(Rect2i(3,6,2,3),Color.WHITE)
		drops.append(ImageTexture.create_from_image(icon))

static func present(s,c):
	var k=W.kind(s,c)
	return k==6 or (k==10 and W.cut(s,c)) or W.flooded(s,c)

static func border(s,c,dry):
	var mask=0
	for j in 4:
		var n=c+W.SIDE[j]
		if W.cut(s,n) and W.kind(s,n) in [6,9,10]:
			if dry or W.depth(s,n)>0: continue
		elif W.flooded(s,n): continue
		mask|=1<<j
	return mask

static func tint(s,c):
	if W.cut(s,c): return Color.WHITE
	var d=W.depth(s,c)
	return Color(.73,1.,1.,minf(.89,.32+d*.081))

func tile(s,c,season):
	var d=W.depth(s,c)
	var cut=W.cut(s,c)
	var edge=border(s,c,d==0)
	var mode=W.source(s,c)
	var dir=W.stream(s,c) if d>=W.WET else 0
	var style=0 if d==0 else (1 if d<8 else (2 if d<25 else 3))
	var uv=season.uv(c)
	var key=Vector4i(edge+style*16+int(cut)*64,dir+mode*5,uv.x if d>0 or mode>0 else 0,uv.y if d>0 or mode>0 else 0)
	if cache.has(key): return cache[key]
	var img=mud.duplicate() if d==0 else surface.get_region(Rect2i(uv*32,Vector2i(32,32)))
	if edge!=0 and cut:
		var shore=bank.get_region(Rect2i((season.flow/4 if d>0 else 0)*32,(edge-1)*32,32,32))
		if d==0: shore.adjust_bcs(.69,1.,.31)
		img.blend_rect(shore,Rect2i(0,0,32,32),Vector2i.ZERO)
	if style==1: img.adjust_bcs(.82,.91,.79)
	if edge!=0 and not cut:
		# Uneven, translucent advancing edge on flooded ground.
		for side in 4:
			if not edge&(1<<side): continue
			var inward=-W.SIDE[side]
			var along=Vector2i(inward.y,-inward.x)
			var start=[Vector2i.ZERO,Vector2i(31,0),Vector2i(31,31),Vector2i(0,31)][side]
			for j in 32:
				var shore=roundi(3.+sin(j*.51+side)+cos(j*.23)+maxi(0,6-mini(j,31-j))*.6)
				for k in shore+5:
					var pt=start+along*j+inward*k
					var pixel=img.get_pixelv(pt)
					pixel.a*=smoothstep(shore-2.,shore+4.,k)
					if k==shore+1 and posmod(j-season.flow,11)<6: pixel=pixel.lerp(Color("81cfce"),.49)
					img.set_pixelv(pt,pixel)
	if dir>0:
		var v=W.SIDE[dir-1]
		var cross=Vector2i(-v.y,v.x)
		for j in 3:
			var travel=posmod(season.flow*2+j*11,32)-16
			var at=Vector2i(16,16)+cross*(j-1)*7+v*travel
			if absi(travel)>10: continue
			for k in 4:
				var pt=at-v*k
				img.set_pixelv(pt,Color("faf7ce") if k==0 else Color("8bebdf"))
			for k in [-1,1]: img.set_pixelv(at-v+cross*k,Color("b4fffa"))
	if mode>0:
		var col=Color("ffb852") if mode==2 else Color("62f8ff")
		for j in 2:
			var r=(season.flow+j*8)%16
			for n in 32:
				var point=Vector2i(16,17)+Vector2i(Vector2.from_angle(n*TAU/32)*Vector2(.8,.43)*r)
				img.set_pixelv(point,col if r<9 else Color("b5f8ed"))
		img.fill_rect(Rect2i(13,11,7,7),Color("153449"))
		img.fill_rect(Rect2i(14,12,5,5),col)
		img.fill_rect(Rect2i(15,10,3,5),Color.WHITE)
		if mode==2:
			for x in [11,19]: img.fill_rect(Rect2i(x,9,2,6),col)
	var tex=ImageTexture.create_from_image(img)
	if cache.size()>=LIMIT: cache.erase(cache.keys()[0])
	cache[key]=tex
	return tex
