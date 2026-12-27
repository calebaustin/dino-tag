class_name Land
extends Node3D
## One map from Blender (art/world.py, art/maps.py and art/bedroom.py), its collision shapes, and the grid the computer players use to find their way.
## Every map has the same size and the same kinds of cover; the hill in the middle sits somewhere else on each.
const JUNGLE := 0
const VOLCANO := 1
const FROST := 2
const BEDROOM := 3
const RANDOM := 4             # the host's choice, never an actual map
const NAMES := ["JUNGLE DOME", "VOLCANO BADLANDS", "FROZEN VALLEY", "GIANT BEDROOM", "RANDOM"]
const FILES := ["w", "volcano", "frost", "bedroom"]
const PARTS := ["ground.res", "stone.res", "dome0.res", "leaves0.res", "leaves1.res", "leaves2.res", "leaves3.res", "leaves4.res", "leaves5.res", "leaves6.res", "leaves7.res", "ground.png", "stone.png", "sky.png"]
## Light on the dinos: [towards the sun, sun colour, light from below, light from above]
const LIGHT := [[Vector3(0.379, 0.788, 0.485), Vector3(1.15, 1.02, 0.82), Vector3(0.26, 0.29, 0.22), Vector3(0.62, 0.72, 0.78)],
	[Vector3(-0.60, 0.56, 0.57), Vector3(1.22, 0.92, 0.66), Vector3(0.36, 0.25, 0.20), Vector3(0.68, 0.62, 0.64)],
	[Vector3(0.58, 0.50, -0.64), Vector3(0.95, 0.88, 0.78), Vector3(0.46, 0.52, 0.60), Vector3(0.68, 0.78, 0.92)],
	[Vector3(0.56, 0.44, 0.70), Vector3(1.00, 0.76, 0.50), Vector3(0.34, 0.32, 0.36), Vector3(0.56, 0.62, 0.86)]]
static var asked := {}        # files on their way in
var kind := JUNGLE
var hill := Vector3.ZERO      # middle of the hill (x, z) and how far it is turned
const R := 22.0
const DOME_H := 13.0
static var now: Land          # the map in use
var decks: Array = []         # raised places: [x, z, turn, half width, half length, height]. The hill's roof is first
var routes: Array = []        # for each, the ways up from the ground, as places to walk through
var bounces: Array = []       # springy cushions: [x, z, size, height]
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

## From the map to the hill's own directions, where its ramps run along y, and back.
func to_hill(p: Vector2) -> Vector2:
	return (p - Vector2(hill.x, hill.y)).rotated(hill.z)

func from_hill(p: Vector2) -> Vector2:
	return p.rotated(-hill.z) + Vector2(hill.x, hill.y)

## Which raised place this is standing on, or -1 for the ground.
func deck(p: Vector3) -> int:
	for i in decks.size():
		var k: Array = decks[i]
		var q := Vector2(p.x - k[0], p.z - k[1]).rotated(k[2])
		if p.y > float(k[5]) - 1.2 and absf(q.x) < float(k[3]) + 0.1 and absf(q.y) < float(k[4]) + 0.1:
			return i
	return -1

## Somewhere on a raised place, away from its edges.
func on_deck(i: int, across := 0.0, along := 0.0) -> Vector2:
	var k: Array = decks[i]
	return Vector2(across * k[3], along * k[4]).rotated(-float(k[2])) + Vector2(k[0], k[1])

func deck_height(i: int) -> float:
	return float(decks[i][5]) if i >= 0 else 0.0

## A dino landed here: is there something springy underneath?
func springy(p: Vector3) -> bool:
	return bounces.any(func(b): return Vector2(p.x - b[0], p.z - b[1]).length() < b[2] and p.y > b[3] - 0.35 and p.y < b[3] + 0.6)

static func file(k: int, part: String) -> String:
	return "res://assets/%s_%s" % [FILES[k], part]

## Starts loading a map in the background, so switching to it is quick.
static func preload_map(k: int) -> void:
	for p in PARTS:
		if ResourceLoader.load_threaded_request(file(k, p)) == OK:
			asked[file(k, p)] = true

func _res(part: String) -> Resource:
	var f := file(kind, part)
	return ResourceLoader.load_threaded_get(f) if asked.erase(f) else load(f)

## Colours the dinos to match. Call whenever this map comes into use.
func light_up() -> void:
	for i in 4:
		RenderingServer.global_shader_parameter_set(["sun_way", "sun_glow", "low_glow", "sky_glow"][i], LIGHT[kind][i])
	RenderingServer.global_shader_parameter_set("grain", 0.22 if kind == FROST else 0.3 if kind == BEDROOM else 1.0)      # snow, ice and toys are smooth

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
	mi.mesh = _res(n + ".res")
	mi.material_override = m
	add_child(mi)
	return mi

