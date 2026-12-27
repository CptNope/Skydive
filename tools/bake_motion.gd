extends SceneTree
# Rebuild the transparent motion atlases from the Dawn appearances and authored
# keyframes. Run headless after importing the Godot project.
const P=preload("res://scripts/poses.gd")
const Ink=preload("res://scripts/motion_art.gd")
const Dawn=preload("res://scripts/dawn.gd")

func _initialize():
	var ink=Ink.new()
	var dawn=Dawn.new()
	for i in 16:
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
		print("Baked actor %02d"%i)
	quit()
