extends Node
# Local mix. The host sends event IDs and locations, never audio samples.
const LOOPS=["birds","day","night","wind","rain","fire"]
const CLIPS=["reload","rifle","swing","thunder","shotgun","heavy","click","metal","radio","moan","snarl","bite","death","roar","grunt","boar","deer","flee","engine"]
# Frame order matches gear.gd. The pitch and report follow the equipped frame.
const GUNS=[["rifle",1.0],["rifle",1.32],["shotgun",1.0],["heavy",0.8],["heavy",1.18],["rifle",0.79],["shotgun",1.32],["rifle",0.9]]
const LEVELS=[0.,.25,.5,.75,1.]
var effects=3
var ambience=3
var muted=false
var waves={}
var beds={}
var levels={}
var voices=[]
var last_id=0
var listener=Vector2.ZERO
var right=Vector2.RIGHT
var rng=RandomNumberGenerator.new()
var clock=0.
var cooldown={}
var next_z=2.
var next_animal=3.
var thunder=0.
const Front=preload("res://scripts/front.gd")
var was_live=false
var mix_scale=1.
var total_played=0
var event_count=0

static func weather(s):
	var w=Front.read(s)
	return [w.phase,w.night,w.rain]

func _ready():
	rng.randomize()
	for k in LOOPS+CLIPS:
		var path="res://audio/"+k+".wav"
		var stream=load(path) if ResourceLoader.exists(path) else AudioStreamWAV.load_from_file(path)
		if not stream:
			push_error("Missing game sound "+k)
			continue
		waves[k]=stream
		if k in LOOPS:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin=0
			stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
			var bed=AudioStreamPlayer.new()
			bed.stream=stream
			bed.volume_db=-80
			add_child(bed)
			beds[k]=bed
			levels[k]=0.
	for i in 22:
		var voice=AudioStreamPlayer2D.new()
		voice.max_distance=100000.
		voice.panning_strength=1.0
		add_child(voice)
		voices.append({"node":voice,"source":Vector2.ZERO,"gain":0.,"center":false})

func reset(latest=0):
	last_id=latest
	cooldown.clear()
	for v in voices:
		v.node.stop()
		v.gain=0.
	next_z=clock+1.
	next_animal=clock+2.5
	thunder=-1.
	was_live=false

func adjust(key):
	if key==KEY_F8: muted=not muted
	if key==KEY_F6: effects=(effects+1)%LEVELS.size()
	if key==KEY_F7: ambience=(ambience+1)%LEVELS.size()

func summary():
	if muted: return "MUTED / F8 TO RESTORE"
	return "F6 FX %d%%   F7 AMBIENCE %d%%   F8 MUTE"%[effects*25,ambience*25]

func position_voice(v):
	# Main viewport has a fixed 640x360 listener. Project the world direction
	# onto the current camera's right vector so rotation preserves stereo cues.
	var delta=v.source-listener
	var distance=0. if v.center else delta.length()
	var pan=0. if v.center else clampf(delta.dot(right)/maxf(85.,distance),-1.,1.)
	v.node.position=Vector2(320.+pan*252.,180.)
	var gain=v.gain*LEVELS[effects]*mix_scale*pow(1.-minf(1.,distance/470.),1.75)
	v.node.volume_db=-80. if muted else linear_to_db(maxf(.0001,gain))

func emit(k,at,pitch=1.,gain=.4,center=false,gap=.0):
	if muted or not waves.has(k) or effects==0: return
	if not center and listener.distance_to(at)>433.: return
	if cooldown.get(k,0.)>clock: return
	if gap>0.: cooldown[k]=clock+gap
	var chosen=voices[0]
	for v in voices:
		if not v.node.playing:
			chosen=v
			break
		if v.node.volume_db<chosen.node.volume_db: chosen=v
	chosen.node.stop()
	chosen.source=at
	chosen.gain=gain
	chosen.center=center
	chosen.node.stream=waves[k]
	chosen.node.pitch_scale=pitch*rng.randf_range(.968,1.032)
	position_voice(chosen)
	chosen.node.play()
	total_played+=1

