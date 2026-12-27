extends RefCounted
# Pixel parts are painted at native resolution. Every view uses the same finish,
# maker tooling, element rune, attachment geometry and stepped rarity inlay.
const Gear=preload("res://scripts/gear.gd")
const INK=Color("111224")
const STEEL=Color("52596e")
const EDGE=Color("99aaba")
const PALE=Color("fff4d1")
const RUBBER=Color("2c2a42")
const RUNES=[
	["..x..",".xxx.",".xxx.",".xxx.",".xxx."],
	["..x..","x.x.x",".xxx.","x.x.x","..x.."],
	["...x.","..xx.",".x.xx","xxxxx",".xxx."],
	["..xx.",".xx..","xxxxx","..xx.",".xx.."],
	[".x.x.","xxxxx","xxxxx",".xxx.","..x.."],
	["x...x",".x.x.","..x..",".x.x.","x...x"]]
const LENGTH=[27,21,30,29,34,18,26,30]
# One renderer per pixel density keeps the 40-unit attachment grid stable.
var zoom=1
var cache={}
var dawn=preload("res://scripts/dawn.gd").new()
var parts={}

func finish(key,index,w,h,cols):
	w*=zoom
	h*=zoom
	var id=[key,index,w,h,gear[1]]
	if parts.has(id): return parts[id]
	var piece=dawn.sized(key,index,w,h,cols)
	for y in h:
		for x in w:
			var c=piece.get_pixel(x,y)
			if c.a>0:
				var tint=metal*c.v
				tint.a=1.
				piece.set_pixel(x,y,c.lerp(tint,.38))
	parts[id]=piece
	return piece

func skin_plate(piece,x,y):
	img.blend_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),Vector2i(x,y)*zoom)

var img:Image
var metal:Color
var low:Color
var high:Color
var tier:Color
var core:Color
var gear=[]

func palette(g):
	gear=g
	metal=Color(Gear.MAKERS[g[1]][4])
	low=metal.lerp(INK,.54)
	high=metal.lerp(PALE,.45)
	tier=Color(Gear.COLORS[g[4]])
	core=Color(Gear.TINT[g[2]])

func bar(x,y,w,h,col):
	img.fill_rect(Rect2i(x*zoom,y*zoom,w*zoom,h*zoom),col)

func plate(x,y,w,h):
	bar(x,y,w,h,INK)
	bar(x+1,y+1,w-2,h-2,low)
	bar(x+1,y+1,w-2,maxi(1,h-3),metal)
	bar(x+1,y+1,w-3,1,high)

func rune(x,y):
	for j in 5:
		for i in 5:
			if RUNES[gear[2]][j][i]=="x": bar(x+i,y+j,1,1,core)

func grade(x,y):
	# A tooth per rarity level. The last two tiers add a terminal cap.
	for n in gear[4]+1: bar(x+n*2,y,1,2,tier)
	if gear[4]>=3: bar(x,y-1,gear[4]*2+1,1,tier.darkened(.38))
	if gear[4]==4: bar(x+4,y-1,1,1,PALE)

