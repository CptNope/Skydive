extends "res://scripts/first_pixels.gd"
# Axis runs from the distant muzzle to the butt. Sweeping separately lit
# cross sections gives each barrel, receiver and scope its own silhouette.
const ROUND=[[-10,0],[-9,-5],[-6,-9],[-2,-10],[5,-9],[9,-5],[10,0],[9,5],[5,9],[-4,10],[-9,5]]
const FLAT=[[-10,0],[-10,-6],[-7,-9],[-5,-10],[7,-10],[10,-7],[10,0],[10,7],[7,10],[-7,10],[-10,7]]
const LIGHT=[2,4,5,3,2,1,1,1,1,1,2]
const MUZZLES=[Vector2i(172,105),Vector2i(183,114),Vector2i(170,105),Vector2i(178,110),Vector2i(173,105),Vector2i(187,115),Vector2i(180,109),Vector2i(174,108)]
const GRIPS=[Vector2i(12,29),Vector2i(5,26),Vector2i(13,32),Vector2i(3,29),Vector2i(17,29),Vector2i(15,32),Vector2i(6,28),Vector2i(8,29)]

func axis(t):
	return roundi(.73*t)

func section(t,w,h,dx,z,shape):
	var ring=[]
	for v in shape:
		ring.append([t+dx+roundi(v[0]*w*.1),axis(t)+z+roundi(v[1]*h*.1-v[0]*w*.018)])
	return ring

func shell(a,b,w,h,col=STEEL,z=0,dx=0,round_top=false,expand=0):
	var shape=ROUND if round_top else FLAT
	var front=section(a,w,h,dx,z,shape)
	var back=section(b,w+expand,h+expand,dx,z,shape)
	var outer=[]
	for j in [0,1,2,3,4,5]:
		outer.append_array(front[j])
	for j in [5,6,7,8,9,10,0]: outer.append_array(back[j])
	poly(outer,INK)
	for j in [10,0,1,2,3,4]:
		var k=(j+1)%front.size()
		poly(front[j]+front[k]+back[k]+back[j],col[LIGHT[j]])
	var cap=[]
	for v in back: cap.append_array(v)
	poly(cap,col[1])
	for j in [0,1,2,3,4]:
		var l=front[j]
		var r=front[j+1]
		line(l[0],l[1],r[0],r[1],INK)
		l=back[j]
		r=back[j+1]
		line(l[0],l[1],r[0],r[1],col[0])
	line(front[0][0],front[0][1],back[0][0],back[0][1],col[1])
	line(front[3][0],front[3][1],back[3][0],back[3][1],col[5])

func tube(a,b,r,col=STEEL,dx=0,z=0):
	shell(a,b,r,r,col,z,dx,true)

func vent(x,y):
	line(x,y,x+4,y+3,INK,3)
	line(x-1,y+2,x+2,y+4,LIT)
	line(x,y-1,x+3,y+1,NIGHT)

func post(x,y):
	bar(x-5,y-2,11,5,INK)
	for j in [-4,4]:
		bar(x+j-1,y-8,3,8,INK)
		bar(x+j-1,y-8,2,5,IRON)
		bar(x+j-1,y-8,2,1,ICE)
	bar(x-1,y-6,3,6,INK)
	bar(x,y-5,1,4,charge)
	bar(x,y-6,1,1,SUN)

