extends "res://scripts/near_pixels.gd"
# Art is drawn offline with private seeds. Pixel clusters are lit from
# the upper left with a warm rim and cool shadows.
var rng=RandomNumberGenerator.new()
const LEAVES=[
	["172030","182f3b","1c4445","255c50","367458","55894e","8ca94d","c3c460","fcda76"],
	["20192f","302039","552538","843336","a94730","cc6226","f18d32","ffba44","ffe387"],
	["16182c","1d2441","233854","284b5c","30636b","3d807b","61a38e","a1ca91","ffdd92"]]
const BARK=["1c1828","321e2b","50292a","723632","984b32","b76436","d9813f","ffb453"]
var bark=[]
var needles=[]
var stone=[]
var error=0

func palette(list):
	var colors=[]
	for v in list: colors.append(Color(v))
	return colors

func fresh(w,h,seed_value):
	rng.seed=seed_value
	begin(Image.create(w,h,false,Image.FORMAT_RGBA8),0,0)

func r(lo,hi):
	return rng.randi_range(lo,hi)

func save(name):
	var path="res://art/valley/"+name+".png"
	if image.save_png(path)!=OK:
		push_error(path)
		error+=1
	print(name," ",image.get_size())

func sheet(name,w,h,cols,rows,make):
	var atlas=Image.create(cols*w,rows*h,false,Image.FORMAT_RGBA8)
	for j in rows:
		for i in cols:
			make.call(i,j)
			atlas.blit_rect(image,Rect2i(0,0,w,h),Vector2i(i*w,j*h))
	image=atlas
	save(name)

func mushroom(x,y,w):
	line(x,y,x+1,y-2*w,BONE[2],3)
	line(x-1,y,x,y-w,BONE[5])
	oval(x,y-w*2,w+1,w/2+1,INK)
	oval(x,y-w*2-1,w,w/2+1,CRIMSON[3])
	bar(x-w+1,y-w*2-2,w,2,CRIMSON[5])
	bar(x+1,y-w*2-3,2,2,SUN)

func base_fan(x,y,w):
	for j in 12:
		var u=x+r(-w,w)
		var v=y-r(2,w)
		line(x,y,u,v,MOSS[1],3)
		line(x,y-1,u,v,MOSS[r(2,4)])

func trunk(x,y,t):
	# Fluted buttress roots, asymmetric scars and patches of bracket fungus.
	for s in [-1,1]:
		for j in 4:
			var u=x+s*r(22,53)
			var v=y-r(0,10)
			poly([x-12,y-56,x+15,y-68,u+s*7,v,x,v+2],bark[0])
			path([x+9*s,y-43,u-14*s,v-7,u,v-3],bark[2+j%2],6)
			path([x+9*s,y-42,u-14*s,v-8,u,v-4],bark[5],2)
	poly([x-19,y,x-8,y-190,x+1,36,x+14,y-171,x+18,y],bark[1])
	for j in 12:
		var u=-16+j*3
		var shade=clampi(5-j/3+r(-1,1),2,5)
		for i in range(4,265,14):
			var k=x+int(u*(1.-i/300.))+roundi(1.6*sin(.053*i+j*.59))
			line(k,y-i,k+r(-2,1),y-i-16,bark[shade],3)
			if r(0,2): bar(k-1,y-i-r(0,6)-5,1,r(3,15),bark[shade+1])
	for i in 64:
		var u=x+r(-14,12)
		var v=y-r(5,132)
		line(u,v,u+1,v-7,bark[r(1,4)])
	for j in 3:
		var u=x-8+j*5
		var v=y-31-36*j
		for i in range(5,0,-1): oval(u,v,i,2*i,bark[[0,1,4,2,3,5][i]])
	for s in [-1,1]:
		line(x+16*s,y-11,x+12*s,y-90,bark[7 if s<0 else 1],2)
		for j in 5:
			base_fan(x+s*r(12,41),y-r(0,10),r(5,16))
	for i in 58:
		var u=x+r(-17,10)
		var v=y-r(3,29)+u%4
		bar(u,v,r(1,6),r(1,4),MOSS[r(1,3)])
	if t!=1:
		for j in 3: mushroom(x-22+j*5,y-1,r(3,6))

