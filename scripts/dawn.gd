extends RefCounted
# Dawn atlases have 96-pixel transparent frames. Use the same pivot and
# 40-pixel gameplay cells as the modular wardrobe so all equipment still fits.
const ROOT="res://art/dawn/"
const CLASS=[0,1,2,3,4,7,5,6]
const SHEETS=["hero","crew","mystics","factions","infected","wild"]
const SHADES=["ffffff","f3edff","ffebd3","dff8ff"]
var atlas={}
var bodies={}

func source(key):
	if not atlas.has(key):
		var im=load(ROOT+key+".png").get_image()
		im.convert(Image.FORMAT_RGBA8)
		atlas[key]=im
	return atlas[key]

func part(key,index,columns=3):
	var im=source(key).get_region(Rect2i(index%columns*96,index/columns*96,96,96))
	return im.get_region(im.get_used_rect())

func sized(key,index,w,h,columns=3):
	var im=part(key,index,columns)
	im.resize(w,h,Image.INTERPOLATE_LANCZOS)
	var buf=im.get_data()
	for i in range(3,buf.size(),4): buf[i]=255 if buf[i]>=116 else 0
	im.set_data(w,h,false,Image.FORMAT_RGBA8,buf)
	return im

func world(art):
	for key in art.keys():
		if ResourceLoader.exists(ROOT+key+".png"): art[key]=load(ROOT+key+".png")
	for k in 3:
		for role in 4:
			var im=sized("camp",k*4+role,[40,35,32,36][role],[41,31,32,46][role],4)
			var cell=Image.create(40,64,false,Image.FORMAT_RGBA8)
			cell.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i((40-im.get_width())/2,59-im.get_height()))
			art["camp%d%d"%[k,role]]=ImageTexture.create_from_image(cell)
	for n in 3:
		var side=[32,29,32][n]
		art[["fire","sentry","gate"][n]]=ImageTexture.create_from_image(sized("wild",3+n,side,side))

	# Map tool IDs to wall, gate, floor, fire, farm and terrain cells.
	for k in 11:
		var tile=[0,1,-1,3,-1,4,8,6,7,5,2][k]
		if tile>=0:
			art["build"+str(k)]=ImageTexture.create_from_image(sized("build",tile,32,32))
		else:
			art["build"+str(k)]=art.fire if k==4 else art.gate

func actor(index,angle,variant,zoom):
	var key=Vector4i(index,angle,variant,zoom)
	if bodies.has(key): return bodies[key]
	var sheet=SHEETS[index/3]
	var cell=index%3*3+angle
	var raw=part(sheet,cell)
	var h=36 if index in [14,15] else 34
	h*=zoom
	var w=clampi(roundi(h*raw.get_width()/float(raw.get_height())),14*zoom,38*zoom)
	var body=sized(sheet,cell,w,h)
	if variant:
		var dye=Color(SHADES[variant])
		for y in h:
			for x in w:
				var color=body.get_pixel(x,y)
				if color.a>0:
					color*=dye
					if y>h*.4 and color.s>.32: color.h=fposmod(color.h+.035*(variant-2),1.)
					body.set_pixel(x,y,color)
	var cel=Image.create(40*zoom,40*zoom,false,Image.FORMAT_RGBA8)
	cel.blit_rect(body,Rect2i(0,0,w,h),Vector2i(20*zoom-w/2,37*zoom-h))
	bodies[key]=cel
	return cel

func compose(index,forge,gun,worn,resources=0,variant=0):
	var zoom=forge.zoom
	var size=40*zoom
	var result=Image.create(3*size,8*size,false,Image.FORMAT_RGBA8)
	var layers=forge.overlays(worn,gun,resources)
	for angle in 3:
		var base=actor(index,angle,variant,zoom)
		for row in 8:
			var cel=Image.create(40*zoom,40*zoom,false,Image.FORMAT_RGBA8)
			var bob=1 if row in [1,4,6] else 0
			# The torso, leading foot and trailing foot use separate anchors.
			# Feet stay grounded during breathing and alternate during the stride.
			var split=(30 if angle!=1 else 29)*zoom
			cel.blit_rect(base,Rect2i(0,0,size,split+bob*zoom),Vector2i(0,bob*zoom))
			for side in 2:
				var step=[0,0,0,1,0,-1,0,0][row]*(1 if side else -1)
				var lift=2 if (side==1 and row==4) or (side==0 and row==6) else 0
				var x=side*20*zoom
				var dx=step*2 if angle==1 else 0
				var dy=-lift if angle==1 else mini(0,-step)-lift
				cel.blend_rect(base,Rect2i(x,split,20*zoom,38*zoom-split),Vector2i(x+dx*zoom,split+dy*zoom))
			forge.dress(cel,layers[angle],worn,angle,row,bob,gun)
			if row==7:
				cel.rotate_90(CLOCKWISE)
				cel.fill_rect(Rect2i(0,38*zoom,size,2*zoom),Color.TRANSPARENT)
			result.blit_rect(cel,Rect2i(0,0,size,size),Vector2i(angle*size,row*size))
	return result