func barrel(f):
	match f:
		0: # Carbine, stepped brake, free-floating rail
			tube(0,18,5)
			tube(0,6,7)
			post(6,0)
			shell(13,37,10,9,paint,0,0,false,3)
			for j in 4:
				vent(10+j*5,9+j*3)
				line(20+j*5,3+j*3,22+j*5,5+j*3,INK,2)
			for j in 6: shell(14+j*4,16+j*4,4,2,STEEL,-11)
		1: # SMG, heat shroud and perforated hood
			tube(0,12,7)
			for i in 3: tube(2+i*3,4+i*3,8)
			shell(10,31,12,11,paint,1,0,false,3)
			post(14,1)
			for i in 4:
				line(10+i*4,7+i*2,7+i*4,11+i*2,INK,3)
				line(10+i*4,7+i*2,8+i*4,10+i*2,charge)
		2: # Ribbed walnut slide
			tube(3,40,5,STEEL,-5,9)
			tube(0,41,7)
			tube(0,4,8)
			bar(1,-9,3,3,INK)
			bar(2,-9,2,2,Color("ff6539"))
			for i in 6: tube(12+i*4,15+i*4,9,HIDE,-6,9)
			line(10,2,39,23,INK,3)
			line(10,2,39,23,ICE)
		3: # Cannon with proud collars and luminous induction rings
			tube(0,39,15,paint)
			for i in [0,9,20,31]:
				tube(i,i+5,17)
				tube(i+5,i+7,16,ramp(charge))
			for i in 3: line(19+i*4,-4+i*3,15+i*4,1+i*3,INK,3)
		4: # Slender scout barrel, brass retaining rings
			tube(0,35,4)
			tube(0,10,6)
			tube(8,10,6,BRASS)
			shell(22,44,8,6,HIDE,5,-3)
			for i in 2: tube(23+i*8,26+i*8,6)
		5: # Revolver, tall barrel and fluted cylinder
			shell(0,22,6,9,paint)
			post(4,-5)
			shell(13,30,11,8,STEEL,3,0,true,4)
			tube(14,29,13)
			for j in 3:
				line(5+j*6,14-j*4,17+j*6,23-j*4,NIGHT,4)
				line(5+j*6,16-j*4,17+j*6,25-j*4,LIT)
			shell(9,31,5,2,paint,-10)
		6: # TwinFang. Both forks track the same attack event.
			for side in [9,-9]:
				tube(0,33,6,STEEL,side)
				for j in [0,9,18]:
					tube(j,j+5,8,paint,side)
					tube(j+5,j+7,7,ramp(charge),side)
				bar(side,-10,2,4,INK)
				bar(side,-10,1,3,charge)
		7: # Belt gun, cooling fins and handle
			tube(0,25,7)
			tube(0,6,9)
			post(7,-1)
			for j in 6: tube(9+j*4,12+j*4,10)
			shell(25,39,14,12,paint)
			line(32,6,32,-3,INK,5)
			line(32,-3,54,13,INK,6)
			line(32,-5,54,11,LIT,2)
			line(54,13,54,25,NIGHT,6)
func inlays(f):
	# A row of recessed cooling slots cut into the lit plane, and a
	# maker-specific plate forward of the sight where the HUD can't hide it.
	var start=[19,14,0,0,0,8,0,0][f]
	if start:
		var y=[9,8,0,0,0,4,0,0][f]
		for j in (3 if f==5 else 4):
			var x=start+j*4
			var b=y+j*3
			line(x,b,x-2,b+3,paint[5],3)
			line(x,b-1,x-2,b+2,paint[0],3)
			line(x,b-1,x-1,b,paint[1])
	var left=[27,23,0,21,0,30,28,22][f]
	if left:
		var yy=[25,20,0,22,0,24,22,23][f]
		line(left-2,yy,left+14,yy+11,INK,5)
		line(left-2,yy-1,left+14,yy+10,IRON,3)
		line(left-2,yy-2,left+14,yy+9,LIT)
		for i in 3:
			line(left+i*4,yy+i*3,left+2+i*4,yy+i*3+1,charge,2)
		stud(left+14,yy+10)
		stud(left-3,yy-2)
	if f in [1,3,6,7]:
		for i in 4:
			var x=34+4*i
			var y=16+3*i
			line(x,y,x-4,y+5,paint[1],3)
			line(x,y,x-3,y+3,paint[5])
			line(x-1,y,x-4,y+3,INK,2)
	if f==3:
		for i in 3:
			line(45+4*i,16+3*i,41+4*i,20+3*i,GOLD,3)
	if f==5:
		for j in 3:
			line(9+j*4,14-j*2,18+j*4,21-j*2,NIGHT,4)
			line(8+j*4,15-j*2,17+j*4,22-j*2,LIT)

