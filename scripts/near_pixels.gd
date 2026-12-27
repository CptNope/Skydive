extends "res://scripts/first_pixels.gd"
# Native doubled-resolution animation grid. Shared botanical and character
# pigments run from violet shadows to a warm sunset edge.
const CELL=Vector2i(256,224)
const BASE=Vector2i(128,164)
const PAW=Vector2i(128,188)
const JADE=[Color("151a2a"),Color("18333d"),Color("215355"),Color("308578"),Color("66b796"),Color("c8de9b"),SUN]
const MOSS=[Color("202032"),Color("394337"),Color("68773f"),Color("9cab53"),Color("cdd66a"),Color("f5e79b"),SUN]
const CRIMSON=[Color("25132a"),Color("501c35"),Color("872335"),Color("c43533"),Color("ec5840"),Color("ff9d52"),SUN]
const VIOLET=[Color("201629"),Color("432741"),Color("724669"),Color("a66478"),Color("da9190"),Color("ffd1a2"),SUN]
const BONE=[Color("281f34"),Color("59404b"),Color("94705f"),Color("d7a983"),Color("ffe1a6"),Color("fff6d5"),SUN]
const CYAN=Color("62f6f0")
const EMBER=Color("ff5625")
const LIME=Color("c0ff38")
const FROST=[INK,Color("1b2d47"),Color("2a4a71"),Color("356b96"),Color("659ec7"),Color("92dcdf"),SUN]
var view=0
var side=false
var back=false
var phase=0
var dead=false

func set_view(a,f):
	view=a
	side=a==1
	back=a==2
	phase=f%8
	dead=false
	begin(Image.create(CELL.x,CELL.y,false,Image.FORMAT_RGBA8),0,0)

func oval(x,y,w,h,col):
	for i in range(-h,h+1):
		var r=roundi(w*sqrt(1.-i*i/((h+.35)*(h+.35))))
		bar(x-r,y+i,2*r+1,1,col)

func path(points,c,w=1):
	for j in range(2,points.size(),2):
		line(points[j-2],points[j-1],points[j],points[j+1],c,w)

func thread(points,pal,w):
	path(points,INK,w+2)
	path(points,pal[2],w)
	origin-=Vector2i.ONE
	path(points,pal[4],maxi(1,w/3))
	origin+=Vector2i.ONE

func bevel(x,y,w,h,pal):
	bar(x+2,y,w-4,h,INK)
	bar(x,y+2,w,h-4,INK)
	bar(x+2,y+2,w-4,h-4,pal[1])
	bar(x+2,y+2,w-5,h-6,pal[3])
	bar(x+2,y+2,w-6,2,pal[5])
	bar(x+2,y+4,2,h-8,pal[4])
	if h>9: bar(x+w-5,y+5,2,h-9,pal[2])

func stroke_joint(a,b,w,pal,far=false):
	var q=Vector2i(-maxi(1,w/4),-1)
	line(a.x,a.y,b.x,b.y,INK,w+3)
	line(a.x,a.y,b.x,b.y,pal[1],w)
	line(a.x-1,a.y-1,b.x-1,b.y-1,pal[2 if far else 3],w-3)
	line(a.x+q.x,a.y-2,b.x+q.x,b.y-2,pal[3 if far else 4],maxi(1,w/5))

func stamp_part(img,at,pivot,deg):
	if deg==0:
		image.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),origin+at-pivot)
		return
	var rad=deg_to_rad(deg)
	var u=Vector2(cos(rad),sin(rad))
	var v=Vector2(-u.y,u.x)
	var here=origin+at
	var region=Rect2(Vector2.ZERO,Vector2.ZERO)
	for c in [Vector2i.ZERO,Vector2i(img.get_width(),0),img.get_size(),Vector2i(0,img.get_height())]:
		var d=c-pivot
		region=region.expand(u*d.x+v*d.y)
	for y in range(floori(region.position.y),ceili(region.end.y)):
		if here.y+y<0 or here.y+y>=image.get_height(): continue
		for x in range(floori(region.position.x),ceili(region.end.x)):
			if here.x+x<0 or here.x+x>=image.get_width(): continue
			var delta=Vector2(x+.5,y+.5)
			var p=Vector2i(floori(delta.dot(u)),floori(delta.dot(v)))+pivot
			if p.x>=0 and p.y>=0 and p.x<img.get_width() and p.y<img.get_height():
				var color=img.get_pixelv(p)
				if color.a>.5: image.set_pixelv(here+Vector2i(x,y),color)

func antler(s,root_x,root_y,scale,lit=false):
	var home=origin
	origin+=Vector2i(root_x,root_y)
	var wood=HIDE if not lit else VIOLET
	for branch in [[0,0,9,-10,21,-13,32,-21,34,-30],[10,-10,12,-18,9,-24],[20,-13,25,-26,22,-33],[29,-19,40,-20,45,-26],[35,-25,41,-33]]:
		for i in range(2,branch.size(),2):
			var x=roundi(scale*s*branch[i-2])
			var y=roundi(scale*branch[i-1])
			var u=roundi(scale*s*branch[i])
			var v=roundi(scale*branch[i+1])
			var w=clampi(7-i/2-int(branch.size()<9)*2,2,6)
			line(x,y,u,v,INK,w+2)
			line(x,y,u,v,wood[2],w)
			line(x,y-1,u,v,GOLD if lit else BONE[3],maxi(1,w/3))
			if i==branch.size()-2: bar(u-1,v-1,2,3,SUN)
			if lit and i==2: line(x,y,x+(u-x)/2,y+(v-y)/2,EMBER,2)
	origin=home
