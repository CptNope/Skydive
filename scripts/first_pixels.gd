extends RefCounted
# First-person art uses a 320 x 180 pixel grid. The local origin is the
# muzzle, or the knuckles when painting a separate hand.
const Gear=preload("res://scripts/gear.gd")
const Looks=preload("res://scripts/looks.gd")
const Forge=preload("res://scripts/forge.gd")
const INK=Color("100f20")
const NIGHT=Color("201f34")
const BLUE=Color("34354d")
const IRON=Color("49516b")
const LIT=Color("788da1")
const ICE=Color("bbd4d7")
const SUN=Color("fff2c2")
const GOLD=Color("f7b251")
const RUST=Color("b85e34")
const STEEL=[INK,NIGHT,BLUE,IRON,LIT,ICE,SUN]
const BRASS=[Color("301d2d"),Color("633339"),Color("974531"),Color("cc7032"),GOLD,Color("ffda7a"),SUN]
const HIDE=[Color("261a2a"),Color("432734"),Color("6f3c34"),Color("a65b39"),Color("de8950"),Color("ffc27d"),SUN]
var image:Image
var origin:Vector2i
var paint=[]
var charge:Color
var rank:Color
var gun=[]
var armor=[]
var cloth=[]
var skin=[]
var trim:Color

func ramp(c):
	return [INK.lerp(c,.14),INK.lerp(c,.32),INK.lerp(c,.56),c,c.lerp(SUN,.35),c.lerp(SUN,.68),SUN]

func equip(p):
	gun=p.gun
	armor=p.worn[0]
	paint=ramp(Color(Gear.MAKERS[gun[1]][4]))
	charge=Color(Gear.TINT[gun[2]])
	rank=Color(Gear.COLORS[gun[4]])
	trim=Looks.dye(Looks.TRIM[p.style[7]],3)
	cloth.clear()
	skin.clear()
	for i in 4:
		cloth.append(Looks.dye(Looks.COAT[p.style[5]],i))
		skin.append(Looks.dye(Looks.SKIN[p.style[0]],i))

func begin(img,x,y):
	image=img
	origin=Vector2i(x,y)

func bar(x,y,w,h,c):
	var area=Rect2i(origin.x+x,origin.y+y,w,h).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	if area.has_area(): image.fill_rect(area,c)

func line(x,y,u,v,c,w=1):
	var n=maxi(absi(u-x),absi(v-y))
	for i in n+1:
		bar(x+roundi((u-x)*i/float(maxi(n,1)))-w/2,y+roundi((v-y)*i/float(maxi(n,1)))-w/2,w,w,c)

# Scan at pixel centers so adjacent facets meet on the same staircase.
func poly(coords,c):
	var lo=999
	var hi=-999
	for j in range(1,coords.size(),2):
		lo=mini(lo,coords[j])
		hi=maxi(hi,coords[j])
	for y in range(maxi(lo,-origin.y),mini(hi,image.get_height()-origin.y)):
		var cuts=[]
		var k=coords.size()-2
		for j in range(0,coords.size(),2):
			var a=coords[j+1]
			var b=coords[k+1]
			if (a<=y)!=(b<=y):
				cuts.append(roundi(coords[j]+(coords[k]-coords[j])*(y+.5-a)/(b-a)))
			k=j
		cuts.sort()
		for j in range(1,cuts.size(),2): bar(cuts[j-1],y,cuts[j]-cuts[j-1],1,c)

func disc(x,y,r,c):
	for i in range(-r,r+1):
		var dx=floori(sqrt((r+.35)*(r+.35)-i*i))
		bar(x-dx,y+i,2*dx+1,1,c)

func stud(x,y):
	bar(x-2,y-1,5,3,INK)
	bar(x-1,y-2,3,5,INK)
	bar(x-1,y-1,3,3,IRON)
	bar(x-1,y-1,2,1,ICE)
	bar(x,y,1,1,NIGHT)

