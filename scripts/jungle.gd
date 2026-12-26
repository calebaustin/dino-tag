class_name Jungle
extends Node3D
## The jungle dome from Blender (art/world.py), its collision shapes, and a map the computer players use to find their way.
const R := 22.0
const DOME_H := 13.0
var heights: Array
var hides: Array[Vector2] = []
var nav := AStarGrid2D.new()
var leaf: ShaderMaterial
var leaf_gap: ShaderMaterial
var plants: Array[MeshInstance3D] = []

## Clears the plants around you while a menu is open.
func part_leaves(open: bool, me: Vector3) -> void:
	var m := leaf_gap if open else leaf
	m.set_shader_parameter("me", me)
	if plants[0].material_override != m:
		for p in plants:
			p.material_override = m

func ground(x: float, z: float) -> float:
	var n := heights.size() - 1
	var u := clampf((x + R + 1) / (2.0 * (R + 1)) * n, 0, n - 0.001)
	var w := clampf((z + R + 1) / (2.0 * (R + 1)) * n, 0, n - 0.001)
	var i := int(u)
	var j := int(w)
	return lerpf(lerpf(heights[i][j], heights[i + 1][j], u - i), lerpf(heights[i][j + 1], heights[i + 1][j + 1], u - i), w - j)

static func ceiling(x: float, z: float) -> float:
	return DOME_H * sqrt(maxf(0.0, 1.0 - Vector2(x, z).length_squared() / ((R + 1.0) * (R + 1.0))))

func _show(n: String, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/w_%s.res" % n)
	mi.material_override = m
	add_child(mi)
	return mi

func _ready() -> void:
	var g := _show("ground", Geo.textured("res://assets/w_ground.png", 26.0))
	heights = g.mesh.get_meta("heights")
	for h in g.mesh.get_meta("hide"):
		hides.append(Vector2(h[0], h[1]))
	_show("stone", Geo.textured("res://assets/w_stone.png", 22.0))
	leaf = Geo.painted(1.0)
	leaf_gap = Geo.painted(1.0, true)
	for i in 8:
		var mi := _show("leaves%d" % i, leaf)
		mi.extra_cull_margin = 0.3
		plants.append(mi)
	var frame := Geo.painted(0.0)
	frame.set_shader_parameter("lift", Vector3(0.055, 0.085, 0.09))
	_show("dome0", frame)
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/w_sky.png")
	var sky := Sky.new()
	sky.sky_material = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.sky_rotation = Vector3.ZERO
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	_collide(g.mesh.create_trimesh_shape(), Transform3D.IDENTITY)
	for c in g.mesh.get_meta("coll"):
		var p := Vector3(c.c[0], c.c[1], c.c[2])
		match c.t:
			"box":
				var s := BoxShape3D.new()
				s.size = Vector3(c.s[0], c.s[1], c.s[2])
				_collide(s, Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch), p))
			"ball":
				var s := SphereShape3D.new()
				s.radius = c.r
				_collide(s, Transform3D(Basis.IDENTITY, p))
			"post":
				var s := CylinderShape3D.new()
				s.radius = c.r
				s.height = c.h
				_collide(s, Transform3D(Basis.IDENTITY, p))
	_water(g.mesh.get_meta("fall"), g.mesh.get_meta("pool"))

func _collide(shape: Shape3D, xf: Transform3D) -> void:
	var b := StaticBody3D.new()
	b.transform = xf
	var s := CollisionShape3D.new()
	s.shape = shape
	b.add_child(s)
	add_child(b)

