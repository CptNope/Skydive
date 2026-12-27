extends "res://scripts/sawmill.gd"
# Raised roofs and horizontal surfaces are visible from this camera.
# Assemble them from the same boards, window glass and masonry as the lodge.
const DEST="res://art/overlook/"
func source(key):
	var src=Image.new()
	if src.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/valley/"+key+".png"))!=OK:
		error+=1
		push_error("Could not read "+key)
	return src

func paste(key,x,y,w,h):
	var src=source(key)
	src.resize(w,h,Image.INTERPOLATE_LANCZOS)
	image.blend_rect(src,Rect2i(0,0,w,h),Vector2i(x,y))

func export_art(key,scale=1):
	if scale!=1: image.resize(image.get_width()/scale,image.get_height()/scale,Image.INTERPOLATE_LANCZOS)
	if image.save_png(DEST+key+".png")!=OK: error+=1
	print(key," ",image.get_size())

func cabin():
	fresh(480,416,716)
	# Step, porch and front elevation.
	for i in 4: timber(164-i*5,360+i*12,152+10*i,12)
	paste("lodge",48,191,384,192)
	for s in [-1,1]:
		var x=239+s*190
		bevel(x-10,212,20,166,WOOD)
		for y in [242,335]: bevel(x-11,y,22,16,STEEL)
		for j in 6: ivy(x+r(-13,13),217,r(6,21))
		# Lantern hooks.
		x=240+s*63
		thread([x-7,248,x+6,247,x,263],STEEL,5)
		bevel(x-11,260,22,37,BRASS)
		bar(x-7,266,14,23,GOLD)
		bar(x-3,268,7,16,SUN)
		for y in [260,288]: bar(x-12,y,24,5,INK)
		timber(67 if s<0 else 322,321,90,18)
		for j in 22:
			var u=(74 if s<0 else 328)+r(0,74)
			var y=r(301,321)
			line(u,322,u+r(-6,6),y,JADE[r(1,3)],4)
			if j%3==0: disc(u,y,4,CRIMSON[4] if j%2 else GOLD)
	timber(18,202,444,24)
	paste("shingles",16,36,448,172)
	# Highlighted ridge with a small dormer and round attic light.
	timber(10,30,460,21,SLATE)
	poly([175,154,240,81,305,154,303,200,177,200],INK)
	poly([185,152,240,94,295,152,295,197,185,197],WOOD[2])
	for i in 4: timber(187,146+i*14,106,14)
	for s in [-1,1]:
		thread([240,86,240+s*72,159],SLATE,19)
		thread([240,99,240+s*65,165],WOOD,8)
	for j in 5: disc(240,156,33-j*4,[INK,WOOD[4],WOOD[1],GOLD,SUN][j])
	for s in [-1,1]:
		line(240-17,156+17*s,240+17,156-17*s,WOOD[1],6)
	paste("brick",346,14,61,87)
	bevel(337,5,80,20,STEEL)
	bar(346,9,60,9,INK)
	for u in [36,53,113,371,426,440]:
		ivy(u,188,r(6,18))
	export_art("cabin",2)

func van():
	fresh(288,200,407)
	bevel(10,28,266,108,CRIMSON)
	bevel(13,31,123,81,STEEL)
	for i in 5: timber(22,36+14*i,115,14)
	for x in [37,67]:
		bevel(x,52,38,42,STEEL)
		disc(x+19,72,14,INK)
		disc(x+19,72,7,LIT)
	bevel(205,32,64,83,CRIMSON)
	for x in [218,225,234]: bar(x,42,4,54,CRIMSON[2])
	paste("truck",8,30,272,168)
	bevel(128,10,88,36,CRIMSON)
	bar(140,12,49,5,BRASS[4])
	for x in [132,145,158,171]:
		bevel(x,34,12,12,STEEL)
		bar(x+4,37,6,4,SUN)
	export_art("pickup",2)

func block(k):
	fresh(128,192,k+805)
	if k==10:
		for x in [2,107]:
			bevel(x,15,19,169,WOOD)
			for y in [45,131]: bevel(x,y,19,17,STEEL)
		timber(0,2,128,23)
		return
	paste("panel%d"%k,0,64,128,128)
	if k in [1,7]:
		masonry(128,64,0,SLATE if k==1 else BONE)
		bar(0,60,128,5,INK)
		bar(2,58,124,3,ICE)
		if k==1:
			for x in [0,48,96]: mason(x,1,32,28,STEEL)
	else:
		for i in 4: timber(0,i*16,128,16)
		for x in [0,95]:
			bevel(x,15,33,38,HIDE)
			disc(x+16,33,12,BRASS[2])
			disc(x+16,33,9,BRASS[4])
			disc(x+16,33,5,BRASS[2])
	if k==2:
		thread([16,57,109,57],STEEL,12)
		bevel(50,39,29,31,BRASS)

const Camp=preload("res://scripts/camp_art.gd")