func spray(x,y,w,light,s,fall):
	# Split each bough into overlapping fans, then break its edges into needles.
	var h=w*2/3
	poly([x-w,y+fall*s,x-w/2,y-h/3,x,y-h,x+w/2,y-h/3,x+w,y-fall*s,x,y+h/4],needles[maxi(0,light-2)])
	for j in range(14,-1,-1):
		var dx=(j-7)*w/7
		var v=y-h+absi(dx)*h/w+r(-3,3)-dx*fall*s/w
		var u=x+dx
		var n=clampi(light+r(-1,1)-int(dx>0),1,7)
		var len1=r(5,11)
		var reach=dx/3+r(-3,3)
		poly([u-5,v+1,u+reach,v+len1+5,u+4,v+5,u+6,v-1,u,v-4],needles[n-1])
		poly([u-4,v,u+reach,v+len1,u+4,v+2,u,v-4],needles[n])
		bar(u-3,v-3,r(2,5),2,needles[n+1])
		bar(u+reach-1,v+len1,2,2,needles[n-1])
		if r(0,4)==0: bar(u+3,v+4,2,1,needles[mini(n+2,8)])

func pine(t,i,j):
	fresh(288,384,4409+t*89)
	needles=palette(LEAVES[t])
	bark=palette(BARK)
	var f=(i+(j%3)*4)*TAU/12.
	var strong=j>=3
	var wx=sin(f)*(13 if strong else 5)
	var top=24 if t!=1 else 33
	for pass_id in 2:
		if pass_id==1: trunk(144,376,t)
		for tier in range(10,-1,-1):
			var y=top+tier*23
			var x=144+roundi(wx*pow(1.-tier/13.,2))
			var w=17+tier*8+(9 if t==1 else 0)+r(-4,5)
			for s in [-1,1]:
				var rise=sin(f+tier*.67+s)*(6. if strong else 2.5)
				var length=w+r(-7,4)
				var drop=r(18,32)+tier*2 if tier else 12
				var end_x=x+s*length+roundi(wx*.25)
				var end_y=y+drop+roundi(rise)
				if pass_id==0:
					path([x,y,x+s*length/2,y+drop-5,end_x,end_y],bark[0],5)
					path([x,y-2,x+s*length/2,y+drop-7,end_x,end_y],bark[3],2)
				for q in range(length,0,-13):
					var a=q/float(length)
					var u=x+s*q+roundi(wx*.25*a)
					var v=y+roundi(drop*(.14+1.36*a-.5*a*a)+a*rise)+r(-4,5)+10*(1-pass_id)
					var light=clampi(2+pass_id*2+(1 if s<0 else 0)+roundi(a*1.9)-tier/5+r(-1,0),1,7)
					spray(u,v,r(12,20),light,s,r(-2,7))
					if pass_id==1 and r(0,9)==0:
						oval(u,v+7,3,5,bark[1])
						bar(u-2,v+4,3,4,bark[5])
						bar(u-1,v+9,2,1,bark[4])
			spray(x-3,y+10,18,4+pass_id-abs(tier-3)/4,1,0)
	for q in 4:
		spray(144+int(wx),top+7-q*3,11-q*2,5+q/2,1,0)