func gun_image(g):
	palette(g)
	img=Image.create(38*zoom,19*zoom,false,Image.FORMAT_RGBA8)
	var f=g[0]
	var end=LENGTH[f]
	var height=[11,14,11,13,13,14,12,12][f]
	skin_plate(finish("guns",f,end,height,2),0,9-height/2)
	# The maker also determines the rear lug and tooling, independently of color.
	bar(6,7,2+g[1]%3,2,low)
	bar(6+g[1]%3,7,1,1,high)
	if g[1]>=3: bar(4,6,2,4,metal)
	bar(9,7,6,4,INK)
	bar(10,8,4,2,core)
	bar(10,8,2,1,PALE)
	# A mounting bracket connects each attachment to the receiver or barrel.
	match g[3]:
		0: bar(9,5,5,3,low)
		1,4: bar(12,10,4,3,low)
		2:
			bar(10,11,3,1,low)
			bar(6,6,2,1,low)
		7:
			bar(end-6,7,3,6,INK)
			bar(end-5,8,1,4,metal)
	match g[3]:
		0:
			plate(7,1,9,5)
			bar(13,2,2,3,core)
		1:
			bar(11,12,8,6,INK)
			bar(12,11,6,8,INK)
			bar(12,13,6,4,STEEL)
			bar(13,12,4,6,low)
			bar(14,14,2,2,tier)
		2:
			bar(9,12,5,3,INK)
			bar(10,12,3,2,core)
			bar(11,12,1,1,INK)
			bar(5,4,2,2,tier)
		3:
			plate(end-5,5,6,9)
			bar(end-4,6,2,7,tier)
			bar(end-1,7,1,4,INK)
		4:
			plate(12,11,6,7)
			bar(14,12,2,5,core)
			bar(13,15,4,1,PALE)
		5:
			plate(end-3,5,6,8)
			for y in [6,8,10]: bar(end-1,y,3,1,INK)
		6:
			plate(end-4,6,8,6)
			for x in range(end-3,end+3,2): bar(x,7,1,4,core)
		7:
			bar(end-7,11,9,4,INK)
			bar(end-6,12,7,1,metal)
			bar(end,12,1,2,core)
	grade(6,5)
	# An engraved five-bit level mark.
	for i in 5:
		bar(9+i,10,1,1,high if g[5]&(1<<i) else INK)
	return img

func weapon(g):
	if not cache.has(g):
		if cache.size()>=96: cache.erase(cache.keys()[0])
		cache[g.duplicate()]=ImageTexture.create_from_image(gun_image(g))
	return cache[g]

func fitting(x,y):
	# Four-pixel fittings on outer surfaces. Each form has its own outline.
	match gear[3]:
		0:
			bar(x,y,4,3,low)
			bar(x,y,1,1,PALE)
			bar(x+3,y+2,1,1,PALE)
		1:
			for i in [0,2]: bar(x+i,y,1,3,INK)
		2:
			for i in [0,2]: bar(x+i,y+1,2,2,tier if i==0 else high)
		3: plate(x-1,y-1,6,5)
		4:
			for i in [0,2]: bar(x,y+i,4,1,core)
		5:
			bar(x,y-2,2,5,INK)
			bar(x,y-2,1,4,metal)
			bar(x+2,y-1,2,3,tier)
		6:
			bar(x,y,4,3,RUBBER)
			bar(x+1,y,2,3,high)
		7:
			for i in [0,3]:
				bar(x+i,y-2,1,4,tier)
				bar(x+i-1,y,2,2,metal)

func helmet(side,back):
	var x=11
	var f=(gear[0]-8)%3
	if f==0:
		plate(11,6,18,6)
		plate(13,4,14,6)
		bar(14,8,12,2,metal)
		plate(10,9,20,4)
	elif f==1:
		plate(10,6,20,9)
		plate(13,4,14,6)
		bar(12,8,16,4,low)
		plate(18,2,4,8)
		bar(19,2,2,6,tier)
		if not back:
			bar(18 if side else 12,12,12 if side else 16,4,INK)
			bar(19 if side else 13,13,10 if side else 14,1,core)
	else:
		plate(10,9,20,5)
		if not back:
			bar(19 if side else 13,12,12 if side else 15,5,INK)
			bar(20 if side else 14,13,10 if side else 13,3,core.darkened(.36))
			bar(20 if side else 14,13,10 if side else 13,1,core)
			bar(23 if side else 16,14,2,1,PALE)
	if not side and not back:
		# Leave the eyes free beneath helmet brows.
		var brow=finish("armor",3+f,18,14,3)
		img.blend_rect(brow,Rect2i(0,0,18*zoom,9*zoom),Vector2i(11,4)*zoom)
	plate(x-1,10,5,7)
	if not side: plate(25,10,5,7)
	fitting(x,11)
	grade(15,9)
	bar(12,14,2,1,core)
	if f!=2:
		bar(21 if side else 17,6,5,2,INK)
		bar(22 if side else 18,6,3,1,core)
	if gear[4]>=3:
		for n in [9,28]:
			bar(n,6,2,5,INK)
			bar(n,5,1,5,tier)
			if gear[4]==4: bar(n,4,1,2,core)

