extends SceneTree
# Export full, equipped action sheets. Each of the three angle bands is 8 x 6.
const Sprites=preload("res://scripts/sprites.gd")
const Motion=preload("res://scripts/motion.gd")
const P=preload("res://scripts/poses.gd")
const Gear=preload("res://scripts/gear.gd")
const Looks=preload("res://scripts/looks.gd")
const Salvage=preload("res://scripts/salvage.gd")
var sprites=Sprites.new()
var painter=Motion.new(sprites)
var errors=0
var total=0

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		print("Pass a single output directory after --")
		quit(1)
		return
	var dest=args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://"+args[0]).simplify_path()
	if DirAccess.make_dir_recursive_absolute(dest)!=OK:
		quit(1)
		return
	sprites.setup()
	var names=Looks.OPTIONS[4].slice(7)+["WARDEN","GROWER NPC","RAIDER","WALKER","RUNNER","BRUTE","CINDERHORN"]+Looks.NAMES
	var info={"cell":[P.WIDTH,P.HEIGHT],"anchor":[P.PIVOT.x,P.PIVOT.y],"columns":8,
		"views":["front","right","back"],"view_stride":48,"left":"mirror right","actions":{},"actors":[]}
	for j in P.LABELS.size():
		info.actions[P.LABELS[j]]={"start":P.START[j],"length":P.LENGTH[j],"fps":P.FPS[j],"loop":j<3}
	for k in names.size():
		var actor=mini(k,16)
		var label=names[k]
		var filename="%02d-"%(k+1)+label.to_lower().replace(" ","-")+".png"
		var style=Looks.PRESETS[k-16] if k>=16 else []
		var gun=[k%8,k%6,(k+2)%6,k%8,3,8]
		var worn=Gear.EMPTY
		if k in [9,10,11,12,13,14,15]:
			var kit=Salvage.roll(47310,k+1,k-9,8)
			gun=Salvage.item(kit,0)
			worn=Salvage.worn(kit)
		var sheet=painter.sheet(actor,gun,worn,0,style)
		for view in 3:
			for j in P.LABELS.size():
				var seen={}
				for f in range(P.START[j],P.START[j]+P.LENGTH[j]):
					var cel=sheet.get_region(P.rect(view,f))
					var area=cel.get_used_rect()
					if not area.has_area() or area.position.x==0 or area.position.y==0 or area.end.x>=P.WIDTH or area.end.y>=P.HEIGHT:
						errors+=1
						if errors<120: print("Check edge ",k," ",view," ",f," ",area)
					seen[hash(cel.get_data())]=true
					total+=1
				if seen.size()<P.LENGTH[j]:
					errors+=1
					print("Repeat ",k," ",view," ",P.LABELS[j]," ",seen.size())
		info.actors.append({"name":label,"file":filename,"gun":gun,"worn":worn,"style":style})
		if sheet.save_png(dest.path_join(filename))!=OK: errors+=1
	var out=FileAccess.open(dest.path_join("motion.json"),FileAccess.WRITE)
	if out==null:
		quit(1)
		return
	out.store_string(JSON.stringify(info,"\t")+"\n")
	out.close()
	print("Checked ",total," frames in ",names.size()," sheets. Problems ",errors)
	quit(int(errors>0))
