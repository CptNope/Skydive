extends "res://scripts/near_body.gd"
# Survivor layers are drawn on demand. The nine wardrobe indices control
# pigment and silhouette, while equipment is applied by near_cast.
const CUTS=[0,2,3,2,5,1,4,5,1]
const HATS=[2,6,4,5,3,8,9,7,6]
const UNIFORM=[0,8,9,6,3,5,2,4,10]
const PIPES=[3,1,2,0,7,1,6,5,0]
var locks=[]
var edging=[]
var hat=0
var fit=0
var look=[]
var badge=0

func swatch(table,k):
	var t=table[k].split(" ")
	return [INK,Color(t[0]).darkened(.36),Color(t[0]),Color(t[1]),Color(t[2]),Color(t[3]),SUN]

func layers(a,job_index,angle,f,p,cast):
	choose(1,angle,f)
	look=a.style
	var fixed=look[4]>=6
	badge=job_index if fixed else a.job
	fit=CUTS[badge] if fixed else look[4]
	hat=look[3] if look[3]!=0 else HATS[badge if fixed else [0,1,2,3,4,7,5,6][a.job]]
	face=swatch(Looks.SKIN,look[0])
	locks=swatch(Looks.HAIR,look[2])
	dye=swatch(Looks.COAT,UNIFORM[badge] if fixed else look[5])
	edging=swatch(Looks.TRIM,PIPES[badge] if fixed else look[7])
	flash=edging[5]
	trousers=STEEL if fit in [0,2,3] else (dye if fit==5 else HIDE)
	origin=BASE
	if side: arm(p,1,f)
	for j in [1,0]: leg(p,j,f)
	var rib=p.rib*2
	var belt=p.hip*2
	if fit in [1,4] and (f<43 or f>=48):
		for i in 5:
			var x=rib.x+7*(i-2)
			var u=belt.x+11*(i-2)+flick*2-(10 if side else 0)
			var v=belt.y+(17 if fit==1 else 25)-abs(i-2)*3
			line(x,rib.y,u,v,INK,13)
			line(x,rib.y,u,v,dye[2+i%2],10)
			bar(u-4,v-3,9,3,edging[4])
	torso(p,f)
	uniform(rib,belt)
	if not back: baggage(rib,a)
	if not side: arm(p,1,f)
	if not side and not back and f<34: arm(p,0,f)
	var lower=image
	image=Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
	if back and a.worn[2].is_empty(): baggage(rib,a)
	if back or side or f>=34: arm(p,0,f)
	var top=image
	var key=[look,hat,fit,badge,angle,blink,flick if look[1] in [4,6] or hat==8 else 0,attack]
	if not heads.has(key):
		begin(Image.create(104,104,false,Image.FORMAT_RGBA8),52,54)
		portrait()
		if heads.size()>=128: heads.erase(heads.keys()[0])
		heads[key.duplicate(true)]=image
	begin(top,BASE.x,BASE.y)
	var turn=p.pitch
	if f in [35,36,37,38]: turn+=[-7,-3,6,4][f-35]
	var stamp=cast.rotate_item(heads[key],Vector2i(52,54),turn)
	image.blend_rect(stamp[0],Rect2i(Vector2i.ZERO,stamp[0].get_size()),BASE+p.head*2+Vector2i(0,3)+stamp[1])
	return [lower,image]

func uniform(r,b):
	var x=r.x
	var y=r.y
	match fit:
		0:
			for s in [-1,1]: bevel(x+10*s-6,y-8,13,17,dye)
			thread([x-14,y-9,x,y-4,x+12,y-10],edging,5)
		1,4:
			for s in [-1,1]:
				thread([x+15*s,y-13,x+6*s,y+3,b.x+3*s,b.y-5],edging,4)
			disc(x,y+4,4,GOLD)
		2:
			bevel(x-16,y-9,32,23,STEEL)
			for i in 3: bar(x-12,y-4+i*5,24,3,dye[4])
			bar(x-4,y-5,8,11,flash)
		3:
			bevel(x-13,y-10,26,22,BONE)
			bar(x-3,y-7,6,16,CRIMSON[3])
			bar(x-8,y-2,16,6,CRIMSON[3])
		5:
			bevel(x-12,y,24,14,dye)
			for s in [-1,1]:
				line(x+s*12,y-10,x+s*6,y+6,HIDE[2],6)
				disc(x+s*7,y+3,2,GOLD)
	if look[6]==0:
		var u=x-22-(7 if side else 0)
		thread([x+12,y-13,x-12,y-10,u,y-5,u-6+flick*2,y+8+flick],edging,7)
		bar(u-9+flick*2,y+5+flick,7,2,flash)

