shader_type canvas_item;
// The menu tour: everything goes dark except what's being talked about
uniform vec2 size = vec2(1000.0, 1000.0);
uniform vec4 hole_a = vec4(0.0);      // x, y, width, height
uniform vec4 hole_b = vec4(0.0);
float edge(vec2 p, vec4 r, float round_) {
	vec2 q = abs(p - r.xy - r.zw * 0.5) - r.zw * 0.5 + round_;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - round_;
}
void fragment() {
	vec2 p = UV * size;
	float d = min(hole_a.z > 0.0 ? edge(p, hole_a, 40.0) : 999.0, hole_b.z > 0.0 ? edge(p, hole_b, 40.0) : 999.0);
	float dark = 0.72 * smoothstep(0.0, 3.0, d) * smoothstep(1.0, -2.0, edge(p, vec4(vec2(0.0), size), 60.0));
	float ring = smoothstep(11.0, 8.0, abs(d - 6.0));
	COLOR = mix(vec4(0.01, 0.07, 0.05, dark), vec4(1.0, 0.85, 0.24, 1.0), ring);
}
