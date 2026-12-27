class_name Gear
extends RefCounted
## Hats and other things dinos wear (art/gear.py). They show in the lobby, on the winner screen and on seekers, never on someone hiding.
const FILES := ["", "party", "crown", "goggles", "scarf", "tophat", "bowtie", "phones", "cap"]
const FACE := [3, 4, 6, 7]      # goggles, scarf, bow tie and headphones each have their own spot; the rest sit on top
## For each dino, in its own metres. top: where a hat sits, eyes, ears (middle of the skull) and throat; wide: hat size; tilt: how far hats lean.
const FIT := [
	{"top": Vector3(0, 1.77, -0.80), "eyes": Vector3(0, 1.745, -0.95), "ears": Vector3(0, 1.63, -0.76), "throat": Vector3(0, 1.31, -0.58), "wide": 0.25, "head": 0.29, "neck": 0.38, "tilt": 0.05, "lean": -0.5},
	{"top": Vector3(0, 1.45, -0.96), "eyes": Vector3(0, 1.21, -1.15), "ears": Vector3(0, 1.20, -0.98), "throat": Vector3(0, 0.98, -0.86), "wide": 0.33, "head": 0.52, "neck": 0.66, "tilt": 0.12, "lean": 0.3},
	{"top": Vector3(0, 1.545, -0.70), "eyes": Vector3(0, 1.485, -0.71), "ears": Vector3(0, 1.45, -0.63), "throat": Vector3(0, 1.27, -0.47), "wide": 0.17, "head": 0.19, "neck": 0.25, "tilt": -0.2, "lean": -0.4},
	{"top": Vector3(0, 3.02, -1.42), "eyes": Vector3(0, 2.85, -1.62), "ears": Vector3(0, 2.66, -1.25), "throat": Vector3(0, 2.02, -0.95), "wide": 0.54, "head": 0.80, "neck": 0.86, "tilt": -0.06, "lean": -0.15},
]
static var mats := {}

static func material(turning := false) -> ShaderMaterial:
	if not mats.has(turning):
		var m := ShaderMaterial.new()
		m.shader = Geo.shader("gear%s" % turning, """shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform vec3 sun_way;
global uniform vec3 sun_glow;
global uniform vec3 low_glow;
global uniform vec3 sky_glow;
void vertex(){ SPIN }
void fragment(){
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 up = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	vec3 sun = normalize((VIEW_MATRIX*vec4(sun_way,0.0)).xyz);
	float d = max(dot(n,sun),0.0);
	ALBEDO = COLOR.rgb*(mix(low_glow, sky_glow, dot(n,up)*0.5+0.5) + sun_glow*d*0.85) + vec3(0.25)*pow(max(dot(n,normalize(sun+VIEW)),0.0),30.0)*d;
}""".replace("SPIN", "float a = TIME*7.0; mat2 r = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))); VERTEX.xz = r*VERTEX.xz; NORMAL.xz = r*NORMAL.xz;" if turning else ""))
		mats[turning] = m
	return mats[turning]

static func _piece(file: String, spin := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/gear_%s.res" % file)
	mi.material_override = material(spin)
	return mi

## Dress a dino. Give 0 to take everything off.
static func put(m: DinoModel, k: int) -> void:
	if m.gear:
		m.gear.queue_free()
		m.gear = null
	if k <= 0 or k >= FILES.size():
		return
	var f: Dictionary = FIT[m.species]
	var low := k == 4 or k == 6
	var ba := BoneAttachment3D.new()
	m.skel.add_child(ba)
	ba.bone_name = "body" if low else "head"
	m.gear = ba
	var mi := _piece(FILES[k])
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
			mi.scale = Vector3.ONE * s * [1.0, 1.0, 0.92, 1.0, 1.0, 0.95, 1.0, 1.0, 1.0][k]
			mi.rotation.x = f.tilt
			if k == 8:
				var p := _piece("propeller", true)
				p.position.y = 0.72
				mi.add_child(p)
	mi.position = spot - m.at["body" if low else "head"]
