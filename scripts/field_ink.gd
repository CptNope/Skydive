extends "res://scripts/sawmill.gd"
const SOILS=[
	["293434","354334","43543b","516543","697744","96a654"],
	["192d35","213937","2c4940","385e47","49764f","839949"],
	["413636","544737","655538","7e6d43","95854a","caa254"],
	["462d31","603835","794737","8d563c","a46542","d08952"],
	["272437","342d3d","433b49","504854","625357","927061"],
	["2e1d2a","38242c","432c30","563432","704036","915439"]]

func soil(i,j):
	var k=i+j*3
	var pal=palette(SOILS[k])
	fresh(256,256,903+k)
	image.fill(pal[2])
	for n in 440:
		var x=r(0,255)
		var y=r(0,255)
		var w=r(4,22)
		var a=r(1,3)
		oval(x,y,w,r(3,w),pal[a])
		for q in 7:
			bar(x+r(-w,w),y+r(-w,w),r(2,10),r(1,4),pal[a])
	if k==4:
		for n in 55:
			var x=r(0,255)
			var y=r(0,255)
			for q in 5:
				var u=x+r(-14,14)
				var v=y+r(3,14)
				line(x,y,u,v,pal[0],2)
				line(x+1,y,u+1,v,pal[4])
				x=u
				y=v
	for n in 1570:
		var x=r(0,255)
		var y=r(0,255)
		var a=r(1,4)
		bar(x,y,r(2,8),r(1,3),pal[a])
		if k<3 and n%2==0:
			for s in [-1,0,1]:
				line(x+s*3,y,x+s*6,y-r(3,9),pal[a],2)
			bar(x,y-6,2,3,pal[mini(a+1,5)])
	for n in (26 if k<3 else 127):
		var x=r(0,255)
		var y=r(0,255)
		var w=r(1,5)
		oval(x,y,w+2,w,pal[0])
		oval(x,y-1,w,w,pal[r(2,4)])
		bar(x-w/2,y-w,w+1,1,pal[5])
	for n in 8:
		var x=r(15,240)
		var y=r(15,240)
		if n<3:
			path([x-12,y+9,x,y,x+13,y-6],WOOD[0],3)
			line(x,y,x+2,y-8,WOOD[1],2)
			line(x-10,y+7,x+13,y-7,WOOD[4])
		elif k<3:
			for q in 5:
				var u=x+r(-9,9)
				var v=y+r(-8,8)
				disc(u,v,2,pal[1])
				bar(u-1,v-2,3,2,MOSS[4] if k==1 else BRASS[4])

func garden(i,j):
	var sage=j>=12
	var stage=j%12
	fresh(144,144,35)
	for n in 29:
		var x=r(15,128)
		var y=r(124,138)
		oval(x,y,10,4,WOOD[1])
		oval(x,y-1,8,3,WOOD[r(2,3)])
	var pal=JADE if sage else MOSS
	for n in 7:
		var x=32+n*13
		var h=roundi((8+stage*(6 if sage else 9))*rng.randf_range(.77,1.15))
		var u=x+roundi(sin(i*TAU/8.+n*.23)*(1.+h*.06))
		var v=130-h
		line(x,130,u,v,pal[0],5)
		line(x,130,u,v,pal[3],3)
		for q in 6:
			var s=1 if q%2==0 else -1
			var a=u+(x-u)*q/6
			var b=v+h*q/7
			var w=mini(h/2,r(13,23))
			poly([a,b+4,a+s*w/3,b-w/2,a+s*w,b-w/2,a+s*w,b-w/6,a+s*w/2,b-w/5,a,b+8],pal[1])
			poly([a,b+5,a+s*w/3,b-w/2,a+s*w,b-w/2,a+s*w/2,b-w/4],pal[2+q%2])
			line(a+s*w/3,b-w/2,a+s*w,b-w/2,pal[4])
		if stage>5:
			var m=2*(stage-4)
			if sage:
				for q in m:
					oval(u+q%2*5-2,v-q*2,4,3,VIOLET[2+q%3])
					bar(u+q%2*5-5,v-q*2-2,3,1,VIOLET[5])
			else:
				for s in [-1,0,1]: line(u,v,u+s*6,v-9,BRASS[4],2)
				oval(u+4,v+22,6,m,BRASS[1])
				for q in m:
					for z in 3: bar(u+3*z,v+22-m+2*q,2,2,BRASS[r(4,6)] if stage==11 else MOSS[3])
				poly([u-3,v+18,u+5,v+30,u+11,v+22,u+9,v+39,u,v+37],pal[3])