func _enter_tree() -> void:
	now = self
	light_up()

func _ready() -> void:
	var g := _show("ground", Geo.textured(_res("ground.png"), 26.0))
	if g.mesh.has_meta("hill"):
		var hl: Array = g.mesh.get_meta("hill")
		hill = Vector3(hl[0], hl[1], hl[2])
	decks = g.mesh.get_meta("decks") if g.mesh.has_meta("decks") else [[hill.x, hill.y, hill.z, 4.6, 4.6, 3.6]]
	for r in g.mesh.get_meta("routes") if g.mesh.has_meta("routes") else []:
		routes.append(r.map(func(w): return w.map(func(q): return Vector2(q[0], q[1]))))
	if routes.is_empty():
		routes = [[1.0, -1.0].map(func(s): return [from_hill(Vector2(0, s * 11.2)), from_hill(Vector2(0, s * 3.6))])]
	bounces = g.mesh.get_meta("bounce") if g.mesh.has_meta("bounce") else []
	heights = g.mesh.get_meta("heights")
	for h in g.mesh.get_meta("hide"):
		hides.append(Vector2(h[0], h[1]))
	_show("stone", Geo.textured(_res("stone.png"), 22.0))
	leaf = Geo.painted(1.0)
	leaf_gap = Geo.painted(1.0, true)
	for i in 8:
		var mi := _show("leaves%d" % i, leaf)
		mi.extra_cull_margin = 0.3
		plants.append(mi)
	var frame := Geo.painted(0.0)
	frame.set_shader_parameter("lift", [Vector3(0.055, 0.085, 0.09), Vector3(0.07, 0.05, 0.045), Vector3(0.09, 0.11, 0.14), Vector3(0.02, 0.02, 0.03)][kind])
	_show("dome0", frame)
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = _res("sky.png")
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
	if kind == JUNGLE or kind == VOLCANO:
		_water(g.mesh.get_meta("fall"), g.mesh.get_meta("pool"))
	if kind == VOLCANO or kind == FROST:
		_drift()

func _collide(shape: Shape3D, xf: Transform3D) -> void:
	var b := StaticBody3D.new()
	b.transform = xf
	var s := CollisionShape3D.new()
	s.shape = shape
	b.add_child(s)
	add_child(b)

## Snow, or embers and ash, drifting all around you. One mesh that wraps around the camera, so it costs next to nothing.
func _drift() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in (420 if kind == FROST else 260):
		var c := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_color(c)
			st.set_uv(uv)
			st.add_vertex(Vector3.ZERO)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
	var m := ShaderMaterial.new()
	m.shader = Geo.shader("drift", """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float snow = 1.0;
varying vec4 c;
varying float near;
void vertex(){
	c = COLOR;
	float t = TIME;
	vec3 go = mix(vec3(0.35, 0.55 + c.a*0.7, 0.2), vec3(0.4, -0.75 - c.a*0.7, 0.25), snow);
	vec3 box = vec3(13.0, 9.0, 13.0);
	vec3 p = c.rgb*box + go*t + vec3(sin(t*0.9 + c.a*40.0), 0.0, cos(t*0.7 + c.g*40.0))*0.35;
	vec3 eye = CAMERA_POSITION_WORLD;
	p = mod(p - eye, box) - box*0.5;
	near = smoothstep(0.5, 1.6, length(p))*smoothstep(6.4, 4.5, length(p.xz));
	float s = mix(0.008 + c.b*0.012, 0.012 + c.b*0.016, snow);
	vec3 r = normalize(vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]));
	vec3 u = normalize(vec3(VIEW_MATRIX[0][1], VIEW_MATRIX[1][1], VIEW_MATRIX[2][1]));
	vec3 w = eye + p + (r*(UV.x - 0.5) + u*(UV.y - 0.5))*s*2.0;
	near *= smoothstep(0.0, 1.0, 21.5 - length(w.xz));
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(w, 1.0);
}
void fragment(){
	float a = smoothstep(0.5, 0.2, length(UV - 0.5));
	bool hot = c.a > 0.45;
	float beat = 0.6 + 0.4*sin(TIME*(3.0 + c.r*4.0) + c.g*30.0);
	ALBEDO = snow > 0.5 ? vec3(0.96, 0.98, 1.0) : (hot ? vec3(1.0, 0.42, 0.1)*(0.7 + beat*0.6) : vec3(0.2, 0.17, 0.16));
	ALPHA = a*near*(snow > 0.5 ? 0.85 : (hot ? beat : 0.6));
}""")
	m.set_shader_parameter("snow", 1.0 if kind == FROST else 0.0)
	mi.material_override = m
	add_child(mi)