func chest(side,back):
	var f=(gear[0]-8)%3
	if f==2:
		for x in [12,24]:
			plate(x,24,5,9)
			bar(x+1,30,3,1,tier)
	plate(13 if not side else 15,20,14 if not side else 12,10)
	for y in [22,25]:
		bar(15,y,10,2,low)
		bar(15,y,9,1,high if f==1 else STEEL)
	for x in ([16] if side else [9,25]):
		var w=6 if f!=1 else 8
		var sx=x-1 if f==1 else x
		plate(sx,19,w,6 if f!=1 else 8)
		bar(sx+1,20,w-2,1,tier)
		fitting(sx+1,22)
	if not side:
		skin_plate(finish("armor",f,14,10,3),13,19)
		bar(17,21,6,6,INK)
		rune(17,21)
	else:
		bar(23,22,3,3,core)
	grade(15,27)
	if gear[4]==4: bar(19,20,2,1,PALE)

func pack(side,back):
	var f=(gear[0]-8)%3
	if not side and not back:
		plate(11,22,4,6)
		bar(12,23,2,3,core)
		bar(12,26,2,1,tier)
		return
	var x=7 if side else 12
	var w=9 if side else 16
	plate(x,17,w,14)
	if f==0:
		bar(x+1,8,2,10,INK)
		bar(x+1,9,1,7,EDGE)
		bar(x,7,3,2,core)
		bar(x+1,20,w-2,5,INK)
		bar(x+2,21,w-4,2,core)
		for i in range(2,w-2,3): bar(x+i,22,1,2,low)
	elif f==1:
		for n in ([x+1] if side else [x+1,x+8]):
			plate(n,15,7,15)
			bar(n+2,18,3,9,core.darkened(.4))
			bar(n+2,18,1,8,core)
			bar(n+1,19,5,1,PALE)
	else:
		plate(x-1,16,w+2,6)
		bar(x,19,w,1,low)
		plate(x+1,23,w-2,7)
		bar(x+2,24,w-4,1,core)
	if back: skin_plate(finish("armor",6+f,16,14,3),12,17)
	grade(x,17)
	fitting(x+2,26)
	if back:
		bar(18,21,6,6,INK)
		rune(18,21)

func boots(side,row):
	var f=(gear[0]-8)%3
	var i=clampi(row-2,0,4) if row<7 else 0
	var step=[0,1,0,-1,0][i]
	for sign_dir in [-1,1]:
		var lift=2 if (i==2 and sign_dir==1) or (i==4 and sign_dir==-1) else 0
		var x=17+sign_dir*((1+step*4) if side else (3 if i==2 or i==4 else 4))
		var y=30-lift-(0 if side else maxi(0,sign_dir*step))
		var toe=x-(1 if sign_dir<0 and not side else 0)
		plate(toe,y+2,7,5)
		if f==1: plate(x,y,6,5)
		if f==0: bar(toe,y+5,7,1,low)
		if f==2: bar(toe-2,y+2,4,2,core)
		if not side:
			var pair=finish("armor",9+f,14,7,3)
			img.blend_rect(pair,Rect2i(0 if sign_dir<0 else 7*zoom,0,7*zoom,7*zoom),Vector2i(toe,y)*zoom)
		fitting(x+1,y+1)
		bar(toe+1,y+4,5,1,tier)
		bar(toe+1+gear[3]%4,y+3,1,2,core)
		if gear[4]>=3: bar(toe+1,y+5,5,1,metal)

