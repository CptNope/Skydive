extends RefCounted
# Four pixels to a world pixel. Each reserve pip is one usable bucket.
const Supply=preload("res://scripts/water_supply.gd")
var tiles={}
var image
const INK="211a29"

func bar(x,y,w,h,color):
	image.fill_rect(Rect2i(x,y,w,h),Color(color))

func oval(x,y,w,h,color):
	for i in range(-h,h+1):
		var half=roundi(w*sqrt(maxf(0.,1.-float(i*i)/(h*h))))
		bar(x-half,y+i,half*2+1,1,color)

func pool(y,w,h):
	oval(48,y,w,h,"092543")
	oval(48,y+2,w-3,h-2,"126379")
	oval(47,y+3,w-7,h-3,"2196af")
	bar(33,y+2,12,2,"8ef1de")
	bar(49,y+4,7,1,"c7ffff")
	bar(59,y+1,4,2,"41baca")

func timber(x,y,w,h):
	bar(x,y,w,h,INK)
	bar(x+2,y+1,w-4,h-2,"774032")
	bar(x+2,y+2,w/3,h-4,"ba6843")
	bar(x+2,y+4,1,h-9,"ffb15c")
	bar(x+w-4,y+5,2,h-8,"542930")

func well(full):
	# Staggered sandstone courses with a cutaway interior.
	for row in 3:
		var center=104-row*12
		oval(48,center,40,14,INK)
		oval(48,center-3,39,13,"565168")
		for x in range(9,88):
			var arc=roundi(12.*sqrt(maxf(0.,1.-pow((x-48)/40.,2.))))
			var p=(x+9*row)%16
			var y=center+arc-11
			var stone=["837c80","94878a","6d687b","aaa09a"][(x+9*row)/16%4]
			if x<24: stone="c6b391"
			if x>71: stone="575168"
			bar(x,y,1,11,INK if p<2 else stone)
			if p>2:
				bar(x,y,1,2,"edcca2" if x<58 else "aa938a")
				bar(x,y+8,1,3,"51445b")
				if x%7==0: bar(x,y+4,1,2,"75687a")
	oval(48,71,40,13,INK)
	oval(48,70,39,12,"b5a398")
	oval(48,70,33,9,INK)
	if full: pool(71,30,7)
	for x in [14,72]:
		timber(x,24,10,52)
		bar(x,44,10,7,INK)
		bar(x+1,45,8,3,"77869a")
		bar(x+2,45,2,2,"ffe0aa")
	bar(8,41,80,9,INK)
	bar(9,43,77,5,"774039")
	bar(9,42,77,2,"d88c4f")
	for x in range(36,58,4):
		bar(x,39,4,14,INK)
		bar(x,40,3,11,"ba6838")
		bar(x,41,2,5,"ffce72")
	bar(52,51,2,20,"d28958")
	bar(84,42,4,15,"434055")
	bar(83,54,10,5,INK)
	bar(84,55,7,2,"efa754")
	# Oxide copper roof, dark eaves and individually edged shingles.
	for y in range(4,36):
		var dx=mini(45,5+(y-4)*3/2)
		bar(48-dx,y,2*dx,1,INK)
		if y<6 or y>32: continue
		for x in range(50-dx,46+dx):
			var shade=["1a3d50","1f5862","278382","51afa1","a5dfbb"]
			var k=3 if x<40 else 2 if x<57 else 1
			if (y-5)%9<2 or (x+5*(y/9))%15<2: k-=1
			if (y-5)%9==2: k+=1
			bar(x,y,1,1,shade[k])
	bar(36,4,24,5,INK)
	bar(37,4,22,2,"ef9550")
	bar(6,35,84,3,INK)
	bar(8,35,63,1,"da8751")
	for i in 14:
		var x=11+(i*11)%24
		var y=89+(i*3)%20
		bar(x,y,5,4,"2e5046")
		bar(x,y,3,2,"79a653")

func barrel(full):
	# Bowed oak staves, three riveted hoops and an open catchment.
	for x in range(-32,33):
		var drop=roundi(10.*sqrt(1.-float(x*x)/1024.))
		var y=35+drop
		var p=posmod(x+35,9)
		var shade=["381f29","935033","db8650","a95831","a25233","884032","672f28","482435"][clampi((x+36)/9,0,7)]
		bar(48+x,y,1,71,INK)
		if abs(x)>=32: continue
		bar(48+x,y+1,1,68,shade if p>0 else "432332")
		if p==2: bar(48+x,y+2,1,64,"ef9c50" if x<4 else "9a5131")
		if p==6: bar(48+x,y+20+posmod(x*7,13),1,14,"663030")
		for off in [2,32,57]:
			bar(48+x,y+off,1,9,INK)
			bar(48+x,y+off+1,1,5,"6d7793" if x<10 else "424059")
			bar(48+x,y+off+1,1,1,"d6d9ce")
			if p==4: bar(48+x,y+off+2,2,2,"ddd4ae")
	oval(48,35,33,12,INK)
	oval(48,34,32,11,"e39852")
	oval(48,34,29,9,"432233")
	if full: pool(35,27,7)
	oval(47,91,7,6,INK)
	oval(47,90,5,4,"e5923c")
	bar(42,89,10,3,"ffce7b")
	bar(45,92,6,9,INK)
	bar(46,92,3,7,"bd7136")

func texture(kind,amount):
	var stamp=kind*10+amount
	if tiles.has(stamp): return tiles[stamp]
	image=Image.create(96,128,false,Image.FORMAT_RGBA8)
	oval(48,110,44,12,"15132877")
	if kind==Supply.WELL: well(amount>0)
	else: barrel(amount>0)
	var count=Supply.capacity(kind)
	var y=94 if kind==Supply.WELL else 63
	bar(46-count*4,y,count*8+4,10,"161829")
	for i in count:
		var x=49-count*4+i*8
		bar(x,y+2,6,6,"29b7e6" if i<amount else "43435a")
		if i<amount: bar(x,y+2,6,2,"cafff6")
	tiles[stamp]=ImageTexture.create_from_image(image)
	return tiles[stamp]
