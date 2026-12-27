extends RefCounted
# Build a single GPU texture per appearance. Each row has front, right and back.
# Left is the mirrored right cel. Both CanvasItem and Sprite3D use this layout.
const Salvage=preload("res://scripts/salvage.gd")
const Cels=preload("res://scripts/cels.gd")
const Looks=preload("res://scripts/looks.gd")
const Gear=preload("res://scripts/gear.gd")
const Forge=preload("res://scripts/forge.gd")
var forge=Forge.new()
var dawn=forge.dawn
var detail=Forge.new()

func _init():
	detail.zoom=2
	detail.dawn=dawn

const CELL=40
const LIMIT=80
var sheet: Image
var cache={}
var actor_sheets={}
var boss_frames=[]
var bags=[]
var dye_ids={}

func bag_sprite(tier):
	var icon=Image.create(24,23,false,Image.FORMAT_RGBA8)
	var c=Color(Gear.COLORS[tier])
	var bag=dawn.sized("loot",9,20,16,4)
	icon.blit_rect(bag,Rect2i(0,0,20,16),Vector2i(2,7))
	icon.fill_rect(Rect2i(4,14,16,2),c)
	for i in tier+1: icon.set_pixel(11-tier+i*2,20,c)
	for j in 4:
		icon.fill_rect(Rect2i(8+j,1+j,8-2*j,1),c)
	icon.fill_rect(Rect2i(10,1,4,1),Color.WHITE)
	return ImageTexture.create_from_image(icon)

func setup():
	for tier in 5: bags.append(bag_sprite(tier))
	sheet=load("res://art/survivors.png").get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	for i in Cels.DYES.size():
		dye_ids[Color(Cels.DYES[i]).to_rgba32()]=i

static func facing(aim):
	if absf(aim.x)>absf(aim.y): return 1
	return 2 if aim.y<0 else 0

static func pose(clock,moving,offset=0):
	if moving: return 3+posmod(int(clock*9)+offset,4)
	if posmod(int(clock*12)+offset*7,47)==43: return 2
	return posmod(int(clock*1.8)+offset,2)

static func region(angle,row,atlas=null):
	var size=CELL if atlas==null else atlas.get_width()/3
	return Rect2(angle*size,row*size,size,size)

func paint(canvas,part,view=-1):
	var xy=Cels.ORIGIN[part]
	var dx=maxi(0,view)*CELL
	canvas.blend_rect(sheet,Rect2i(xy[0]+dx,xy[1],120 if view<0 else CELL,40),Vector2i(dx,0))

func tint(image:Image,inks:Array):
	var bytes=image.get_data()
	for k in range(0,bytes.size(),4):
		if bytes[k+3]==0: continue
		var key=(bytes[k]<<24)|(bytes[k+1]<<16)|(bytes[k+2]<<8)|255
		var n=dye_ids.get(key,-1)
		if n>=0:
			var col=inks[n]
			bytes[k]=col.r8
			bytes[k+1]=col.g8
			bytes[k+2]=col.b8
	image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,bytes)

