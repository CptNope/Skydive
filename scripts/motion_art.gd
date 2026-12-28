extends RefCounted
# Pixel drawing tools for motion sheets. Work at two art pixels per world pixel.
const P=preload("res://scripts/poses.gd")
const DARK=Color("110f22")
const GOLD=Color("edaa52")
const STEEL=Color("abbfce")
const WHITE=Color("fff4ce")
const CLOTH=[
	"9b3f21 e47732 352d43 7e462e","373847 7d8766 454047 965f32","8b3b39 fcd19d 343145 a03735",
	"454162 9397be 453956 6a4538","a75928 ffb835 474561 995536","7b2729 e14034 312739 75391c",
	"492355 a352ac 35264e 683650","4e6931 8dac49 404835 75462d","1c2036 386968 292641 705039",
	"25325a 4374ac 34324f 434465","49572e 939532 3d3642 a95d23","583032 b14931 483a38 523743",
	"2d5451 589a85 293749 625041","782033 cc4248 342a45 b22638","745578 b790ad 553847 654030",
	"362941 735777 582138 493443","434359 9d7790 393448 694436"]
const HEAD_END=[33,30,33,28,29,26,29,31,30,30,30,27,37,32,32,29,36]
var origin=P.PIVOT
var canvas:Image
var colors=[]
var parts={}
var index=0
var angle=0
var profile=false
var broad=false
var infected=false

func _init():
	for line in CLOTH:
		var row=[]
		for col in line.split(" "): row.append(Color(col))
		colors.append(row)

func box(p,w,h,col):
	canvas.fill_rect(Rect2i(origin+p,Vector2i(w,h)).intersection(Rect2i(Vector2i.ZERO,canvas.get_size())),col)

func stroke(a,b,width,col):
	var v=b-a
	var n=maxi(absi(v.x),absi(v.y))
	var offset=Vector2i.ONE*(width/2)
	for i in n+1:
		var corner=a+v*i/maxi(1,n)-offset
		var bevel=width/4
		if bevel==0:
			box(corner,width,width,col)
		else:
			box(corner+Vector2i(0,bevel),width,width-2*bevel,col)
			box(corner+Vector2i(bevel,0),width-2*bevel,width,col)
			if bevel>1: box(corner+Vector2i.ONE,width-2,width-2,col)

func segment(a,b,w,c,d):
	stroke(a,b,w+2,DARK)
	stroke(a,b,w,c.darkened(.38))
	stroke(a-Vector2i(1,1),b-Vector2i(1,1),maxi(1,w-2),c)
	stroke(a-Vector2i(w/3,1),a+(b-a)*2/3-Vector2i(w/3,1),maxi(1,w/4),d)

# Only immutable equipment from Motion.hardware uses this cache.
# Bound the number of images retained as outfits and weapons change.
const TURN_LIMIT=256
var turns={}

# Place a small part by its pivot. Rotated stamps are sampled on integer pixel
# centers, so artwork stays sharp even for the intermediate fall poses.
func stamp(im:Image,center,pivot:Vector2i,degrees=0,reuse=false):
	var at=origin+center
	if degrees==0:
		canvas.blend_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),at-pivot)
		return
	var key=[im,pivot,degrees] if reuse else []
	if reuse and turns.has(key):
		var part=turns[key]
		canvas.blit_rect_mask(part[0],part[0],part[1],at+part[2])
		return
	var d=Vector2.from_angle(deg_to_rad(degrees))
	var q=Vector2(-d.y,d.x)
	var ink=im.get_used_rect()
	if not ink.has_area(): return
	var bounds=Rect2(Vector2(ink.position-pivot).rotated(deg_to_rad(degrees)),Vector2.ZERO)
	for pt in [Vector2i(ink.end.x,ink.position.y),ink.end,Vector2i(ink.position.x,ink.end.y)]:
		var v=pt-pivot
		bounds=bounds.expand(d*v.x+q*v.y)
	var crop=Rect2i(bounds.grow(2))
	var width:int=im.get_width()
	var height:int=im.get_height()
	var src=im.get_data().to_int32_array()
	var pixels=PackedInt32Array()
	pixels.resize(crop.size.x*crop.size.y)
	var i:int=0
	for y:int in range(crop.position.y,crop.end.y):
		for x:int in range(crop.position.x,crop.end.x):
			var u=Vector2(x+.5,y+.5)
			var sx:int=floori(u.dot(d))+pivot.x
			var sy:int=floori(u.dot(q))+pivot.y
			if sx>=0 and sx<width and sy>=0 and sy<height:
				var pixel:int=src[sy*width+sx]
				# RGBA8 alpha above half sets the sign bit.
				if pixel<0: pixels[i]=pixel
			i+=1
	var piece=Image.create_from_data(crop.size.x,crop.size.y,false,Image.FORMAT_RGBA8,pixels.to_byte_array())
	var rect=Rect2i(Vector2i.ZERO,crop.size)
	if reuse:
		if turns.size()>=TURN_LIMIT: turns.erase(turns.keys()[0])
		turns[key]=[piece,rect,crop.position]
	canvas.blit_rect_mask(piece,piece,rect,at+crop.position)