func overlays(worn,gun,resources):
	# Draw static gear once for all eight rows. Boots follow independent leg poses.
	var images=[]
	var sidearm:Image
	if not gun.is_empty():
		var raw=gun_image(gun)
		var width=mini(38,LENGTH[gun[0]]+4)
		sidearm=raw.get_region(Rect2i(0,0,width*zoom,19*zoom))
		sidearm.resize(roundi(width*.68)*zoom,12*zoom,Image.INTERPOLATE_NEAREST)
	for angle in 3:
		img=Image.create(40*zoom,40*zoom,false,Image.FORMAT_RGBA8)
		var side=angle==1
		var back=angle==2
		for s in [0,1,2]:
			if worn[s].is_empty(): continue
			palette(worn[s])
			match s:
				0: chest(side,back)
				1: helmet(side,back)
				2: pack(side,back)
		if resources&1:
			bar(10,26,5,5,INK)
			bar(11,27,3,3,Color("ca3a49"))
			bar(12,27,1,3,PALE)
			bar(11,28,3,1,PALE)
		if resources&2:
			bar(24,26,5,5,INK)
			for i in [25,27]:
				bar(i,27,1,3,Color("faa845"))
				bar(i,27,1,1,PALE)
		if sidearm:
			palette(gun)
			var small=sidearm.duplicate()
			if back:
				small.rotate_90(COUNTERCLOCKWISE)
				img.blend_rect(small,Rect2i(Vector2i.ZERO,small.get_size()),Vector2i(25*zoom,32*zoom-small.get_height()))
				bar(30,26,2,3,tier)
				bar(30,22,1,3,core)
			else:
				var x=mini(16 if side else 12,40-small.get_width()/zoom)
				img.blend_rect(small,Rect2i(Vector2i.ZERO,small.get_size()),Vector2i(x,20)*zoom)
				bar(x+6,25,3,1,core)
				bar(x+4,24,1,2,tier)
				bar(x+2,27,3,3,INK)
				bar(x+2,27,2,2,STEEL)
		images.append(img)
	return images

func dress(cel,overlay,worn,angle,row,bob,gun):
	img=cel
	if not worn[3].is_empty():
		palette(worn[3])
		boots(angle==1,row)
	img.blend_rect(overlay,Rect2i(0,0,40*zoom,39*zoom),Vector2i(0,bob*zoom))
	if row==7 or gun.is_empty(): return
	# Light the matching pieces in sequence as the survivor walks or breathes.
	var anchor=[[25,20],[11,10],[13,24],[23,34]]
	if angle==1: anchor=[[17,20],[11,10],[8,20],[19,33]]
	if angle==2: anchor[2]=[13,21]
	for s in 4:
		var item=worn[s]
		if item.is_empty() or item[2]!=gun[2]: continue
		var point=anchor[s]
		var pulse=(row+s)%2==0
		var light=Color(Gear.TINT[item[2]]).lerp(PALE,.65 if pulse else .05)
		bar(point[0],point[1]+bob,2,1,light)
		if pulse and item[4]>=3: bar(point[0],point[1]+bob-1,1,3,light)

# Perspective view at a three-screen-pixel grid. Hardware is built far to near.
# The muzzle is centered near (15, 8) in this 84 x 64 image.
const Looks=preload("res://scripts/looks.gd")
var held_key=[]
var held_texture

