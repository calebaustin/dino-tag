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

## The epic looks, ported from Running Riot: 1 gold, 2 a night sky, 3 half robot, 4 carbon fibre, 5 magma, 6 ice, 7 candy, 8 neon, 9 amber. Only the one asked for goes in the shader, so nothing else is slower.
static func epic(look: int) -> String:
	if look <= 0:
		return ""
	return """vec3 epic(vec3 at, vec3 nrm, vec3 was, float edge, float tm){
	float shine = clamp(dot(was, vec3(0.3,0.55,0.15)), 0.0, 1.2);
	vec3 c;
	%s
	return pow(max(c, vec3(0.0)), vec3(2.2));
}""" % ["float gleam = pow(0.5+0.5*sin(at.y*5.0+at.x*3.0+at.z*2.0-tm*2.2), 14.0); c = mix(vec3(0.62,0.29,0.02), vec3(1.0,0.8,0.22), smoothstep(0.15,0.85,shine)) + vec3(1.0,0.9,0.6)*(gleam*0.5+edge*0.5);",
		"float drift = sin(at.x*7.0+at.y*5.0+at.z*2.0+tm*0.7)*0.5 + sin(at.y*9.0-at.z*6.0-tm*0.5)*0.5; vec3 sky = mix(vec3(0.16,0.07,0.5), vec3(0.85,0.16,0.72), smoothstep(-0.5,0.9,drift)); sky = mix(sky, vec3(0.08,0.6,0.95), smoothstep(0.1,0.95,-drift)); vec3 cell = floor(at*17.0); float pick = fract(sin(dot(cell, vec3(12.99,78.23,37.72)))*43758.5); float star = smoothstep(0.42,0.08,length(fract(at*17.0)-0.5))*step(0.8,pick)*(0.55+0.45*sin(tm*4.0+pick*90.0)); c = sky*(0.5+shine*0.95) + vec3(1.0,0.95,0.75)*star + vec3(0.45,0.8,1.0)*edge*0.6;",
		"float seam = max(smoothstep(0.455,0.475,abs(fract(at.y*4.5+0.2)-0.5)), smoothstep(0.455,0.475,abs(fract(at.z*3.5)-0.5))); vec3 steel = mix(vec3(0.24,0.28,0.37), vec3(0.88,0.93,1.0), smoothstep(0.1,0.85,shine)) + vec3(0.7,0.9,1.0)*edge*0.35; steel = mix(steel, vec3(0.1,0.12,0.18), seam*0.85); vec2 wire = vec2(at.y*9.0,(at.z+at.x)*7.0); float way = fract(sin(dot(floor(wire), vec2(12.99,78.23)))*43758.5); float path = smoothstep(0.1,0.05,abs(fract(way > 0.5 ? wire.x : wire.y)-0.5))*step(0.45,fract(way*7.3)); float pulse = 0.55+0.45*sin(tm*3.5-at.y*9.0+way*6.0); c = steel + vec3(0.1,0.95,1.0)*path*pulse;",
		"vec3 f = abs(nrm); vec2 w = (f.z > f.x && f.z > f.y ? at.xy : f.x > f.y ? at.zy : at.xz)*26.0; vec2 tow = floor(w); float over = step(2.0, mod(tow.x-tow.y, 4.0)); float across = over > 0.5 ? fract(w.y) : fract(w.x); float thread = mix(0.16,0.32,over) + 0.07*sin(across*3.1416); float gloss = pow(0.5+0.5*sin(at.y*4.0-at.x*3.0+at.z*2.0+tm*0.9), 18.0); c = vec3(0.85,0.9,1.05)*thread*(0.45+shine*1.1) + vec3(0.8,0.9,1.0)*(gloss*0.25+edge*0.5); c = mix(c, vec3(1.0,0.30,0.22)*(0.5+shine*0.8), smoothstep(0.022,0.016,abs(abs(at.x)-0.05))*smoothstep(0.55,0.75,nrm.y));",
		"float crack = abs(sin(at.x*11.0+sin(at.y*7.0+tm*0.4)*1.6) + sin(at.y*12.0+sin(at.z*9.0)*1.6)); float hot = smoothstep(0.55,0.0,crack)*(0.8+0.2*sin(tm*3.0+at.y*8.0)); c = vec3(0.32,0.13,0.15)*(0.5+shine) + mix(vec3(0.95,0.2,0.02), vec3(1.0,0.85,0.3), hot*hot)*hot + vec3(1.0,0.35,0.1)*edge*0.7;",
		"float facet = abs(fract(at.x*4.0+at.y*2.5)-0.5) + abs(fract(at.y*4.5-at.z*3.0)-0.5); float glint = pow(0.5+0.5*sin(facet*9.0+tm*1.6), 10.0); c = mix(vec3(0.12,0.42,0.85), vec3(0.8,0.96,1.0), smoothstep(0.15,1.05,shine*0.6+facet*0.32)) + vec3(1.0)*(glint*0.22+edge*0.45);",
		"float turn = fract(at.y*3.4+at.x*2.0+at.z*2.0); vec3 stripe = mix(vec3(1.0,0.45,0.7), vec3(1.0,0.97,0.94), smoothstep(0.3,0.34,turn)-smoothstep(0.63,0.67,turn)); stripe = mix(stripe, vec3(0.5,0.93,0.8), smoothstep(0.63,0.67,turn)-smoothstep(0.96,1.0,turn)); c = stripe*(0.55+shine*0.58) + vec3(1.0)*edge*0.25;",
		"float line = smoothstep(0.36,0.5,abs(fract(at.y*7.0-tm*0.5)-0.5)) + smoothstep(0.4,0.5,abs(fract(at.z*4.0+at.x*3.0+0.5)-0.5))*0.7; vec3 glow = mix(vec3(0.1,0.95,1.0), vec3(1.0,0.2,0.85), 0.5+0.5*sin(at.y*6.0+at.z*2.0+tm*1.3)); c = vec3(0.10,0.08,0.28)*(0.55+shine*1.1) + glow*(line*0.8+edge*0.9);",
		"float flow = sin(at.y*6.0+sin(at.z*4.0+tm*0.3)*1.5)*0.5+0.5; float bub = smoothstep(0.30,0.20,length(fract(at*6.0)-0.5))*step(0.82, fract(sin(dot(floor(at*6.0), vec3(12.99,78.23,37.72)))*43758.5)); c = mix(vec3(0.55,0.16,0.02), vec3(1.0,0.68,0.12), smoothstep(0.1,0.9,shine*0.8+flow*0.25)) + vec3(1.0,0.82,0.35)*(bub*0.55+edge*0.75);"][look - 1]

