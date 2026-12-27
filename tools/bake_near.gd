extends SceneTree
const Field=preload("res://scripts/fieldwork.gd")
const Bank=preload("res://scripts/near_bank.gd")
const Body=preload("res://scripts/near_body.gd")
const Fauna=preload("res://scripts/near_fauna.gd")
var errors=0

func _initialize():
	var actor=Body.new()
	var fauna=Fauna.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/near"))
	for id in 9:
		if not OS.get_cmdline_user_args().is_empty() and not str(id) in OS.get_cmdline_user_args(): continue
		var bank=Bank.new()
		bank.length=(Field.FIRST+Field.COUNT) if id<3 else (48 if id<7 else 64)
		bank.layers=2 if id<7 else 1
		for view in 3:
			for f in bank.length:
				var parts=actor.human(id,view,f) if id<7 else fauna.animal(id,view,f)
				for img in parts:
					var r=img.get_used_rect()
					if r.position.x<1 or r.position.y<1 or r.end.x>=256 or r.end.y>=224:
						if errors<12: print("Edge ",[id,view,f,r])
						errors+=1
				bank.add(parts)
		var path="res://art/near/%d.res"%id
		if ResourceSaver.save(bank,path)!=OK:
			quit(1)
			return
		print("Baked ",id," / ",bank.frames.size()," cells")
	print("Edges ",errors)
	quit(int(errors>0))