func optic(long_scope):
	if long_scope:
		tube(21,32,10,STEEL,0,-18)
		tube(29,59,7,STEEL,0,-18)
		tube(33,37,9,paint,0,-18)
		tube(39,43,8,BRASS,0,-18)
		bar(35,-4,8,9,INK)
		bar(36,-4,5,5,IRON)
		bar(36,-4,5,1,ICE)
	var x=58 if long_scope else 49
	var z=-22 if long_scope else -19
	var y=axis(x)+z
	var r=16 if long_scope else 12
	tube(x-12,x,r,STEEL,0,z)
	tube(x-6,x-4,r+1,paint,0,z)
	for pair in [[r+1,INK],[r,IRON],[r-1,NIGHT],[r-3,INK],[r-4,Color("152438")]]:
		disc(x,y,pair[0],pair[1])
	line(x-r+3,y-4,x-5,y-r+3,ICE)
	var glass=Color("30708a")
	for i in range(-r+5,r-4):
		var u=floori(sqrt((r-4)*(r-4)-i*i))
		bar(x-u,y+i,2*u+1,1,glass.lerp(NIGHT,clampf((i+4)*.1,0.,.89)))
	line(x-r+6,y-2,x-3,y-r+6,Color("75e2df"),2)
	line(x-r+7,y-2,x-3,y-r+6,SUN)
	for k in [-1,1]:
		line(x+k*(r-5),y,x+k*3,y,charge)
		line(x,y+3*k,x,y+(r-5)*k,charge)
	disc(x,y,1,charge)
	bar(x,y,1,1,SUN)
	stud(x-r,y+1)
	stud(x+r,y+1)

func ammo(x,y,red):
	var casing=ramp(Color("ca3831")) if red else BRASS
	line(x,y,x-4,y+14,INK,7)
	line(x,y,x-4,y+14,casing[2],5)
	line(x-1,y,x-5,y+13,casing[4],2)
	line(x-1,y+6,x-3,y+10,NIGHT,6)
	line(x-3,y+5,x-5,y+9,IRON,2)
	bar(x-3,y-3,6,5,INK)
	bar(x-2,y-2,5,3,GOLD)
	bar(x-2,y-2,4,1,SUN)
	bar(x,y-1,1,1,RUST)

func fittings(mod):
	match mod:
		1:
			tube(48,63,16,STEEL,-20,11)
			disc(43,57,13,INK)
			disc(43,57,11,IRON)
			disc(43,57,9,NIGHT)
			disc(43,57,6,paint[2])
			disc(43,57,4,INK)
			disc(43,57,2,charge)
		2:
			line(58,33,68,16,INK,5)
			line(58,32,68,16,LIT,2)
			bar(65,13,8,7,INK)
			bar(66,14,6,4,paint[3])
			bar(66,14,6,1,SUN)
		3:
			for j in 3: tube(29+j*7,33+j*7,6,BRASS,15,-10)
		4:
			var liquid=ramp(charge)
			tube(32,59,6,liquid,15,-12)
			for i in [31,49,57]: tube(i,i+4,7,STEEL,15,-12)
		5:
			for i in 4: shell(27+i*4,29+i*4,5,5,STEEL,-9,9)
		6:
			for j in 3: tube(15+j*4,17+j*4,7,ramp(charge))
		7:
			tube(38,52,8,paint,19,-10)
			disc(71,28,6,INK)
			disc(71,28,4,charge)
			disc(71,28,2,SUN)

