extends "res://scripts/valley_ink.gd"
# The sawmill. Each course is cut separately so nail heads, splits and
# knots follow the grain. The ridge, end panels and roof share a pitch.
const WOOD=[Color("251b2a"),Color("452333"),Color("653333"),Color("8e4636"),Color("bd6639"),Color("df8b4e"),Color("ffca79")]
const SLATE=[Color("141a2a"),Color("1e273d"),Color("253951"),Color("315069"),Color("467489"),Color("75a4ad"),Color("b9d0be")]

func timber(x,y,w,h,pal=WOOD):
	bar(x,y,w,h,pal[0])
	var a=r(2,3)
	bar(x+1,y+1,w-2,h-3,pal[a])
	bar(x+1,y+1,w-3,2,pal[a+2])
	bar(x+1,y+h-5,w-2,3,pal[1])
	for i in w*h/78:
		var u=r(x+2,x+w-7)
		var v=r(y+3,y+h-5)
		bar(u,v,mini(x+w-u-2,r(4,31)),r(1,2),pal[r(1,a+1)])
	for j in w/65:
		var u=r(x+12,x+w-13)
		var v=y+h/2
		oval(u,v,11,4,pal[a+1])
		oval(u,v,10,3,pal[a-1])
		oval(u,v,7,2,pal[a])
		bar(u-3,v-1,9,2,pal[1])
	for u in [x+5,x+w-8]:
		disc(u,y+h/2,2,pal[0])
		bar(u-1,y+h/2-1,2,2,LIT)

func mason(x,y,w,h,pal):
	var a=r(2,3)
	bar(x+1,y+2,w-2,h-4,pal[1])
	bar(x+3,y+1,w-6,h-3,pal[a])
	bar(x+4,y+1,w-10,2,pal[a+2])
	bar(x+2,y+3,w-6,3,pal[a+1])
	poly([x+2,y+6,x+8,y+6,x+5,y+h-5,x+2,y+h-4],pal[a+1])
	poly([x+w-2,y+4,x+w-3,y+h-2,x+w-14,y+h-2],pal[1])
	for j in 12:
		bar(r(x+5,x+w-6),r(y+5,y+h-5),r(1,4),r(1,2),pal[r(a-1,a+1)])

func masonry(w,h,offset,pal):
	for i in h/16:
		var x=-16*(i%2)
		while x<w:
			var size=16*r(2,3)
			mason(x,offset+i*16,size,16,pal)
			x+=size

func ivy(x,y,length):
	for i in length:
		x+=r(-3,3)
		y+=3
		for s in [-1,1]:
			var u=x+s*r(4,8)
			var v=y+r(0,5)
			poly([x,y,u,y-1,u+s,v+5],JADE[1])
			poly([x,y-2,u,y-3,u+s,v+2],JADE[r(2,4)])
			bar(mini(x,u),y-3,4,2,MOSS[3])
		if r(0,4)==0: disc(x,y,2,CRIMSON[4])

func glass(x,y):
	# Recessed lintel, folded shutters, reflected light on sill.
	bar(x-60,y-10,120,97,WOOD[0])
	for a in [-56,34]:
		for j in 5: timber(x+a,y+1+14*j,23,14,JADE)
		for j in [9,53]: bevel(x+a-1,y+j,24,9,STEEL)
	bevel(x-37,y-4,74,83,WOOD)
	for i in 2:
		for j in 3:
			var u=x-28+i*30
			var v=y+4+j*22
			bar(u-2,v-2,30,24,INK)
			bar(u,v,26,20,BRASS[3+j])
			bar(u+1,v+3,23,15,BRASS[4+j])
			var f=1 if i==0 else -1
			var l=u if i==0 else u+25
			poly([l,v,l+f*(17-j*7),v,l+f*(10-j*5),v+11,l+f*2,v+20,l,v+20],CRIMSON[2])
			line(l,v+15,l+f*(10-j*4),v,CRIMSON[4],2)
			bar(u+9,v+2,12,2,SUN)
	timber(x-43,y+74,86,12)
	bar(x-36,y+74,72,2,GOLD)
	timber(x-63,y-15,126,14)
	for i in 2:
		bevel(x-34+i*58,y+84,10,14,WOOD)