# Leather palm, fingerless grip, articulated thumb and a canvas gauntlet.
# The arm trails out of frame even at the highest point of the recoil.
func glove(x,y,grab=false):
	var home=origin
	origin+=Vector2i(x,y)
	poly([-9,6,10,13,7,29,-45,133,-116,133,-106,99,-35,32],INK)
	poly([-8,10,7,19,0,34,-60,126,-110,116,-35,36],cloth[0])
	poly([-12,14,3,25,-25,57,-13,39,-42,62,-89,116,-109,108,-40,41],cloth[1])
	poly([-17,20,-6,25,-27,37,-44,56,-35,40,-78,91,-99,106,-50,52],cloth[2])
	line(-24,27,-68,73,cloth[3],3)
	line(-27,41,-60,80,cloth[0],3)
	line(-34,39,-54,60,cloth[3])
	poly([-18,3,-9,-4,8,-4,15,5,14,15,4,25,-18,20,-22,13],INK)
	poly([-17,5,-9,-2,7,-2,12,4,10,17,0,22,-17,16,-20,12],HIDE[1])
	poly([-19,10,-10,0,0,1,-5,12,-16,15],HIDE[2])
	for j in 3:
		var a=8-j*5
		var b=4+j*4
		bar(a-1,b-1,8,7,INK)
		bar(a,b,6,4,HIDE[2])
		bar(a,b,5,1,HIDE[4])
		bar(a+1,b+1,3,2,HIDE[3])
	var leather=STEEL if armor.is_empty() else ramp(Color(Gear.MAKERS[armor[1]][4]))
	var piping=trim if armor.is_empty() else Color(Gear.COLORS[armor[4]])
	var lamp=trim if armor.is_empty() else Color(Gear.TINT[armor[2]])
	poly([-19,10,-6,15,6,22,6,28,-4,39,-23,28,-34,25],INK)
	poly([-19,12,-5,18,4,24,3,28,-5,36,-22,26,-31,24],leather[1])
	poly([-19,13,-9,17,-3,21,-12,31,-30,23],leather[3])
	line(-19,13,-10,17,leather[5])
	line(-29,23,-12,30,piping,2)
	line(-26,20,-13,26,leather[1],2)
	line(-5,22,2,26,leather[3],2)
	stud(-4,28)
	var count=2 if armor.is_empty() else 2+armor[3]%4
	for i in count:
		var a=-20+2*i
		var b=15+i
		bar(a,b,2,4,INK)
		bar(a,b,1,3,lamp)
	if not armor.is_empty():
		for j in armor[0]-7:
			line(-33-j*3,27+j*3,-21-j*3,32+j*3,leather[0],3)
			line(-33-j*3,26+j*3,-21-j*3,31+j*3,leather[4])
	if grab:
		for i in 4:
			var a=-8+5*i
			var b=-7+absi(i-1)
			bar(a-1,b-1,6,11,INK)
			bar(a,b,4,9,HIDE[2])
			bar(a,b,4,4,skin[1])
			bar(a,b,3,2,skin[2])
			bar(a,b+5,4,1,HIDE[4])
	poly([-19,9,-17,1,-10,-5,-8,-10,-2,-12,4,-9,4,-4,-1,2,-6,6,-9,12],INK)
	poly([-17,8,-16,2,-9,-4,-3,0,-10,10],HIDE[3])
	poly([-17,8,-11,0,-5,1,-9,10,-15,10],HIDE[2])
	line(-16,3,-11,-2,HIDE[5])
	line(-11,-3,-6,1,HIDE[1],2)
	poly([-9,-5,-7,-9,-2,-11,3,-8,2,-4,-2,0],skin[0])
	poly([-9,-5,-6,-9,-2,-10,2,-8,0,-5,-4,-2],skin[1])
	line(-7,-7,-3,-9,skin[3],2)
	bar(-3,-8,4,3,skin[2])
	bar(-2,-8,2,1,skin[3])
	line(-16,10,-11,12,HIDE[4])
	origin=home
