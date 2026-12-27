extends "res://scripts/near_pixels.gd"
# Warden, Grower, Raider, Walker, Runner, Brute and Cinderhorn.
const PEACH=[Color("351932"),Color("753334"),Color("b6593b"),Color("ec9358"),Color("ffc986"),Color("ffe3a2"),SUN]
const UMBER=[Color("2b1828"),Color("512033"),Color("874034"),Color("b85e3b"),Color("e38c58"),Color("ffc37a"),SUN]
const SICK=[Color("252337"),Color("414234"),Color("687141"),Color("9aab56"),Color("cbcf76"),Color("f7e38d"),SUN]
const LAVA=[Color("181323"),Color("341c2d"),Color("712e38"),Color("cd4131"),Color("ff802f"),Color("ffe267"),SUN]
const FABRIC=[FROST,MOSS,CRIMSON,JADE,CRIMSON,BRASS,LAVA]
const FACES=[UMBER,PEACH,UMBER,SICK,VIOLET,VIOLET,BONE]
const ACCENT=[CYAN,Color("ddff75"),Color("ff7045"),GOLD,Color("ff4c2c"),LIME,EMBER]
var role=0
var dye=[]
var face=[]
var flash
var size_up=false
var attack=0
var blink=false
var flick=0

func choose(k,a,f):
	set_view(a,f)
	role=k
	dye=FABRIC[k]
	face=FACES[k]
	flash=ACCENT[k]
	size_up=k>=5
	dead=f in [44,45,46,47]
	attack=[0,1,4,6,3,1][f-34] if f>=34 and f<40 else 0
	blink=dead or (k<3 and f in [2,21,27,38,61,99])
	flick=[-1,0,2,3,1,0,-2,-3][phase]

func skull():
	# Long bone mask with floating fire between the prongs.
	for s in [-1,1]:
		antler(s,s*10,-11,.95,true)
		for j in 3:
			var x=s*(16+j*11)
			var y=-19-posmod(phase*3+j*7,22)
			bar(x,y,2,4,EMBER)
			bar(x,y+1,1,2,SUN)
	if back:
		oval(0,1,19,20,INK)
		for j in 5:
			poly([-18+j*7,-10,-12+j*7,-17,-6+j*7,1,-15+j*7,24],LAVA[2 if j%2 else 1])
		return
	poly([-20,-13,0,-22,20,-12,16,5,10,11,7,28,-7,28,-11,10,-17,5],INK)
	poly([-17,-11,-1,-19,17,-11,13,6,7,10,4,25,-5,25,-9,6],BONE[2])
	poly([-17,-11,-2,-18,12,-11,4,4,3,22,-4,22,-9,3],BONE[4])
	poly([-9,-12,-1,-18,4,-11,-2,8],BONE[5])
	for s in [-1,1]:
		poly([s*3,1,s*16,-7,s*13,4,s*7,8],INK)
		if not dead:
			line(6*s,2,14*s,-2,EMBER,4)
			line(8*s,2,13*s,-1,SUN,2)
		line(3*s,14,s,22,INK,2)
		line(6*s,9,10*s,6,BONE[1],2)
	path([-3,-17,1,-12,-3,-8,1,-3],LAVA[2],2)
	if side:
		poly([2,2,12,-1,26,14,25,20,9,23,0,11],INK)
		poly([3,3,12,0,24,15,21,18,10,19],BONE[3])
		line(10,1,23,14,BONE[5],3)
		bar(20,13,3,4,INK)

