extends SceneTree
# Use the same poses and clothing layers as live characters.
const Sprites=preload("res://scripts/sprites.gd")
const Motion=preload("res://scripts/motion.gd")
const P=preload("res://scripts/poses.gd")
const Field=preload("res://scripts/fieldwork.gd")
const Wild=preload("res://scripts/wildlife.gd")
const Gear=preload("res://scripts/gear.gd")
const Looks=preload("res://scripts/looks.gd")
const Salvage=preload("res://scripts/salvage.gd")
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
	var sprites=Sprites.new()
	sprites.setup()
	var painter=Motion.new(sprites)
	var names=Looks.OPTIONS[4].slice(7)+["WARDEN","GROWER NPC","RAIDER"]+Looks.NAMES+["DEER","BOAR"]
	var info={"cell":[P.WIDTH,P.HEIGHT],"columns":8,"views":["front","right","back"],"left":"mirror right","actors":[]}
	for k in names.size():
		var label=names[k]
		var filename="%02d-"%(k+1)+label.to_lower().replace(" ","-")+".png"
		var animal=k>=names.size()-2
		var style=Looks.PRESETS[k-12] if k>=12 and not animal else []
		var worn=Gear.EMPTY
		if k in [9,10,11]: worn=Salvage.worn(Salvage.roll(47310,k+1,k-9,8))
		var sheet=Wild.SHEETS[k-names.size()+2].get_image() if animal else painter.work_sheet(k if k<12 else 16,worn,0,style)
		var labels=Wild.LABELS if animal else Field.LABELS
		var fps=Wild.FPS if animal else Field.FPS
		var actions={}
		for j in labels.size():
			actions[labels[j]]={"start":j*8,"length":8,"fps":fps[j],"loop":j in [0,1,2,3,5] if animal else j in [0,1,2,5,7,8]}
			for view in 3:
				var seen={}
				for i in 8:
					var cel=sheet.get_region(Rect2i(i*128,(view*labels.size()+j)*112,128,112))
					var area=cel.get_used_rect()
					if not area.has_area() or area.position.x==0 or area.position.y==0 or area.end.x>=P.WIDTH or area.end.y>=P.HEIGHT:
						errors+=1
						if errors<25: print("Check edge ",k," ",view," ",j," ",i," ",area)
					seen[hash(cel.get_data())]=true
					total+=1
				if seen.size()<8:
					errors+=1
					print("Repeat ",k," ",view," ",labels[j]," ",seen.size())
		var pivot=Wild.PIVOT if animal else P.PIVOT
		info.actors.append({"name":label,"file":filename,"worn":worn,"style":style,"anchor":[pivot.x,pivot.y],"actions":actions,"view_stride":labels.size()*8})
		if sheet.save_png(dest.path_join(filename))!=OK: errors+=1
	var out=FileAccess.open(dest.path_join("field.json"),FileAccess.WRITE)
	if out==null:
		quit(1)
		return
	out.store_string(JSON.stringify(info,"\t")+"\n")
	out.close()
	print("Checked ",total," frames in ",names.size()," sheets. Problems ",errors)
	quit(int(errors>0))
