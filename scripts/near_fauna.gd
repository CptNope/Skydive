extends "res://scripts/near_pixels.gd"
# Eight exposures per action, front, right and rear. Articulated hooves
# have a planted interval followed by a separate flight curve.
const STEP=[20,11,1,-10,-20,-14,0,15]
const LIFT=[0,0,0,0,2,12,18,10]
const BOUND=[30,18,4,-14,-28,-20,0,22]
const TUCK=[0,0,0,0,6,18,24,16]
const RUSSET=[Color("341c2d"),Color("633030"),Color("98402a"),Color("c86128"),Color("ed953c"),Color("ffd17b"),SUN]
const BRISTLE=[Color("24182b"),Color("43253a"),Color("663442"),Color("8e4940"),Color("bd6950"),Color("ef995c"),SUN]
var pig=false
var fur=[]
var blink=false
var ear=0
var twitch=0
var rush=false

# Tapered brush, with a light side and a broad shadow plane. Both ends
# overlap the next joint so a bent limb keeps its silhouette.
func muscle(a,b,r,q,col,far=false):
	var axis=Vector2(b-a).normalized()
	var normal=Vector2(-axis.y,axis.x)
	if normal.x>0: normal=-normal
	for layer in [[1.,-1.,INK],[.84,-.84,col[1]],[.78,-.42,col[2 if far else 3]],[.68,.35,col[3 if far else 4]]]:
		var u=layer[0]
		var v=layer[1]
		var m=Vector2i((a+b)/2)
		var pts=[]
		for pt in [a+Vector2i(normal*r*u),m+Vector2i(normal*(r+q)*.56*u),b+Vector2i(normal*q*u),b+Vector2i(normal*q*v),m+Vector2i(normal*(r+q)*.56*v),a+Vector2i(normal*r*v)]:
			pts.append_array([pt.x,pt.y])
		poly(pts,layer[2])
	oval(b.x,b.y,q-1,q-1,col[1])
	oval(b.x-1,b.y-1,maxi(1,q-3),maxi(1,q-3),col[2 if far else 3])

func cloven(base,foot,near_leg,front,bend):
	var p=(base+foot*2)/3
	var knee=(base*2+foot)/3+Vector2i(6 if front else 9,0)
	var hock=p+Vector2i((-3 if front else -9)-bend,0)
	if front: knee.x-=5
	if not side:
		knee.x=base.x+signi(base.x)*2
		hock.x=foot.x-signi(foot.x)*2
	var w=13 if pig else 11
	var far=not near_leg
	muscle(hock,foot-Vector2i(0,5),6,4,fur,far)
	muscle(knee,hock,w-4,5,fur,far)
	muscle(base-Vector2i(0,7),knee,w,w-4,fur,far)
	oval(base.x,base.y-6,w-1,w+2,fur[2 if far else 3])
	path([base.x-w+4,base.y-10,base.x-w+3,base.y-4,knee.x-4,knee.y-4],fur[3 if far else 4],2)
	var x=foot.x
	var y=foot.y
	line(x-2,y-8,x+2,y-8,fur[1] if far else BONE[3],3)
	poly([x-5,y-7,x+4,y-7,x+8,y,x-5,y+1],INK)
	line(x-3,y-5,x+2,y-5,STEEL[3],2)
	line(x-2,y-4,x-3,y-2,STEEL[4])

func neck_fur(base,at):
	var r=24 if pig else 17
	var b=base-Vector2i(0,4)
	muscle(b,at,r,12 if not pig else 19,fur)
	oval(b.x,b.y,r-1,r-1,fur[3])
	var w=10 if pig else 6
	for j in 3:
		var x=b.x-w+j*5
		var y=b.y+j*4
		line(x,y,x+4,y-8,fur[4],2)
	if not pig:
		poly([b.x+6,b.y+17,b.x+1,b.y-5,at.x+4,at.y-6,at.x+11,at.y+7],BONE[3])
		path([b.x+6,b.y+12,b.x+3,b.y,at.x+9,at.y+3],BONE[4],3)

func ear_tip(s,x,y):
	var u=x+s*(13+ear/2)
	var v=y-14+ear
	if pig:
		u=x+s*7
		v-=4
	poly([x-s*6,y,x+s*2,y+7,u,v+9,u+s*4,v-4,x+s*2,y-10],INK)
	poly([x-s*4,y,x+s*2,y+4,u-s*2,v+8,u+s*2,v,x+s*1,y-7],fur[4])
	poly([x-s*2,y-1,x+s*2,y+2,u,v+3],VIOLET[2])
	line(x,y-6,u,v,fur[5],2)

func eye(x,y,s):
	line(x-5*s,y-2,x+4*s,y-4,fur[1],3)
	if blink:
		line(x-4,y+1,x+3,y,INK,2)
		return
	oval(x,y,5,4,INK)
	oval(x,y+1,3,2,EMBER if pig else HIDE[3])
	bar(x-1,y-2,2,5,INK)
	bar(x-2,y-2,2,2,SUN)
	if pig:
		line(x-5*s,y-2,x+5*s,y-6,fur[1],4)
		line(x-5*s,y-4,x+4*s,y-8,fur[4],2)
	else: line(x-3,y+4,x+2,y+5,BONE[4],2)

