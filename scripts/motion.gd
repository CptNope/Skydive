extends "res://scripts/motion_art.gd"
# Live equipment is attached after reading the baked body. The same compositor
# is used by the game, the PNG exporter and the animation regression test.
const Gear=preload("res://scripts/gear.gd")
const Salvage=preload("res://scripts/salvage.gd")
const Field=preload("res://scripts/fieldwork.gd")
var work=Field.new()
var wildlife=preload("res://scripts/wildlife.gd").new()
var sheets={}
var frames={}
var clothes={}
var custom={}
var wardrobe
const LIMIT=640

func _init(sprites):
	super()
	wardrobe=sprites

func body(actor,view,f,p,style,job):
	if actor<16:
		if f>=Field.FIRST:
			prepare(actor,view,wardrobe.dawn.actor(actor,view,0,2))
			return draw_body(0,p)
		if not sheets.has(actor):
			var image=load("res://art/motion/%02d.png"%actor).get_image()
			image.convert(Image.FORMAT_RGBA8)
			sheets[actor]=image
		return sheets[actor].get_region(P.rect(view,f))
	var key=[style,job]
	if not custom.has(key):
		if custom.size()>=16: custom.erase(custom.keys()[0])
		var hat=job if style[3]==0 else style[3]-2
		var base=wardrobe.compose(style,hat).get_region(Rect2i(0,0,120,40))
		base.resize(240,80,Image.INTERPOLATE_NEAREST)
		custom[key.duplicate(true)]=base
	prepare(16,view,custom[key].get_region(Rect2i(80*view,0,80,80)))
	return draw_body(0 if f>=Field.FIRST else f,p)

func hardware(gun,worn,supplies):
	var key=[gun,worn,supplies]
	if clothes.has(key): return clothes[key]
	var forge=wardrobe.detail
	var kit={"boots":[],"hat":[],"jacket":[]}
	if not gun.is_empty():
		var gun_image=forge.gun_image(gun)
		var w=mini(38,forge.LENGTH[gun[0]]+4)
		var piece=gun_image.get_region(Rect2i(0,0,2*w,38))
		piece.resize(roundi(w*1.3),24,Image.INTERPOLATE_NEAREST)
		kit.gun=piece
		kit.core=Color(Gear.TINT[gun[2]])
		kit.tip=roundi(forge.LENGTH[gun[0]]*1.3)-11
	if not worn[1].is_empty():
		kit.hat=forge.overlays([[],worn[1],[],[]],[],0)
	if supplies or not worn[0].is_empty() or not worn[2].is_empty():
		kit.jacket=forge.overlays([worn[0],[],worn[2],[]],[],supplies)
	if not worn[3].is_empty():
		forge.img=Image.create(80,80,false,Image.FORMAT_RGBA8)
		forge.palette(worn[3])
		forge.boots(false,0)
		for x in [40,20]: kit.boots.append(forge.img.get_region(Rect2i(x,58,20,20)))
	if clothes.size()>=96: clothes.erase(clothes.keys()[0])
	clothes[key.duplicate(true)]=kit
	return kit

func melee(p,f,claws):
	var at=p.wrists[0]
	var v=Vector2.from_angle(deg_to_rad(p.blade))
	var cross=Vector2(-v.y,v.x)
	if f in [36,37,38]:
		for i in 22:
			var d=v.rotated(-i*.047)
			var r=30 if claws else 39
			var x=p.rib+Vector2i(d*(r-i/5))
			box(x,2,2,WHITE if i<12 else STEEL)
			if i<16: box(x+Vector2i(d*3),2,1,GOLD)
	if claws:
		for j in [-1,0,1]:
			var root=at+Vector2i(cross*3*j)
			var point=root+Vector2i(v*(11-absi(j)*2))
			stroke(root,point,3,DARK)
			stroke(root,point,1,WHITE)
		return
	var guard=at+Vector2i(v*6)
	var tip=at+Vector2i(v*20)
	stroke(at-Vector2i(v*5),guard,5,DARK)
	stroke(at-Vector2i(v*5),guard,3,Color("975335"))
	stroke(guard,tip,7,DARK)
	stroke(guard,tip,5,Color("70849c"))
	stroke(guard+Vector2i(cross),tip+Vector2i(cross),2,WHITE)
	stroke(guard-Vector2i(cross*5),guard+Vector2i(cross*5),4,DARK)
	stroke(guard-Vector2i(cross*5),guard+Vector2i(cross*5),2,GOLD)
	hand(at,false)

