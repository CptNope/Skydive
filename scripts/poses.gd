extends RefCounted
# Coordinates in pixels relative to the foot pivot. Positive y points down.
# Each row is one exposure. The contact, compression, passing and flight
# poses for the two strides are independent. No runtime interpolation.
const LABELS=["idle","walk","run","shoot","reload","melee","die"]
const START=[0,4,12,20,26,34,40]
const LENGTH=[4,8,8,6,8,6,8]
const FPS=[3,11,16,24,8,14,11]
const WIDTH=128
const HEIGHT=112
const PIVOT=Vector2i(64,82)
const X=8
const Y=6
const VIEWS=3

static func rect(view,frame):
	return Rect2i(frame%X*WIDTH,(view*Y+frame/X)*HEIGHT,WIDTH,HEIGHT)

# Hips, chest and gaze. Knee and ankle x/y pairs follow in profile.
# Near and far legs are authored separately to keep the plant foot steady.
const WALK=[
	[0,0,1,0,  7,-13,11,-3, -4,-12,-10,-4],
	[0,2,2,1,  8,-12,6,-3, -4,-11,-11,-7],
	[0,0,2,0,  4,-13,1,-3,  3,-13,-6,-10],
	[0,-1,1,-1, 1,-14,-5,-3,  9,-16,5,-7],
	[0,0,1,0, -4,-12,-10,-4, 7,-13,11,-3],
	[0,2,2,1, -4,-11,-11,-7, 8,-12,6,-3],
	[0,0,2,0,  3,-13,-6,-10, 4,-13,1,-3],
	[0,-1,1,-1, 9,-16,5,-7, 1,-14,-5,-3]]
const RUN=[
	[0,-2,4,-2, 11,-18,15,-6, -7,-15,-18,-11],
	[1,1,6,1, 11,-12,10,-3, -6,-14,-17,-15],
	[0,3,7,3, 8,-11,2,-3, 2,-12,-11,-16],
	[-1,0,5,0, 1,-12,-7,-4, 11,-18,0,-12],
	[0,-2,4,-2, -7,-15,-18,-11, 11,-18,15,-6],
	[1,1,6,1, -6,-14,-17,-15, 11,-12,10,-3],
	[0,3,7,3, 2,-12,-11,-16, 8,-11,2,-3],
	[-1,0,5,0, 11,-18,0,-12, 1,-12,-7,-4]]
# Body shift, shoulder height, grip, barrel pitch, and magazine hand.
const FIRE=[
	[1,0, 7,-36,0, 19,-37],[-3,1, 2,-38,-14,14,-41],
	[-4,2, 1,-39,-19,12,-43],[-2,2, 3,-37,-9,15,-40],
	[0,1, 5,-36,-4,17,-38],[1,0, 6,-35,1,19,-36]]
const LOAD=[
	[0,1, 6,-31,-10,17,-33],[1,2, 5,-30,-31,14,-30],
	[2,3, 6,-30,-39,14,-23],[1,4, 5,-29,-43,3,-15],
	[-1,3,4,-31,-39,-2,-20],[-2,2,4,-33,-36,12,-27],
	[-1,1,5,-34,-24,14,-34],[0,0,6,-34,-7,18,-36]]
# Shoulder offset, sink, near wrist, far wrist, edge angle.
const CUT=[
	[-4,2,-12,-44,10,-26,-126],[-5,4,-5,-53,9,-23,-98],
	[4,1,17,-48,2,-20,-49],[8,4,23,-31,-6,-22,9],
	[6,6,15,-19,-9,-28,54],[2,3,6,-21,3,-28,77]]
# Pelvis, ribcage, head, chest roll, head roll, leading knee, heel, wrist.
const FALL=[
	[0,-21,-2,-33,-5,-53,-7,-10,  7,-11,10,-3,  15,-36],
	[-3,-19,-6,-31,-11,-49,-16,-22, 5,-10,8,-3,  13,-43],
	[-5,-14,-5,-26,-5,-45,1,8,  5,-6,6,-3,  14,-27],
	[-5,-10,-1,-21,5,-37,16,25, 6,-4,0,-4,  17,-14],
	[-6,-8,3,-18,14,-30,38,48, 6,-4,-3,-4, 19,-5],
	[-7,-7,6,-12,23,-19,63,71, 5,-4,-10,-4, 25,-4],
	[-8,-6,5,-8,24,-10,88,92, -16,-4,-25,-4, 23,-2],
	[-9,-6,4,-9,23,-12,82,84, -18,-4,-28,-4, 19,-3]]

