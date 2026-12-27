extends SceneTree
# One transparent 8 x 15 atlas for each weapon family. Frame ids match
# Action.frame, including the two empty final downed frames.
const Hands=preload("res://scripts/action_hands.gd")
const Sprites=preload("res://scripts/sprites.gd")
const Gear=preload("res://scripts/gear.gd")
const Looks=preload("res://scripts/looks.gd")
const CELL=Vector2i(320,180)

func _initialize():
	var args=OS.get_cmdline_user_args()
	var folder=args[0] if args.size() else "user://first_person"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:
		quit(1)
		return
	var sprites=Sprites.new()
	sprites.setup()
	var hands=Hands.new()
	var player={"worn":[[9,2,3,5,3,1],[],[],[]],"style":Looks.DEFAULTS[0]}
	for family in 8:
		player.gun=[family,(family+1)%6,(family+2)%6,[0,2,5,3,6,4,7,1][family],4,2]
		var sheet=Image.create(CELL.x*8,CELL.y*15,false,Image.FORMAT_RGBA8)
		for f in 120:
			var im=hands.frame(player,f,sprites.forge).get_image()
			sheet.blit_rect(im,Rect2i(Vector2i.ZERO,CELL),Vector2i(f%8,f/8)*CELL)
		var name=folder.path_join("%02d-%s.png"%[family,Gear.FRAMES[family][0].to_lower().replace(" ","-")])
		if sheet.save_png(name)!=OK:
			quit(1)
			return
		print(ProjectSettings.globalize_path(name))
	quit()
