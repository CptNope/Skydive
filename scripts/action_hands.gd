extends "res://scripts/motion_art.gd"
# First-person animation frames. All coordinates are relative to screen center,
# at a three-pixel scale. The gun itself is the survivor's actual forged item.
const Looks=preload("res://scripts/looks.gd")
const Gear=preload("res://scripts/gear.gd")
const WALK_X=[0,1,2,1,0,-1,-2,-1]
const WALK_Y=[0,2,3,1,0,2,3,1]
const RECOIL=[0,-3,-6,-4,-2,-1]
const LOAD_X=[3,7,10,14,15,11,7,2]
const LOAD_Y=[3,6,12,15,13,10,5,1]
const HAND_X=[-27,-11,4,9,4,-3,-11,-20]
const HAND_Y=[52,39,31,44,53,38,29,38]
const SWIPE=[[58,49,-16],[64,32,-51],[32,24,-112],[-12,22,-156],[-38,35,-195],[-44,51,-211]]
const Field=preload("res://scripts/fieldwork.gd")
var work=Field.new()
var tiles={}
var source
var item_key=[]

func mitt(at,sleeve,trim):
	var base=Vector2i(at.x-29,73)
	segment(base,at+Vector2i(-3,9),21,sleeve,sleeve.lightened(.3))
	stroke(at+Vector2i(-13,6),at+Vector2i(2,14),6,DARK)
	stroke(at+Vector2i(-13,6),at+Vector2i(2,14),3,trim)
	segment(at+Vector2i(-6,5),at,14,Color("60413c"),Color("bc7750"))
	for i in 4:
		var knuckle=at+Vector2i(i*3-5,-4+i%2)
		box(knuckle,3,6,DARK)
		box(knuckle,2,4,Color("b4744c"))
		box(knuckle,2,1,WHITE)

func frame(p,f,forge):
	var key=[p.gun,p.worn[0],p.style]
	if item_key!=key:
		tiles.clear()
		source=forge.first_person(p).get_image()
		item_key=key.duplicate(true)
	if tiles.has(f): return tiles[f]
	canvas=Image.create(192,120,false,Image.FORMAT_RGBA8)
	# P.PIVOT is the shared drawing origin. Recenter it within this larger cell.
	var center=Vector2i(96,60)-P.PIVOT
	var coat=Looks.dye(Looks.COAT[p.style[5]],1)
	var accent=Color(Gear.TINT[p.gun[2]])
	if f>=Field.FIRST:
		var pose=Field.pose(0,1,f)
		var grip=work.paint(self,pose,1,f,forge.dawn,true)
		mitt(grip,coat,accent)
	elif f>=34 and f<40:
		var k=SWIPE[f-34]
		var at=center+Vector2i(k[0],k[1])
		var d=Vector2.from_angle(deg_to_rad(k[2]))
		var n=Vector2(-d.y,d.x)
		var tip=at+Vector2i(d*65)
		if f in [36,37,38]:
			for i in 41:
				var v=Vector2.from_angle(deg_to_rad(k[2]+i*1.5))
				var point=center+Vector2i(4,58)+Vector2i(v*80)
				box(point,4,2,WHITE if i<23 else STEEL)
				box(point+Vector2i(v*5),3,1,accent)
		stroke(at,tip,12,DARK)
		stroke(at,tip,9,Color("718699"))
		stroke(at+Vector2i(n*3),tip+Vector2i(n*3),2,WHITE)
		stroke(at,tip,2,STEEL)
		var guard=at+Vector2i(d*12)
		stroke(guard-Vector2i(n*10),guard+Vector2i(n*10),7,DARK)
		stroke(guard-Vector2i(n*10),guard+Vector2i(n*10),4,GOLD)
		mitt(at,coat,accent)
	else:
		var gun=center+Vector2i(-7,1)
		var pitch=0
		if f<4: gun.y+=[0,1,2,1][f]
		elif f<20:
			var step=(f-4)%8
			gun+=Vector2i(WALK_X[step],WALK_Y[step])*(2 if f>=12 else 1)
			if f>=12:
				gun.y+=5
				pitch=WALK_X[step]*2
		elif f<26:
			gun+=Vector2i(-RECOIL[f-20]/2,RECOIL[f-20])
			pitch=-RECOIL[f-20]
		elif f<34:
			gun+=Vector2i(LOAD_X[f-26],LOAD_Y[f-26])
			pitch=LOAD_Y[f-26]
		else:
			gun+=Vector2i((f-40)*2,(f-40)*10)
			pitch=(f-40)*5
		# Fill the sleeve below the original weapon through the bottom edge.
		segment(gun+Vector2i(27,46),gun+Vector2i(9,80),20,coat,coat.lightened(.2))
		stamp(source,gun,Vector2i.ZERO,pitch)
		if f>=26 and f<34:
			var at=center+Vector2i(HAND_X[f-26],HAND_Y[f-26])
			var top=at-Vector2i(-6,18)
			stroke(at,top,13,DARK)
			stroke(at,top,10,Color("43485b"))
			stroke(at,top,3,STEEL)
			box(top-Vector2i(5,5),8,4,GOLD)
			box(top+Vector2i(-5,2),9,2,accent)
			mitt(at,coat,accent)
		if f>=20 and f<23:
			var h=clampi((34-forge.LENGTH[p.gun[0]])/2,0,8)
			var at=gun+Vector2i(15+h,6+h)
			for i in 8:
				var tip=at+Vector2i(Vector2.from_angle(i*TAU/8+f)*([11,16,7][f-20]-i%3*2))
				stroke(at,tip,4,accent)
				stroke(at,at+(tip-at)*2/3,2,WHITE)
	tiles[f]=ImageTexture.create_from_image(canvas)
	return tiles[f]