static func pose(index,view,f):
	var side=view==1
	var back=view==2
	var undead=index>=12 and index<=15
	var broad=index>=14 and index<=15
	var hip=Vector2i(0,-21)
	var rib=Vector2i(0,-32)
	var head=Vector2i(0,-53)
	var pitch=0
	var roll=0
	var wrists=[]
	var knees=[]
	var feet=[]
	var elbows=[]
	var grip=Vector2i(0,-29)
	var weapon_angle=10
	var blade=0
	var cycle=f%8
	var active=f>=20 and f<34
	var stride=f>=4 and f<20
	var fast=f>=12 and f<20
	var slash=f>=34 and f<40
	var fall=f>=40
	var lean=0
	var sink=0
	var sway=0
	var row=[]
	if f<4:
		sink=[0,1,2,1][f]
		lean=[0,1,0,-1][f]
	elif stride:
		cycle=(f-4)%8
		row=RUN[cycle] if fast else WALK[cycle]
		hip+=Vector2i(row[0],row[1])
		sink=row[3]
		lean=row[2] if side else [1,2,2,1,-1,-2,-2,-1][cycle]
		sway=[-9,-7,0,6,9,7,0,-6][cycle]
		if fast: sway=roundi(sway*1.6)
	elif active:
		row=FIRE[f-20] if f<26 else LOAD[f-26]
		lean=row[0]
		sink=row[1]
		hip.y+=sink/2
		grip=Vector2i(row[2]-(0 if side else 10),row[3])
		weapon_angle=row[4]+(0 if side or f>=26 else (22 if not back else -24))
	elif slash:
		row=CUT[f-34]
		lean=row[0]
		sink=row[1]
		hip+=Vector2i(lean/2,sink/2)
		blade=row[6]
	if fall:
		row=FALL[f-40]
		hip=Vector2i(row[0],row[1])
		rib=Vector2i(row[2],row[3])
		head=Vector2i(row[4],row[5])
		roll=row[6]
		pitch=row[7]
		if f>=45 and (broad or index==16): head.y-=4
	else:
		rib+=Vector2i(lean,sink)
		head+=Vector2i(lean+(2 if fast and side else 0),sink+(1 if f in [1,21,28,29,30,35,38] else 0))
		if side and index in [12,13,14]: head.x+=3
		if not active: grip=rib+Vector2i(4 if side else -6,3)
		if stride: weapon_angle=([8,12,16,12,8,4,0,4][cycle] if not fast else [-20,-12,-6,0,-9,-13,-19,-25][cycle])
		if f>=26 and f<34: head+=Vector2i(1,2)
	for i in 2:
		var signum=1 if i==0 else -1
		var spread=(9 if broad else 6)*signum
		var knee=Vector2i(spread,-12)
		var foot=Vector2i(spread+signum,-3)
		if side:
			knee.x=signum*4+2
			foot.x=signum*5
		var wrist=rib+Vector2i(signum*(20 if broad else 13),10)
		if side: wrist=rib+Vector2i(signum*4,11)
		if f<4:
			wrist+=Vector2i(signum*[0,1,1,0][f],0)
			if undead: wrist+=Vector2i(8 if side else signum*2,-5+signum*sink)
		if stride:
			var a=4+4*i
			knee=Vector2i(row[a],row[a+1])
			foot=Vector2i(row[a+2],row[a+3])
			if side:
				wrist=rib+Vector2i(sway*signum+2,11-abs(sway)/2)
				if fast and sway*signum>0: wrist.y-=9
				if undead: wrist+=Vector2i(7,-6)
			else:
				var turn=-1 if back else 1
				foot.x=spread+signum*absi(foot.x)/5
				foot.y=mini(-3,foot.y+turn*row[a+2]/3)
				if foot.y<-6: knee.y-=3
				knee.x=spread+signum*2
				wrist+=Vector2i(signum*absi(sway)/4,turn*sway*signum*2/3-4)
				if undead: wrist+=Vector2i(signum*2,-5)
		elif active:
			foot.x+=signum*3
			knee+=Vector2i(2 if side else signum,1)
			wrist=grip if i==0 else Vector2i(row[5]-(0 if side else 10),row[6])
		elif slash:
			knee+=Vector2i(lean/2,2)
			foot.x+=signum*(6 if side else 3)
			wrist=Vector2i(row[2+i*2],row[3+i*2])
			if not side and i==0: wrist.x-=4
		elif fall:
			knee=Vector2i(row[8],row[9])
			foot=Vector2i(row[10],row[11])
			wrist=Vector2i(row[12],row[13])
			if i==1:
				knee+=Vector2i(-8,-3)
				foot+=Vector2i(-12,-4)
				wrist=Vector2i(rib.x-10,rib.y+8) if f<44 else Vector2i(row[12]+9,-6)
		var shoulder=rib+Vector2i(0 if side else signum*(12 if broad else 8),-3)
		if fall and f>=44: shoulder=rib+Vector2i(4,signum*3)
		var elbow=(shoulder+wrist)/2
		if side:
			elbow+=Vector2i(-5,4)
			if fast and stride: elbow.x-=3
		else: elbow+=Vector2i(signum*4,3)
		if slash and i==0: elbow+=Vector2i(-2,-4)
		if fall: elbow.y=mini(-4,elbow.y)
		elbows.append([shoulder,elbow])
		knees.append(knee)
		feet.append(foot)
		wrists.append(wrist)
	return {"rib":rib,"hip":hip,"head":head,"roll":roll,"pitch":pitch,"wrists":wrists,"arms":elbows,"knees":knees,"feet":feet,"grip":grip,"angle":weapon_angle,"blade":blade}