func animal_head():
	var w=24 if pig else 17
	if not pig:
		if side:
			antler(-1,-4,-10,1.04)
			antler(-1,6,-13,.73)
		else:
			for s in [-1,1]: antler(s,9*s,-12,1.04)
	oval(0,0,w+2,w+3,INK)
	oval(0,0,w,w+1,fur[2])
	oval(-3,-3,w-4,w-4,fur[3])
	if pig:
		for j in 10:
			var x=-20+4*j
			var h=absi(x)/2
			poly([x-4,h-12,x-8,h-31+j%3*2,x+6,h-17],fur[0])
			line(x-5,h-25+j%3*2,x-1,h-17,fur[4],2)
	for s in [-1,1]:
		if side and s==1: continue
		ear_tip(s,s*(w-5),-9)
	if back:
		for j in 5:
			var x=j*6-12
			poly([x-3,-13,x+6,-6,x+2,15],fur[1+j%3])
		return
	var n=23 if side else 0
	var b=(10 if side else 19)+twitch
	if side:
		poly([2,-17,13,-12,n+12,b-6,n+10,b+9,n-7,b+10,-6,13],INK)
		poly([1,-15,12,-10,n+10,b-6,n+7,b+6,n-7,b+8,-6,11],fur[3])
		poly([8,-12,14,-7,n+8,b-6,n-7,b-5],fur[4])
		line(n-13,b+4,n+5,b+5,BONE[3],5)
	else:
		poly([-w+5,-7,0,-17,w-5,-7,9,b+8,-9,b+8],fur[3])
		poly([-6,-8,-1,-13,6,-8,4,b,-3,b],fur[4])
		line(-3,-8,-1,9,fur[5],2)
	for s in [-1,1]:
		if side and s>0: continue
		var x=7 if side else (14 if pig else 9)*s
		eye(x,-2 if not pig else 0,-1 if side else s)
		if not side:
			line(x+3*s,4,x+2*s,10,BONE[3] if not pig else fur[2],2)
		if pig:
			var tx=n+13*s
			poly([tx-5*s,b+5,tx+6*s,b+8,tx+12*s,b+1,tx+11*s,b-14,tx+5*s,b-4],INK)
			poly([tx-2*s,b+4,tx+5*s,b+6,tx+10*s,b,tx+10*s,b-9,tx+6*s,b-1],BONE[4])
			line(tx+6*s,b+1,tx+9*s,b-5,SUN,2)
			line(tx-4*s,b+4,tx+4*s,b+4,BONE[2],2)
	var r=13 if pig else 9
	oval(n,b+2,r+2,9,INK)
	oval(n,b+2,r,8,VIOLET[3] if pig else BONE[4])
	if pig:
		oval(n,b-1,r,6,BRISTLE[4])
		line(n-8,b-6,n+6,b-6,VIOLET[5],2)
		for s in [-1,1]:
			oval(n+6*s,b,3,4,INK)
			bar(n+6*s-1,b+2,2,2,VIOLET[2])
	else:
		oval(n,b-2,7,5,INK)
		line(n-4,b-5,n+1,b-5,LIT,2)
		line(n,b,n,b+6,INK)
		line(n-4,b+6,n+4,b+6,HIDE[1])
		if phase in [3,4] and not dead: bar(n,b+7,3,2,CRIMSON[3])

func flank(at,tilt):
	var w=53 if side else (35 if pig else 28)
	var h=34 if pig else 26
	var home=origin
	origin+=at
	oval(0,0,w+2,h+2,INK)
	oval(0,0,w,h,fur[1])
	oval(-2,-4,w-3,h-5,fur[2])
	oval(-2,-8,w-6,h-10,fur[3])
	oval(-6,-h+8,w/2,5,fur[4])
	if side:
		for j in [-1,1]:
			var x=j*33
			oval(x,5,18,h-4,fur[2])
			oval(x-2,1,15,h-5,fur[3])
			line(x-10,-6,x-7,-13,fur[4],3)
		poly([-26,12,2,18,24,14,15,h-1,-13,h-3],fur[2] if pig else BONE[3])
	elif not pig: oval(0,3,15,20,BONE[3])
	if pig:
		for i in range(-w+7,w-5,5):
			var y=-h+int(pow(absf(i)/w,2)*h*.64)+roundi(i*tilt*.01)
			var dx=-(7+posmod(i,5)) if side else i/5
			poly([i-5,y+7,i+dx,y-9+i%4,i+6,y+2,i+2,y+14],fur[0])
			line(i+dx+4,y-4+i%4,i+2,y+4,fur[3],3)
			line(i+dx+3,y-6+i%4,i-1,y-2,fur[5])
	for j in 23:
		var x=posmod(j*67+j*j*3,w*2-15)-w+7
		var y=posmod(j*13+j*j,21)-13
		if not pig and side and x<7:
			bar(x,y,4,2,BONE[4])
			bar(x+1,y-1,2,1,SUN)
		else: line(x-1,y-2,x+1,y+1,fur[4 if j%2 else 2],2)
	origin=home

