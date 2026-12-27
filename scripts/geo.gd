class_name Geo
extends RefCounted
## Shared materials. Everything is unshaded or does its own cheap lighting: the real light was baked in Blender.
static var cache := {}

static func glow(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func shader(key: String, code: String) -> Shader:
	if not cache.has(key):
		var s := Shader.new()
		s.code = code
		cache[key] = s
	return cache[key]

static func textured(tex: Texture2D, detail_scale: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("tex", "shader_type spatial; render_mode unshaded; uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D d : filter_linear_mipmap, repeat_enable; uniform float k = 40.0; global uniform float grain; void fragment(){ float n = texture(d, UV*k).r; ALBEDO = texture(t, UV).rgb * (1.0 + (n - 0.5)*0.76*grain); }")
	m.set_shader_parameter("t", tex)
	m.set_shader_parameter("d", load("res://assets/detail.png"))
	m.set_shader_parameter("k", detail_scale)
	return m

## see_through: plants close by vanish, for when a menu is open.
static func painted(sway: float, see_through := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var code := "shader_type spatial; render_mode unshaded, cull_disabled; uniform float sway = 0.0; uniform vec3 me = vec3(0.0,-50.0,0.0); uniform vec3 lift = vec3(0.0); uniform sampler2D d : filter_linear_mipmap, repeat_enable; global uniform float grain; varying vec3 c; varying vec3 w; void vertex(){ w = VERTEX; c = pow(COLOR.rgb, vec3(1.85))*1.06 + lift; float a = COLOR.a*sway; vec3 q = VERTEX - me; float r = length(q*vec3(1.0,0.75,1.0)); VERTEX += (normalize(q*vec3(1.0,0.25,1.0)+vec3(0.0001))*0.62 - vec3(0.0,0.22,0.0))*(1.0-smoothstep(0.25,1.05,r))*step(0.01,sway); VERTEX.x += sin(TIME*1.3 + VERTEX.x*0.7 + VERTEX.z*0.9)*0.055*a; VERTEX.z += cos(TIME*1.1 + VERTEX.x*0.8)*0.045*a; } void fragment(){ float n = texture(d, w.xz*1.7 + w.yy*1.3).r; ALBEDO = c*(1.0 + (n - 0.5)*0.68*grain); }"
	if see_through:
		code = code.replace("varying vec3 w;", "varying vec3 w; varying float bend;").replace("w = VERTEX;", "w = VERTEX; bend = COLOR.a;").replace("void fragment(){", "void fragment(){ if (bend > 0.03 && distance(w.xz, me.xz) < 2.4) discard;")
	m.shader = shader("paint_gap" if see_through else "paint", code)
	m.set_shader_parameter("d", load("res://assets/detail.png"))
	m.set_shader_parameter("sway", sway)
	return m

static func hide(tex: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("hide", """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D t : source_color, filter_linear_mipmap;
uniform sampler2D nm : hint_normal, filter_linear_mipmap;
uniform vec3 team : source_color = vec3(1.0);
uniform float tint = 0.0;
uniform float glowing = 0.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform float skinned = 1.0;
uniform float tile = 1.5;
uniform float lamp = 1.0;
varying vec3 rp;
varying vec3 rn;
global uniform vec3 sun_way;
global uniform vec3 sun_glow;
global uniform vec3 low_glow;
global uniform vec3 sky_glow;
void vertex(){ rp = CUSTOM0.xyz; rn = CUSTOM1.xyz; }
void fragment(){
	vec3 c = texture(t, UV).rgb;
	vec3 q = texture(nm, UV).rgb; q.xy = q.xy*2.0-1.0; q.z = sqrt(max(0.0, 1.0-dot(q.xy,q.xy)));
	vec3 n = normalize(TANGENT*q.x + BINORMAL*q.y + NORMAL*q.z);
	if (!FRONT_FACING) n = -n;
	vec3 sun = normalize((VIEW_MATRIX*vec4(sun_way,0.0)).xyz);
	vec3 up = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	float l = dot(c, vec3(0.3,0.59,0.11));
	c = mix(c, team*(l*2.3+0.015), tint*smoothstep(0.9,0.3,l));
	if (skinned < 0.99) {      // the pattern is laid on from the side, and from above on flat parts like wings
		float a = texture(skin, vec2(rp.z, -rp.y)/tile).r;
		float b = texture(skin, vec2(rp.x, rp.z)/tile + 0.37).r;
		c *= mix(1.0, skinned, mix(a, b, smoothstep(0.70, 0.80, abs(normalize(rn).y)))*smoothstep(0.75, 0.4, l));
	}
	float d = max(dot(n,sun),0.0);
	vec3 h = normalize(sun+VIEW);
	float rim = pow(1.0-max(dot(n,VIEW),0.0), 3.0);
	vec3 lit = mix(low_glow, sky_glow, dot(n,up)*0.5+0.5) + sun_glow*d*0.85;
	ALBEDO = c*lit*lamp + vec3(0.16)*pow(max(dot(n,h),0.0), 22.0)*d + vec3(0.5,0.6,0.6)*rim*0.07 + team*rim*glowing;
}""")
	m.set_shader_parameter("t", load(tex + "_col.png"))
	m.set_shader_parameter("nm", load(tex + "_nrm.png"))
	return m

static func heading(size_boost := 1.15) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = size_boost
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.08, 1), Vector2.ZERO)
	return f
