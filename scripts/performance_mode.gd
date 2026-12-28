extends RefCounted
# Presentation only. Never change the simulation clock, input or network rates.
const NAMES=["AUTO","HIGH","BALANCED","FAST"]
const SIZES=[Vector2i(640,360),Vector2i(512,288),Vector2i(384,216)]
var level=0
var fps=0
var seconds=0.
var frames=0
var choice=-1
var pressure=0
var spare=0
var active=false
var last_frame=0
var mobile=false

# Engine delta can be capped during a stall. Measure presentation intervals
# separately so the readout and Auto both see the real frame cadence.
func tick(setting,portable,playing):
	var now=Time.get_ticks_usec()
	var elapsed=(now-last_frame)/1000000.
	last_frame=now
	sample(elapsed,setting,portable,playing)

func sample(dt,setting,portable,playing):
	if choice!=setting or mobile!=portable:
		mobile=portable
		choice=setting
		level=setting-1 if setting else (2 if portable else 0)
		active=false
	if playing!=active or not playing or dt<=0. or dt>1.:
		active=playing
		seconds=0.
		frames=0
		pressure=0
		spare=0
		return
	seconds+=dt
	frames+=1
	if seconds<1.: return
	fps=roundi(frames/seconds)
	frames=0
	seconds=0.
	if setting: return
	# Require multiple slow windows before stepping down. A slower recovery
	# prevents rapid changes when the camera crosses the edge of a forest.
	pressure=pressure+1 if fps<44 else 0
	spare=spare+1 if fps>=57 else 0
	if pressure>=2 or spare>=10:
		level=clampi(level+(1 if pressure>=2 else -1),1 if portable else 0,2)
		pressure=0
		spare=0
