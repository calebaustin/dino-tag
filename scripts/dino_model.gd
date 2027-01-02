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
var gear: Array[Node] = []
var charm: Node3D               # hangs from the tail
var charm_size := 0.3
var trail: CPUParticles3D       # DINO POWER, see Gear
var swing := Vector2.ZERO       # which way it has swung, and how fast
var swing_v := Vector2.ZERO
var charm_at := Vector3.INF
var phase := 0.0
var roar := 0.0
var headless := false
var dt := 0.0139
var prep := 0.0          # seconds of winding up before a jump or take-off
var land := 0.0          # weight of the last landing, springing back to 0
var crouch := 0.0        # 0 standing .. 1 as low as it goes
var rise := 0.0          # upward speed, for the shape in the air
const GAPE := [0.42, 0.33, 0.27, 0.46]
const DEPTH := [0.30, 0.22, 0.26, 0.42]      # how far the body drops in a full crouch
const STRIDE := [1.5, 1.25, 1.0, 2.3]

func build(sp: int) -> void:
	species = sp
	gear.clear()
	charm = null
	trail = null
	charm_at = Vector3.INF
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

func set_skin(k: int) -> void:
	Skins.put(mat, k, Skins.TILE[species])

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
	var fly := species == Species.PTERA
	var dash := 0.0 if fly else smoothstep(6.6, 8.6, speed)      # sprinting, charging or lunging: stretched out low
	# arms up on the ground means a flyer is about to go
	var ready_ := fly and not air and lh != Vector3.INF and rh != Vector3.INF and minf(lh.y, rh.y) > (at["wingL"] as Vector3).y + 0.35
	prep = maxf(0.0, prep - delta)
	land = maxf(0.0, land - delta * 3.6)
	var low := 1.0 if prep > 0.0 else (0.75 if ready_ else sin(land * PI * 0.5) * 0.9)
	crouch = lerpf(crouch, 0.0 if air and prep <= 0.0 else low, 1.0 - exp(-(26.0 if low > crouch else 11.0) * delta))
	var up := clampf(rise / 5.0, -1.0, 1.0)      # 1 springing up, 0 at the top, -1 coming down
	var tuck := 1.0 - absf(up)
	var bob: float = absf(sin(phase)) * 0.045 * STRIDE[species] * amt + sin(t * 1.8) * 0.008
	skel.set_bone_pose_position(b["body"], at["body"] + Vector3(0, bob - crouch * float(DEPTH[species]), 0))
	_turn("body", Quaternion.from_euler(Vector3(((up * (0.34 if fly else 0.24) - 0.03) if air else crouch * (0.16 if prep > 0.0 or ready_ else -0.1)) - amt * 0.05 - dash * (0.06 if species == Species.TRIKE else 0.2), 0, sin(phase) * 0.035 * amt)))
	if species == Species.TRIKE:
		for l in [["fhipL", "fkneeL", 0.0], ["fhipR", "fkneeR", PI], ["bhipL", "bkneeL", PI + 0.5], ["bhipR", "bkneeR", 0.5]]:
			var ph: float = phase + l[2]
			if air:
				var front: bool = (l[0] as String).begins_with("f")
				_rx(l[0], (0.5 if front else -0.55) * maxf(up, 0.0) + (0.45 if front else 0.3) * tuck + 0.25 * maxf(-up, 0.0))
				_rx(l[1], -1.0 * tuck - 0.35 * maxf(up, 0.0) - 0.1)
				continue
			var q := _plant(l[0], l[1], "")
			_turn(l[0], q[0] * Quaternion(Vector3.RIGHT, sin(ph) * 0.62 * amt), 0.5)
			_turn(l[1], q[1] * Quaternion(Vector3.RIGHT, -maxf(0.0, cos(ph)) * 0.85 * amt), 0.5)
	else:
		for l in [["L", 0.0], ["R", PI]]:
			var ph2: float = phase + l[1]
			var sw := sin(ph2) * 0.72 * amt
			var lift := maxf(0.0, cos(ph2)) * amt
			if air and fly:             # legs trail behind in flight and swing down to land
				_rx("hip" + l[0], lerpf(-0.8, 0.25, maxf(-up, 0.0) * 0.6))
				_rx("knee" + l[0], -0.45)
				_rx("foot" + l[0], -0.35)
				continue
			if air:                     # push off, tuck at the top, reach for the ground
				var off := 0.12 if l[0] == "L" else -0.12
				_rx("hip" + l[0], -0.7 * maxf(up, 0.0) + 0.75 * tuck + 0.5 * maxf(-up, 0.0) + off)
				_rx("knee" + l[0], -0.3 * maxf(up, 0.0) - 1.15 * tuck - 0.25 * maxf(-up, 0.0))
				_rx("foot" + l[0], -0.6 * maxf(up, 0.0) + 0.55 * tuck + 0.1 * maxf(-up, 0.0))
				continue
			var q2 := _plant("hip" + l[0], "knee" + l[0], "foot" + l[0])
			_turn("hip" + l[0], q2[0] * Quaternion(Vector3.RIGHT, sw), 0.5)
			_turn("knee" + l[0], q2[1] * Quaternion(Vector3.RIGHT, -lift * 0.95), 0.5)
			_turn("foot" + l[0], (q2[0] * q2[1]).inverse() * Quaternion(Vector3.RIGHT, lift * 0.75 - sw * 0.45), 0.5)
	for i in 3:
		_turn("tail%d" % (i + 1), Quaternion.from_euler(Vector3(sin(t * 1.3 - i) * 0.05 + (up * 0.16 if air else -crouch * 0.1), sin(t * 1.7 + phase * 0.5 - i * 0.8) * (0.08 + 0.12 * amt), 0)))
	var hq := head_rot.get_rotation_quaternion()
	var e := hq.get_euler()
	e = Vector3(clampf(e.x, -0.9, 0.8), clampf(e.y, -1.1, 1.1), clampf(e.z, -0.5, 0.5))
	var toss := smoothstep(0.0, 0.25, roar) * 0.3      # head up to roar
	e.x += toss - crouch * 0.12 + dash * (-0.55 if species == Species.TRIKE else 0.16)      # horns down, or eyes on the prey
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
	_dangle(delta)
	if headless:
		skel.set_bone_pose_scale(b["neck"], Vector3.ONE * 0.001)