func wall(end):
	var w=256 if end else 384
	fresh(w,192,w)
	image.fill(INK)
	for i in 8: timber(0,i*20,w,20)
	masonry(w,32,160,STEEL)
	for x in [0,w-20]:
		bevel(x,0,20,172,WOOD)
		for y in [30,127,152]:
			bevel(x,y,20,13,STEEL)
			stud(x+9,y+6)
	timber(0,0,w,24,WOOD)
	bar(0,23,w,4,WOOD[1])
	if end: glass(128,63)
	else:
		for x in [85,299]: glass(x,57)
		bevel(143,36,98,151,WOOD)
		bar(151,47,82,141,INK)
		for i in 5:
			var x=155+15*i
			bar(x,53,14,126,JADE[2+i%2])
			bar(x,54,2,124,JADE[4])
			for j in 10: bar(x+r(2,12),r(55,169),1,r(4,13),JADE[r(1,3)])
		for y in [62,151]:
			bevel(151,y,47,13,STEEL)
			for x in [161,188]: stud(x,y+6)
		bevel(171,82,42,32,WOOD)
		for i in 3: bar(177+i*11,88,8,19,GOLD)
		bevel(214,120,13,24,STEEL)
		disc(219,130,5,BRASS[2])
		disc(218,128,4,GOLD)
		bar(216,125,4,3,SUN)
		timber(133,32,118,17)
		timber(138,179,108,13)
		for j in [0,1]:
			bevel(182,20,20,15,STEEL)
			bar(185,23,14,9,GOLD)
			bar(187,25,10,7,SUN)
	for i in 21: ivy(r(1,w-1),r(-6,4),r(2,10))
	for i in 8: ivy(r(0,34) if i%2 else r(w-34,w),12,r(5,26))
	save("lodge_end" if end else "lodge")

func eaves():
	fresh(256,80,512)
	for i in 5: timber(0,i*16,256,16)
	bevel(101,32,54,48,WOOD)
	for i in 5: bar(108,39+7*i,40,5,NIGHT)
	for x in 256:
		var h=roundi(absf(x-128)*.625)
		bar(x,0,1,h,Color.TRANSPARENT)
		bar(x,h,1,9,INK)
	save("gable")
	fresh(448,192,312)
	image.fill(INK)
	for j in range(10,-1,-1):
		for i in 15:
			var x=i*32-16*(j%2)
			var y=j*17
			var h=r(17,22)
			var a=r(2,4)
			bar(x,y,32,h+3,SLATE[0])
			bar(x+1,y,29,h,SLATE[a])
			bar(x+2,y+h-2,27,2,SLATE[a+1])
			for q in 9: bar(x+r(2,26),y+r(0,10),r(1,4),r(4,9),SLATE[r(a-1,a)])
			if r(0,4)==0: ivy(x+15,y,4)
	bar(0,0,448,5,SLATE[5])
	save("shingles")

func panels():
	for k in [0,1,2,3,5,7,9]:
		fresh(128,128,864+k)
		image.fill(INK)
		if k==1 or k==7:
			masonry(128,128,0,STEEL if k==1 else BONE)
			if k==7:
				for y in [24,86]: timber(0,y,128,18)
		elif k==5:
			for i in 8:
				for j in 65: oval(r(1,127),i*16+r(2,13),r(2,8),r(1,4),WOOD[r(1,3)])
		else:
			for j in 8: timber(0,j*16,128,16,WOOD if k!=9 else BONE)
		if k in [0,2,5,9]:
			for x in [0,110]:
				bevel(x,0,18,128,WOOD)
				for y in [15,95]: bevel(x,y,18,13,STEEL)
		if k==2:
			thread([15,112,111,16],WOOD,15)
			for y in [12,96]: bevel(2,y,64,16,STEEL)
			bevel(86,48,27,32,STEEL)
			disc(97,64,10,BRASS[2])
			disc(97,62,8,BRASS[4])
			disc(97,62,5,INK)
		save("panel%d"%k)
	fresh(128,128,89)
	image.fill(INK)
	masonry(128,128,0,WOOD)
	save("brick")

func village():
	wall(false)
	wall(true)
	eaves()
	panels()
