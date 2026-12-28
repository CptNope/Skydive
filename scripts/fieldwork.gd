extends RefCounted
const P=preload("res://scripts/poses.gd")
const FIRST=48
enum {CHOP,MINE,FORGE,SOW,REAP,BUILD,LOOT,TIMBER,STONE,DOUSE,PAIL,DIP,PASS}
const LABELS=["chop","mine","forge","plant","harvest","build","loot","timber","stone","douse","pail","dip","pass"]
const FPS=[12,12,12,9,10,12,11,9,9,10,11,15,13]
const JOBS=[CHOP,MINE,LOOT,BUILD,BUILD,FORGE,DOUSE,BUILD,BUILD,SOW,BUILD,BUILD,MINE,SOW,REAP,DOUSE,MINE,BUILD,BUILD,LOOT,LOOT,BUILD,BUILD,BUILD,BUILD,BUILD]
const COUNT=104
const SWING=[
	# Lean, knee compression, tool hand x/y, rotation from upright
	[0,1,12,-30,24],[-4,2,4,-40,-28],[-6,1,-3,-49,-52],
	[-2,0,9,-51,2],[6,3,21,-40,58],[9,8,23,-26,94],
	[7,7,20,-24,88],[3,4,14,-26,52]]
const LOW=[
	[1,2,12,-26,12],[0,2,10,-35,-15],[-2,1,4,-44,-29],
	[1,0,13,-45,6],[6,5,22,-31,65],[9,10,21,-18,110],
	[8,9,19,-20,88],[4,5,16,-23,44]]
const REACH=[
	[0,1,11,-23,0],[4,5,15,-19,6],[7,11,19,-14,12],
	[10,14,24,-8,21],[9,13,26,-10,33],[7,9,23,-20,26],
	[4,4,17,-30,11],[1,2,13,-27,3]]
var art={}

static func start(a,now,task,target,span=0.):
	var aim=a.pos.direction_to(target)
	if aim.is_zero_approx(): aim=a.get("aim",Vector2.LEFT if a.get("left",false) else Vector2.RIGHT)
	a.act=[now,FIRST+task*8,span if span>0 else 8./FPS[task],aim]

static func job(a,now,moving):
	if a.has("labor"):
		var work=a.labor
		var task=JOBS[work[0]]
		var cycles=maxi(1,roundi(work[2]*FPS[task]/8.))
		var phase=clampf((now-work[1])/work[2],0.,.99999)
		return FIRST+task*8+int(phase*cycles*8)%8
	if a.get("flood")=="STRANDED": return FIRST+PASS*8+4+int(now*6.)%4
	if a.has("tow"): return FIRST+LOOT*8+3
	if a.get("duty")=="FILLING":
		return FIRST+DIP*8+clampi(int((now-a.bucket_at)*16.),0,7)
	if a.get("duty")=="PASSING":
		return FIRST+PASS*8+clampi(int((now-a.bucket_at)*13.),0,3)
	if a.get("duty")=="RECEIVING":
		return FIRST+PASS*8+4+clampi(int((now-a.catch_at)*13.),0,3)
	if a.get("pail",false) and a.has("duty"):
		return FIRST+PAIL*8+(int(now*11.)%8 if moving else 0)
	if a.has("responding"): return -1 if moving else FIRST+PASS*8+4
	if a.has("searching"):
		var begin=a.get("search_at",a.searching-.7)
		return FIRST+LOOT*8+clampi(int(8*(now-begin)/maxf(.01,a.searching-begin)),0,7)
	if a.has("cargo"):
		return FIRST+(TIMBER if a.cargo.x>0 else STONE)*8+(int(now*9.)%8 if moving else 0)
	return -1

static func rect(view,f):
	return Rect2i(f%8*128,(view*LABELS.size()+f/8)*112,128,112)