func event(a):
	var pos=a[3]
	var k=a[2]
	var rate=a[4]
	var local=pos.distance_to(listener)<16
	event_count+=1
	match k:
		"gun":
			var model=GUNS[int(rate)]
			emit(model[0],pos,model[1],.46 if local else .29,local)
		"npc": emit("rifle",pos,rate,.21,false,.045)
		"swing": emit(k,pos,rate,.44,local)
		"reload": emit(k,pos,rate,.47,local)
		"roar": emit(k,pos,rate,.45,true,1.)
		"radio": emit(k,pos,rate,.4,true,.4)
		"death": emit(k,pos,rate,.32,false,.14)
		"bite": emit(k,pos,rate,.44,false,.21)
		"deer","flee","boar","grunt": emit(k,pos,rate,.42,false,1.2)
		_: emit(k,pos,rate,.32,false,.10)

func calls(s):
	if clock>=next_z:
		var nearest=null
		var dist=320.
		for z in s.mobs.values():
			var d=z.pos.distance_to(listener)
			if d<dist:
				nearest=z
				dist=d
		if nearest!=null:
			emit("snarl" if dist<120 or nearest.kind==1 else "moan",nearest.pos,[1.,1.24,.73][nearest.kind],.35,false,1.)
			next_z=clock+rng.randf_range(2.8,5.8)
		else: next_z=clock+.6
	if clock>=next_animal:
		var group=[]
		for animal in s.life.values():
			if animal.kind in [3,4] and animal.pos.distance_to(listener)<260: group.append(animal)
		if group.is_empty():
			next_animal=clock+1.2
		else:
			var a=group[rng.randi_range(0,group.size()-1)]
			emit("deer" if a.kind==3 else "grunt",a.pos,.98,.32,false,2.)
			next_animal=clock+rng.randf_range(5.,9.)

func update(game,dt):
	clock+=dt
	var s=game.state
	var session=not s.is_empty()
	var active=session and s.result==""
	if active and not was_live:
		for k in beds:
			if not beds[k].playing: beds[k].play(rng.randf_range(0.,beds[k].stream.get_length()*.85))
	was_live=active
	var targets={}
	if session:
		listener=s.players[game.local_id].pos
		right=Vector2.RIGHT
		if game.spatial():
			right=Vector2(1,-1).normalized() if game.view_mode==1 else game.look.orthogonal()
		var w=Front.read(s)
		var phase=w.phase
		var night=w.night
		var rain=w.rain
		var dawn=smoothstep(124.,158.,phase)*(1.-smoothstep(168.,189.,phase))
		var dusk=smoothstep(24.,49.,phase)*(1.-smoothstep(52.,76.,phase))
		var fire=0.
		for c in s.get("fires",{}):
			var loud=1.-smoothstep(16.,290.,listener.distance_to(game.map.pos(c)))
			fire=minf(1.65,fire+loud*.84*s.fires[c][2]/24.)
		for c in s.builds:
			if s.builds[c][0]==4:
				fire=maxf(fire,1.-smoothstep(20.,208.,listener.distance_to(game.map.pos(c))))
		targets={"day":.090*(1.-night)*(1.-rain),"birds":(.14+.16*dawn)*(1.-night)*(1.-.76*dusk)*(1.-rain),
			"wind":.042+.10*dusk+.05*rain,"night":.13*night*(1.-.45*rain),"rain":.29*rain,"fire":.36*fire}
		targets.wind+=.16*w.snow+.13*w.storm+.035*absf(w.wind)
		targets.birds*=1.-.84*maxf(w.snow,w.fog)
		targets.day*=1.-.66*w.snow
		var quiet=game.screen in ["pause","book"]
		mix_scale=move_toward(mix_scale,.34 if quiet else 1.,dt*3.)
		for a in s.get("sounds",[]):
			if a[0]>last_id:
				last_id=a[0]
				if s.time-a[1]<.46: event(a)
		if active and not (quiet and game.mode=="SOLO"):
			calls(s)
			if s.has("bolt") and s.bolt.at!=thunder:
				var dist=s.bolt.pos.distance_to(listener)
				var delay=.14+minf(1.8,dist/550.)
				if s.time-s.bolt.at>=delay:
					thunder=s.bolt.at
					emit("thunder",s.bolt.pos.lerp(listener,.66),.98-minf(.24,dist/1700.),.52,dist>780.)
	for k in beds:
		var goal=targets.get(k,0.)*LEVELS[ambience]*mix_scale if active else 0.
		levels[k]=lerpf(levels[k],goal,1.-exp(-dt*3.8))
		beds[k].volume_db=-80. if muted else linear_to_db(maxf(.0001,levels[k]))
		if not active and levels[k]<.0002: beds[k].stop()
	for v in voices:
		if v.node.playing: position_voice(v)


func silence():
	for bed in beds.values(): bed.stop()
	for v in voices: v.node.stop()

func _exit_tree():
	silence()