func _water(fall: Array, pool: Array) -> void:
	var at := Vector3(fall[0][0], 0, fall[0][2])
	var b := Basis(Vector3.UP, fall[1])
	var m := ShaderMaterial.new()
	m.shader = Geo.shader("fall", "shader_type spatial; render_mode unshaded, cull_disabled, blend_mix; uniform sampler2D d : repeat_enable, filter_linear_mipmap; void vertex(){ VERTEX.z += sin(UV.y*2.0)*0.35; } void fragment(){ float a = texture(d, vec2(UV.x*1.7, UV.y*0.35 - TIME*0.55)).r; float c = texture(d, vec2(UV.x*4.0+0.3, UV.y*0.6 - TIME*0.95)).r; float f = smoothstep(0.42,0.75,a*0.55+c*0.5); float foam = smoothstep(0.86,1.0,UV.y); ALBEDO = mix(vec3(0.22,0.42,0.46), vec3(0.86,0.94,0.95), clamp(f+foam,0.0,1.0)); ALPHA = clamp(0.62+f*0.38+foam,0.0,1.0)*smoothstep(0.0,0.09,UV.x+(a-0.5)*0.1)*smoothstep(1.0,0.91,UV.x+(c-0.5)*0.1); }")
	m.set_shader_parameter("d", load("res://assets/detail.png"))
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.7, 6.3)
	pm.subdivide_depth = 8
	pm.orientation = PlaneMesh.FACE_Z
	q.mesh = pm
	q.material_override = m
	q.transform = Transform3D(b, at + b * Vector3(0, 2.75, 0.95))
	add_child(q)
	var pool_m := MeshInstance3D.new()
	var cy := PlaneMesh.new()
	cy.size = Vector2(5.4, 5.4)
	pool_m.mesh = cy
	var pmat := ShaderMaterial.new()
	pmat.shader = Geo.shader("pool", "shader_type spatial; render_mode unshaded, blend_mix; uniform sampler2D d : repeat_enable, filter_linear_mipmap; void fragment(){ vec2 p = UV-0.5; float a = texture(d, UV*1.6+vec2(TIME*0.03,TIME*0.02)).r; float c = texture(d, UV*2.3-vec2(TIME*0.025,-TIME*0.03)).r; float s = smoothstep(0.56,0.7,(a+c)*0.5); ALBEDO = mix(vec3(0.06,0.2,0.2), vec3(0.62,0.82,0.86), s*0.55+0.14); ALPHA = 0.82*smoothstep(0.5,0.4,length(p)); }")
	pmat.set_shader_parameter("d", load("res://assets/detail.png"))
	pool_m.material_override = pmat
	pool_m.position = Vector3(pool[0], ground(pool[0], pool[1]) + 0.33, pool[1])
	add_child(pool_m)
	var snd := AudioStreamPlayer3D.new()
	var w: AudioStreamWAV = load("res://sounds/water.wav")
	snd.stream = w
	snd.unit_size = 4.0
	snd.max_distance = 26.0
	snd.position = at + Vector3(0, 1.5, 0)
	add_child(snd)
	snd.play()

## Which square metres are walkable, for the computer players. Host only; needs one physics frame first.
func build_nav() -> void:
	var n := int(R)
	nav.region = Rect2i(-n, -n, n * 2 + 1, n * 2 + 1)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	var sp := SphereShape3D.new()
	sp.radius = 0.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sp
	q.collision_mask = 1
	var sps := get_world_3d().direct_space_state
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var solid := Vector2(x, z).length() > R - 1.2
			if not solid:
				q.transform = Transform3D(Basis.IDENTITY, Vector3(x, ground(x, z) + 1.05, z))
				solid = not sps.intersect_shape(q, 1).is_empty()
			nav.set_point_solid(Vector2i(x, z), solid)

func open_near(p: Vector2) -> Vector2i:
	var c := Vector2i(p.round())
	for r in 6:
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var k := c + Vector2i(dx, dz)
				if nav.is_in_boundsv(k) and not nav.is_point_solid(k):
					return k
	return Vector2i(12, 0)

func path(a: Vector3, to: Vector2) -> PackedVector2Array:
	return nav.get_point_path(open_near(Vector2(a.x, a.z)), open_near(to), true)

## Near enough to a big plant that you can't be seen from a distance.
func covered(p: Vector3) -> bool:
	for h in hides:
		if absf(h.x - p.x) < 1.3 and absf(h.y - p.z) < 1.3:
			return true
	return false

func sees(a: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, to, 1)).is_empty()