func baggage(r,a):
	var x=r.x+(-20 if side else (0 if back else -15))
	var y=r.y
	var k=look[8] if a.worn[2].is_empty() else 0
	if k!=0:
		var pal=HIDE if k<3 else STEEL
		bevel(x-12,y-7,25,29,pal)
		match k:
			1: bevel(x-13,y-9,27,13,HIDE)
			2:
				bevel(x-17,y-12,35,14,dye)
				for j in [-11,7]: bar(x+j,y-11,4,12,HIDE[1])
			3:
				bevel(x-11,y-5,23,19,CRIMSON)
				bar(x-2,y-3,5,14,SUN)
				bar(x-7,y+2,15,4,SUN)
			4:
				thread([x-7,y,x-10,y-28],STEEL,3)
				bevel(x-10,y-6,21,16,STEEL)
				bar(x-6,y,11,4,CYAN)
			5:
				for j in [-12,1]:
					bevel(x+j,y-12,12,32,STEEL)
					bar(x+j+3,y-6,6,17,edging[4])
		bar(x-7,y+15,14,3,flash)
	if not a.worn[2].is_empty(): return
	if a.kits>0:
		bevel(x-14,y+5,15,14,CRIMSON)
		bar(x-8,y+8,3,8,SUN)
		bar(x-11,y+11,9,3,SUN)
	if a.reserve>0:
		for i in 3:
			bar(x+2+4*i,y+8,4,11,INK)
			bar(x+2+4*i,y+9,3,8,GOLD)

func hair():
	var cut=look[1]
	if back:
		oval(0,0,18,18,face[2] if cut==7 else locks[2])
	if cut==7:
		bar(-13,-12,23,3,face[3])
		return
	var direction=-1 if side else 1
	var n=0
	for x in range(-16,18,6):
		var y=-9+abs(x)/4
		var tail=y+([3,9,3,2,4,6,4][cut] if not back else 19)+n%3
		if cut==1 and abs(x)>9: tail+=11
		if cut==2:
			disc(x,y-4,9,locks[1])
			disc(x-1,y-6,7,locks[3])
			disc(x-3,y-9,3,locks[4])
		else:
			var tip=-22-(11 if cut==3 and abs(x)<7 else (7 if cut==5 and n%2 else 0))
			var u=x+(7 if cut==0 else -2)
			poly([x-6,y,u,tip,x+6,y,x+2,tail],locks[1])
			poly([x-4,y,u,tip+3,x+4,y,x+1,tail-2],locks[3])
			line(x-3,y,u-1,tip+6,locks[4],2)
		n+=1
	if cut==4:
		disc(2*direction,-25,11,locks[1])
		disc(1,-27,8,locks[3])
		bar(-6,-31,8,3,locks[5])
		bar(-7,-21,15,4,flash)
	if cut==6:
		var u=direction*21
		thread([u/2,-10,u,-13,u+flick,-3,u+flick*2,16],locks,11)
		bar(u-5,-12,10,4,flash)

func cap():
	var pal=edging if hat in [3,8] else (BRASS if hat==7 else dye)
	if hat in [2,3,4,7,9]:
		oval(0,-15,21,14,INK)
		oval(0,-16,19,12,pal[2])
		oval(-4,-18,14,9,pal[3])
		line(-14,-22,4,-25,pal[4],3)
		if hat==9:
			poly([-17,-15,-7,-40,9,-46,22,-34,9,-34,16,-16],INK)
			poly([-14,-15,-5,-38,9,-43,16,-36,5,-36,13,-16],dye[3])
			line(-5,-38,-9,-23,dye[4],4)
			disc(20,-34,3,flash)
		var w=31 if hat in [7,9] else 21
		bar(-w,-14,w*2,7,INK)
		bar(1-w,-13,w*2-2,4,pal[4])
		if hat==3:
			for x in range(-19,18,4): bar(x,-17,2,8,pal[2])
		if hat==2 and side: bevel(1,-15,30,9,pal)
		if hat==4:
			bar(-3,-24,6,14,SUN)
			bar(-7,-20,14,5,SUN)
		if hat==7:
			for i in 8: bar(-26+i*7,-11,4,2,BRASS[2])
	elif hat in [5,6,8]:
		bevel(-21,-18,42,12,pal)
		if hat==8:
			thread([-17,-12,-30,-6,-32+flick,9],edging,6)
		elif hat==6:
			for x in [-17,1]:
				bevel(x,-21,16,15,STEEL)
				bar(x+3,-16,10,6,CYAN)
				bar(x+4,-16,4,3,SUN)
	if back:
		bar(-7,-7,14,4,edging[3])
		return
	var x=9 if side else 0
	var detail=look[6]
	if detail==1 or detail==5:
		bevel(x-14,6,28,14,edging if detail==1 else STEEL)
		if detail==5:
			for u in [-9,8]:
				disc(x+u,13,6,INK)
				disc(x+u,13,4,flash)
	elif detail==3:
		poly([x-13,5,x,12,x+12,6,x+8,19,x,25,x-11,19],locks[2])
		for u in [-7,-2,3]: bar(x+u,13,3,7,locks[3])
	elif detail==4:
		bevel(-22,-7,11,20,STEEL)
		path([-18,8,-12,14,x,14],INK,3)
		disc(x,14,3,flash)
	if hat==5 or detail==2:
		bevel(x-17,-6,34,13,STEEL)
		bar(x-14,-3,28,7,INK)
		for u in [-11,2]: line(x+u,-1,x+u+7,1,flash,3)
