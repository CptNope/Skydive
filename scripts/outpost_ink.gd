extends "res://scripts/field_ink.gd"

func pickup(i,j):
	var k=i+5*j
	fresh(96,96,473+k)
	match k:
		0:
			thread([25,71,71,25],BRASS,26)
			for x in [20,32,64,76]: thread([x-10,86-x,x+10,106-x],BRASS,9)
			line(36,54,54,36,SUN,5)
			line(40,61,58,43,EMBER,3)
		1:
			bevel(12,33,72,48,JADE)
			for x in range(19,80,12):
				bevel(x,19,10,41,BRASS)
				poly([x,21,x+5,7,x+10,21],BRASS[2])
				bar(x+3,14,2,6,GOLD)
			bevel(12,45,72,36,MOSS)
			bevel(32,54,32,14,STEEL)
			bar(38,59,20,3,SUN)
		2,3,8:
			bevel(24,10,48,25,STEEL)
			bar(33,18,30,12,Color.TRANSPARENT)
			if k==8:
				bevel(10,16,18,13,BRASS)
				bevel(16,25,64,62,CRIMSON)
				for s in [-1,1]: thread([48+19*s,39,48-19*s,74],CRIMSON,6)
				return
			var pal=VIOLET if k==3 else CRIMSON
			bevel(9,25,78,55,pal)
			bevel(7,24,82,18,pal)
			for x in [13,70]: bevel(x,32,12,17,BRASS)
			if k==2:
				bar(31,50,34,10,SUN)
				bar(43,38,10,34,SUN)
			else:
				bevel(36,32,24,28,BRASS)
				disc(48,44,5,INK)
				bar(46,44,4,9,INK)
		4:
			for q in 9:
				var x=r(22,73)
				var y=r(26,72)
				var pal=STEEL if q%2 else BRASS
				for s in 8:
					var v=Vector2.from_angle(s*PI*.25)*13.
					line(x,y,x+int(v.x),y+int(v.y),pal[1],7)
				for a in 4: disc(x,y-a/2,12-a*2,pal[[0,3,5,0][a]])
		5:
			for q in 7:
				var x=16+10*q
				var y=r(21,44)
				line(42,78,x,y,MOSS[1],5)
				for n in 4:
					oval(x+n%2*6,y-n*4,5,4,VIOLET[r(3,5)])
				var s=1 if q%2 else -1
				poly([44,72,x+s*9,y+5,x,y+22],MOSS[3])
				line(44,72,x+s*9,y+5,MOSS[4],2)
			thread([27,66,57,73],BRASS,8)
		6:
			for a in 3:
				oval(47,56-6*a,38-a*3,26-a*2,[CRIMSON[1],BONE[4],CRIMSON[3]][a])
			path([21,38,39,46,43,64],BONE[3],3)
			oval(61,40,12,10,BONE[5])
			oval(61,40,8,6,HIDE[3])
		7:
			bevel(20,15,55,63,BRASS)
			bevel(17,9,61,18,BONE)
			bevel(25,31,45,33,MOSS)
			path([38,54,49,43,58,39],GOLD,4)
			oval(42,44,7,4,SUN)
			oval(52,51,6,4,BRASS[5])
			for q in 27:
				var x=r(24,82)
				var y=r(65,85)
				oval(x,y,5,4,HIDE[1])
				oval(x,y-1,4,2,BRASS[5])
		9:
			for s in [-1,1]: thread([45,47,45+32*s,82],STEEL,9)
			bevel(14,37,66,21,STEEL)
			bevel(26,15,55,38,BRASS)
			bevel(68,21,24,15,STEEL)
			disc(46,34,14,NIGHT)
			disc(46,34,9,CRIMSON[4])
			disc(43,31,4,SUN)
		_:
			var tint=Color(Gear.COLORS[k-10])
			bevel(25,12,46,22,STEEL)
			for x in [6,66]: bevel(x,39,24,39,HIDE)
			bevel(17,19,62,64,HIDE)
			bevel(15,20,66,26,STEEL)
			for x in [24,61]:
				bevel(x,22,11,35,BRASS)
				bar(x+3,25,5,19,tint)
			bevel(31,55,35,23,STEEL)
			for a in range(k-9): bar(35+a*5,62,3,9,tint)
			disc(48,34,7,INK)
			disc(48,34,5,tint)

func truck():
	fresh(272,168,91)
	var red=palette(["161324","482030","792134","b4362d","dd5231","fa9446","ffdc91"])
	bevel(3,50,266,58,red)
	bevel(1,54,120,53,red)
	bevel(122,1,81,110,red)
	bevel(128,7,69,40,SLATE)
	poly([134,13,170,13,147,40,134,40],SLATE[4])
	poly([177,13,186,13,161,40,152,40],ICE)
	bar(132,11,58,3,FROST[5])
	bevel(132,53,24,10,STEEL)
	bar(5,75,260,7,BRASS[4])
	bar(5,75,260,2,BONE[5])
	for i in 190: bar(r(9,258),r(84,103),r(2,8),r(1,3),red[r(1,4)])
	bevel(3,62,11,32,CRIMSON)
	bevel(252,58,17,23,BRASS)
	bar(260,62,8,13,SUN)
	for x in [57,228]:
		for q in 6:
			disc(x,136,32-q*5,[INK,NIGHT,BLUE,IRON,LIT,INK][q])
		for i in 10:
			var v=Vector2.from_angle(i*TAU/10.)
			disc(x+int(v.x*11),136+int(v.y*11),2,ICE)
			disc(x+int(v.x*28),136+int(v.y*28),3,BLUE)
		for i in range(-31,32):
			var y=134-roundi(sqrt(36*36-i*i))
			bar(x+i,y-7,1,6,red[4])
	save("truck")
	fresh(112,164,912)
	bevel(17,2,78,62,red)
	bevel(21,10,70,46,SLATE)
	for x in [41,53]: line(x,16,x-15,43,ICE,4)
	save("windscreen")
	image.fill(Color.TRANSPARENT)
	bevel(1,55,110,61,red)
	bevel(24,75,64,28,STEEL)
	for y in [81,87,93]: bar(29,y,53,3,INK)
	for x in [14,98]:
		disc(x,82,12,INK)
		disc(x,82,10,GOLD)
		disc(x,82,7,SUN)
	bevel(0,99,112,17,STEEL)
	save("bonnet")

func extra():
	sheet("finds",96,96,5,3,pickup)
	truck()
	fresh(128,128,19)
	for n in 240:
		var x=r(10,117)
		var y=r(12,115)
		if Vector2(x-64,y-64).length()>55: continue
		oval(x,y,10,6,WOOD[r(0,2)])
	for i in 63:
		var x=r(13,103)
		var y=r(17,113)
		line(x,y,x+13,y-10,WOOD[1],6)
		line(x,y-2,x+13,y-12,WOOD[r(2,4)],3)
		oval(x+5,y+2,5,3,STEEL[2])
		bar(x+3,y,6,1,STEEL[4])
	save("rubble")
