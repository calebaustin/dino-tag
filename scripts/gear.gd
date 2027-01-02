class_name Gear
extends RefCounted
## Hats, shoes, backpacks and tail charms (art/gear.py). They show in the lobby, in races, on the winner screen and on seekers, never on someone hiding.
const FILES := {"wear": ["", "party", "crown", "goggles", "scarf", "tophat", "bowtie", "phones", "cap", "explorer", "miner", "aviator", "leafcrown", "chef", "pirate", "wizard", "viking", "flowers", "beanie", "unicorn", "mushroom", "duck", "kitty", "crown_golden", "wizard_cosmic", "viking_cyborg", "tophat_carbon", "pirate_magma", "beanie_frozen", "party_candy", "kitty_neon"],
	"shoes": ["", "sneakers", "rainboots", "bunnies", "skates", "trailboots", "digboots", "wingshoes", "junglekicks", "flippers", "cowboy", "moonboots", "springs", "sharks", "elf", "skates_golden", "moonboots_cosmic", "springs_cyborg", "sneakers_carbon", "rainboots_magma", "flippers_frozen", "bunnies_candy", "sharks_neon"],
	"pack": ["", "schoolbag", "jetpack", "shell", "teddy", "explorerpack", "digpack", "fanpack", "treasure", "guitar", "butterfly", "beewings", "snail", "fishbowl", "drum", "present", "rocket", "shell_golden", "butterfly_cosmic", "jetpack_cyborg", "schoolbag_carbon", "guitar_magma", "snail_frozen", "present_candy", "rocket_neon"],
	"charm": ["", "bell", "dice", "donut", "starcharm", "compass", "lantern", "paperplane", "tooth", "key", "cherries", "icecream", "pizza", "heart", "moon", "crystal", "yoyo", "starcharm_golden", "moon_cosmic", "dice_cyborg", "yoyo_carbon", "bell_magma", "crystal_frozen", "donut_candy", "heart_neon"]}
## Where each dino's feet are: bone, then the middle (out to the side, forward) and the size of a shoe (wide, tall, long)
const FEET := [
	[["foot", Vector2(0.158, -0.044), Vector3(0.32, 0.34, 0.60)]],
	[["fknee", Vector2(0.345, -0.490), Vector3(0.36, 0.46, 0.50)], ["bknee", Vector2(0.345, 0.510), Vector3(0.36, 0.46, 0.46)]],
	[["foot", Vector2(0.120, -0.022), Vector3(0.22, 0.23, 0.39)]],
	[["foot", Vector2(0.344, -0.055), Vector3(0.50, 0.58, 1.00)]]]
## Backpack: where it stands on the back, its size, its lean, then the strap: height of its middle, half its width and half its height
const BACKS := [[Vector3(0, 1.44, 0.10), 0.42, 0.10, 1.13, 0.30, 0.37], [Vector3(0, 1.62, 0.30), 0.62, 0.04, 1.08, 0.53, 0.58], [Vector3(0, 1.10, 0.10), 0.34, 0.16, 0.90, 0.17, 0.26], [Vector3(0, 2.49, 0.18), 0.74, 0.12, 1.95, 0.60, 0.60]]
## Tail charm: where it ties on, how long it hangs, how thick the tail is there
const TAILS := [[Vector3(0, 1.215, 1.45), 0.34, 0.055], [Vector3(0, 0.94, 1.70), 0.40, 0.105], [Vector3(0, 0.88, 0.58), 0.26, 0.030], [Vector3(0, 2.05, 2.20), 0.62, 0.115]]
const FACE := [3, 4, 6, 7]      # goggles, scarf, bow tie and headphones each have their own spot; the rest sit on top
## For each dino, in its own metres. top: where a hat sits, eyes, ears (middle of the skull) and throat; wide: hat size; tilt: how far hats lean.
const FIT := [
	{"top": Vector3(0, 1.77, -0.80), "eyes": Vector3(0, 1.745, -0.95), "ears": Vector3(0, 1.63, -0.76), "throat": Vector3(0, 1.31, -0.58), "wide": 0.25, "head": 0.29, "neck": 0.38, "tilt": 0.05, "lean": -0.5},
	{"top": Vector3(0, 1.45, -0.96), "eyes": Vector3(0, 1.21, -1.15), "ears": Vector3(0, 1.20, -0.98), "throat": Vector3(0, 0.98, -0.86), "wide": 0.33, "head": 0.52, "neck": 0.66, "tilt": 0.12, "lean": 0.3},
	{"top": Vector3(0, 1.545, -0.70), "eyes": Vector3(0, 1.485, -0.71), "ears": Vector3(0, 1.45, -0.63), "throat": Vector3(0, 1.27, -0.47), "wide": 0.17, "head": 0.19, "neck": 0.25, "tilt": -0.2, "lean": -0.4},
	{"top": Vector3(0, 3.02, -1.42), "eyes": Vector3(0, 2.85, -1.62), "ears": Vector3(0, 2.66, -1.25), "throat": Vector3(0, 2.02, -0.95), "wide": 0.54, "head": 0.80, "neck": 0.86, "tilt": -0.06, "lean": -0.15},
]
static var mats := {}

