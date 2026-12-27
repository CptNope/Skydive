extends SceneTree
const Lighting=preload("res://scripts/lighting.gd")
const Forest=preload("res://scripts/forest.gd")
const Gear=preload("res://scripts/gear.gd")
var errors=0

func check(ok,note):
	if not ok:
		errors+=1
		push_error(note)

func _initialize():
	var rig=Lighting.new()
	var map=Forest.new(47310)
	map.objects.clear()
	var s={"time":12.,"event":{},"builds":{},"shots":[]}
	var p={"hp":100}
	rig.weather(s,true)
	var sun=rig.direction
	var day=rig.ambient
	check(not Lighting.torch_on(p,s),"Torch in bright daylight")
	s.time=52.
	rig.weather(s,true)
	check(rig.gold>.5 and rig.direction!=sun and rig.reach>.9,"Sunset")
	s.time=87.
	rig.weather(s,true)
	check(rig.ambient.r<day.r and rig.ambient.b>rig.ambient.r and rig.rain>.9,"Rain and darkness")
	check(Lighting.torch_on(p,s),"No dusk torch")
	p.torch=false
	check(not Lighting.torch_on(p,s),"Manual torch override")
	var a=Vector2(4.5,5.5)
	var b=Vector2(7.5,5.5)
	var wall=Vector2i(6,5)
	s.builds[wall]=[2,35]
	s.builds[Vector2i(4,5)]=[4,24]
	rig.obstacles(map,s)
	check(not rig.clear_ray(a,b) and rig.torches.size()==1,"Closed gate")
	rig.focus=a
	rig.fixed_lights()
	check(rig.sources.size()==2 and rig.hearths.size()==1,"Fire and sconce")
	s.builds[wall]=[10,35]
	map.build_rev+=1
	rig.obstacles(map,s)
	check(rig.clear_ray(a,b),"Open gate")
	s.builds.clear()
	map.build_rev+=1
	rig.obstacles(map,s)
	check(rig.hearths.is_empty() and rig.torches.is_empty(),"Removed light")
	for element in 6:
		rig.sources.clear()
		rig.core(a,Vector2.RIGHT,[0,1,element,2,4,0],2.)
		if element==0: check(rig.sources.is_empty(),"Lead core")
		else: check(rig.sources.size()==1 and rig.sources[0][4]==Color(Gear.TINT[element]),"Element "+str(element))
	rig.sources.clear()
	s.shots.append([a*32,b*32,s.time,"ff7940"])
	rig.bursts(s)
	check(rig.sources.size()==2 and rig.sources[0][6]==Lighting.FLASH,"Muzzle and impact")
	s.time+=.12
	rig.sources.clear()
	rig.bursts(s)
	check(rig.sources.is_empty(),"Flash decay")
	for i in 40: rig.offer(a,3.,.6,Color.WHITE,.8,Lighting.TORCH,i)
	check(rig.sources.size()==Lighting.CAP and rig.sources[0][0]>38.,"Bounded light pool")
	var frames={}
	for i in 16:
		rig.clock=(i+.25)/15.
		var img=rig.flame().get_image()
		frames[hash(img.get_data())]=true
	check(frames.size()==16,"Flame poses")
	rig.weather(s,false)
	check(rig.ambient==Color.WHITE and rig.shade==0. and rig.tint(a)==Color.WHITE,"Reduced effects")
	rig.free()
	print("Lighting failures ",errors)
	quit(int(errors>0))
