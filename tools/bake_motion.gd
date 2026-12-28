extends SceneTree
# Rebuild the transparent motion atlases from the Dawn appearances and authored
# keyframes. Run headless after importing the Godot project.
const P=preload("res://scripts/poses.gd")
const Ink=preload("res://scripts/motion_art.gd")
const Dawn=preload("res://scripts/dawn.gd")

func _initialize():
	var ink=Ink.new()
	var dawn=Dawn.new()
	var bank=preload("res://scripts/motion_bank.gd").new()
	var pack_only="--pack-only" in OS.get_cmdline_user_args()
	for i in 16:
		if pack_only:
			var source=Image.new()
			if source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/motion/%02d.png"%i))!=OK or source.get_size()!=Vector2i(P.WIDTH*P.X,P.HEIGHT*P.Y*3):
				push_error("Invalid motion sheet %02d"%i)
				quit(1)
				return
			bank.append_sheet(source)
			continue
		var atlas=Image.create(P.WIDTH*P.X,P.HEIGHT*P.Y*3,false,Image.FORMAT_RGBA8)
		for a in 3:
			ink.prepare(i,a,dawn.actor(i,a,0,2))
			for f in 48:
				var cel=ink.draw_body(f,P.pose(i,a,f))
				if cel.is_invisible():
					push_error("Empty frame %d/%d/%d"%[i,a,f])
					quit(1)
					return
				atlas.blit_rect(cel,Rect2i(0,0,P.WIDTH,P.HEIGHT),P.rect(a,f).position)
		if atlas.save_png("res://art/motion/%02d.png"%i)!=OK:
			quit(1)
			return
		bank.append_sheet(atlas)
		print("Baked actor %02d"%i)
	if ResourceSaver.save(bank,"res://art/motion/bodies.res")!=OK:
		push_error("Failed to save the motion bank")
		quit(1)
		return
	print("Packed ",bank.rows.size()*P.X," motion frames")
	quit()