func receiver(f):
	var w=[15,16,14,21,13,10,18,19][f]
	var a=[32,23,36,33,36,27,28,32][f]
	var b=54 if f==5 else 66
	var h=[13,14,11,15,11,10,14,15][f]
	# Lower receiver, rear stock and shadow under the cheek plate.
	shell(a,106,w-2,h+3,STEEL,16,-5,false,10)
	shell(b-3,109,w,h,STEEL,0,0,false,9)
	for i in 3: shell(b+6+i*7,b+10+i*7,w+4,h+4,HIDE if f in [2,4] else STEEL)
	# Wrap the stock with two scored pads. The light edge comes back
	# into view as the weapon rises during recoil.
	var pad=HIDE if f in [2,4,5] else STEEL
	var base=axis(b)
	for j in 2:
		var x=b+6+j*13
		var y=base+19+j*9
		line(x-8,y-4,x+7,y+7,pad[0],14)
		line(x-8,y-5,x+6,y+5,pad[2],11)
		line(x-8,y-8,x+7,y+3,pad[3],4)
		line(x-7,y-10,x+7,y,pad[4])
		for i in 3: line(x+i*3,y-2+i*2,x-2+i*3,y+1+i*2,pad[1],2)
	shell(a,b,w,h,paint,0,0,false,5)
	# Stepped top rail and machined side plate.
	for t in range(a+2,b-4,5): shell(t,t+3,7,3,STEEL,-h-2)
	var x=b-w-4
	var y=axis(b)
	line(a-w,axis(a)+2,x,y+2,INK,4)
	line(a-w,axis(a)+1,x,y+1,paint[4])
	line(a-w+3,axis(a)+6,x-1,y+5,paint[2],3)
	line(a-w+3,axis(a)+6,x-2,y+4,rank)
	for j in 3: vent(x-4-j*6,y-5-j*5)
	stud(x+1,y-1)
	stud(x-8,y+8)
	for j in range(3+gun[1]):
		bar(x-5-j*2,y+2-j,1,2,paint[1])
	inlays(f)
	if f==2:
		for i in range(3,-1,-1): ammo(30+i*7,24+i*5,true)
	if f==7:
		for i in range(8): ammo(39-i*6,34+maxi(0,i-1)*4,false)
	if f==5:
		shell(37,53,7,5,HIDE,-6)
	# Bevel, illuminated element badge and rarity pips on the rear face.
	var d=b-12
	var e=y-13
	poly([d-4,e+3,d,e,d+24,e-4,d+28,e,d+28,e+16,d+24,e+19,d,e+22,d-4,e+18],INK)
	bar(d-2,e+2,28,16,IRON)
	bar(d,e,24,19,BLUE)
	bar(d,e,24,1,LIT)
	bar(d+1,e+2,22,13,INK)
	bar(d+2,e+3,20,11,NIGHT)
	for j in 5:
		for i in 5:
			if Forge.RUNES[gun[2]][j][i]=="x": bar(d+7+2*i,e+4+j*2,2,2,charge)
	for i in gun[4]+1: bar(d+3+i*4,e+16,3,2,rank)
	for j in [3,19]:
		for i in 4: bar(d+j,e+5+i*2,2,1,charge if i>=2 else IRON)
	stud(d-2,y+1)
	stud(d+26,y-3)
	fittings(gun[3])
	if f==4 or gun[3]==0:
		optic(f==4)
		# The scout's long scope obscures the standard muzzle tools.
		# Give it an exposed brake or an extended choke at the barrel tip.
		if f==4 and gun[3] in [3,5]:
			var brake=gun[3]==3
			tube(-3 if brake else -1,7,7 if brake else 5,BRASS if brake else STEEL)
			for i in (3 if brake else 2):
				tube(i*3,i*3+1,8 if brake else 6,STEEL)
		if f==4 and gun[3]==0:
			bar(54,5,9,4,INK)
			bar(56,6,5,1,charge)
	else:
		var t=38 if f==5 else 47
		var z=axis(t)-h-5
		shell(t-4,t+2,10,3,STEEL,-h-5)
		for j in [-8,7]:
			bar(t+j-2,z-7,6,9,INK)
			bar(t+j-1,z-6,4,7,IRON)
			bar(t+j-1,z-6,4,1,ICE)
			bar(t+j,z-4,2,2,charge)

func weapon():
	var f=gun[0]
	barrel(f)
	receiver(f)