func prepare(id,view,src):
	index=id
	angle=view
	profile=view==1
	broad=id in [14,15]
	infected=id in [12,13,14,15]
	var chin=HEAD_END[id]
	var face=src.get_region(Rect2i(0,0,80,chin))
	var radius=18 if broad else (15 if profile else 10)
	var cx=40 if not profile else 39
	var chest=src.get_region(Rect2i(cx-radius,chin-5,2*radius,56-chin))
	var inks=colors[id].duplicate()
	if id==16:
		for y in range(39,49):
			for x in range(28,54):
				var c=src.get_pixel(x,y)
				if c.a>.5 and c.v>inks[0].v*.85:
					inks[0]=c.darkened(.15)
					inks[1]=c.lightened(.22)
	var cloak=id in [5,6,8,11,13,15]
	var tail=src.get_region(Rect2i(0,45,80,20)) if cloak else null
	if cloak:
		for y in 20:
			for x in 80:
				if (profile and x>33) or (not profile and absi(x-40)<10):
					tail.set_pixel(x,y,Color.TRANSPARENT)
	parts={"face":face,"chest":chest,"radius":radius,"chin":chin,
		"ink":inks,"tail":tail}

func leg(p,i,f):
	var signum=1 if i==0 else -1
	var a=p.hip+Vector2i(0 if profile else signum*5,0)
	var k=p.knees[i]
	var end=p.feet[i]
	var trouser=parts.ink[2]
	if profile and i==1: trouser=trouser.darkened(.28)
	var w=12 if broad else 8
	segment(a,k,w,trouser,trouser.lightened(.22))
	segment(k,end-Vector2i(0,2),w-2,trouser,trouser.lightened(.11))
	box(k-Vector2i(w/2,2),w,4,trouser.darkened(.36))
	box(k-Vector2i(w/2,2),w-2,1,trouser.lightened(.3))
	var leather=parts.ink[3]
	if profile and i==1: leather=leather.darkened(.25)
	var toe=1 if profile else signum
	var boot=end+Vector2i(toe*3,0)
	if f>=44: boot=end+Vector2i(-3,-1)
	segment(end-Vector2i(0,4),end,w-2,leather,leather.lightened(.15))
	segment(end,boot,5,leather,leather.lightened(.27))
	box(end+Vector2i(-4,-4),7,2,leather.lightened(.3))
	box(end+Vector2i(-3,-4),2,1,GOLD if not infected else STEEL)
	box(boot+Vector2i(-3,2),7,1,DARK)

func hand(point,shade):
	var w=8 if broad else 6
	var fill=Color("4e3840") if not infected else parts.ink[1].darkened(.22)
	if index==12: fill=Color("98a064")
	if index==13: fill=Color("ae8194")
	if index==15: fill=Color("473555")
	if shade: fill=fill.darkened(.3)
	stroke(point,point,w+2,DARK)
	stroke(point,point,w,fill)
	box(point-Vector2i.ONE*(w/2),w-1,2,fill.lightened(.27))
	box(point+Vector2i(1,0),w/2,2,fill.darkened(.4))
	box(point+Vector2i(-2,-1),1,3,fill.lightened(.4))
	if infected:
		for j in [-2,1,3]:
			box(point+Vector2i(j,3),2,4,DARK)
			box(point+Vector2i(j,3),1,3,fill.lightened(.35))

func arm(p,i,f):
	var a=p.arms[i][0]
	var b=p.arms[i][1]
	var hand_at=p.wrists[i]
	var sleeve=parts.ink[0]
	var edge=parts.ink[1]
	var shade=profile and i==1
	if shade:
		sleeve=sleeve.darkened(.34)
		edge=edge.darkened(.3)
	var w=12 if broad else 8
	segment(a,b,w,sleeve,edge)
	var vambrace=sleeve.darkened(.28) if infected else parts.ink[3].darkened(.22)
	segment(b,hand_at,w-2,vambrace,edge.darkened(.15))
	var cuff=b+(hand_at-b)*2/3
	box(cuff-Vector2i(w/2,1),w,3,DARK)
	box(cuff-Vector2i(w/2-1,1),w-2,1,edge)
	var pad=a+Vector2i(-w/2,-3)
	box(pad+Vector2i(1,0),w-2,5,sleeve)
	box(pad+Vector2i(1,0),w-3,2,edge)
	box(pad+Vector2i(0,4),w,1,sleeve.darkened(.42))
	box(pad+Vector2i(2,3),2,2,edge.lightened(.25))
	box(pad+Vector2i(1,0),3,1,edge.lightened(.36))
	if index==2:
		box(a-Vector2i(3,1),6,2,WHITE)
		box(a-Vector2i(1,3),2,6,WHITE)
	hand(hand_at,shade)

func draw_body(f,p):
	canvas=Image.create(P.WIDTH,P.HEIGHT,false,Image.FORMAT_RGBA8)
	var radius=parts.radius
	var back=angle==2
	if profile: arm(p,1,f)
	if parts.tail!=null and f<43:
		var flow=[0,-1,-3,-2,0,1,3,2][f%8] if f>=4 and f<20 else 0
		stamp(parts.tail,p.rib+Vector2i(flow if not profile else -absi(flow),0),Vector2i(40,-3))
	for i in [1,0]: leg(p,i,f)
	segment(p.hip,p.rib,17 if broad else 13,parts.ink[0],parts.ink[1])
	segment(p.rib,p.head,10,parts.ink[0],parts.ink[1])
	if back and not profile:
		for i in [1,0]: arm(p,i,f)
	stamp(parts.chest,p.rib,Vector2i(radius,47-parts.chin),p.roll)
	if not back and not profile: arm(p,1,f)
	if not back and not profile and f<34: arm(p,0,f)
	stamp(parts.face,p.head,Vector2i(40,21),p.pitch)
	if not back and (profile or f>=34): arm(p,0,f)
	if f==2 and not infected and angle==0 and index in [0,1,2,3,4,7,9,10]:
		for x in [-6,4]: box(p.head+Vector2i(x,1),4,1,DARK)
	return canvas