func firearm(kit,p,f,view):
	var shooting=f>=20 and f<26
	var loading=f>=26 and f<34
	var grip=p.grip
	var tilt=p.angle
	var slung=view==2 and not shooting
	if slung:
		grip=p.rib+Vector2i(13,4)
		tilt=-75 if not loading else -48
	elif f<20:
		if view==1:
			grip=p.wrists[0]
			tilt=clampi(tilt+10,-20,38)
		else:
			grip=p.wrists[1]
			tilt=14 if f<12 else -18
	var d=Vector2.from_angle(deg_to_rad(tilt))
	var muzzle=grip+Vector2i(d*kit.tip)
	if view==2 and shooting:
		# The stock is hidden by the shoulder when facing away.
		grip=p.rib+Vector2i(11,-6)
		tilt=-54+(f-20)*3
		d=Vector2.from_angle(deg_to_rad(tilt))
		muzzle=grip+Vector2i(d*kit.tip)
	stamp(kit.gun,grip,Vector2i(11,14),tilt)
	if loading and f>=27 and f<=32:
		var at=p.wrists[1]
		var dir=Vector2i(3 if f<30 else -2,9)
		stroke(at-dir/2,at+dir/2,7,DARK)
		stroke(at-dir/2,at+dir/2,5,Color("53637d"))
		box(at-Vector2i(2,6),5,3,GOLD)
		box(at+Vector2i(-1,3),4,2,kit.core)
	if not slung:
		hand(grip,false)
		if (shooting or loading) and view!=2: hand(p.wrists[1],false)
	if shooting:
		var tick=f-20
		if tick<3:
			for n in 7:
				var r=[12,17,8][tick] if n==0 else [6,9,4][tick]
				var tip=muzzle+Vector2i(d.rotated(n*TAU/7)*r)
				stroke(muzzle,tip,3,kit.core)
				stroke(muzzle,muzzle+(tip-muzzle)*2/3,1,WHITE)
			box(muzzle-Vector2i(2,2),5,5,Color.WHITE)
		if tick>0:
			var shell=grip+Vector2i(-4-tick*3,[-5,-14,-18,-16,-9,1][tick])
			box(shell,5,3,DARK)
			box(shell+Vector2i.ONE,3,1,GOLD)

# Front and profile landmarks are offsets from the existing head pivot.
# Paint before equipment so helmets and raised weapons still occlude eyes.
const SOCKETS=[
	[[-3,6],[6,5],[14,3]],
	[[-3,5],[5,4],[15,4]],
	[[-4,-3],[5,-4],[17,-3]],
	[[-2,1],[4,0],[10,1]]]
const EYES=["ffab26","ff6038","cdee3c","ff6d1f"]
const BROW=["b2b154","ac879d","9d7896","ffdfa0"]

func expression(kind,view,f,p):
	if view==2 or f>=40: return
	var rage=f in [35,36,37,38]
	var light=Color(EYES[kind])
	var bone=Color(BROW[kind])
	for j in ([2] if view==1 else [0,1]):
		var socket=SOCKETS[kind][j]
		var at=p.head+Vector2i(socket[0],socket[1])
		var signum=1 if j==1 else -1
		var corner=Vector2i(2*signum,-1)
		if kind==3:
			box(at-Vector2i(1,1),3,2,DARK)
			box(at-Vector2i(1,0),3,1,light)
			box(at,1,1,WHITE)
			continue
		stroke(at,at+corner,5,DARK)
		stroke(at-Vector2i(1,0),at+Vector2i(1,0),3,light.darkened(.48))
		stroke(at,at+corner,2,light)
		box(at-Vector2i.ONE,2,2,WHITE)
		if rage: box(at-Vector2i(1,2),2,4,WHITE)
		var lid=at+Vector2i(-signum,-2)
		stroke(lid,lid+corner,1,bone)
		stroke(at+Vector2i(signum,3),at+corner+Vector2i(signum,3),1,bone.darkened(.28))
	if kind==3: return
	if view==1:
		if rage: box(p.head+Vector2i([12,14,16][kind],[8,8,1][kind]),4,2,WHITE)
		return
	var mouth=p.head+Vector2i([2,1,1][kind],[11,10,2][kind])
	var w=[4,3,5][kind]
	box(mouth-Vector2i(w,1),w*2+1,4 if rage else 3,DARK)
	for j in range(-w+1,w,2):
		box(mouth+Vector2i(j,-1),1,2 if j%3 else 1,bone.lerp(WHITE,.66))
		if rage: box(mouth+Vector2i(j,2),1,1,WHITE)
	box(mouth-Vector2i(1,4),1,2,DARK)
	box(mouth+Vector2i(1,-4),1,2,DARK)
	if kind==0: box(mouth+Vector2i(3,2),1,3,Color("9bb543"))

