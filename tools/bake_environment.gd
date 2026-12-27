extends SceneTree
# Offline pixel animation. Bake once, then sample the same strips in every view.
const B=preload("res://scripts/breaks.gd")
const Ink=preload("res://scripts/motion_art.gd")
const Dawn=preload("res://scripts/dawn.gd")
const ROOT="res://art/weather/"
const GREEN=[
	["1d2b2d","384e32","647c36","92a747","e7ce68"],
	["10262d","1b3d34","336343","609459","b1ce64"],
	["39272d","634634","92582f","c38031","ffd96a"]]
var art={}
var pen=Ink.new()
var rng=RandomNumberGenerator.new()
var failed=false
var count=0

func blank(w,h):
	pen.canvas=Image.create(w,h,false,Image.FORMAT_RGBA8)
	pen.origin=Vector2i.ZERO

func dot(x,y,c,w=1,h=1):
	if w>0 and h>0: pen.box(Vector2i(roundi(x),roundi(y)),w,h,c)

func source(key):
	var im=art[key].get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im

func save_strip(name,rows,steps,size,draw):
	var image=Image.create(size.x*steps,size.y*rows,false,Image.FORMAT_RGBA8)
	for j in rows:
		for i in steps:
			blank(size.x,size.y)
			draw.call(j,i)
			var box=pen.canvas.get_used_rect()
			if not box.has_area():
				push_error("Empty %s / %d / %d"%[name,j,i])
				failed=true
			image.blit_rect(pen.canvas,Rect2i(Vector2i.ZERO,size),Vector2i(i,j)*size)
			count+=1
	if image.save_png(ROOT+name+".png")!=OK: failed=true
	print(name," ",image.get_size())

# Bend each bough about its fork. Outer needles trail the trunk by a few ticks.
func pine(row,i):
	var k=row%3
	var t=TAU*i/16.
	var strong=row>=3
	var sway=(sin(t)+.27*sin(2*t+.3))*(5.7 if strong else 2.6)
	var im=source("fir%d"%k)
	var h=im.get_height()
	var w=im.get_width()
	var top=86-h
	for y in h:
		var u=clampf(1.-float(y)/(h-13),0.,1.)
		var spine=sway*pow(u,1.55)
		for x in w:
			var color=im.get_pixel(x,y)
			if color.a<.25: continue
			var side=(x-w*.5)/(w*.5)
			var tip=absf(side)*smoothstep(0.,.17,u)
			var lag=t-y*.066+side*.7
			var wave=sin(lag*2.)+.48*sin(t+side*2.)
			var shift=spine+tip*wave*(2.7 if strong else 1.25)
			var dy=side*sway*u*.51+tip*sin(lag)*(2. if strong else 1.)
			var px=x+(80-w)/2+roundi(shift)
			var py=y+top+roundi(dy)
			if color.v>.38: color=color.lightened(.065*tip*maxf(0.,wave))
			dot(px,py,color)
			if x>0 and im.get_pixel(x-1,y).a>.5 and shift>0: dot(px-1,py,color)
			if dy<0 and y+1<h and im.get_pixel(x,y+1).a>.5: dot(px,py+1,color)
	if strong:
		for j in 4:
			var f=posmod(i+j*4,16)
			var x=21+(j*13)%29+f*2
			var y=20+j*9+f*2+sin(t+j)*3
			dot(x,y,Color(["c6b539","9abdbc","ffab40"][k]),2,1)