## A tail charm hangs straight down and swings as the tail moves.
func _dangle(delta: float) -> void:
	if charm == null or not charm.is_inside_tree() or delta <= 0.0:
		return
	var p := charm.global_position
	var gone := p - charm_at if charm_at.is_finite() else Vector3.ZERO
	charm_at = p
	if gone.length() > 1.5:
		gone = Vector3.ZERO
	var d := minf(delta, 0.04)
	var want := Vector2(-gone.x, -gone.z) / maxf(delta, 0.001) * 0.16
	swing_v += ((want.limit_length(1.0) - swing) * 60.0 - swing_v * 5.0) * d
	swing = (swing + swing_v * d).limit_length(1.2)
	var down := Vector3(swing.x, -1.0, swing.y).normalized()
	var fwd := (global_basis.z - down * global_basis.z.dot(down)).normalized()
	charm.global_basis = Basis(fwd.cross(down), -down, fwd).orthonormalized().scaled(Vector3.ONE * global_basis.get_scale().x)

## Bends a leg so its foot stays on the ground while the body drops. Gives the hip and knee turns.
func _plant(hip: String, knee: String, foot: String) -> Array:
	if crouch < 0.01:
		return [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var a: Vector3 = at[hip]
	var k: Vector3 = at[knee]
	var e: Vector3 = at[foot] if foot != "" else Vector3(k.x, 0.05, k.z)
	var to := e - a + Vector3.UP * crouch * float(DEPTH[species])
	var l1 := a.distance_to(k)
	var l2 := k.distance_to(e)
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.999)
	var n := to.normalized()
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var pole := (k - a) - n * (k - a).dot(n)           # keep bending the way the leg already bends
	if pole.length() < 0.03:
		pole = Vector3.BACK if hip.begins_with("f") else Vector3.FORWARD
	pole = (pole - n * pole.dot(n)).normalized()
	var mid := n * c * l1 + pole * sqrt(1.0 - c * c) * l1
	var q1 := between(k - a, mid)
	return [q1, q1.inverse() * between(e - k, n * d - mid)]

func _arm(s: String, hand: Vector3, amt: float) -> void:
	var sh: Vector3 = at["arm" + s]
	var el: Vector3 = at["fore" + s]
	var wr: Vector3 = at["hand" + s]
	if hand == Vector3.INF:
		var w := sin(phase + (0.0 if s == "L" else PI)) * 0.25 * amt - crouch * 0.5 + maxf(rise, 0.0) * 0.1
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
	if prep > 0.0:              # wings high, ready to drive down
		dir = Vector3(side * 0.6, 1.0, 0.25)
		tip = 0.3
	elif hand != Vector3.INF:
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
