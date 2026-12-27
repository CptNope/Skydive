extends "res://scripts/near_pixels.gd"
# A brass cage, wrapped haft and wind-blown wick. Fixed seeds are not
# required here. Every spark follows its own closed path.
func fire_frame(step,storm):
	begin(Image.create(80,160,false,Image.FORMAT_RGBA8),0,0)
	var t=TAU*step/16.
	var gust=5.*sin(t)+11.*int(storm)
	bevel(32,83,16,75,HIDE)
	for j in 6:
		line(33,108+j*7,46,103+j*7,HIDE[1],5)
		line(33,107+j*7,46,102+j*7,HIDE[4],2)
	bevel(28,92,24,14,STEEL)
	bevel(26,150,28,9,BRASS)
	for q in 6:
		var x=28+q*5
		var h=roundi((56-abs(x-40)*2)*(.93+.17*sin(t+q*1.6)))
		for n in h:
			var f=n/float(h)
			var u=roundi(x+f*(gust+7.*sin(7.*f-t*2.+q)))
			var r=roundi((1.-f)*11)
			for j in 4:
				var w=r-j*2
				if w>0: bar(u-w,76-n,2*w+1,1,[CRIMSON[3],EMBER,GOLD,SUN][j])
	for i in 11:
		var f=fposmod(i*.37+step/16.,1.)
		var x=roundi(41+gust*f+sin(t+i*4.)*19)
		var y=roundi(69-f*61.)
		bar(x,y,2,4,EMBER)
		bar(x,y,2,2,SUN if i%2 else GOLD)
	poly([20,68,60,68,51,98,29,98],INK)
	poly([23,71,57,71,49,94,31,94],BRASS[2])
	for i in 4:
		line(26+i*9,73,32+i*5,90,GOLD,4)
		line(26+i*9,73,32+i*5,83,SUN,2)
	bevel(16,62,48,11,BRASS)
	bevel(25,88,30,10,STEEL)
	for x in [23,39,53]: stud(x,67)
	return ImageTexture.create_from_image(image)