func meadow(row,i):
	var k=row%3
	var variety=(row/3)%3
	var t=TAU*i/16.
	var gust=1. if row<9 else 2.15
	var c=GREEN[k].map(func(hex):return Color(hex).darkened(.14))
	rng.seed=150+k*521+17*variety
	for j in [19,16,24][variety]:
		var x=rng.randi_range(6,24)
		var y=rng.randi_range(13,17)
		var h=rng.randi_range(4,11) if j>3 else 13
		h-=variety*2
		var outward=rng.randf_range(-4.,4.)+.32*(x-15)
		var phase=t-.14*x+.07*y+.07*j
		var air=gust*(sin(phase)*2.1+sin(phase*2.)*.65+1.15)
		var a=rng.randi_range(1,2)
		var end=Vector2i.ZERO
		for step in h:
			var f=float(step)/h
			var dx=f*outward+f*f*air*h/10.
			var at=Vector2i(x+roundi(dx),y-step+roundi(absf(dx)*f*.23))
			if step>0 and absi(at.x-end.x)>1: pen.stroke(end,at,1,c[a])
			var w=2 if step<h/2 else 1
			pen.box(at+Vector2i(1,1),w,1,c[0])
			pen.box(at,w,1,c[a+int(f>.47)])
			end=at
		if j<3-variety and variety!=1:
			pen.box(end-Vector2i(0,1),2,2,c[4])
			pen.box(end-Vector2i(0,2),1,1,Color("fff0af") if k!=1 and variety==0 else c[3])

# Periodic wave fields share phase on all edges of neighboring pond tiles.
func pool(row,i):
	var t=TAU*i/16.
	var rain=row==1
	var colors=["10213a","123555","12506b","116377","218795","3dadae","79ded0","d0ffe1"].map(func(hex):return Color(hex))
	for y in 64:
		for x in 64:
			var u=x*TAU/64.
			var v=y*TAU/64.
			var a=sin(2.*u+v-t+.44*sin(6.*v-t))
			var b=sin(u-5.*v-t+.62*cos(3.*u-t))
			var c=sin(3.*v+u+.6*cos(u+v-t))
			var p=absf(a+b*.74+c*.39)
			var depth=2.6+a*.48+b*.42+c*.72+.38*sin(3.*u-8.*v-2.*t)
			var light=clampi(roundi(depth)+int(p<.22)+int(p<.12)+int(p<.057)*2,1,6)
			dot(x,y,colors[light].darkened(.19) if rain else colors[light])
	for j in 13:
		var phase=(i+3*j)%16
		var x=posmod(4*i+j*11,64)
		var y=posmod(4+j*13+roundi(1.4*sin(t+j)),64)
		var length=4-absi(phase-8)/2
		for d in length: dot((x+d)%64,y,colors[7 if phase in [7,8,9] else 5])
		if phase==8:
			dot(x,y-1,Color("fff8c0"))
			dot(x,y+1,colors[7])
	if rain:
		for j in 12:
			var age=(i+j*2)%8
			var x=(7+17*j+((i+2*j)/8%2)*8)%64
			var y=(3+j*10+((i+2*j)/8%2)*9)%64
			for n in 25:
				var d=Vector2.from_angle(n*TAU/25.)*Vector2(1,.53)*(age+1)
				if n%4!=0: dot(posmod(x+roundi(d.x),64),posmod(y+roundi(d.y),64),colors[7-age/2])

