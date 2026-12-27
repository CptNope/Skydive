extends RefCounted
# The same three view bands serve CanvasItem and Sprite3D.
const PIVOT=Vector2i(64,94)
const LABELS=["idle","forage","walk","flee","alert","rush","hurt","fall"]
const FPS=[5,6,9,14,18,15,24,11]
const SHEETS=[preload("res://art/motion/stag.png"),preload("res://art/motion/boar.png")]
var cells={}

static func frame(a,now,id):
	if a.hp<=0: return 56+clampi(int((now-a.down_at)*11.),0,7)
	var hit=now-a.get("hit_at",-1.)
	if hit>=0 and hit<.33: return 48+int(hit*24.)
	var alarm=now-a.get("alert_at",-1.)
	var gait=a.get("gait",0)
	if alarm>=0 and alarm<.32: return 32+mini(7,int(alarm*25.))
	if gait==3 or (a.kind==3 and gait==2 and alarm<.85):
		return 40+posmod(int((alarm-.32)*15.),8)
	if gait>0: return (24 if gait==2 else 16)+posmod(int(now*(14 if gait==2 else 9))+id,8)
	var rest=posmod(int(now*6.)+id*7,32)
	return rest if rest<16 else (rest-16)%8+8

func texture(a,view,f):
	var key=Vector3i(a.kind,view,f)
	if not cells.has(key):
		var tile=AtlasTexture.new()
		tile.atlas=SHEETS[a.kind-3]
		tile.region=Rect2(f%8*128,(view*8+f/8)*112,128,112)
		tile.filter_clip=true
		cells[key]=tile
	return cells[key]
