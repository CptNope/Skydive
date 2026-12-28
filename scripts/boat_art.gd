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

const Hull=preload("res://scripts/hull.gd")

# Keep the transient effects separate from the paint/rig/oar cache.
static func blaze(im,x,y,f):
	# A folding sheet of fire with separate tongues, hot cores and embers.
	for i in 5:
		var base=x-8+i*4
		var h=7+(f*3+i*11)%8+(5 if i==2 else 0)
		for j in h:
			var drift=int(j*.2)+roundi(sin((j-f)*.6+i)*1.3)
			var radius=clampi(int((h-j)*.28),0,3)
			var at=base+drift-radius
			block(im,at,y-j,radius*2+1,1,"e43d24" if j<h-2 else "ff8226")
			if radius>0: block(im,at+1,y-j,radius*2-1,1,"ff9b21")
			if radius>1 and j<h*.55: block(im,at+2,y-j,radius*2-3,1,"fff59a")
		block(im,base+6,y-h-3,1,2,"ffb436")
	for i in 4: block(im,x-7+i*5,y-1,4,2,"ffd346" if i%2 else "fff498")

func bow_fire(now,side):
	var frame=(int(now*10.)+side*3)%8
	var key=["bow",frame]
	if frames.has(key): return frames[key]
	var im=Image.create(36,32,false,Image.FORMAT_RGBA8)
	blaze(im,16,30,frame)
	frames[key]=ImageTexture.create_from_image(im)
	return frames[key]

func effects(b,now):
	var heat=b.get("flame",0.)>0.
	var leak=Hull.leaking(b)
	var frame=int(now*9.)%8
	var level=mini(5,int(b.get("bilge",0.)/20.))
	var repair=b.get("worked",0.)>now
	var link=Hull.locked(b)
	var hit=b.get("impact_at",0.)>now
	if not (heat or leak or repair or level or link or hit or b.get("damage",0.)>0.): return null
	var key=["fx",frame,heat,leak,level,link,repair,hit]
	if frames.has(key): return frames[key]
	var im=Image.create(84,48,false,Image.FORMAT_RGBA8)
	if leak:
		for x in [31,58]:
			line(im,x,29,3,4,DARK)
			line(im,x+3,33,-2,4,DARK)
			for i in 5:
				var j=(frame+i*3)%9
				block(im,x-j-1,33+int((j-4)*(j-4)*.4)+i%3,2,2,"9ceaff" if i%2 else "388ec8")
	for j in level:
		for i in 4: block(im,14+i*14+frame,39-j*2+i%2,9,1,"69cddb" if j%2 else "2b719e")
	if heat:
		blaze(im,20,31,frame)
		blaze(im,62,31,frame+3)
		for i in 4:
			var y=(i*7+frame*2)%18
			block(im,22+i%2*41+int(y*.35),19-y,4+i,3,Color("57465cba"))
	if link:
		for i in [0,1]:
			var dx=15 if i==0 else -15
			line(im,41-dx/2,40,dx,-14,DARK)
			line(im,42-dx/2,40,dx,-14,"ffd689")
	if repair or hit:
		for i in 7:
			var x=48+int(sin(i*9.)*(frame+4))
			block(im,x,27-(i*11+frame)%13,2,2,"6affdf" if repair else "fff8b1")
	frames[key]=ImageTexture.create_from_image(im)
	return frames[key]

func wreck(w,now):
	var phase=clampi(int((now-w.at)*10.),0,12)
	var frame=int(now*7.)%8
	var cargo=not w.cargo.is_empty()
	var key=["wreck",phase,frame,cargo,w.kind]
	if frames.has(key): return frames[key]
	var im=Image.create(84,40,false,Image.FORMAT_RGBA8)
	var y=9+phase
	for i in 5:
		var start=10+i*13
		var h=7+posmod(i*3,5)
		block(im,start,y-1+i%3,12,h+1,DARK)
		block(im,start+1,y+i%3,10,h-1,"724037" if w.kind else "9f5932")
		block(im,start+1,y+i%3,10,1,"e7a455")
		line(im,start+4,y+1,4,4,"442b32")
	for i in 3:
		line(im,30+i,y+6,-9,-mini(y,21),ROPE if i==1 else DARK)
	for i in 6: block(im,24+i/2,maxi(2,y-14)+i,13-absi(3-i),1,"e05435" if i!=3 else "ffe6bc")
	if cargo:
		block(im,42,y-6,14,14,DARK)
		block(im,43,y-5,12,12,"ad5f32")
		line(im,44,y-4,9,9,ROPE)
		line(im,44,y+5,9,-9,ROPE)
	for i in 9:
		var x=5+posmod(19*i+frame*2,61)
		block(im,x,25+(i*5)%13,6+i,1,"75d7da" if i%2 else "1a6787")
		block(im,x+4,24-posmod(i*7+frame*2,14),2,1,"b3fdff")
	if phase==12:
		var x=55
		block(im,x-3,10+frame/4,7,1,"ffe177")
		block(im,x,7+frame/4,1,7,"fffcd1")
	frames[key]=ImageTexture.create_from_image(im)
	return frames[key]

func texture(boat,front,now):
	var trip=boat.get("trip",{})
	var moving=boat.get("rowing",false) or trip.get("stage","") in ["out","back","empty"]
	var frame=int(now*10.)%8 if moving else 8
	var cargo=boat.has("haul") or boat.has("timber") or not boat.get("cargo",[]).is_empty() or boat.has("crate") or (trip.get("group")=="drops" and trip.stage=="back")
	var key=[boat.kind,front,frame,cargo,boat.get("paint",-1),boat.get("rig",0),boat.get("duel",false),boat.has("bite"),boat.get("damage",0.)>0.]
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
	if front and boat.get("damage",0.)>0.:
		line(im,34,22,3,4,DARK)
		line(im,37,26,-4,3,DARK)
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