func blaze(row,i):
	var t=i*TAU/16.
	var gust=row==1
	var col=["9f2433","ed3722","ff7723","ffba27","ffea68","fff7ce"].map(func(hex):return Color(hex))
	# Stationary stone ring and logs with a moving bed of coals.
	var fire=source("fire")
	pen.canvas.blit_rect(fire,Rect2i(0,22,32,10),Vector2i(8,49))
	for j in 11:
		dot(14+j*2,51+sin(j)*2,col[1+posmod(i+j*3,4)],2,2)
	for j in 4:
		var f=posmod(i+4*j,16)
		var x=22+f*(1. if gust else .48)+3.*sin(t+j+f*.22)
		var y=29-f*1.8
		var n=3+f/3
		for level in n:
			var half=maxi(1,roundi(sin((level+.55)*PI/n)*n*.58))
			dot(x-half+sin(j+level*.4),y+level,Color(.47,.41,.49,.45-f*.025),half*2)
		dot(x-n/2,y+1,Color(.72,.66,.59,.32-f*.017),n-1,2)
	for j in [0,4,1,3,2]:
		var phase=t+j*2.4
		var h=roundi(17.+6.*sin(phase)+4.*cos(phase*3.)+(7. if j==2 else 0.))
		var root=16+j*4
		for y in h:
			var f=float(y)/h
			var dx=sin(phase*2.-y*.3)*f*3.+(24-root)*f*.6+f*f*(9 if gust else 2)
			var x=root+roundi(dx)
			var r=maxi(0,roundi((1.-f)*5.+sin(f*5.+phase)*.9))
			var tier=1 if j in [0,4] else 2
			dot(x-r-1,50-y,col[0],r*2+3)
			dot(x-r,50-y,col[tier],r*2+1)
			if r>=1: dot(x-r+1,50-y,col[tier+1],r*2-1)
			if r>=2: dot(x-r+2,50-y,col[tier+2],r*2-3)
			if r>=3: dot(x-r+3,50-y,col[5],r*2-5)
	for j in 8:
		var f=posmod(i+j*5,16)
		var x=16+j*2+sin(t+j)*3+f*(.79 if gust else .25)
		dot(x,42-f*2,col[4-f/5],1,2)

func plant(row,i):
	var k=row/12
	var stage=row%12
	var t=TAU*i/8.
	var sway=sin(t)*1.7+.55*sin(t*2.)
	var im=source("plot%d%d"%[k,0 if stage<4 else (1 if stage<8 else 2)])
	var h=[5,7,9,11,13,15,17,19,21,23,25,28][stage]
	var w=[13,15,17,20,21,23,25,26,26,28,29,30][stage]
	im=im.get_region(im.get_used_rect())
	im.resize(w,h,Image.INTERPOLATE_NEAREST)
	for y in h:
		var along=1.-float(y)/h
		var dx=roundi(sway*along*along*(.5+h/24.))
		for x in w:
			var c=im.get_pixel(x,y)
			if c.a<.4: continue
			if stage in [8,9,10] and ((k==1 and c.r>c.g and c.b>c.g) or (k==0 and c.r>c.g*.94)):
				c=c.lerp(Color("89a42e"),(11-stage)*.25)
			dot(20-w/2+x+dx,32-h+y,c)
	if stage==11:
		for j in 2:
			var f=(i+j*4)%8
			var x=9+j*21+roundi(sin(t+j)*3)
			var y=13+3*j-f
			dot(x,y,Color("fff9bc"))
			if f in [3,4]:
				dot(x-1,y,Color("ffe689"),3)
				dot(x,y-1,Color("fffddd"),1,3)

# A north/east/south/west mask removes banks where the channel continues.
func shore(row,i):
	var mask=row+1
	var colors=["193849","21495a","4a3834","775339","a87b49","485631","71853a","94a849"].map(func(hex):return Color(hex))
	for side in 4:
		if not mask&(1<<side): continue
		for x in 32:
			var edge=roundi(2.6+sin(x*.37+side)*.9+cos(x*.91)*.65)
			edge+=maxi(0,3-mini(x,31-x))/2
			for y in edge+3:
				var px=[x,31-y,31-x,y][side]
				var py=[y,x,31-y,31-x][side]
				var n=posmod(hash(Vector2i(px/2,py/2)),5)
				var color=colors[5+n%3] if y==0 else colors[2+n%3]
				if y==edge: color=colors[2]
				if y==edge+1: color=colors[n%2]
				if y==edge+2:
					if posmod(x+side*7+i*2,8)>2: continue
					color=Color("84e5cb")
				dot(px,py,color)
			if posmod(x+side*3,15)==5:
				var px=[x,31-edge,31-x,edge][side]
				var py=[edge,x,31-edge,31-x][side]
				dot(px-1,py-1,Color("252936"),3,3)
				dot(px-1,py-1,Color("897765"),3,2)
				dot(px,py-1,Color("d5ac70"),2)