func eyes(x,y,s):
	var undead=role>=3
	var brow=3 if attack else 1
	var lid=[x-5*s,y-2-brow,x+4*s,y-2,x+5*s,y+2,x-1*s,y+4,x-6*s,y+2]
	poly(lid,INK)
	line(x-6*s,y-4-brow,x+4*s,y-3,face[1],2)
	line(x-6*s,y-5-brow,x+3*s,y-5,face[4])
	if role==0 or role==2:
		var glass=CYAN if role==0 else GOLD
		bevel(x-8,y-6,16,13,STEEL if role==0 else HIDE)
		bar(x-6,y-4,12,8,INK)
		bar(x-5,y-3,10,6,glass.darkened(.64))
		if not dead:
			line(x-4,y+1,x,y-3,glass,3)
			line(x,y+2,x+4,y-2,glass)
			bar(x-4,y-3,3,2,SUN)
		return
	if blink:
		bar(x-5,y-2,10,6,face[2])
		line(x-4,y,x+3,y+1,INK,2)
	elif undead:
		oval(x,y,4,3,flash.darkened(.5))
		oval(x,y,3,2,flash)
		bar(x-1,y-2,2,4,SUN)
		if attack: line(x-5,y,x+5,y,flash,2)
		path([x-5*s,y+4,x-4*s,y+7,x-6*s,y+9],face[1])
	else:
		bar(x-3,y,7,3,BONE[5])
		bar(x-1,y-1,4,5,INK)
		bar(x,y+2,2,1,JADE[4])
		bar(x-1,y,2,1,SUN)
		line(x-4,y+6,x+1,y+6,face[2])

func hair():
	if role==1 or role==3:
		var col=HIDE if role==1 else JADE
		for j in 6:
			var x=-19+j*6
			var y=[8,2,-2,-5,-7,-2][j] if role==3 else [9,4,-2,-6,-6,5][j]
			if back: y=14+absi(j-3)%3
			poly([x-3,y,x-2,-13,x+5,-21,x+12,-17,x+7,-7],INK)
			poly([x-2,y-2,x,-12,x+7,-20,x+10,-17,x+5,-7],col[2+j%2])
			line(x+1,y-7,x+5,-13,col[4],2)
			line(x+3,-12,x+7,-18,col[3])
	if role==3:
		for pair in [[13,-20,7],[21,-11,4],[-9,-19,3]]:
			var x=pair[0]+flick/2
			var y=pair[1]
			var w=pair[2]
			line(x-4,y+8,x,y,INK,5)
			line(x-4,y+8,x,y,BONE[3],2)
			oval(x,y,w+1,w/2+2,INK)
			oval(x,y-1,w,w/2+1,RUST)
			line(x-w/2,y-3,x+1,y-3,GOLD,2)
			bar(x+2,y-1,2,1,SUN)

func cap():
	if role in [0,5]:
		origin.y-=6
		oval(0,-9,21,16,INK)
		oval(0,-10,19,13,dye[2])
		oval(-4,-12,14,10,dye[3])
		path([-17,-15,-10,-20,1,-22,10,-19],dye[5],2)
		for i in 3: bar(-11+i*4,-16,2,6,dye[1])
		bevel(-22,-10,47 if side else 44,8,dye)
		if back: bevel(-8,-12,16,9,STEEL)
		else:
			var x=12 if side else 0
			disc(x,-12,6,INK)
			disc(x,-12,4,BRASS[2])
			disc(x,-12,3,flash)
			bar(x-1,-14,2,2,SUN)
	elif role==1:
		for s in [-1,1]:
			var x=17*s
			for j in 4:
				oval(x+flick*j/4,4+j*6,6-j/2,6,INK)
				oval(x+flick*j/4,4+j*6,4-j/2,4,HIDE[3])
				line(x-2,2+j*6,x+1,4+j*6,GOLD,2)
			bar(x+flick-3,20,7,3,JADE[4])
		bevel(-16,-24,33,19,BRASS)
		bar(-15,-15,31,6,JADE[1])
		bar(-14,-14,29,3,JADE[4])
		oval(0,-8,30,6,INK)
		oval(0,-9,28,4,BRASS[3])
		line(-24,-10,23,-10,BRASS[5],2)
		for j in 9: line(-21+j*5,-9,-22+j*5,-7,HIDE[2])
		disc(-14,-14,5,CRIMSON[3])
		disc(-14,-14,2,SUN)
	elif role==2:
		for j in 7:
			var x=j*5-17
			poly([x-3,-9,x-6,-22+j%3,x+2,-19-j%2*6,x+6,-7],INK)
			line(x-3,-19+j%2,x,-12,BLUE,2)
		bevel(-20,-16,40,10,CRIMSON)
		path([-17,-10,-4,-8,14,-12],CRIMSON[5])
		if not back:
			for s in ([1] if side else [-1,1]): eyes((16 if side else 0)-7*s,1,s)
			poly([-18,7,-6,3,6,3,18,7,9,20,-4,24,-15,15],CRIMSON[1])
			poly([-17,6,0,4,15,7,4,12,-9,16],CRIMSON[3])
			path([-16,6,0,3,15,6],CRIMSON[5],2)
			line(-10,10,4,8,CRIMSON[2],2)
	elif role==4:
		for s in [-1,1]:
			poly([0,-27,18*s,-18,24*s,2,20*s,20,13*s,14,14*s,-4,0,-13],CRIMSON[2])
			path([0,-26,16*s,-15,21*s,-1,18*s,15],CRIMSON[4],3)
			line(0,-27,16*s,-16,CRIMSON[5])
		path([-4,-25,0,-28,5,-24,2,-13,-2,-13,-4,-25],GOLD,2)
		if not back:
			for i in 4: line(-12+i*5,-10,-14+i*5,-6-i%2*3,VIOLET[4],3)

