class_name Pointer
extends MeshInstance3D
## An arrow in front of you that always points at the next ring.
func _init() -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.055
	c.height = 0.2
	c.radial_segments = 4
	c.rings = 1
	mesh = c
	var m := Geo.glow(Color("ffd23a"))
	m.no_depth_test = true
	m.render_priority = 16
	material_override = m
	position = Vector3(0, 0.36, -1.9)
	visible = false

func aim(at: Vector3) -> void:
	var d := at - global_position
	if d.length() > 0.5:
		var y := d.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		global_basis = Basis(x, y, x.cross(y)).orthonormalized()
