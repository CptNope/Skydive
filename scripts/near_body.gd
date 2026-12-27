extends "res://scripts/near_faces.gd"
const P=preload("res://scripts/poses.gd")
const Field=preload("res://scripts/fieldwork.gd")
var heads={}
var trousers=[]
var swing=0

func leg(p,i,f):
	var knee=p.knees[i]*2
	var foot=p.feet[i]*2
	var far=side and i==1
	var hip=p.hip*2+Vector2i((6 if size_up else 4)*(1-i*2),0)
	var w=18 if size_up else 14
	stroke_joint(hip,knee,w,trousers,far)
	stroke_joint(knee,foot-Vector2i(0,3),w-4,HIDE,far)
	bevel(knee.x-w/2,knee.y-6,w,12,trousers)
	bar(knee.x-w/2+2,knee.y+1,w-5,2,INK)
	var l=foot.x-w/2+(-3 if i==1 and not side else 1)
	if f in [44,45,46,47]: l-=5
	bevel(l,foot.y-10,w+4,15,HIDE if role in [1,3] else STEEL)
	bar(l,foot.y+2,w+4,3,INK)
	bar(l+2,foot.y,w-1,1,trousers[4])
	for j in 2: bar(l+4+j*4,foot.y-6,2,3,GOLD)

func arm(p,i,f):
	var a=p.arms[i][0]*2
	var b=p.arms[i][1]*2
	var h=p.wrists[i]*2
	var far=side and i==1
	var w=20 if size_up else 14
	var hide=face if role in [1,3,5] else HIDE
	stroke_joint(a,b,w,dye,far)
	stroke_joint(b,h,w-4,hide,far)
	var c=(b+h*2)/3
	bevel(c.x-w/2,c.y-5,w,9,STEEL if role in [0,5,6] else HIDE)
	bar(c.x-w/2+2,c.y-2,w-5,2,dye[4])
	bevel(a.x-w/2-2,a.y-6,w+4,13,dye)
	line(a.x-w/2+1,a.y+3,a.x+w/2-2,a.y+3,flash,2)
	stud(a.x-w/2+2,a.y)
	if role in [3,5,6]:
		for j in 3:
			var x=a.x-6+j*6
			poly([x-3,a.y-3,x-4,a.y-13+j%2*4,x+3,a.y-4],INK)
			line(x-2,a.y-8,x,a.y-5,flash,2)
	var claw=role>=3 and (i==1 or f>=34 or view==2)
	disc(h.x,h.y,8 if size_up else 7,INK)
	disc(h.x-1,h.y-1,6 if size_up else 5,face[2] if claw else HIDE[1])
	for j in 3:
		var x=h.x-5+j*4
		var y=h.y-3+absi(j-1)
		bar(x,y,3,6,face[3] if claw else HIDE[3])
		bar(x,y,3,2,face[5] if claw else HIDE[5])
		if claw:
			var tip=Vector2i(x+1,y+10+(2 if j==1 else 0))
			if f in [35,36,37,38] and i==0:
				tip=Vector2i(x,y)+Vector2i(Vector2.from_angle(deg_to_rad(p.blade+(j-1)*13))*(27-abs(j-1)*4))
			line(x+1,y+4,tip.x,tip.y,INK,5)
			line(x,y+3,tip.x,tip.y,face[3],3)
			line(tip.x,tip.y,tip.x+(x-tip.x)/2,tip.y+(y-tip.y)/2,SUN)
	if attack>=3 and role>=3 and i==0:
		for j in 20:
			var v=Vector2.from_angle(deg_to_rad(p.blade-j*2.6))
			for r in [64,72]:
				var t=p.rib*2+Vector2i(v*r)
				bar(t.x,t.y,4,2,flash if j>9 else SUN)