static func material(turning := false, look := 0) -> ShaderMaterial:
	var key := "%s%d" % [turning, look]
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = Geo.shader("gear" + key, ("""shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform vec3 sun_way;
global uniform vec3 sun_glow;
global uniform vec3 low_glow;
global uniform vec3 sky_glow;
varying vec3 rest;
EPIC
void vertex(){ rest = VERTEX; SPIN }
void fragment(){
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 up = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	vec3 sun = normalize((VIEW_MATRIX*vec4(sun_way,0.0)).xyz);
	float d = max(dot(n,sun),0.0);
	ALBEDO = COLOR.rgb*(mix(low_glow, sky_glow, dot(n,up)*0.5+0.5) + sun_glow*d*0.85) + vec3(0.25)*pow(max(dot(n,normalize(sun+VIEW)),0.0),30.0)*d;
	LOOK
}""").replace("EPIC", Geo.epic(look)).replace("LOOK", "ALBEDO = epic(rest, NORMAL, pow(ALBEDO, vec3(0.4545)), pow(1.0-max(dot(n,VIEW),0.0), 2.0), TIME);" if look > 0 else "").replace("SPIN", "float a = TIME*7.0; mat2 r = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); VERTEX.xz = r*VERTEX.xz; NORMAL.xz = r*NORMAL.xz;" if turning else ""))
		mats[key] = m
	return mats[key]

static func _piece(file: String, spin := false) -> MeshInstance3D:
	var bits := file.split("_")       # "crown_golden" is the crown, done in gold
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/gear_%s.res" % bits[0])
	mi.material_override = material(spin, Skins.LOOKS.find_custom(func(l): return l.name == bits[1].to_upper()) if bits.size() > 1 else 0)
	return mi

static func _on(m: DinoModel, bone: String) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	m.skel.add_child(ba)
	ba.bone_name = bone
	m.gear.append(ba)
	return ba

static func _loop(on: Node3D, r: Vector3, thick: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.0
	t.outer_radius = 1.0 + thick
	t.rings = 28
	t.ring_segments = 6
	mi.mesh = t
	mi.scale = r
	mi.material_override = Geo.glow(col)
	on.add_child(mi)
	return mi

## Dress a dino in [hat, shoes, backpack, charm]. 0 is nothing.
static func put(m: DinoModel, all: Array, power := 0) -> void:
	for g in m.gear:
		g.queue_free()
	m.gear.clear()
	m.charm = null
	m.trail = null
	if all.size() != 4:
		return
	_hat(m, all[0])
	if power > 0:
		_trail(m, power)
	if all[1] > 0:
		for f in FEET[m.species]:
			for side: float in [-1.0, 1.0]:
				var bone: String = f[0] + ("L" if side < 0.0 else "R")
				var ba := _on(m, bone)
				var mi := _piece(FILES.shoes[all[1]])
				mi.scale = f[2]
				ba.add_child(mi)
				mi.position = Vector3(f[1].x * side, -0.015 if Skins.base_of("shoes", all[1]) != 4 else 0.07 * f[2].y, f[1].y) - m.at[bone]
	if all[2] > 0:
		var b: Array = BACKS[m.species]
		var ba := _on(m, "body")
		var mi := _piece(FILES.pack[all[2]])
		ba.add_child(mi)
		mi.scale = Vector3.ONE * b[1]
		mi.rotation.x = b[2]
		mi.position = b[0] - m.at["body"]
		if all[2] == 7:
			var fan := _piece("fan", true)
			fan.rotation.x = PI / 2.0
			fan.position = Vector3(0, 0.48, 0.40)
			mi.add_child(fan)
		var strap := _loop(ba, Vector3(b[4], 1.0, b[5]), 0.05, Color("4a3020"))
		strap.rotation.x = PI / 2.0
		strap.scale.y = 1.6
		strap.position = Vector3(0, b[3], (b[0] as Vector3).z - 0.02) - m.at["body"]
	if all[3] > 0:
		var t: Array = TAILS[m.species]
		var ba := _on(m, "tail3")
		var ring := _loop(ba, Vector3.ONE * t[2], 0.35, Color("f2b92e"))
		ring.rotation.x = PI / 2.0
		ring.position = t[0] - m.at["tail3"]
		m.charm = Node3D.new()
		ba.add_child(m.charm)
		m.charm.position = ring.position + Vector3.DOWN * t[2]
		m.charm_size = t[1]
		var mi := _piece(FILES.charm[all[3]])
		mi.scale = Vector3.ONE * t[1]
		m.charm.add_child(mi)

## DINO POWER: a ribbon of light in the set's colours.
static func _trail(m: DinoModel, power: int) -> void:
	var big: float = [0.13, 0.17, 0.11, 0.26][m.species] * (m.global_basis.get_scale().y if m.is_inside_tree() else 1.0)
	var t := CPUParticles3D.new()
	t.amount = 36
	t.lifetime = 0.8
	t.local_coords = false
	t.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	t.emission_box_extents = Vector3(1.6, 2.6, 4.0) * big
	t.direction = Vector3.UP
	t.spread = 60.0
	t.gravity = Vector3.ZERO
	t.initial_velocity_min = big
	t.initial_velocity_max = big * 3.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE * big
	t.mesh = q
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	t.scale_amount_curve = c
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.67])
	g.colors = PackedColorArray((Skins.LOOKS[power].dust as Array).map(func(h): return Color(h)))
	t.color_initial_ramp = g
	var mat := ShaderMaterial.new()
	mat.shader = Geo.shader("spark", "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled; void vertex(){ mat4 v = VIEW_MATRIX; MODELVIEW_MATRIX = v * mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2]*length(MODEL_MATRIX[2]), MODEL_MATRIX[3]); } void fragment(){ float r = length(UV-0.5)*2.0; ALBEDO = COLOR.rgb*COLOR.rgb; ALPHA = smoothstep(1.0,0.0,r)*0.8; }")
	t.material_override = mat
	var ba := _on(m, "body")
	ba.add_child(t)
	m.trail = t