func signet(x,y,k,unit):
	for row in 5:
		for col in 5:
			if Camp.MARK[k][row][col]=="#":
				bar(x+col*unit,y+row*unit,unit,unit,SUN)

func depot(k,role):
	fresh(160,256,k*47+role+122)
	var pal=[FROST,MOSS,CRIMSON][k]
	if role<2:
		for x in [21,121]:
			bevel(x,64,18,143,WOOD)
			for y in [89,169]: bevel(x,y,18,13,STEEL)
		for j in 5: timber(14,125+j*15,132,15)
		if role==0:
			for i in 3:
				var x=42+32*i
				thread([x,78,x-7,128],HIDE,7)
				if i!=1: bevel(x-11,73,26,16,STEEL)
				else: thread([x-12,90,x+12,69],STEEL,9)
			for j in 4:
				bevel(15,140+j*11,54,12,SLATE)
			bevel(72,144,67,41,STEEL)
			for j in 5:
				bar(81+10*j,154,7,22,EMBER)
				bar(82+10*j,157+r(1,8),5,9,GOLD)
		else:
			for j in 3:
				var x=20+40*j
				var y=99+16*(j%2)
				bevel(x,y,42,58,HIDE)
				thread([x+6,y+49,x+34,y+8],BRASS,5)
				bevel(x-1,y,44,12,STEEL)
			bevel(52,154,53,29,pal)
			bar(58,164,40,4,flash_color(k))
		for j in range(8,-1,-1):
			var x=8+j*16
			var roof=pal if j%2==0 else BONE
			poly([x,86,x+6,42,x+19,42,x+17,86],INK)
			poly([x+2,85,x+7,43,x+18,43,x+15,85],roof[3])
			line(x+4,82,x+9,47,roof[4],3)
			oval(x+8,85,8,7,INK)
			oval(x+8,84,7,5,roof[2])
		timber(11,33,137,15)
		bevel(58,20,44,46,pal)
		signet(68,31,k,5)
	else:
		paste("panel0" if role==2 else "panel1",16,79,128,128)
		for x in [18,112]:
			if role==2:
				thread([x+11,172,x+11,58],WOOD,18)
				poly([x,66,x+11,32,x+22,66],BONE[3])
			else:
				bevel(x,106,28,52,STEEL)
				bar(x+7,116,14,29,GOLD)
				bar(x+11,118,6,21,SUN)
		if role==3:
			for j in 4: mason(16+j*32,53,32,36,STEEL)
		bevel(10,81,140,22,STEEL)
		bevel(51,91,58,84,pal)
		signet(60,109,k,8)
		for x in [51,92]: bar(x,165,17,13,pal[2])

func flash_color(k):
	return Color(Camp.CLOTH[k][2])

func pennant(k,i):
	fresh(96,80,k+120)
	var pal=[FROST,MOSS,CRIMSON][k]
	for x in 80:
		var phase1=i*TAU/8.-x*.095
		var y=13+roundi((x*.09+1)*sin(phase1))
		var h=48-maxi(0,x-60)
		var a=3+roundi(sin(phase1))
		bar(x+6,y,1,h,INK)
		bar(x+6,y+2,1,h-5,pal[a])
		bar(x+6,y+2,1,2,flash_color(k))
		bar(x+6,y+h-6,1,2,pal[1])
	signet(23,21+roundi(2*sin(i*TAU/8.-3)),k,6)

func camps():
	var sites=Image.create(640,768,false,Image.FORMAT_RGBA8)
	var flags=Image.create(768,240,false,Image.FORMAT_RGBA8)
	for k in 3:
		fresh(64,96,k+37)
		var cloth=[FROST,MOSS,CRIMSON][k]
		bevel(2,3,60,80,cloth)
		poly([4,75,60,75,57,93,32,82,7,93],cloth[1])
		for x in [8,49]:
			bar(x,10,5,69,cloth[4])
			stud(x+2,12)
		signet(14,27,k,7)
		timber(1,4,62,12)
		export_art("banner%d"%k)
		for j in 4:
			depot(k,j)
			sites.blit_rect(image,Rect2i(0,0,160,256),Vector2i(j*160,k*256))
		for i in 8:
			pennant(k,i)
			flags.blit_rect(image,Rect2i(0,0,96,80),Vector2i(i*96,k*80))
	image=sites
	export_art("camps")
	image=flags
	export_art("flags")

func render_all():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	cabin()
	van()
	camps()
	var blocks=Image.create(640,192,false,Image.FORMAT_RGBA8)
	for i in 5:
		block([0,1,2,7,10][i])
		blocks.blit_rect(image,Rect2i(0,0,128,192),Vector2i(i*128,0))
	image=blocks
	export_art("walls",2)
	# Reduce each atlas once at bake time. Keep edge colors around the
	# alpha channel so the crowns are clear at the smaller pixel scale.
	for key in ["pine0","pine1","pine2","brush","stone","hearth","garden","finds","mast"]:
		image=source(key)
		image.fix_alpha_edges()
		export_art(key,4)