func compose(style,hat,infection=-1,gun=[],worn=Gear.EMPTY,resources=0,zoom=1):
	if style[4]>=6 and infection<0:
		var index=dawn.CLASS[clampi(hat,0,7)] if style[4]==6 else style[4]-7
		return dawn.compose(index,detail if zoom==2 else forge,gun,worn,resources)
	var inks=[]
	for ramp in [Looks.SKIN[style[0]],Looks.HAIR[style[2]],Looks.COAT[style[5]],Looks.TRIM[style[7]],Looks.PACK[style[8]%3]]:
		for hex in ramp.split(" "): inks.append(Color(hex))
	var top=Image.create(120,40,false,Image.FORMAT_RGBA8)
	var pack="pack"+str(style[8])
	if infection<0:
		if style[1]==6: paint(top,"ponytail",1)
		if style[8]>0 and worn[2].is_empty(): paint(top,pack,1)
	paint(top,"coat"+str(style[4]))
	if infection>=0:
		paint(top,"dead"+str(infection))
	else:
		paint(top,"face")
		paint(top,"eyes0")
		paint(top,"hair"+str(style[1]))
		if hat>=0 and worn[1].is_empty(): paint(top,"hat"+str(hat))
		paint(top,"trim"+str(style[6]))
		if style[8]>0 and worn[2].is_empty(): paint(top,pack,2)
		if style[1]==6: paint(top,"ponytail",2)
	tint(top,inks)
	var closed=top.duplicate()
	if infection<0 and style[6]!=2 and hat!=3:
		for x in [16,22,64]:
			# Preserve hair, mask and visor pixels around the eyelids.
			for y in range(14,17):
				for j in range(x,x+2):
					if closed.get_pixel(j,y) in [Color("141326"),Color("fff2cc")]:
						closed.set_pixel(j,y,inks[2])
		paint(closed,"eyes1")
	var arms=Image.create(120,120,false,Image.FORMAT_RGBA8)
	if infection<0:
		for i in 3:
			var origin=Cels.ORIGIN["sleeves"+str(i)]
			arms.blit_rect(sheet,Rect2i(origin[0],origin[1],120,40),Vector2i(0,i*40))
		tint(arms,inks)
	var layers=forge.overlays(worn,gun,resources) if infection<0 else []
	var atlas=Image.create(120,320,false,Image.FORMAT_RGBA8)
	for row in 8:
		var frame=Image.create(120,40,false,Image.FORMAT_RGBA8)
		var bob=[0,1,0,0,1,0,1,0][row]
		paint(frame,"stride"+str(clampi(row-2,0,4) if row<7 else 0))
		frame.blend_rect(closed if row in [2,7] else top,Rect2i(0,0,120,38),Vector2i(0,bob))
		var arm=[0,0,0,1,0,2,0,0][row]
		frame.blend_rect(arms,Rect2i(0,arm*40,120,38),Vector2i(0,bob))
		for angle in 3:
			var cel=frame.get_region(Rect2i(angle*40,0,40,40))
			if infection<0: forge.dress(cel,layers[angle],worn,angle,row,bob,gun)
			if row==7:
				cel.rotate_90(CLOCKWISE)
				cel.fill_rect(Rect2i(0,38,40,2),Color.TRANSPARENT)
			atlas.blit_rect(cel,Rect2i(0,0,40,40),Vector2i(angle*40,row*40))
	return atlas

func fetch(style,job,infection=-1,gun=[],worn=Gear.EMPTY,resources=0,zoom=1):
	var hat=job if style[3]==0 or style[4]==6 else style[3]-2
	var key=[style,hat,infection,gun,worn,resources,zoom]
	if not cache.has(key):
		if cache.size()>=LIMIT: cache.erase(cache.keys()[0])
		# Copy before insertion. The host can mutate the player arrays in place.
		cache[key.duplicate(true)]=ImageTexture.create_from_image(compose(style,hat,infection,gun,worn,resources,zoom))
	return cache[key]

func player(p,equipped=false,preview=[],close_up=false):
	var g=p.gun
	var worn=p.worn
	if not preview.is_empty():
		var s=Gear.slot(preview)
		if s==0: g=preview
		else:
			worn=worn.duplicate()
			worn[s-1]=preview
	var supplies=int(p.kits>0)+2*int(p.reserve>0)
	return fetch(p.style,p.job,-1,g if equipped else [],worn,supplies,2 if close_up and p.style[4]>=6 else 1)

# Cache equipped world actors separately from Armory previews.
func resident(kind,id,infected,kit=PackedByteArray(),boss=false,close_up=false):
	var key=Vector3i(kind,posmod(id,12),int(infected))
	var record=[key,kit,boss,close_up]
	if actor_sheets.has(record): return actor_sheets[record]
	var gun=[] if kit.is_empty() else Salvage.item(kit,0)
	var worn=Gear.EMPTY if kit.is_empty() else Salvage.worn(kit)
	var index=15 if boss else (12 if infected else 9)+kind
	var atlas=dawn.compose(index,detail if close_up else forge,gun,worn,0,posmod(id,4))
	if actor_sheets.size()>=128: actor_sheets.erase(actor_sheets.keys()[0])
	actor_sheets[record]=ImageTexture.create_from_image(atlas)
	return actor_sheets[record]