var chunks=[]
var bits=[]
var material
var tall=false
var anchor
var kind
const DUST={
	"pine":["654130","b37634","f2ac57","fad982"],
	"wood":["5d3432","974434","ca7838","f9b862"],
	"stone":["454052","75687a","afa1a1","e0cfb7"],
	"earth":["4b3232","80513a","b77342","ddaa64"],
	"metal":["474055","8f8591","ff9433","ffe6a2"],
	"leaf":["315037","628632","acc540","ffe676"],
	"water":["123852","218395","8febe0","d7ffff"],
	"flame":["701f2d","ed461c","ffac21","fff2a5"]}

func fragment_source(key):
	if key=="soil":
		var patch=source("tile2").get_region(Rect2i(6,4,28,20))
		patch.adjust_bcs(1.4,1.1,1.)
		return patch
	var im=source(key)
	if key in ["build0","build1","build7"]: im.resize(32,43,Image.INTERPOLATE_NEAREST)
	return im

# Jittered Voronoi cells retain the source pixels, including faction trim.
func crack(key):
	kind=key
	chunks.clear()
	bits.clear()
	material="wood"
	if key.begins_with("fir"): material="pine"
	elif key.begins_with("plot"): material="leaf"
	elif key=="rock" or key=="build1" or (key.begins_with("camp") and key.ends_with("3")): material="stone"
	elif key in ["build7","build8","soil"]: material="earth"
	elif key=="build6": material="water"
	elif key=="build4": material="flame"
	elif key in ["radio","sentry"] or key.begins_with("loot"): material="metal"
	rng.seed=key.hash()
	var src=fragment_source(key)
	var size=src.get_size()
	var h=size.y
	var w=size.x
	var spacing=13 if tall else (9 if h>35 else 7)
	var origin=Vector2i(-w/2,5-h)
	if key.begins_with("camp"): origin.y=-48
	elif key.begins_with("plot"): origin.y=-18
	elif key in ["soil","build3","build5","build6","build8","build9"]: origin.y=-h/2
	elif key=="build7" or key=="build0" or key=="build1": origin.y=-27
	var centers=[]
	var images=[]
	for y in range(0,h,spacing):
		for x in range(0,w,spacing):
			centers.append(Vector2i(x+rng.randi_range(1,spacing),y+rng.randi_range(1,spacing)))
			images.append(Image.create(w,h,false,Image.FORMAT_RGBA8))
	for y in h:
		for x in w:
			var color=src.get_pixel(x,y)
			if color.a<.22: continue
			var near=INF
			var index=0
			var at=Vector2i(x,y)
			for n in centers.size():
				var d=at.distance_squared_to(centers[n])+rng.randi_range(0,spacing)
				if d<near:
					near=d
					index=n
			images[index].set_pixel(x,y,color)
	for im in images:
		var bounds=im.get_used_rect()
		if not bounds.has_area(): continue
		var start=bounds.get_center()+origin
		var dx=clampf(start.x/float(w)*1.7+rng.randf_range(-.62,.62),-1.,1.)
		var velocity=Vector2(dx*(62. if tall else 44.),-rng.randf_range(24.,91.))
		var floor_y=maxf(start.y,rng.randf_range(-6.,8.))
		var g=570. if tall else 416.
		var impact=(sqrt(velocity.y*velocity.y+2.*g*(floor_y-start.y))-velocity.y)/g
		chunks.append([im.get_region(bounds),start,velocity,floor_y,impact,g,rng.randf_range(-370.,370.),rng.randf_range(.62,.98)])
	for j in (54 if tall else 27):
		var v=Vector2.from_angle(rng.randf_range(-2.95,-.19))*rng.randf_range(28.,112.)
		bits.append([Vector2(rng.randf_range(-w*.22,w*.22),-rng.randf()*h*.58),v,rng.randf_range(.4,.98)])