func first_person(p):
	var g=p.gun
	var key=[g,p.style,p.worn[0]]
	if held_key==key: return held_texture
	held_key=key.duplicate(true)
	palette(g)
	img=Image.create(84,64,false,Image.FORMAT_RGBA8)
	var f=g[0]
	var mod=g[3]
	var width=[5,4,7,9,4,5,7,8][f]
	var h=clampi((34-LENGTH[f])/2,0,8)
	# A stepped front sight and muzzle, or twin prongs on the TwinFang.
	for delta in ([-4,4] if f==6 else [0]):
		var x=15+h+delta
		plate(x-3,6+h,7,8)
		bar(x-1,4+h,3,4,INK)
		bar(x,5+h,1,2,core)
		if mod in [3,5,6]:
			plate(x-5,9+h,11,5)
			for i in 3: bar(x-3+i*3,10+h,1,3,core if mod==6 else INK)
	# Receiver with a stepped top rail, blackened steel and tier pinstripes.
	for i in range(8+h,64):
		var x=9+int(i*.81)
		var w=width+int((i-8-h)*.26)
		if f==5 and i<20: w=4
		if f==3 and i<23: w+=2
		if f==4 and i<19: w=3
		if f==1 and i>33: w-=2
		bar(x-w-2,i,2*w+4,1,INK)
		bar(x-w,i,2*w,1,low)
		bar(x-w+1,i,w+2,1,metal)
		bar(x-w+1,i,2,1,high)
		bar(x+2,i,2,1,tier)
		bar(x-w+4,i,maxi(2,w-4),1,STEEL if i%4==1 else RUBBER)
		if f in [0,1,7] and i%4==2: bar(x+5,i,maxi(1,w-6),1,INK)
		if f in [2,3,6] and i<27:
			bar(x-1,i,2,1,INK)
			bar(x+4,i,2,1,core)
		if i>=37: bar(x+w-3,i,2,1,core if i%6<4 else INK)
	if f==7:
		for i in 7:
			plate(48+i*4,29+i*2,5,9)
			bar(49+i*4,30+i*2,3,5,Color("cf8036"))
			bar(50+i*4,30+i*2,1,4,PALE)
	if f==2:
		for i in 4: plate(13+i*2,18+i*3,9,4)
	if f==5:
		plate(28,25,23,14)
		for i in 4: plate(30+5*i,26,5,12)
	# Recessed charge display and etched element emblem.
	plate(31,31,23,13)
	bar(33,33,19,9,RUBBER)
	bar(34,34,17,7,INK)
	rune(40,35)
	for i in 5:
		bar(35,35+i,3,1,core if i>=4-g[4] else STEEL)
		bar(47,35+i,3,1,core if i>=4-g[4] else STEEL)
	grade(38,42)
	if f==4 or mod==0:
		plate(19,15,19,15)
		bar(21,14,15,17,INK)
		bar(21,17,15,11,low)
		bar(23,15,11,15,metal)
		bar(23,17,11,11,INK)
		bar(24,18,9,9,core.lerp(INK,.72))
		bar(25,19,3,1,PALE)
		bar(25,20,1,2,core)
		bar(28,20,1,5,core)
		bar(26,22,5,1,core)
		bar(28,22,1,1,PALE)
		if mod==0: plate(36,19,5,7)
	else:
		plate(23,23,17,6)
		for x in [24,36]:
			bar(x,20,3,6,INK)
			bar(x+1,21,1,3,core)
		bar(30,24,3,2,tier)
	match mod:
		1:
			plate(52,36,19,15)
			plate(55,33,13,21)
			plate(57,38,9,11)
			bar(59,40,5,7,core)
		2:
			bar(47,25,3,9,INK)
			bar(48,26,1,6,core)
			plate(46,23,6,4)
		3:
			for i in 3: plate(40+i*3,18+i*3,7,4)
		4:
			plate(51,26,9,16)
			bar(53,29,5,10,core.darkened(.48))
			bar(54,29,2,10,core)
			bar(53,30,5,1,PALE)
		5:
			for i in 4: bar(41+i*2,22+i*2,5,1,INK)
		6:
			for i in 4: bar(18+i*2,13+i*2,7,1,core)
		7:
			plate(39,18,7,13)
			bar(41,18,3,8,core)
			bar(41,19,3,1,PALE)
	# Visible glove, sleeve and armor cuff share the survivor palette.
	var skin=Looks.SKIN[p.style[0]]
	for i in 4:
		plate(11-i,30+i*3,12,5)
		bar(12-i,31+i*3,9,3,Looks.dye(skin,1))
		bar(12-i,31+i*3,7,1,Looks.dye(skin,3))
		bar(18-i,32+i*3,3,2,Looks.dye(skin,0))
	for i in range(44,64):
		var x=8-int((i-44)*.48)
		bar(x,i,18,1,INK)
		bar(x+1,i,15,1,Looks.dye(Looks.COAT[p.style[5]],1))
		bar(x+1,i,4,1,Looks.dye(Looks.TRIM[p.style[7]],2))
	if not p.worn[0].is_empty():
		palette(p.worn[0])
		plate(6,42,18,9)
		bar(7,43,16,2,tier)
		fitting(9,46)
		bar(16,45,5,3,core)
	held_texture=ImageTexture.create_from_image(img)
	return held_texture
