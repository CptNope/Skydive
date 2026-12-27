extends SceneTree
const Field=preload("res://scripts/fieldwork.gd")
const Cast=preload("res://scripts/near_cast.gd")
const Salvage=preload("res://scripts/salvage.gd")
const NAMES=["Warden","Grower","Raider","Walker","Runner","Brute","Cinderhorn","Deer","Boar"]
const VIEWS=["front","profile","back"]
func _initialize():
	var args=OS.get_cmdline_user_args()
	var folder=args[0] if args.size() else "user://closeups"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:
		quit(1)
		return
	var artist=Cast.new()
	var count=0
	var edges=0
	for id in 9:
		var length=(Field.FIRST+Field.COUNT) if id<3 else (48 if id<7 else 64)
		var kit=Salvage.roll(47310,128+id,id,10) if id<7 else null
		for view in 3:
			var sheet=Image.create(2048,224*(length/8),false,Image.FORMAT_RGBA8)
			for f in length:
				var im=artist.render(id,view,f,kit)
				var r=im.get_used_rect()
				if r.position.x<=0 or r.position.y<=0 or r.end.x>=256 or r.end.y>=224 or not r.has_area():
					if edges<15: print("Check edge ",[id,view,f,r])
					edges+=1
				sheet.blit_rect(im,Rect2i(0,0,256,224),Vector2i(f%8,f/8)*Cast.CELL)
				count+=1
			if sheet.save_png(folder.path_join("%02d-%s-%s.png"%[id,NAMES[id],VIEWS[view]]))!=OK:
				quit(1)
				return
		print(NAMES[id]," ",length*3)
	print(count," exposures, ",edges," boundary checks failed")
	quit(int(edges>0))
