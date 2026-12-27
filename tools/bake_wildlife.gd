extends SceneTree
# Bake three views of the two local animals. All clips are eight exposures.
const Ink=preload("res://scripts/motion_art.gd")
const Dawn=preload("res://scripts/dawn.gd")
const STEP=[10,5,0,-5,-10,-7,0,8]
const LIFT=[0,0,0,0,1,6,9,5]
const BOUND=[15,9,2,-7,-14,-10,0,11]
const TUCK=[3,0,0,0,3,9,12,8]
const LOWER=[0,2,7,15,21,22,15,5]
const SINK=[0,2,6,10,13,16,19,18]
var d=Dawn.new()
var ink=Ink.new()
var pig=false
var chest
var rear
var face=[]
var parts=[]
var fur
var rim

func setup(k):
	pig=k==1
	var start=k*3
	fur=Color("6e3940" if pig else "ac5529")
	rim=Color("aa6340" if pig else "ef9c47")
	chest=d.sized("fauna",start+1,59,39 if pig else 30)
	rear=d.sized("turns",start+2,39 if pig else 33,39 if pig else 34)
	face=[d.sized("turns",start,42,38 if pig else 42),
		d.sized("fauna",start,38 if pig else 34,34 if pig else 40),
		d.sized("turns",start+1,38,38 if pig else 42)]
	var leg=d.sized("fauna",start+2,17 if pig else 13,24 if pig else 33)
	parts.clear()
	for far in 2:
		if far: leg.adjust_bcs(.64,1.,.75)
		var cut=14 if pig else 18
		parts.append([leg.get_region(Rect2i(0,0,leg.get_width(),cut)),leg.get_region(Rect2i(0,cut,leg.get_width(),leg.get_height()-cut))])

func limb(base,foot,far,front,bend):
	var knee=base+(foot-base)/2+Vector2i((2 if front else -3)+bend,1)
	var shade=fur.darkened(.36) if far else fur
	var highlight=rim.darkened(.36) if far else rim
	ink.segment(knee,foot-Vector2i(0,2),4,shade,highlight)
	ink.segment(base,knee,9 if pig else 7,shade,highlight)
	var leg=parts[int(far)]
	var top=leg[0]
	var low=leg[1]
	var a=roundi(rad_to_deg(Vector2.DOWN.angle_to(Vector2(knee-base))))
	var b=roundi(rad_to_deg(Vector2.DOWN.angle_to(Vector2(foot-knee))))
	ink.stamp(top,base,Vector2i(top.get_width()/2,3),a)
	ink.stamp(low,foot,Vector2i(low.get_width()/2,low.get_height()-2),b)
	ink.box(foot-Vector2i(2,0),6,2,ink.DARK)
	ink.box(foot-Vector2i(2,1),3,1,Color("815c52"))

