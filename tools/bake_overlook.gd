extends SceneTree
func _initialize():
	var art=preload("res://scripts/overlook_ink.gd").new()
	art.render_all()
	quit(art.error)