static func _hat(m: DinoModel, epic: int) -> void:
	if epic <= 0 or epic >= FILES.wear.size():
		return
	var k := Skins.base_of("wear", epic)
	var f: Dictionary = FIT[m.species]
	var low := k == 4 or k == 6
	var ba := _on(m, "body" if low else "head")
	var mi := _piece(FILES.wear[epic])
	ba.add_child(mi)
	var spot: Vector3
	var s: float = f.wide
	match k:
		3:
			spot = f.eyes
			mi.scale = Vector3(float(f.head) * 1.12, s * 1.25, s * 1.25)
			var band := MeshInstance3D.new()      # the strap round the back of the skull
			var t := TorusMesh.new()
			t.inner_radius = 0.93
			t.outer_radius = 1.07
			t.rings = 28
			t.ring_segments = 6
			band.mesh = t
			band.scale = Vector3(float(f.head) * 0.54, s * 0.5, float(f.head) * 0.62)
			band.material_override = Geo.glow(Color("4a3020"))
			ba.add_child(band)
			band.position = f.eyes + Vector3(0, 0, float(f.head) * 0.42) - m.at["head"]
		4:
			spot = f.throat
			mi.scale = Vector3.ONE * float(f.neck)
			mi.rotation.x = f.lean
		6:
			spot = f.throat + Vector3(0, -0.12, -0.52) * float(f.neck)
			mi.scale = Vector3.ONE * float(f.neck) * 0.62
			mi.rotation.x = float(f.lean) + 0.1
		7:
			spot = f.ears
			mi.scale = Vector3(float(f.head) * 1.1, s * 1.15, s * 1.15)
			var arch := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.92
			tm.outer_radius = 1.08
			tm.rings = 28
			tm.ring_segments = 6
			arch.mesh = tm
			arch.rotation.x = PI / 2
			var high: float = (f.top as Vector3).y - (f.ears as Vector3).y + 0.04
			arch.scale = Vector3(float(f.head) * 0.56, s * 0.7, high)
			arch.material_override = Geo.glow(Color("2b2e3a"))
			ba.add_child(arch)
			arch.position = f.ears - m.at["head"]
		_:
			spot = f.top
			mi.scale = Vector3.ONE * s * [1.0, 1.0, 0.92, 1.0, 1.0, 0.95, 1.0, 1.0, 1.0, 0.95, 1.05, 1.08, 1.0, 1.0, 1.05, 1.0, 1.05, 1.05, 1.05, 1.0, 0.95, 0.95, 1.0][k]
			mi.rotation.x = f.tilt
			if k == 8:
				var p := _piece("propeller", true)
				p.position.y = 0.72
				mi.add_child(p)
	mi.position = spot - m.at["body" if low else "head"]