func boulder(x,y,w,h,t):
	var a=w*3/4
	var b=h*2/3
	var offset=r(-w/3,w/5)
	poly([x-w,y-4,x-w+2,y-b,x+offset,y-h,x+a,y-b-9,x+w,y-h/3,x+w-3,y,x,y+4],stone[0])
	poly([x-w+3,y-7,x-w+6,y-b,x+offset,y-h+3,x+a-2,y-b-6,x+w-2,y-h/3,x+w-4,y-4,x,y+1],stone[1])
	poly([x-w+3,y-b,x+offset,y-h+3,x+a,y-b-7,x+w/3,y-b+6,x-w/2,y-b+12],stone[4])
	poly([x-w+5,y-b,x+offset,y-h+4,x+w/3,y-h+12,x-w/2,y-b+6],stone[5])
	poly([x-w+5,y-9,x-w+5,y-b,x-w/2,y-b+10,x-a+3,y-10],stone[3])
	poly([x-w/2,y-b+12,x+w/3,y-b+6,x+4,y-9,x-a+5,y-9],stone[2])
	poly([x+w/3,y-b+6,x+a,y-b-5,x+a-4,y-b+8,x+7,y-10],stone[3])
	path([x-w+3,y-b,x+offset,y-h+3,x+a,y-b-7],stone[6],2)
	if w<=20: return
	for j in 14:
		var u=x+r(-w/2,w/2)
		var v=y-r(11,b)
		line(u,v,u+r(1,9),v-r(0,3),stone[r(1,4)],2)
	path([x-8,y-4,x+2,y-23,x-6,y-25,x+10,y-b+8,x-6,y-b],stone[0],3)
	path([x-11,y-4,x-1,y-22,x-10,y-24,x+7,y-b+7],stone[4])
	line(x+3,y-23,x+21,y-19,stone[0],2)
	for j in 11:
		var u=x-w/2+r(-10,24)
		var v=y-b+r(-8,7)
		for k in 8:
			bar(u+r(-6,5),v+r(-4,5),r(2,7),r(1,4),MOSS[r(1,4)])
		bar(u-1,v-3,4,2,MOSS[5])

func rock(i,j):
	fresh(160,128,7001+i*54)
	stone=palette(["18182a","323046","48465a","68637a","978796","c6ac9c","ffdb9d"])
	boulder(93,111,47,92-i*7,i)
	boulder(54,113,43,66+i*4,i)
	for n in 6: boulder(19+n*23,118,r(10,17),r(14,28),i)
	for n in 5: base_fan(r(14,145),119,r(9,18))
	mushroom(39+i*5,117,5)

func fern(x,y,h,s,bend,pal):
	var prev=Vector2i(x,y)
	for j in 10:
		var t=(j+1)*.1
		var u=x+int((s*h*.58+bend)*t*t)
		var v=y-roundi(h*(1.8*t-.94*t*t))
		line(prev.x,prev.y,u,v,pal[1],3)
		line(prev.x,prev.y,u,v,pal[4])
		for signum in [-1,1]:
			var length=mini(9,11-j)
			var x1=u+signum*length
			var y1=v-length/2+signum*s*j/3
			line(u,v,x1,y1,pal[2],3)
			line(u,v-1,x1,y1-1,pal[4 if signum<1 else 3])
		prev=Vector2i(u,v)

func brush(i,j):
	var k=j%6
	fresh(160,80,k*71+909)
	var pal=MOSS if k%2==0 else JADE
	var t=i*TAU/12.
	var gust=sin(t+.8)*(14 if j>=6 else 5)
	for n in 38:
		var x=r(27,131)
		var y=r(64,75)
		var h=r(11,34)
		var u=x+r(-12,12)+int(gust*h/31.)
		poly([x-3,y,x-2,y-h/2,u,y-h,x+2,y-h/3,x+3,y],pal[1])
		line(x,y-4,u,y-h,pal[r(2,4)])
	if k in [0,1]:
		for m in 6: fern(61+m*7,74,r(37,65),-1 if m<3 else 1,int(gust),pal)
	else:
		for m in 9:
			var x=r(31,124)
			var y=r(15,46)
			var u=x+int(gust+sin(t+.7*m)*2.)
			line(x,69,u,y,pal[2],2)
			if k<4:
				for n in 6:
					oval(u+n%2*3,y-n*2,3,2,VIOLET[r(3,5)] if k==3 else BRASS[r(3,5)])
			else:
				for n in 5:
					var a=Vector2.from_angle(n*TAU/5)*4.
					disc(u+int(a.x),y+int(a.y),2,CRIMSON[4] if k==4 else BONE[5])
				disc(u,y,2,GOLD)
	for n in 16:
		var x=r(24,131)
		line(x,75,x+r(-10,10),r(57,69),pal[r(2,4)],2)
