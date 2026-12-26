class_name DinoModel
extends Node3D
## A Blender-made dino: one smooth skinned mesh, posed from code. Forward is -Z, origin at the feet.
var species := -1
var skel: Skeleton3D
var mi: MeshInstance3D
var mat: ShaderMaterial
var b := {}          # bone name -> index
var at := {}         # bone name -> rest position in body space
var badges: Array[MeshInstance3D] = []
var phase := 0.0
var roar := 0.0
var headless := false
var dt := 0.0139
const GAPE := [0.42, 0.33, 0.27, 0.46]
const STRIDE := [1.5, 1.25, 1.0, 2.3]

func build(sp: int) -> void:
	species = sp
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	b.clear(); at.clear(); badges.clear()
	var mesh: ArrayMesh = load("res://assets/%s.res" % Species.of(sp).file)
	skel = Skeleton3D.new()
	add_child(skel)
	var bones: Array = mesh.get_meta("bones")
	for r in bones:
		var i := skel.add_bone(r[0])
		b[r[0]] = i
		at[r[0]] = Vector3(r[2][0], r[2][1], r[2][2])
	for r in bones:
		var i: int = b[r[0]]
		var par := int(r[1])
		if par >= 0:
			skel.set_bone_parent(i, par)
		var rest := Transform3D(Basis.IDENTITY, at[r[0]] - (at[bones[par][0]] if par >= 0 else Vector3.ZERO))
		skel.set_bone_rest(i, rest)
		skel.set_bone_pose_position(i, rest.origin)
	mi = MeshInstance3D.new()
	mi.mesh = mesh
	mat = Geo.hide("res://assets/" + Species.of(sp).file)
	mi.material_override = mat
	skel.add_child(mi)
	mi.skin = skel.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	mi.custom_aabb = AABB(Vector3(-3, -0.5, -3.5), Vector3(6, 5, 7.5))
	var bd: Array = mesh.get_meta("badge")
	var ba := BoneAttachment3D.new()
	skel.add_child(ba)
	ba.bone_name = "body"
	for sx: float in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		var s := 1.0 if sp != Species.REX else 1.6
		cy.top_radius = 0.075 * s
		cy.bottom_radius = 0.095 * s
		cy.height = 0.05 * s
		cy.radial_segments = 6
		cy.rings = 1
		m.mesh = cy
		m.rotation.z = -PI / 2 * sx
		m.position = Vector3(bd[0] * sx, bd[1], bd[2]) - at["body"]
		ba.add_child(m)
		badges.append(m)

func set_badge(m: Material) -> void:
	for x in badges:
		x.material_override = m

func set_team(col: Color, tint: float, glowing: float) -> void:
	mat.set_shader_parameter("team", Vector3(col.srgb_to_linear().r, col.srgb_to_linear().g, col.srgb_to_linear().b))
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("glowing", glowing)

func _turn(n: String, q: Quaternion, k := 0.35) -> void:
	if b.has(n):
		var i: int = b[n]
		k = 1.0 - pow(1.0 - k, minf(dt, 0.1) * 72.0)      # same smoothness at any frame rate
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(q, k))

func _rx(n: String, a: float) -> void:
	_turn(n, Quaternion(Vector3.RIGHT, a))

static func between(a: Vector3, c: Vector3) -> Quaternion:
	a = a.normalized()
	c = c.normalized()
	if a.dot(c) < -0.999:
		return Quaternion(Vector3.UP, PI)
	return Quaternion(a, c)

