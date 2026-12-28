extends RefCounted
const WATER=Color("46caff")
const FOAM=Color("ebfffa")

static func jet(g,source,a):
	if not g.fx.effects or not a.has("splash"): return
	var phase=clampf((g.state.time-a.splash)/a.labor[2],0.,1.)
	var target=g.map.pos(a.responding)
	var start=source+source.direction_to(target)*9.
	var height=1.05 if g.map.objects.has(a.responding) else .35
	# The head of the arc meets the fire as the throw completes.
	for n in 3:
		var last=g.fx.FAR
		for j in 14:
			var t=(phase-.47)/.53-j*.039-n*.038
			if t<0. or t>1.: continue
			var sideways=Vector2(2-n*2,n-1)*t*3.
			var pos=start.lerp(target,t)+sideways
			var h=lerpf(.76,height,t)+t*(1.-t)*(2.25-.37*n)
			var p=g.fx.project(g,pos,h)
			if p==g.fx.FAR:
				last=p
				continue
			if last!=g.fx.FAR and p.distance_to(last)<48. and (j<8 or j%3!=0):
				g.draw_line(last,p,[WATER,FOAM,Color("2493e2")][n],2. if n==0 else 1.)
			if j%3==0: g.box(p.x-1,p.y-1,2,2,FOAM)
			last=p

static func spray(g):
	if not g.fx.effects: return
	for drop in g.state.get("spray",[]):
		var age=clampf((g.state.time-drop[1])/.66,0.,1.)
		var target=g.map.pos(drop[0])
		for i in 21:
			var point=target+Vector2.from_angle(i*2.4)*(3.+age*(16.+i%7*4.))
			var h=.08+age*(1.-age)*(2.2+i%5*.45)
			var p=g.fx.project(g,point,h)
			if p==g.fx.FAR: continue
			var tint=Color(WATER if i%3!=0 else FOAM,1.-age)
			g.box(p.x,p.y,2,2+i%3,tint)
			g.box(p.x,p.y,1,1,Color(FOAM,1.-age))
		for i in 4:
			var p=g.fx.project(g,target+Vector2(sin(i*3.+age)*14.,i*3),.4+age*(.75+.11*i))
			if p!=g.fx.FAR: g.fx.glow(g,p,17.+22.*age,FOAM,.45*(1.-age))

# Draw in world space so spray follows the head of the surge in every view.
static func flood(g):
	var s=g.state
	for c in s.builds:
		var tile=s.builds[c]
		if tile[0]!=7 or tile[1]>=26: continue
		var pos=g.map.pos(c)
		var eye=s.players[g.local_id].pos
		if g.screen!="watch" and eye.distance_to(pos)>400.: continue
		if g.spatial() and g.map.trace(eye,eye.direction_to(pos),eye.distance_to(pos))<eye.distance_to(pos)-24.: continue
		var bar=g.fx.project(g,pos,1.15)
		if bar==g.fx.FAR: continue
		g.box(bar.x-15,bar.y,30,5,Color("14192a"))
		g.box(bar.x-14,bar.y+1,roundi(28.*tile[1]/26.),3,g.RED if tile[1]<=13 else g.GOLD)
	if not g.fx.effects: return
	for c in s.get("surges",{}):
		var wave=s.surges[c]
		var v=Vector2(wave.dir)
		var side=Vector2(v.y,-v.x)
		var age=maxf(0.,s.time-wave.born)
		var front=g.map.pos(c)+v*32.*minf(wave.reach-.25,age*4.)
		for i in 88:
			var t=fposmod(age*2.5+i*.387,1.)
			var span=sin(i*1.27)*(13.+t*11.)
			var pos=front+side*span-v*(t*32.+i%6)
			var h=.13+t*(1.-t)*(1.+i%6*.55)
			var p=g.fx.project(g,pos,h)
			if p==g.fx.FAR: continue
			var col=[Color("2275b8"),WATER,FOAM][i%3]
			g.box(p.x-1,p.y-1,2+i%3,2+i%4,Color(col,1.-t*.5))
			if i%3==1: g.box(p.x,p.y-2,2,1,FOAM)
