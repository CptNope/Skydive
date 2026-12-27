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