## hands: positions relative to the dino's feet and facing; Vector3.INF = make something up.
func animate(delta: float, speed: float, air: bool, head_rot: Basis, lh: Vector3, rh: Vector3, flapping: float) -> void:
	dt = delta
	phase = fmod(phase + delta * clampf(speed, 0, 14) / STRIDE[species] * PI, TAU * 64.0)
	var amt := clampf(speed / 3.0, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.001
	var bob: float = absf(sin(phase)) * 0.045 * STRIDE[species] * amt + sin(t * 1.8) * 0.008
	skel.set_bone_pose_position(b["body"], at["body"] + Vector3(0, bob, 0))
	_turn("body", Quaternion.from_euler(Vector3((0.0 if not air else -0.06) - amt * 0.05, 0, sin(phase) * 0.035 * amt)))
	if species == Species.TRIKE:
		for l in [["fhipL", "fkneeL", 0.0], ["fhipR", "fkneeR", PI], ["bhipL", "bkneeL", PI + 0.5], ["bhipR", "bkneeR", 0.5]]:
			var ph: float = phase + l[2]
			_rx(l[0], sin(ph) * 0.62 * amt)
			_rx(l[1], -maxf(0.0, cos(ph)) * 0.85 * amt)
	else:
		for l in [["L", 0.0], ["R", PI]]:
			var ph2: float = phase + l[1]
			var sw := sin(ph2) * 0.72 * amt
			var lift := maxf(0.0, cos(ph2)) * amt
			if air:
				sw = -0.75 if species == Species.PTERA else 0.45
				lift = 0.55 if species == Species.PTERA else 0.7
			_rx("hip" + l[0], sw)
			_rx("knee" + l[0], -lift * 0.95)
			_rx("foot" + l[0], lift * 0.75 - sw * 0.45)
	for i in 3:
		_turn("tail%d" % (i + 1), Quaternion.from_euler(Vector3(sin(t * 1.3 - i) * 0.05, sin(t * 1.7 + phase * 0.5 - i * 0.8) * (0.08 + 0.12 * amt), 0)))
	var hq := head_rot.get_rotation_quaternion()
	var e := hq.get_euler()
	e = Vector3(clampf(e.x, -0.9, 0.8), clampf(e.y, -1.1, 1.1), clampf(e.z, -0.5, 0.5))
	_turn("neck", Quaternion.from_euler(e * 0.45), 0.4)
	_turn("head", Quaternion.from_euler(e * 0.55), 0.4)
	roar = maxf(0.0, roar - delta)
	_turn("jaw", Quaternion(Vector3.RIGHT, -0.12 if roar > 0.0 else GAPE[species] * (0.82 + 0.1 * sin(t * 2.3))), 0.25)
	if b.has("armL"):
		_arm("L", lh, amt)
		_arm("R", rh, amt)
	if b.has("wingL"):
		_wing("L", -1.0, lh, air, flapping, amt, t)
		_wing("R", 1.0, rh, air, flapping, amt, t)
	if headless:
		skel.set_bone_pose_scale(b["neck"], Vector3.ONE * 0.001)

func _arm(s: String, hand: Vector3, amt: float) -> void:
	var sh: Vector3 = at["arm" + s]
	var el: Vector3 = at["fore" + s]
	var wr: Vector3 = at["hand" + s]
	if hand == Vector3.INF:
		var w := sin(phase + (0.0 if s == "L" else PI)) * 0.25 * amt
		_rx("arm" + s, w)
		_rx("fore" + s, w * 0.6)
		return
	var l1 := sh.distance_to(el)
	var l2 := el.distance_to(wr)
	var d := hand - sh
	var len_ := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.985)
	d = d.normalized()
	var ca := clampf((l1 * l1 + len_ * len_ - l2 * l2) / (2.0 * l1 * len_), -1.0, 1.0)
	var pole := Vector3(0.35 * (-1.0 if s == "L" else 1.0), -1.0, 0.45)
	pole = (pole - d * pole.dot(d)).normalized()
	var e2 := d * ca * l1 + pole * sqrt(1.0 - ca * ca) * l1
	var q1 := between(el - sh, e2)
	var q2 := between(wr - el, d * len_ - e2)
	_turn("arm" + s, q1, 0.6)
	_turn("fore" + s, q1.inverse() * q2, 0.6)

func _wing(s: String, side: float, hand: Vector3, air: bool, flapping: float, amt: float, t: float) -> void:
	var dir: Vector3
	var tip := 0.0
	var fold := 0.0
	if hand != Vector3.INF:
		dir = hand - (at["wing" + s] as Vector3)
		dir.x = maxf(dir.x * side, 0.15) * side
		tip = clampf(-dir.normalized().y * 0.3, -0.35, 0.35)
	elif air:
		var w := sin(t * 10.0)
		dir = Vector3(side, w * 0.75 * flapping + 0.1, 0.0)
		tip = cos(t * 10.0) * 0.45 * flapping
	else:
		dir = Vector3(side * 0.55, 0.12 + sin(phase) * 0.08 * amt, 0.55)
		fold = 1.75
	var x := dir.normalized() * side
	var z := (Vector3.BACK - x * x.z).normalized()
	_turn("wing" + s, Basis(x, z.cross(x), z).orthonormalized().get_rotation_quaternion(), 0.45)
	_turn("wtip" + s, Quaternion.from_euler(Vector3(0, -fold * side, tip * side)), 0.4)
