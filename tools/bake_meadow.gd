extends SceneTree
# 16 exposures x 3 ground palettes x 3 botanical variants x 2 wind strengths.
# Blades grow in little fans. Tips flex while each root stays planted.
const Pixel=preload("res://scripts/first_pixels.gd")
const PALETTE=[
	["1e2523","394528","5a6b35","859342","c6c562","ffdc82"],
	["182329","253931","395940","5c8445","a2b751","e9df7c"],
	["302430","514036","805736","b38148","dbac5c","ffe699"]]
var pen=Pixel.new()
func tuft(kind,variant,storm,f):
	var colors=[]
	for c in PALETTE[kind]: colors.append(Color(c))
	var im=Image.create(96,48,false,Image.FORMAT_RGBA8)
	pen.begin(im,0,0)
	var wind=sin(TAU*f/16.)+.28*sin(TAU*f*2/16.+variant)
	var rng=RandomNumberGenerator.new()
	rng.seed=2006+kind*9+variant
	for j in 6:
		var x=12+13*j+rng.randi_range(-3,3)
		var y=37+j%2*4+rng.randi_range(-1,2)
		var high=rng.randi_range(10,19)+variant*3
		for i in 10:
			var base=x+rng.randi_range(-4,4)
			var h=rng.randi_range(high/2,high)+int(i==4)*7
			var dir=(i-4)*1.85
			var offset=wind*(.38 if storm else .16)*h
			var mid=roundi(base+dir*.34+offset*.27)
			var tip=roundi(base+dir+offset)
			var b=y-roundi(h*.68)
			var t=y-h+int(absf(dir)*.6+absf(offset)*.25)
			var tint=rng.randi_range(1,3)
			pen.poly([base-3,y,mid-1,b,tip,t,mid+2,b,base+2,y],colors[tint-1])
			pen.line(base-1,y-4,mid,b,colors[tint],2)
			pen.line(mid,b,tip,t,colors[tint+1])
			if i==4 and variant==1 and j%2==0:
				pen.line(tip,t,tip-1,t-5,colors[2],3)
				pen.line(tip-1,t-2,tip-2,t-6,colors[5],2)
			elif variant==2 and i==2 and j%2:
				pen.disc(tip,t,2,Color("ad572d"))
				pen.bar(tip-2,t-2,4,2,Color("ffb438"))
				pen.bar(tip-1,t-2,2,1,Color("fff0af"))
	return im

func _initialize():
	var atlas=Image.create(96*16,48*18,false,Image.FORMAT_RGBA8)
	for row in 18:
		for frame in 16:
			var im=tuft(row%3,row%9/3,row>=9,frame)
			atlas.blit_rect(im,Rect2i(0,0,96,48),Vector2i(frame*96,row*48))
	quit(atlas.save_png("res://art/weather/meadow.png"))
