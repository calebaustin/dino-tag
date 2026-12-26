extends SceneTree
func _init() -> void:
	var m := OpenXRActionMap.new()
	m.create_default_action_sets()
	print(ResourceSaver.save(m, "res://openxr_action_map.tres"))
	quit()