func hearth(i,j):
	fresh(160,192,480)
	for q in 13:
		var a=q*TAU/13.
		mason(68+int(cos(a)*58),155+int(sin(a)*17),26,17,STEEL)
	for s in [-1,1]:
		thread([80+s*44,170,80,129,80-s*40,169],WOOD,17)
		disc(80+s*44,170,7,BRASS[3])
		disc(80+s*44,170,4,HIDE[2])
	# Overlapping tongues bend around a shared thermal column.
	var wave=i*TAU/16.
	for q in 8:
		var x=45+10*q
		var h=roundi((100-abs(x-80)*1.45)*(1.+.17*sin(wave+q*1.8)))
		for k in h:
			var f=k/float(h)
			var u=roundi(lerpf(x,80,.57*f)+f*(sin(9.*f-wave+q)*8+sin(wave+q*3)*8+j*21))
			var w=roundi((1.-f)*14+sin(f*PI*4+q+wave)*1.5)
			for a in 4:
				var radius=w-3*a
				if radius>0: bar(u-radius,155-k,radius*2+1,1,[CRIMSON[3],EMBER,GOLD,SUN][a])
		oval(x,155,11,6,GOLD)
	for q in 29:
		var f=fposmod(q*.37+i/16.,1.)
		var u=80+r(-39,39)+roundi(sin(q+f*TAU)*9.+j*f*20)
		var v=153-roundi(f*136.)
		var w=4-int(4*f)
		disc(u,v,w,CRIMSON[3] if q%4 else IRON)
		bar(u-1,v-1,2,w+2,GOLD if q%4 else LIT)
	for s in [-1,1]:
		thread([80+s*34,174,80-s*10,152],WOOD,12)
		line(80+s*34,168,80-s*10,146,EMBER,2)
		for q in 5:
			bar(r(50,108),r(158,168),3,2,GOLD)

func mast():
	fresh(160,320,41)
	for i in 6:
		var y=274-i*39
		var pal=CRIMSON if i%2==0 else BONE
		for s in [-1,1]:
			var x=80+s*(39-5*i)
			thread([x,y,160-x+5*s,y-39],STEEL,4)
			thread([x,y,x-5*s,y-39],pal,8)
		thread([41+i*5,y,119-i*5,y],pal,6)
	bar(77,10,6,39,IRON)
	for y in [26,38]: bevel(44,y,72,9,STEEL)
	disc(80,12,9,CRIMSON[2])
	disc(80,11,6,EMBER)
	disc(78,10,3,SUN)
	path([39,96,42,162,58,213,66,273],INK,4)
	bevel(23,75,32,48,STEEL)
	for i in 5: bar(30,84+6*i,17,3,ICE)
	bevel(21,244,118,66,STEEL)
	bevel(32,217,96,69,BRASS)
	bevel(41,227,78,40,STEEL)
	bar(46,233,46,27,INK)
	path([48,247,56,247,60,240,64,254,71,237,74,247,89,247],CYAN,2)
	for i in 3: disc(104,239+i*8,3,EMBER if i==0 else CYAN)
	save("mast")

func field():
	sheet("earth",256,256,3,2,soil)
	sheet("garden",144,144,8,24,garden)
	sheet("hearth",160,192,8,4,func(i,j): hearth(i+(j%2)*8,j/2))
	mast()