func cel(view,clip,i):
	ink.canvas=Image.create(128,112,false,Image.FORMAT_RGBA8)
	var side=view==1
	var back=view==2
	var motion=clip in [2,3,5]
	var gallop=clip in [3,5]
	var resting=clip==7
	var bob=[0,-1,-1,-2,-1,0,1,1][i]
	var nod=[0,-1,-3,-1,0,2,3,2][i]
	var angle=nod
	var shift=0
	var lower=0
	var tilt=0
	match clip:
		1:
			lower=LOWER[i]
			bob=lower/5
			angle=lower*2
			tilt=lower/4
		2:
			bob=[-1,1,0,-2,-1,1,0,-2][i]
			angle=3-bob*2
		3,5:
			bob=[-3,0,3,1,-2,-5,-7,-6][i]
			if pig: bob=roundi(bob*.6)
			angle=[3,7,9,6,2,-5,-7,-3][i]
			tilt=[0,4,5,1,-3,-7,-6,-3][i]
			if clip==5:
				if pig:
					angle+=17
					lower=5
					shift=2
				else:
					bob-=3
					angle-=5
					lower=4
		4:
			lower=[3,-1,-4,-5,-3,-4,-2,0][i]
			angle=[7,0,-8,-12,-9,-11,-5,-1][i]
			bob=lower/3
		6:
			shift=[0,-3,-7,-6,-4,-2,-1,0][i]
			angle=[0,-12,-18,-9,4,9,4,1][i]
			lower=[1,0,-2,2,5,7,5,3][i]
			bob=lower/2
			tilt=angle/3
		7:
			bob=SINK[i] if not pig else SINK[i]*2/3
			lower=[0,-2,5,8,10,12,16,14][i]
			shift=-mini(i,5)
			angle=[-4,-14,0,10,19,22,33,29][i]
			tilt=[-2,-5,0,5,11,9,5,3][i]
	var center=Vector2i((-6 if side else 0)+shift,(-26 if pig else -34)+bob)
	var at=center+Vector2i(20 if side else 0,(-2 if pig else -12))
	if side: at.x+=lower/3
	at.y+=lower
	if pig: at.y=mini(-13,at.y)
	else: at.y=mini(-10,at.y)
	if not side:
		at.x+=nod
		angle=nod
		if back: at.y-=5
	if resting and not side:
		at.x+=i*3
		angle=i*10
	if back:
		ink.stamp(face[view],at,Vector2i(19,28),angle)
	for far in [true,false]:
		for front in [true,false]:
			var contrast=1 if front else -1
			var phase=(i+(4 if far else 0)+(0 if front else (2 if not gallop else 3)))%8
			var x=contrast*17+(3 if far else -1) if side else (10 if front else 6)*(-1 if far else 1)
			var root=center+Vector2i(x,4 if pig else 6)
			var foot=Vector2i(root.x+contrast*2,-4 if far else -2)
			var bend=0
			if motion:
				var reach=BOUND[phase] if gallop else STEP[phase]
				var lift=TUCK[phase] if gallop else LIFT[phase]
				if pig: reach=reach*3/4
				foot.x+=reach if side else reach/6
				foot.y-=lift*(2 if pig else 3)/3
				bend=lift/3*contrast
				if gallop and bob<0: foot.y+=bob/2
				if not side: foot.y+=mini(0,reach/3)
			elif resting:
				foot.x+=contrast*mini(i*2,11)
				bend=contrast*i
				foot.y-=i/3
			elif front and not far and clip==4:
				foot+=Vector2i(-1,-1)*[0,2,4,6,5,3,2,0][i]
			limb(root,foot,far,front,bend)
		if far:
			if side:
				ink.stamp(chest,center,Vector2i(30,19 if pig else 15),tilt)
			else:
				ink.stamp(rear,center,Vector2i(rear.get_width()/2,rear.get_height()/2),tilt)
	if not back:
		var shoulder=center+Vector2i(14 if side else 0,1)
		if side or not resting: ink.segment(shoulder,at,15 if pig else 11,fur,rim)
		var pivot=Vector2i(10 if pig else 13,19 if pig else 32) if side else Vector2i(21,22 if pig else 28)
		ink.stamp(face[view],at,pivot,angle)
	else:
		ink.stamp(rear,center,Vector2i(rear.get_width()/2,rear.get_height()/2),tilt)
	if side and clip in [0,1]:
		var tail=center+Vector2i(-26,-5)
		var flick=tail+Vector2i([-6,-8,-9,-8,-7,-5,-4,-5][i],[3,1,-3,-6,-4,-2,1,4][i])
		ink.segment(tail,flick,3 if pig else 5,fur,rim)
		ink.box(flick-Vector2i.ONE,3,2,rim if pig else ink.WHITE)
	if clip==5 and side:
		for j in 3:
			var dx=posmod(i*4+j*7,18)
			ink.box(Vector2i(-39-dx,-3-j*2-dx/2),3-j/2,2,Color("c79562"))
	return ink.canvas

func _initialize():
	ink.origin=Vector2i(64,94)
	for k in 2:
		setup(k)
		var sheet=Image.create(1024,2688,false,Image.FORMAT_RGBA8)
		for angle in 3:
			for row in 8:
				for i in 8:
					var frame=cel(angle,row,i)
					var box=frame.get_used_rect()
					if box.position.x<=0 or box.position.y<=0 or box.end.x>=128 or box.end.y>=112: print("Edge ",k," ",angle," ",row," ",i," ",box)
					sheet.blit_rect(frame,Rect2i(0,0,128,112),Vector2i(i*128,(angle*8+row)*112))
		if sheet.save_png("res://art/motion/"+["stag","boar"][k]+".png")!=OK:
			quit(1)
			return
	print("Baked 384 wildlife frames")
	quit()