func animal(k,a,f):
	set_view(a,f)
	pig=k==8
	fur=BRISTLE if pig else RUSSET
	origin=PAW
	var clip=f/8
	var i=phase
	var moving=clip in [2,3,5]
	rush=clip in [3,5]
	dead=clip==7 and i>=4
	blink=dead or (clip==6 and i<4) or (clip in [0,1] and i==5)
	ear=[-1,0,2,1,0,3,5,2][i]+(6 if rush else (-5 if clip==4 else 0))
	twitch=[0,1,1,2,1,0,-1,-1][i]
	var bob=[0,-1,-2,-3,-2,-1,0,1][i]
	var pitch=[0,2,3,4,2,-1,-2,0][i]
	var lower=0
	var shift=0
	match clip:
		1:
			lower=[1,7,22,36,45,48,36,15][i]
			pitch=lower
			bob=lower/6
		2: bob=[-2,2,0,-4,-2,2,0,-4][i]
		3,5:
			bob=[-5,0,4,2,-3,-8,-12,-9][i]
			pitch=[3,7,9,6,2,-5,-7,-3][i]
			if clip==5:
				lower=9 if pig else 4
				pitch+=13 if pig else -5
		4:
			lower=[5,-2,-8,-11,-6,-8,-4,0][i]
			pitch=lower
			bob=lower/4
		6:
			shift=[0,-6,-13,-11,-8,-5,-2,0][i]
			pitch=[0,-12,-18,-9,4,9,4,1][i]
			lower=[2,0,-4,4,10,14,10,6][i]
		7:
			bob=[0,4,11,19,26,32,38,37][i]
			lower=[0,-4,9,16,20,24,32,30][i]
			shift=-mini(i*2,10)
			pitch=[-3,-12,0,12,22,24,33,31][i]
	if pig: bob=bob*2/3
	var center=Vector2i((-11 if side else 0)+shift,(-55 if pig else -65)+bob)
	var at=center+Vector2i(45 if side else 0,-3 if pig else -31)
	at.y+=lower
	if back: at.y-=10
	if side: at.x+=lower/3
	else:
		at.x+=twitch*2
		pitch=twitch
		if clip==7:
			at.x+=i*6
			pitch=i*10
	at.y=mini((-38 if pig else -35) if side else -31,at.y)
	var canvas=image
	begin(Image.create(152,144,false,Image.FORMAT_RGBA8),76,78)
	animal_head()
	var head=image
	begin(canvas,PAW.x,PAW.y)
	if back:
		muscle(center,at,18,12,fur,true)
		stamp_part(head,at,Vector2i(76,78),pitch)
	for far in [true,false]:
		for j in [-1,1]:
			var front=j>0
			if not side and front==(far!=back): continue
			for signum in ([-1,1] if not side else [-1 if far else 1]):
				var step=posmod(i+(4 if signum==-1 else 0)+(0 if front else (2 if not rush else 3)),8)
				var x=32*j+(-3 if far else 0) if side else signum*(11 if far else 19)
				var root=center+Vector2i(x,8)
				var toe=Vector2i(root.x+signum*2,-6 if far else -2)
				var bend=0
				if moving:
					var reach=BOUND[step] if rush else STEP[step]
					var lift=TUCK[step] if rush else LIFT[step]
					if pig: reach=reach*3/4
					toe.x+=reach if side else reach/7
					toe.y-=lift*(2 if pig else 3)/3
					bend=lift/3*j
					if rush and bob<0: toe.y+=bob/2
					if not side: toe.y+=mini(0,reach/3)
				elif clip==7:
					toe.x+=mini(i*4,24)*(j if side else signum)
					bend=i*2*j
					toe.y-=i/2
				elif front and signum>0 and clip==4: toe+=Vector2i(-1,-1)*[0,4,8,12,10,6,3,0][i]
				cloven(root,toe,not far,front,bend)
		if far: flank(center,pitch)
	if side or back:
		var base=center+Vector2i(-48 if side else 0,-8)
		var tip=base+Vector2i(-10 if side else 4,-8+twitch*3 if rush or pig else 16+twitch*2)
		if pig: thread([base.x,base.y,tip.x-5,tip.y,tip.x,tip.y-7,tip.x+5,tip.y-4,tip.x+1,tip.y],BRISTLE,3)
		else:
			stroke_joint(base,tip,10,fur)
			line(base.x-2,base.y,tip.x-3,tip.y,BONE[5],4)
	if not back:
		var neck=center+Vector2i(27 if side else 0,0)
		neck_fur(neck,at)
		stamp_part(head,at,Vector2i(76,78),pitch)
	if side and clip==5:
		for j in 5:
			var dx=posmod(i*7+j*9,35)
			bar(-68-dx,-5-j*3-dx/3,6-j,3,BONE[2])
	return [image]