static func hide_shader(look: int) -> Shader:
	return shader("hide%d" % look, """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D t : source_color, filter_linear_mipmap;
uniform sampler2D nm : hint_normal, filter_linear_mipmap;
uniform vec3 team : source_color = vec3(1.0);
uniform float tint = 0.0;
uniform float glowing = 0.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform float skinned = 1.0;
uniform float fair = 0.46;
uniform float tile = 1.5;
uniform vec3 coat = vec3(1.0);
uniform float coated = 0.0;
uniform float lamp = 1.0;
EPIC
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
	float own = coated*(1.0-step(0.01, tint));      // its own colour, until it joins a team
	c = mix(c, coat*(l*2.9+0.03), own*0.95*smoothstep(0.9,0.3,l));
	c = mix(c, team*(l*2.3+0.015), tint*smoothstep(0.9,0.3,l));
	if (skinned < 0.99) {      // the pattern is laid on from the side, and from above on flat parts like wings
		float a = texture(skin, vec2(rp.z, -rp.y)/tile).r;
		float b = texture(skin, vec2(rp.x, rp.z)/tile + 0.37).r;
		c *= mix(1.0, mix(skinned, fair, step(0.01, tint)), mix(a, b, smoothstep(0.70, 0.80, abs(normalize(rn).y)))*smoothstep(0.75, 0.4, l));
	}
	float d = max(dot(n,sun),0.0);
	vec3 h = normalize(sun+VIEW);
	float rim = pow(1.0-max(dot(n,VIEW),0.0), 3.0);
	vec3 lit = mix(low_glow, sky_glow, dot(n,up)*0.5+0.5) + sun_glow*d*0.85;
	ALBEDO = c*lit*lamp + vec3(0.16)*pow(max(dot(n,h),0.0), 22.0)*d + vec3(0.5,0.6,0.6)*rim*0.07 + team*rim*glowing;
	LOOK
}""".replace("EPIC", epic(look)).replace("LOOK", "ALBEDO = mix(ALBEDO, epic(rp*0.8, rn, pow(vec3(l*2.0+0.05)*lit, vec3(0.4545)), pow(1.0-max(dot(n,VIEW),0.0), 2.0), TIME)*lamp_, own*smoothstep(0.85,0.55,l));".replace("lamp_", "mix(1.0, lamp, 0.25)") if look > 0 else ""))

static func hide(tex: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = hide_shader(0)
	m.set_shader_parameter("t", load(tex + "_col.png"))
	m.set_shader_parameter("nm", load(tex + "_nrm.png"))
	return m

static func heading(size_boost := 1.15) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = size_boost
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.08, 1), Vector2.ZERO)
	return f