func torso(p,f):
	var w=21 if size_up else 15
	var start=p.rib*2
	var belt=p.hip*2
	var sway=flick if f<40 else 0
	if role in [0,2,4,6]:
		var flow=-(13+sway*2) if side else sway*2
		var tail=CRIMSON if role==2 else dye
		if f<44 or f>=48:
			poly([start.x-w,start.y,start.x+w,start.y,belt.x+flow+w+2,belt.y+17,belt.x+flow+3,belt.y+10,belt.x+flow-w-6,belt.y+16],tail[0])
			for j in 4:
				var x=(j-2)*8
				line(start.x+x,start.y,belt.x+x+flow,belt.y+9-j%2*4,tail[2 if j%2 else 1],7)
	if f>=43 and f<48:
		stroke_joint(start,belt,w+6,dye)
	else:
		var x0=start.x-w
		var y0=start.y-9
		var x1=belt.x-w+3
		var y1=belt.y+7
		poly([x0,y0,x0+2*w,y0,x1+w*2-6,y1,x1,y1],INK)
		poly([x0+2,y0+1,x0+2*w-2,y0+1,x1+w*2-8,y1-2,x1+2,y1-2],dye[2])
		poly([x0+3,y0+2,x0+w+5,y0+2,x1+w-1,y1-4,x1+1,y1-9],dye[3])
	stroke_joint(start,p.head*2,20,face)
	for j in 3:
		var y=start.y+j*6
		if abs(y-belt.y)<5: break
		line(start.x-w+2,y,start.x+w-3,y-3,dye[1],3)
		line(start.x-w+3,y-1,start.x+2,y-2,dye[4])
	line(start.x-12,start.y-6,belt.x+8,belt.y,HIDE[0],8)
	line(start.x-12,start.y-7,belt.x+8,belt.y-1,HIDE[3],4)
	line(belt.x-w-1,belt.y,belt.x+w,belt.y,INK,9)
	line(belt.x-w,belt.y,belt.x+w,belt.y,HIDE[2],5)
	for s in [-1,1]:
		bevel(belt.x+s*(w-3)-5,belt.y-5,11,13,HIDE)
		bar(belt.x+s*(w-3)-2,belt.y+1,4,2,GOLD)
	bevel(belt.x-5,belt.y-5,11,10,BRASS)
	var scarf=[BRASS,JADE,CRIMSON,JADE,VIOLET,STEEL,LAVA][role]
	var x=start.x
	var y=start.y-15
	thread([x-w,y-4,x-7,y+3,x+7,y,x+w,y-4],scarf,8)
	if f<40 or f>=48:
		thread([x-w+4,y,x-w-6,y+4,x-w-10+sway,y+12+sway],scarf,6)

func human(k,a,f):
	choose(k,a,f)
	var p=Field.pose(k+9,a,f) if f>=48 else P.pose(k+9,a,f)
	trousers=[STEEL,FROST,HIDE,STEEL,VIOLET,STEEL,LAVA][k]
	origin=BASE
	if side: arm(p,1,f)
	for i in [1,0]: leg(p,i,f)
	torso(p,f)
	if back or (not side and f<34):
		if not side: arm(p,1,f)
		arm(p,0,f)
	elif not side: arm(p,1,f)
	var lower=image
	image=Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
	var key=[k,a,dead,attack,blink,flick,phase if k==6 else int(phase in [2,3,6])]
	if not heads.has(key):
		var target=image
		begin(Image.create(128,104,false,Image.FORMAT_RGBA8),64,56)
		portrait()
		heads[key]=image
		image=target
		origin=BASE
	var tilt=p.pitch
	if f<20: tilt+=[0,2,4,2,0,-2,-4,-2][phase]*(2 if k in [3,4] else 1)
	if f>=34 and f<40: tilt+=[-6,-10,-4,8,5,1][f-34]
	stamp_part(heads[key],p.head*2+Vector2i(0,4 if f<40 or f>=48 else 0),Vector2i(64,56),tilt)
	if not back and (side or f>=34): arm(p,0,f)
	return [lower,image]
