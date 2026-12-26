class_name SoundRing
extends MeshInstance3D
## A ring around the middle of your view that shows where nearby sounds come from. Top = ahead of you.
## Louder and closer sounds draw more, brighter waves. It doesn't say who made them.
const MAX := 6
var mat := ShaderMaterial.new()
var levels := {}          # dino id -> smoothed strength

func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	mesh = q
	mat.shader = Geo.shader("ring", """shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_mix, cull_disabled;
uniform vec2 s[6];
void fragment(){
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	float a = atan(p.x, -p.y);
	float al = 0.0;
	vec3 col = vec3(1.0,0.62,0.12);
	for (int i=0;i<6;i++){
		float k = s[i].y;
		if (k <= 0.01) continue;
		float d = abs(mod(a - s[i].x + PI, TAU) - PI);
		float arc = smoothstep(0.20+0.22*k, 0.08+0.16*k, d);
		for (int w=0;w<3;w++){
			float fw = float(w);
			float on = smoothstep(fw*0.30, fw*0.30+0.16, k);
			float band = 1.0 - smoothstep(0.012, 0.024, abs(r - (0.70 + fw*0.085)));
			float beat = 0.62 + 0.38*sin(TIME*9.0 - fw*1.5);
			float v = arc*band*on*beat;
			if (v > al) { al = v; col = mix(vec3(1.0,0.74,0.20), vec3(1.0,0.30,0.06), k*k); }
		}
	}
	ALBEDO = col;
	ALPHA = al*0.92;
}""")
	mat.render_priority = 14
	material_override = mat

func show_sounds(me: Dino, cam: Camera3D, dinos: Dictionary, delta: float) -> void:
	var f := -cam.global_basis.z
	f.y = 0
	f = f.normalized() if f.length() > 0.05 else Vector3.FORWARD
	var side := f.cross(Vector3.UP)
	var out := PackedVector2Array()
	for id in dinos:
		var d: Dino = dinos[id]
		if d == me or (me.seeker and d.seeker):     # seekers don't need to hear each other
			continue
		var gap := d.global_position - cam.global_position
		var goal := d.heard_from(gap.length())
		var now: float = levels.get(id, 0.0)
		now = lerpf(now, goal, 1.0 - exp(-(14.0 if goal > now else 3.5) * delta))
		levels[id] = now
		if now > 0.02 and out.size() < MAX:
			out.append(Vector2(atan2(gap.dot(side), gap.dot(f)), now))
	visible = not out.is_empty()
	while out.size() < MAX:
		out.append(Vector2.ZERO)
	mat.set_shader_parameter("s", out)
