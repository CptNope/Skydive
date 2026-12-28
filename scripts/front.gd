extends RefCounted
# All peers derive fronts from the world seed and the replicated simulation
# clock. Only the host chooses a strike point and changes the simulation.
const PERIOD=190.
const WARNING=2.25
const RADIUS=42.
const INTERVAL=13

static func band(t,a,b,c,d):
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

static func read(s):
	var t=fposmod(s.time,PERIOD)
	var day=floori(s.time/PERIOD)
	var key=posmod(s.get("seed",0)+day*7919,65521)
	var drift=3.*sin(key*.411)
	var drought=day%2==1 and t<50. and s.get("event",{}).is_empty()
	var night=band(t,32.,77.,122.,167.)
	var fog=band(t+drift,15.,27.,39.,55.)*(.8+.2*cos(key))
	var rain=band(t+drift,53.,63.,111.,121.)
	var storm=band(t,68.,76.,101.+drift,112.)
	rain*=.65+.35*storm
	# Some districts see a dry electrical front before the rain catches up.
	var dry=key%3==0 and t>=41. and t<52. and s.get("event",{}).is_empty()
	if dry: storm=maxf(storm,band(t,41.,44.,49.,52.)*.86)
	var snow=band(t-drift,121.,131.,149.,164.)
	var pack=band(t-drift,125.,144.,157.,181.)
	var melt=band(t-drift,157.,163.,175.,181.)
	if not s.get("event",{}).is_empty():
		night=maxf(night,.7)
		storm=maxf(storm,.85)
		rain=maxf(rain,.88)
		fog*=.3
		snow=0.
	var gust=sin(s.time*.78+key)+.5*sin(s.time*1.8)
	# The prevailing wind reverses near dusk and shifts back as the
	# storm passes. The quiet intervals keep the rain and snow continuous.
	var reversal=band(t,32.+drift,40.+drift,114.,119.)
	var wind=(1.-2.*reversal)*(.46+.27*gust+.65*storm)*(-1. if key%2 else 1.)
	return {"phase":t,"drought":drought,"night":night,"fog":fog,"rain":rain,"storm":storm,"snow":snow,"pack":pack,"melt":melt,"wind":wind,"dry":dry}

static func label(w,otherwise):
	if w.storm>.45: return "STORM"
	if w.snow>.14: return "SNOW"
	if w.rain>.14: return "RAIN"
	if w.get("drought",false): return "DROUGHT"
	if w.fog>.19: return "FOG"
	if w.melt>.3: return "THAW"
	return otherwise

static func flash(s):
	if not s.has("bolt"): return 0.
	var age=s.time-s.bolt.at
	# One pulse with a soft decay. No rapid secondary flashes.
	return 0. if age<0. else exp(-age*6.8)

static func exposed(s,pos):
	return s.has("bolt") and pos.distance_squared_to(s.bolt.pos)<=RADIUS*RADIUS

static func strike(r):
	var s=r.state
	r.Fire.ignite(r,r.map.cell(s.bolt.pos))
	for b in r.Helm.visible(s):
		if exposed(s,b.pos): r.Hull.strike(r,b,24.,2)
	for p in s.players.values():
		if exposed(s,p.pos): r.hurt(p,12)
	for id in s.mobs.keys():
		var z=s.mobs[id]
		if not exposed(s,z.pos): continue
		r.zap(id,5.,null)
		if s.mobs.has(id): z.hit=maxf(z.hit,1.35 if not z.has("boss") else .35)

static func lightning(r,w):
	var s=r.state
	if s.has("bolt"):
		if not s.bolt.spent and s.time>=s.bolt.at:
			s.bolt.spent=true
			strike(r)
		if s.time-s.bolt.at>3.: s.erase("bolt")
		return
	if w.storm<.57: return
	var tick=floori(s.time)
	if w.get("dry",false):
		if floori(w.phase)!=44: return
	elif posmod(tick+posmod(s.seed,INTERVAL),INTERVAL)!=0: return
	var party=[]
	for p in s.players.values():
		if p.hp>0: party.append(p)
	if party.is_empty(): return
	var n=tick/INTERVAL
	var center=party[posmod(n,party.size())].pos
	for i in 12:
		var offset=Vector2.from_angle(n*2.4+s.seed%628*.01+i*.71)*(68.+(n+i*13)%49)
		var cell=r.map.cell(center+offset)
		if not r.map.terrain.has(cell) or r.map.blocked.has(cell): continue
		if w.get("dry",false) and i<10 and r.Fire.fuel(r,cell)==0: continue
		s.bolt={"pos":r.map.pos(cell),"at":s.time+WARNING,"spent":false}
		break

# Raised paths and bridges keep boots above the drifts.
static func traction(w,s,c):
	if w.pack<=0. or (s.builds.has(c) and s.builds[c][0] in [3,9]): return 1.
	return 1.-w.pack*.21

static func sight(w):
	return lerpf(680.,102.,smoothstep(.0,.65,w.fog))
