extends RefCounted
# The far gunwale and near gunwale bracket the actual animated occupants.
# Eight hand-pixelled rowing phases, shared by the flat and spatial views.
const DARK="121e30"
const EDGE="583630"
const ROPE="e0aa63"
var frames={}

static func block(im,x,y,w,h,color):
	im.fill_rect(Rect2i(x,y,w,h),Color(color))

static func line(im,x,y,dx,dy,color):
	var n=maxi(absi(dx),absi(dy))
	for i in n+1:
		im.set_pixel(x+roundi(dx*float(i)/n),y+roundi(dy*float(i)/n),Color(color))

static func ring(im,x,y):
	for j in range(-5,6):
		for i in range(-5,6):
			var r=i*i+j*j
			if r<5 or r>28: continue
			var col=DARK if r>21 or r<8 else ("fff3c5" if abs(i*j)<5 else "eb592d")
			im.set_pixel(x+i,y+j,Color(col))

static func raft(im,front):
	if not front:
		for i in 5:
			var y=11+i*3
			block(im,14+i%2,y,54,5,DARK)
			block(im,15+i%2,y+1,52,3,EDGE)
			block(im,16,y+1,50,1,"cf8749")
		for x in [22,56]:
			block(im,x,10,4,16,DARK)
			block(im,x+1,10,2,15,ROPE)
	else:
		for y in [21,25]:
			block(im,13,y,56,6,DARK)
			block(im,14,y+1,54,4,EDGE)
			block(im,15,y+1,51,2,"ad6239")
			block(im,15,y+1,50,1,"eda65b")
			block(im,65,y+2,2,2,ROPE)
		for x in [20,25,54,59]:
			block(im,x,20,4,11,DARK)
			for y in range(20,30,2): block(im,x+1,y,2,1,ROPE)
		ring(im,48,25)

static func skiff(im,front):
	if not front:
		for y in 12:
			var inset=absi(6-y)
			block(im,10+inset,10+y,63-inset*2,2,DARK)
			block(im,12+inset,11+y,59-inset*2,1,"9b5637" if y%3==0 else "563038")
		block(im,14,10,53,2,ROPE)
		for x in [23,51]: block(im,x,13,4,9,"ca7843")
		block(im,15,3,2,15,DARK)
		block(im,13,2,7,8,DARK)
		block(im,14,4,5,4,"f77d36")
		block(im,15,4,3,3,"fff9c7")
	else:
		for i in 14:
			var inset=int(i*.6)
			var bow=77-int(i*.8)
			block(im,9+inset,18+i,bow-9-inset,1,DARK)
			if i<13: block(im,11+inset,18+i,bow-13-inset,1,["1d445a","2a6a7f","3c8794","29566c"][i%4])
		for i in 4:
			line(im,59,18+i,17,-5,DARK if i==0 else "ba6338")
		line(im,59,19,16,-5,"ffcb73")
		block(im,10,18,51,3,DARK)
		block(im,11,19,50,1,"ffce84")
		block(im,14,23,53,2,"e57e40")
		for x in [17,30,54,62]:
			block(im,x,20,2,9,DARK)
			block(im,x,21,1,1,"fcf1c4")
			block(im,x,27,1,1,"fcf1c4")
		ring(im,53,24)
		block(im,6,19,7,9,DARK)
		block(im,7,20,5,3,"7888a0")
		block(im,8,29,3,4,DARK)

static func outfit(im,b,front):
	var trim=preload("res://scripts/helm.gd").COLORS[b.paint]
	if not front:
		block(im,23,1,2,19,DARK)
		block(im,24,2,1,16,ROPE)
		var flag="ff374e" if b.duel else trim
		for j in 7:
			var w=15-absi(3-j)
			block(im,24-w,1+j,w,1,DARK)
			if j in range(1,6): block(im,25-w,1+j,w-2,1,flag)
		if b.duel:
			line(im,16,2,4,4,"fff5ce")
			line(im,16,6,4,-4,"fff5ce")
		if b.rig==1:
			for y in 17:
				var w=2+int(y*1.1)
				block(im,24,y+1,w,1,DARK)
				if w>3: block(im,25,y+1,w-3,1,trim if y%8<3 else "fff0bd")
		if b.rig==4:
			for x in [50,58]:
				block(im,x,7,9,12,DARK)
				block(im,x+1,8,7,10,"a75436")
				block(im,x+1,10,7,2,ROPE)
		return
	var y=24 if b.kind else 26
	block(im,16,y-1,49,4,DARK)
	block(im,17,y,47,2,trim)
	for x in range(20,64,7):
		if b.rig==3:
			block(im,x,y-3,7,9,DARK)
			block(im,x+1,y-2,5,7,"59677d")
			block(im,x+1,y-2,5,2,"b8d6d7")
			block(im,x+3,y+2,1,1,ROPE)
		else: block(im,x,y,2,1,"fff1cd")
	if b.rig==2 or b.has("bite"):
		line(im,55,21,15,-19,DARK)
		line(im,56,21,15,-19,ROPE)
		line(im,71,2,8,30,"cce4d5")
		block(im,77,30,5,4,DARK)
		block(im,78,30,3,2,"ff6242")
		block(im,78,32,3,1,"fffbdb")

func texture(boat,front,now):
	var trip=boat.get("trip",{})
	var moving=boat.get("rowing",false) or trip.get("stage","") in ["out","back","empty"]
	var frame=int(now*10.)%8 if moving else 8
	var cargo=not boat.get("cargo",[]).is_empty() or boat.has("crate") or (trip.get("group")=="drops" and trip.stage=="back")
	var key=[boat.kind,front,frame,cargo,boat.get("paint",-1),boat.get("rig",0),boat.get("duel",false),boat.has("bite")]
	if frames.has(key): return frames[key]
	var im=Image.create(84,40,false,Image.FORMAT_RGBA8)
	if not front:
		block(im,14,30,54,3,"153755")
		for i in 7:
			var x=4+(frame*5+i*19)%69
			block(im,x,30+(i*7)%6,3+i%5,1,"91ebe4" if i%2 else "338aa8")
	if boat.kind: skiff(im,front)
	else: raft(im,front)
	if boat.has("paint"): outfit(im,boat,front)
	if front:
		if cargo:
			block(im,18,11,14,14,DARK)
			block(im,19,12,12,11,"a66031")
			block(im,20,12,10,2,"f4ba68")
			line(im,20,14,9,8,ROPE)
			line(im,20,22,9,-8,ROPE)
		if moving:
			var dx=[-13,-8,0,8,13,9,0,-8][frame]
			var y=36 if frame<5 else 30
			line(im,38,15,dx,y-15,DARK)
			line(im,39,15,dx,y-15,ROPE)
			block(im,37+dx,y-3,5,5,EDGE)
			block(im,38+dx,y-3,3,4,"e68a46")
			if frame<5:
				block(im,34+dx,y,9,1,"d4fff7")
				block(im,33+dx,y-3,2,2,"adeeff")
	frames[key]=ImageTexture.create_from_image(im)
	return frames[key]