static func pose(actor,view,f):
	var i=f%8
	var task=(f-FIRST)/8
	var side=view==1
	var p=P.pose(actor,view,4+i if task in [TIMBER,STONE,PAIL] else 0)
	var row=SWING[i] if task==CHOP else (LOW[i] if task in [MINE,FORGE,BUILD] else REACH[i])
	var lean=row[0]
	var sink=row[1]
	var grip=Vector2i(row[2],row[3])
	var tilt=row[4]
	if task==MINE:
		grip.y+=[0,-1,-3,-2,1,3,3,1][i]
		tilt+=[0,-9,-14,4,9,8,14,6][i]
	elif task==BUILD:
		grip.x+=3
		grip.y-=4
		tilt-=15
	elif task==FORGE:
		tilt-=21
	elif task==SOW:
		lean=[0,2,4,6,7,7,4,1][i]
		sink=lean
		grip=Vector2i(10+lean,-27+sink)
		tilt=[0,5,19,34,41,36,22,8][i]
	elif task==LOOT:
		grip.y-=[0,0,0,3,5,5,8,3][i]
	elif task==DOUSE:
		lean=[5,8,3,-4,-1,6,10,7][i]
		sink=[7,11,5,0,0,3,7,5][i]
		tilt=[-9,-18,-32,-38,9,78,123,43][i]
		grip=Vector2i([15,12,7,5,17,28,30,21][i],[-18,-14,-22,-32,-37,-33,-27,-21][i])
	elif task==DIP:
		sink=[1,4,8,11,12,9,6,3][i]
		lean=[3,6,9,12,13,11,9,6][i]
		grip=Vector2i(10+lean,-27+sink)
		tilt=[-14,-23,-41,-57,-36,-20,-9,-2][i]
	elif task==PASS:
		var reach=i%4
		sink=[1,2,4,5][reach]
		lean=[1,4,7,9][reach]
		grip=Vector2i([12,18,24,30][reach],[-24,-28,-30,-29][reach]+(4 if i>=4 else 0))
		tilt=[-4,-7,-3,4][reach]
	elif task==PAIL:
		sink=0
		lean=3
		grip=p.rib+Vector2i(12 if side else 5,[1,0,-1,1,2,1,-1,0][i])
		tilt=[-5,-2,3,5,4,1,-2,-4][i]
	elif task>=TIMBER:
		sink=0
		lean=2
		grip=p.rib+Vector2i(7 if side else -8,12)
		tilt=[-4,-1,1,3,4,1,-1,-2][i]
	if not side and (task<TIMBER or task in [DOUSE,DIP,PASS]):
		grip.x=grip.x*2/3+5
		lean/=2
	p.hip.y+=sink*3/4
	p.rib+=Vector2i(lean,sink)
	p.head+=Vector2i(lean*3/2,sink+maxi(lean/2,0))
	p.roll=lean*2
	p.pitch=lean+sink/2
	p.tool=tilt
	p.wrists[0]=grip
	p.wrists[1]=grip+Vector2i(13 if side else 17,-1) if task>=TIMBER else p.rib+Vector2i(12 if side else -13,10)
	if task in [DOUSE,PAIL,DIP,PASS]:
		p.wrists[1]=grip+Vector2i(Vector2(8,9).rotated(deg_to_rad(tilt)))
	if task in [MINE,CHOP] and side:
		p.wrists[1]=grip+Vector2i(Vector2.UP.rotated(deg_to_rad(tilt))*8.)
	for j in 2:
		var signum=1 if j==0 else -1
		if task<TIMBER or task in [DOUSE,DIP,PASS]:
			p.feet[j].x+=signum*4
			p.knees[j]+=Vector2i((sink/2+3)*(1 if side else signum),sink/2)
		var shoulder=p.rib+Vector2i(0 if side else signum*9,-3)
		var elbow=(shoulder+p.wrists[j])/2+Vector2i(-5 if side else signum*5,4)
		if task in [CHOP,MINE,FORGE,BUILD] and i in [1,2,3]: elbow.x-=5
		p.arms[j]=[shoulder,elbow]
	return p

func part(dawn,key,n,w,h,scale):
	var id=[key,n,w,h,scale]
	if not art.has(id): art[id]=dawn.sized(key,n,w*scale,h*scale)
	return art[id]