func _water(fall: Array, pool: Array) -> void:
	var at := Vector3(fall[0][0], 0, fall[0][2])
	var b := Basis(Vector3.UP, fall[1])
	var m := ShaderMaterial.new()
	m.shader = Geo.shader("fall", "shader_type spatial; render_mode unshaded, cull_disabled, blend_mix; uniform sampler2D d : repeat_enable, filter_linear_mipmap; void vertex(){ VERTEX.z += sin(UV.y*2.0)*0.35; } void fragment(){ float a = texture(d, vec2(UV.x*1.7, UV.y*0.35 - TIME*0.55)).r; float c = texture(d, vec2(UV.x*4.0+0.3, UV.y*0.6 - TIME*0.95)).r; float f = smoothstep(0.42,0.75,a*0.55+c*0.5); float foam = smoothstep(0.86,1.0,UV.y); ALBEDO = mix(vec3(0.22,0.42,0.46), vec3(0.86,0.94,0.95), clamp(f+foam,0.0,1.0)); ALPHA = clamp(0.62+f*0.38+foam,0.0,1.0)*smoothstep(0.0,0.09,UV.x+(a-0.5)*0.1)*smoothstep(1.0,0.91,UV.x+(c-0.5)*0.1); }")
	if kind == VOLCANO:
		m.shader = Geo.shader("lavafall", "shader_type spatial; render_mode unshaded, cull_disabled, blend_mix; uniform sampler2D d : repeat_enable, filter_linear_mipmap; void vertex(){ VERTEX.z += sin(UV.y*2.0)*0.35; } void fragment(){ float a = texture(d, vec2(UV.x*1.2, UV.y*0.5 - TIME*0.085)).r; float c = texture(d, vec2(UV.x*2.6+0.3, UV.y*0.9 - TIME*0.13)).r; float h = smoothstep(0.36,0.66,a*0.6+c*0.4); vec3 l = mix(vec3(0.30,0.035,0.01), vec3(1.0,0.27,0.02), smoothstep(0.0,0.5,h)); ALBEDO = mix(l, vec3(1.0,0.78,0.30), smoothstep(0.55,1.0,h)); ALPHA = smoothstep(0.0,0.07,UV.x+(a-0.5)*0.12)*smoothstep(1.0,0.93,UV.x+(c-0.5)*0.12); }")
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
	if kind == VOLCANO:
		pmat.shader = Geo.shader("lavapool", "shader_type spatial; render_mode unshaded, blend_mix; uniform sampler2D d : repeat_enable, filter_linear_mipmap; void fragment(){ vec2 p = UV-0.5; float a = texture(d, UV*1.1+vec2(TIME*0.008,TIME*0.006)).r; float c = texture(d, UV*2.4-vec2(TIME*0.007,-TIME*0.009)+a*0.12).r; float crust = smoothstep(0.42,0.60,a*0.5+c*0.5); float beat = 0.9+0.1*sin(TIME*1.3+a*12.0); vec3 hot = mix(vec3(1.0,0.30,0.03), vec3(1.0,0.74,0.26), smoothstep(0.40,0.25,a*0.5+c*0.5))*beat; ALBEDO = mix(hot, vec3(0.13,0.045,0.03), crust*0.93); ALPHA = smoothstep(0.5,0.45,length(p)); }")
	pmat.set_shader_parameter("d", load("res://assets/detail.png"))
	pool_m.material_override = pmat
	pool_m.position = Vector3(pool[0], ground(pool[0], pool[1]) + 0.33, pool[1])
	add_child(pool_m)
	var snd := AudioStreamPlayer3D.new()
	var w: AudioStreamWAV = load("res://sounds/%s.wav" % ("lava" if kind == VOLCANO else "water"))
	snd.stream = w
	snd.unit_size = 4.0
	snd.bus = "Game"
	snd.max_distance = 26.0
	snd.position = at + Vector3(0, 1.5, 0)
	snd.autoplay = true
	add_child(snd)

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
	# close off little pockets between the rocks, so nobody starts in one or is sent to one
	var todo := [open_near(from_hill(Vector2(0, 12.2)))]
	var seen := {todo[0]: true}
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var k := c + d
			if nav.region.has_point(k) and not seen.has(k) and not nav.is_point_solid(k):
				seen[k] = true
				todo.append(k)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			if not seen.has(Vector2i(x, z)):
				nav.set_point_solid(Vector2i(x, z), true)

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