func render(actor,view,f,gun,worn,supplies=0,style=[],job=0,close_up=false):
	var p=Field.pose(actor,view,f) if f>=Field.FIRST else P.pose(actor,view,f)
	canvas=body(actor,view,f,p,style,job)
	index=actor
	infected=actor>=12 and actor<16
	broad=actor in [14,15]
	if f<Field.FIRST: parts={"ink":colors[actor]}
	if close_up and infected: expression(actor-12,view,f,p)
	var kit=hardware(gun,worn,supplies)
	if not kit.boots.is_empty():
		for i in 2:
			stamp(kit.boots[i],p.feet[i],Vector2i(9,13),-64 if f in [45,46,47] else 0)
	if not kit.jacket.is_empty(): stamp(kit.jacket[view],p.rib,Vector2i(40,42),p.roll)
	if not kit.hat.is_empty(): stamp(kit.hat[view],p.head,Vector2i(40,21),p.pitch)
	if f>=Field.FIRST:
		if view!=2: arm(p,0,0)
		work.paint(self,p,view,f,wardrobe.dawn)
	elif f>=34 and f<40:
		melee(p,f,infected)
	elif not gun.is_empty() and f<40:
		firearm(kit,p,f,view)
	elif not gun.is_empty() and f<46:
		stamp(kit.gun,p.wrists[0],Vector2i(11,14),[25,39,55,41,9,0][f-40])
	return canvas

func player_index(a):
	var outfit=a.style[4]
	return wardrobe.dawn.CLASS[a.job] if outfit==6 else (outfit-7 if outfit>6 else 16)

func texture(a,group,view,f,close_up=false):
	if group=="life" and a.kind in [3,4]: return wildlife.texture(a,view,f)
	var human=group=="players"
	var style=a.style if human else []
	var job=a.job if human else 0
	var actor
	if human:
		actor=player_index(a)
	else:
		actor=15 if a.has("boss") else (12 if group=="mobs" else 9)+a.kind
	var supplies=int(a.kits>0)+2*int(a.reserve>0) if human else 0
	var detail=close_up and group=="mobs" and view!=2 and f<40
	var key=[actor,view,f,detail,style if actor==16 else [],job if actor==16 else 0,a.gun if human else a.kit,a.worn if human else [],supplies]
	if frames.has(key): return frames[key]
	var gun=a.gun if human else Salvage.item(a.kit,0)
	var worn=a.worn if human else Salvage.worn(a.kit)
	var image=render(actor,view,f,gun,worn,supplies,style,job,detail)
	if frames.size()>=LIMIT: frames.erase(frames.keys()[0])
	var tex=ImageTexture.create_from_image(image)
	frames[key.duplicate(true)]=tex
	return tex

func sheet(actor,gun,worn,supplies=0,style=[],job=0):
	var out=Image.create(P.WIDTH*P.X,P.HEIGHT*P.Y*3,false,Image.FORMAT_RGBA8)
	for view in 3:
		for f in 48:
			var cel=render(actor,view,f,gun,worn,supplies,style,job)
			out.blit_rect(cel,Rect2i(0,0,P.WIDTH,P.HEIGHT),P.rect(view,f).position)
	return out

func work_sheet(actor,worn,supplies=0,style=[],job=0):
	var out=Image.create(1024,P.HEIGHT*Field.LABELS.size()*3,false,Image.FORMAT_RGBA8)
	for view in 3:
		for f in Field.COUNT:
			var cel=render(actor,view,f+Field.FIRST,[],worn,supplies,style,job)
			out.blit_rect(cel,Rect2i(0,0,P.WIDTH,P.HEIGHT),Field.rect(view,f).position)
	return out