# The enlarged first-person pass uses the same contact points as the world rig.
func paint(ink,p,view,f,dawn,first=false,close_up=false):
	var task=(f-FIRST)/8
	var i=f%8
	var scale=2 if first or close_up else 1
	var offset=Vector2i(-17,19) if first else Vector2i.ZERO
	var at=p.wrists[0]*scale+offset
	var floor_at=Vector2i(34 if view==1 else 29,0)*scale+offset
	var turn=p.tool
	if first: at.y=maxi(at.y,-23 if task==MINE else -28)
	if task in [BUILD,FORGE]:
		var n=0 if task==FORGE else 1
		ink.stamp(part(dawn,"trade",n,30,18,scale),floor_at,Vector2i(15,17)*scale)
	if task in [CHOP,MINE,FORGE,BUILD]:
		var n=6 if task==CHOP else (7 if task==MINE else 8)
		var w=[18,28,17][n-6]
		var h=[33,34,27][n-6]
		var pin=Vector2i(4 if n==6 else w/2,h-7)
		ink.stamp(part(dawn,"fauna",n,w,h,scale),at,pin*scale,turn)
		if i in [4,5]:
			for j in 9:
				var d=Vector2.UP.rotated(deg_to_rad(turn-j*3))
				var point=at+Vector2i(d*(h-2)*scale)
				ink.box(point,scale*2,scale,ink.WHITE if j<5 else ink.GOLD)
		if i>=5:
			var impact=floor_at+Vector2i(6 if n==6 else 1,[-24,-5,-18][n-6])*scale
			for j in 6:
				var v=Vector2.UP.rotated(-1.25+j*.49)
				var end=impact+Vector2i(v*(5+(i-5)*(4+j%4))+Vector2(0,(i-5)*2))*scale
				var tint=[Color("fbb364"),ink.STEEL,ink.GOLD][n-6]
				ink.stroke(end,end-Vector2i(v*4)*scale,scale*2,tint)
				ink.box(end,scale,scale,ink.WHITE)
	elif task in [DOUSE,PAIL,DIP]:
		var full=task==PAIL or (i<6 if task==DOUSE else i>=4)
		ink.stamp(bucket(scale,full),at,Vector2i(10,2)*scale,turn)
	elif task==PASS:
		if i<4: ink.stamp(bucket(scale,true),at,Vector2i(10,2)*scale,turn)
	elif task==SOW:
		ink.stamp(part(dawn,"trade",4,25,20,scale),at,Vector2i(5,6)*scale,turn)
		if i>=3:
			var h=mini(14,(i-2)*4)
			ink.stamp(part(dawn,"trade",6,15,h,scale),floor_at,Vector2i(7,h-1)*scale)
		if i in [2,3,4,5,6]:
			var spout=at+Vector2i(Vector2(17,0).rotated(deg_to_rad(turn))*scale)
			for j in 5:
				var t=posmod(i*3+j*2,11)
				var drop=spout+(floor_at-spout)*t/12+Vector2i(j-1,-2)*scale
				ink.box(drop,scale*2,scale*3,Color("51cbea"))
				ink.box(drop,scale,scale,Color.WHITE)
	elif task==LOOT:
		ink.stamp(part(dawn,"trade",2,23,19,scale),floor_at,Vector2i(12,18)*scale)
		if i>=4:
			var gem=at-Vector2i(0,6)*scale
			ink.stroke(gem,gem,10*scale,ink.DARK)
			ink.stroke(gem,gem,8*scale,ink.GOLD)
			ink.box(gem-Vector2i(2,3)*scale,3*scale,4*scale,ink.WHITE)
			var glint=gem+Vector2i(5+i,-6)*scale
			ink.box(glint-Vector2i(3,0)*scale,7*scale,scale,ink.WHITE)
			ink.box(glint-Vector2i(0,3)*scale,scale,7*scale,ink.WHITE)
	elif task==REAP:
		var stem=floor_at if i<4 else at+Vector2i(0,5)*scale
		ink.stamp(part(dawn,"trade",5,21,26,scale),stem,Vector2i(10,24)*scale,turn-18)
		for j in 4:
			var grain=stem+Vector2i(j*5-7,-12-posmod(i*3+j*7,18))*scale
			ink.box(grain,scale*2,scale,ink.GOLD)
	else:
		var load_at=(at+p.wrists[1]*scale+offset)/2
		ink.stamp(part(dawn,"trade",7 if task==TIMBER else 8,33,23,scale),load_at,Vector2i(16,19)*scale,turn)
	if not first and not close_up:
		ink.hand(at,false)
		if task>=TIMBER or (view==1 and task in [CHOP,MINE]): ink.hand(p.wrists[1],true)
	return at

# Hooped pail with an iron handle, brass rivets and an empty tipped pose.
func bucket(scale,full):
	var key=["pail",scale,full]
	if art.has(key): return art[key]
	var image=Image.create(21*scale,21*scale,false,Image.FORMAT_RGBA8)
	for y in 21:
		for x in 21:
			var dx=absi(x-10)
			var k=-1
			if y<9 and absf(Vector2(x-10,y-9).length()-8.)<=1.1: k=2 if y%3!=1 else 4
			if y>=7 and dx<=9-(y-7)/5:
				k=[1,2,1,2,2,3,4,4,3,1,0][dx]
				if y in [7,10,19,20] or dx==9-(y-7)/5: k=0
				if y in [8,17]: k=4 if x<12 else 2
				if y==9 and dx<8: k=(6 if x<10 else 5) if full else 0
				if y==12 and dx==6: k=7
			if k<0: continue
			var paint=Color(["161626","334059","536581","8497ad","dce3d2","2086ca","73f7ff","ffad42"][k])
			image.fill_rect(Rect2i(x*scale,y*scale,scale,scale),paint)
	art[key]=image
	return image