func scatter(row,i):
	if i==0: crack((B.TALL if tall else B.SMALL)[row])
	pen.origin=anchor
	var time=(i+.35)/B.RATE
	var palette=DUST[material]
	for j in 10:
		var age=time-.02*(j%4)
		if age<=0: continue
		var x=(j-4.5)*(1.+age*6.)*(1.75 if tall else 1.)
		var y=2.-age*(11+j%3*6)
		var r=mini(8,roundi(2.+sin(age*PI)*6))+int(tall)*2
		var col=Color(palette[j%3],.47*(1.-age))
		dot(x-r,y-r/2,col,r*2,r)
		dot(x-r+2,y-r/2-2,Color(palette[2],.19*(1.-age)),r*2-4,2)
	for ch in chunks:
		var start=Vector2(ch[1])
		var v=ch[2]
		var floor_y=ch[3]
		var impact=ch[4]
		var g=ch[5]
		var t=minf(time,impact)
		var bounce=maxf(0.,time-impact)
		if time>maxf(ch[7],impact+.08): continue
		var pos=start+v*t+Vector2(0,.5*g*t*t)
		if bounce>0:
			var rebound=(v.y+g*impact)*.26
			pos.y=floor_y+minf(0.,.5*g*bounce*bounce-rebound*bounce)
			pos.x+=minf(.19,bounce)*v.x*.33
		var turn=roundi(ch[6]*(t+.28*minf(bounce,.18)))
		var piece=ch[0]
		if time>ch[7]-.12 and bounce>0:
			var dims=piece.get_size()*2/3+Vector2i.ONE
			piece=piece.duplicate()
			piece.resize(dims.x,dims.y,Image.INTERPOLATE_NEAREST)
		pen.stamp(piece,Vector2i(pos.round()),piece.get_size()/2,turn)
	for j in bits.size():
		var bit=bits[j]
		var t=time
		if t>bit[2]: continue
		var v=bit[1]
		var light=material in ["pine","leaf","flame"] and j%2==0
		var pos=bit[0]+v*t+Vector2(0,(94. if light else 185.)*t*t)
		if light: pos.x+=sin(13.*t+j)*4
		if pos.y>6.: continue
		var color=Color(palette[1+j%3])
		if light and material=="pine": color=Color(["97a441","7c9fab","ee7428"][int(kind.right(1))])
		if j%3==0 and i<6: pen.stroke(Vector2i(pos),Vector2i(pos-v*.055),1,color)
		else: dot(pos.x,pos.y,color,2+j%2,1+j%2)
	if i<3:
		for j in 7:
			var d=Vector2.from_angle(TAU*j/7.+.2)
			var at=Vector2i(0,-12)+Vector2i(d*(i*4+4))
			pen.stroke(at,at+Vector2i(d*(7-i*2)),1,Color(palette[3]))

func _initialize():
	for key in B.TALL+B.SMALL+["tile2"]:
		if key=="soil" or key.begins_with("build") or key.begins_with("camp") or key=="sentry": continue
		art[key]=load("res://art/"+key+".png")
	Dawn.new().world(art)
	save_strip("pines",6,16,Vector2i(80,92),pine)
	save_strip("grass",18,16,Vector2i(36,20),meadow)
	save_strip("water",2,16,Vector2i(64,64),pool)
	save_strip("banks",15,4,Vector2i(32,32),shore)
	save_strip("fire",2,16,Vector2i(48,64),blaze)
	save_strip("crops",24,8,Vector2i(40,36),plant)
	tall=true
	anchor=B.ROOT
	save_strip("collapse",B.TALL.size(),16,B.BIG,scatter)
	tall=false
	anchor=B.FOOT
	save_strip("debris",B.SMALL.size(),16,B.TILE,scatter)
	print("Environment frames ",count)
	quit(int(failed))
