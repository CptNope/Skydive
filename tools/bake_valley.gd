extends SceneTree
const Studio=preload("res://scripts/outpost_ink.gd")
func _initialize():
	var ink=Studio.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/valley"))
	var jobs=OS.get_cmdline_user_args()
	if jobs.is_empty() or "trees" in jobs:
		for k in 3: ink.sheet("pine%d"%k,288,384,4,6,func(i,j): ink.pine(k,i,j))
		ink.sheet("stone",160,128,4,1,ink.rock)
		ink.sheet("brush",160,80,12,12,ink.brush)
	if jobs.is_empty() or "village" in jobs: ink.village()
	if jobs.is_empty() or "field" in jobs: ink.field()
	if jobs.is_empty() or "extra" in jobs: ink.extra()
	quit(ink.error)