func portrait():
	if role==6:
		skull()
		return
	var x=6 if side else 0
	if role==4: oval(0,-3,24,25,CRIMSON[0])
	if role==1: oval(0,0,20,21,HIDE[1])
	if role==2:
		thread([-15,-9,-26,1,-28,12+flick,-35,20+flick],CRIMSON,6)
	oval(0,-2,20,21,INK)
	oval(0,-2,18,19,face[1] if not back else dye[1])
	if role in [0,5]:
		cap()
		origin.y+=6
	if not back:
		origin.x+=x
		var wide=17 if role==5 else 15
		poly([-wide,-9,9,-11,wide,-6,wide,9,9,18,-6,19,-wide,10],INK)
		poly([-wide+1,-9,8,-10,wide-1,-6,wide-1,8,8,16,-6,16,-wide+1,9],face[2])
		poly([-wide+1,-9,5,-10,11,0,6,7,9,13,-4,15,-12,8],face[3])
		poly([-13,-6,-5,-10,4,-10,0,-6,-5,4,-12,6],face[4])
		if side:
			oval(-12,3,5,7,face[1])
			oval(-11,2,3,4,face[3])
			bar(-13,1,2,3,face[2])
		var nose=10 if side else 0
		for s in ([1] if side else [1,-1]):
			eyes(nose-7*s,1 if s<0 else 2,s)
		line(nose,3,nose-1,7,face[4],2)
		line(nose-2,8,nose+2,8,face[1],2)
		if role>=3:
			var jaw=attack+(1 if phase in [2,3,6] else 0)
			if dead: jaw=0
			var m=7 if side else 0
			bar(m-8,10,16,6+jaw,INK)
			bar(m-6,13+jaw,12,2,CRIMSON[2])
			for j in 5:
				bar(m-7+j*3,10,2,2+j%2,BONE[4])
				bar(m-6+j*3,14+jaw,2,2,BONE[3])
			line(m-5,17+jaw,m+5,17+jaw,face[2],2)
			if role==3: bar(m-7,14+jaw,2,6+flick,MOSS[4])
		elif role!=2:
			line(nose-5,12,nose+4,11,HIDE[0],2)
			line(nose-3,14,nose+1,14,face[4])
			if role==0:
				path([-14,5,-11,13,-2,18,7,17,13,11],HIDE[0],4)
			else:
				for j in 4: bar(-12+j*2,7+j%2,1,1,HIDE[2])
		origin.x-=x
	if role in [0,5]:
		bar(-18,-11,36,5,dye[2])
		bar(-17,-11,34,2,dye[4])
		if not back:
			bar(-15,-7,30,3,INK)
			for j in 3: bar(-15+j*4,-7,2,2,dye[4])
			if role==0: bar(-2,0,5,2,STEEL[4])
	else:
		hair()
		cap()
	if role==4 and not back:
		eyes(-7 if not side else 10,2,1)
		if not side: eyes(7,1,-1)
	if role==4 and back:
		oval(0,2,17,17,CRIMSON[2])
		path([-13,8,-5,4,2,14,11,10],CRIMSON[3],3)
