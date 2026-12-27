extends SceneTree
# Pixel wildfire atlas. 24 poses each for low and high flame, upright and
# windblown. The renderer mirrors a pose when looking across the wind.
const W=128
const H=176
const COALS=["43212a","722328","b3301c","ea481a","ff7723","ffc139","fffba1"]
const SMOKE=["352537","443341","56434b","6e5355","8b6960","b47c5d"]
var sheet=Image.create(W*8,H*12,false,Image.FORMAT_RGBA8)
var pivot
var heat=[]
var ash=[]

func ink(x,y,color):
	if x<0 or x>=W or y<0 or y>=H: return
	sheet.set_pixel(pivot.x+x,pivot.y+y,color)

func puff(x,y,r,t,i):
	var radius=ceili(r*1.35)
	for dy in range(-radius,radius+1):
		for dx in range(-radius,radius+1):
			var p=Vector2(dx,dy)/r
			var rim=p.length()+.11*sin(p.angle()*5.+i)+.06*cos(p.angle()*9.-i)
			if rim>1.: continue
			var k=clampi(roundi(1.25+p.y*1.15-p.x*.83+cos(i)*.47+1.6*(1.-t)),0,5)
			var color=ash[k]
			color.a=minf(.94,1.86*(1.-t))
			ink(x+dx,y+dy,color)

func tongue(x,y,w,h,phase,wind,layer):
	for j in h:
		var v=j/float(h)
		var wave=sin(phase-6.*v)+.67*sin(phase*2.-12.*v)
		var center=x+v*(wave*w*.64+wind*h*(.12+.31*v))
		var neck=pow(1.-v,.72)*w*(.85+.32*sin(phase+11.*v))
		var left=roundi(center-neck)
		var right=roundi(center+neck)
		for u in range(left,right+1):
			var edge=absf(u-center)/maxf(neck,1.)
			var k=clampi(int(6.7+layer-3.56*v-2.07*edge+.46*wave),1,6)
			if (u==left or u==right) and k>2: k-=1
			ink(u,y-j,heat[k])

func pose(frame,tall,bent):
	var turn=TAU*frame/24.
	var wind=(.82+.12*sin(turn)) if bent else .09
	var lift=1. if tall else .59
	var base=166
	# Smoke rolls behind the flames in two overlapping columns.
	for i in range(16,-1,-1):
		var t=fposmod(i/17.+frame/24.,1.)
		var x=58+roundi(12.*sin(i*7.2+t*3.)+t*wind*32.+t*7.*cos(t*7.+turn))
		var y=base-roundi((17.+t*126.)*lift)
		puff(x,y,3.+(11.+7.*lift)*sin(t*PI),t,i)
	for j in 8:
		var x=24+j*11
		var wave=turn*(1+j%3)+j*9.1
		var h=(19.+42.*sin(j*PI/7.)+30.*sin(wave)+10.*cos(turn*3.+j))*lift
		tongue(x,base-j%3,11,maxi(11,roundi(h)),wave,wind,-.7)
	for j in 13:
		var x=22+j*7
		var wave=turn*(2+j%2)+j*2.34
		tongue(x,base+1,7,roundi((16.+14.*sin(wave)+22.*sin(j*PI/13.))*lift),wave,wind,.56)
	# Detached tongues fill the gap between the flame and the rising sparks.
	for i in 10:
		var f=fposmod(frame*2./24.+i*.316,1.)
		var x=25+(i*39)%61+roundi((wind*32.+6.*sin(turn+i))*f)
		var y=base-roundi((22.+i%4*7+60.*f)*lift)
		tongue(x,y,roundi((1.-f)*4.),roundi(lift*(1.-f)*17.),turn+i,wind,-1.)
	for i in 73:
		var x=16+(i*37)%94
		var y=base+i%6-2
		var k=clampi(int(3.+2.*sin(i*4.8+turn*3.)),0,5)
		for j in 4+i%5:
			ink(x+j,y,heat[k])
			ink(x+j,y+1,heat[maxi(k-1,0)])
	for i in 39:
		var t=fposmod(frame*(1+i%2)/24.+i*.217,1.)
		var x=roundi(22.+i*17%78+sin(turn+i+t*9.)*5.+t*wind*31.)
		var y=roundi(base-(15.+t*(76.+i%6*12))*lift)
		for j in 2+i%4:
			var k=clampi(int(7.-t*4.-j*.54),2,6)
			ink(x-j/3,y+j,heat[k])
			if i%3==1: ink(x+1-j/3,y+j,heat[k-1])

	# Feather the bases. A horizontal band of coals looks like a shelf
	# when it is projected on the crown of a tree or a slanted roof.
	for x in W:
		var u=absf(x-64.)/48.
		var scallop=3.*sin(x*.41+turn)+2.*cos(x*.23-turn*2.)+sin(x*2.)
		var floor_y=roundi(170.-u*u*8.+scallop)
		if tall: floor_y=roundi(164.-u*u*17.+scallop*1.85)
		for y in range(maxi(93,floor_y),H):
			ink(x,y,Color.TRANSPARENT)

func _initialize():
	for c in COALS: heat.append(Color(c))
	for c in SMOKE: ash.append(Color(c))
	for row in 4:
		for i in 24:
			pivot=Vector2i(i%8*W,(row*3+i/8)*H)
			pose(i,row>=2,row%2==1)
	var err=sheet.save_png("res://art/weather/wildfire.png")
	print("Wildfire atlas 96 frames ",error_string(err))
	quit(err)
