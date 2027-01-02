extends SceneTree
## Turns the Blender output (art/out) into game files (assets). Run: godot --headless --xr-mode off -s tools/make_models.gd
const IN := "res://art/out/"
func _json(n: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(IN + n + ".json"))
func _init() -> void:
	var only := OS.get_cmdline_user_args()      # say "dinos" or a map to redo just that
	for n in [] if not only.is_empty() and not "dinos" in only else ["raptor", "trike", "ptera", "rex", "raptor_fp", "trike_fp", "rex_fp"]:
		_dino(n)
	for w in [["world", "", "w"], ["world", "volcano/", "volcano"], ["world", "frost/", "frost"], ["world", "bedroom/", "bedroom"]]:
		if not only.is_empty() and not w[2] in only:
			continue
		_world(w[1], w[2])
	if only.is_empty() or "gear" in only:
		for n in Array(DirAccess.get_files_at(IN)).filter(func(x): return x.begins_with("gear_") and x.ends_with(".json")).map(func(x): return x.trim_prefix("gear_").trim_suffix(".json")):
			_gear(n)
	var no := FastNoiseLite.new()
	no.frequency = 0.045
	no.fractal_octaves = 5
	var im := no.get_seamless_image(512, 512)
	im.save_png("res://assets/detail.png")
	print("models done")
	quit()
func _dino(n: String) -> void:
	var j := _json(n)
	var f := FileAccess.open(IN + n + ".bin", FileAccess.READ)
	var v := int(j.verts)
	var p := f.get_buffer(v * 12).to_vector3_array()
	var nr := f.get_buffer(v * 12).to_vector3_array()
	var uv := f.get_buffer(v * 8).to_vector2_array()
	var bi := f.get_buffer(v * 16).to_int32_array()
	var bw := f.get_buffer(v * 16).to_float32_array()
	var ix := f.get_buffer(int(j.tris) * 12).to_int32_array()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	if not n.ends_with("_fp"):
		a[Mesh.ARRAY_BONES] = bi
		a[Mesh.ARRAY_WEIGHTS] = bw
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var st := SurfaceTool.new()
	st.create_from(tmp, 0)
	st.generate_tangents()
	# where each point is on the standing dino, so skins stay put while it moves
	var done := st.commit_to_arrays()
	var at := PackedFloat32Array()
	var way := PackedFloat32Array()
	for i in (done[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		var q: Vector3 = done[Mesh.ARRAY_VERTEX][i]
		var w: Vector3 = done[Mesh.ARRAY_NORMAL][i]
		at.append_array([q.x, q.y, q.z])
		way.append_array([w.x, w.y, w.z])
	done[Mesh.ARRAY_CUSTOM0] = at
	done[Mesh.ARRAY_CUSTOM1] = way
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.set_meta("bones", j.bones)
	m.set_meta("badge", j.badge if j.badge != null else [])
	ResourceSaver.save(m, "res://assets/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	for s in ["_col", "_nrm"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(IN + n + s + ".png"), ProjectSettings.globalize_path("res://assets/" + n + s + ".png"))
## Things to wear.
func _gear(n: String) -> void:
	var j := _json("gear_" + n)
	var f := FileAccess.open(IN + "gear_" + n + ".bin", FileAccess.READ)
	var v := int(j.v)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(v * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = f.get_buffer(v * 12).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = f.get_buffer(v * 16).to_color_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(int(j.t) * 12).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ResourceSaver.save(m, "res://assets/gear_%s.res" % n, ResourceSaver.FLAG_COMPRESS)
func _world(dir: String, tag: String) -> void:
	var j := _json(dir + "world")
	for n in j.meta:
		var f := FileAccess.open(IN + dir + n + ".bin", FileAccess.READ)
		var v := int(j.meta[n].v)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(v * 12).to_vector3_array()
		var uv := f.get_buffer(v * 8).to_vector2_array()
		var cb := f.get_buffer(v * 4)
		if n == "ground" or n == "stone":
			a[Mesh.ARRAY_TEX_UV] = uv
		else:
			var c := PackedColorArray()
			c.resize(v)
			for i in v:
				c[i] = Color8(cb[i * 4], cb[i * 4 + 1], cb[i * 4 + 2], cb[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(j.meta[n].t) * 12).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if n == "ground":
			for k in ["coll", "heights", "hide", "fall", "pool", "hill", "decks", "routes", "bounce"]:
				if j.has(k):
					m.set_meta(k, j[k])
		ResourceSaver.save(m, "res://assets/%s_%s.res" % [tag, n], ResourceSaver.FLAG_COMPRESS)
	for n in ["ground", "stone", "sky"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(IN + dir + n + ".png"), ProjectSettings.globalize_path("res://assets/" + tag + "_" + n + ".png"))
