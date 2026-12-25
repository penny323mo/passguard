shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
// INSTANCE_CUSTOM.x = shape: 0 soft puff, 1 spark, 2 ring, 3 streak ; y = additive amount
uniform float calm = 0.0; // setting "less flashing": light that adds up is dimmed, dust stays
varying flat vec4 cu; varying vec4 co;
void vertex() { cu = INSTANCE_CUSTOM; co = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a;
	if (cu.x < 0.5) { float n = sin(p.x * 5.0 + cu.z * 9.0) * sin(p.y * 6.0 + cu.z * 5.0); a = smoothstep(1.0, 0.1, r + n * 0.14); a *= a; }
	else if (cu.x < 1.5) { a = max(0.0, 1.0 - r); a = pow(a, 2.2) + 0.8 * max(0.0, 1.0 - abs(p.x) * 9.0) * max(0.0, 1.0 - abs(p.y)) + 0.8 * max(0.0, 1.0 - abs(p.y) * 9.0) * max(0.0, 1.0 - abs(p.x)); }
	else if (cu.x < 2.5) { a = smoothstep(0.16, 0.0, abs(r - 0.82)); }
	else { a = max(0.0, 1.0 - abs(p.x)) * smoothstep(-1.0, 0.7, p.y) * smoothstep(1.0, 0.9, p.y); }
	a = clamp(a, 0.0, 1.0) * co.a * (1.0 - 0.6 * calm * cu.y); ALBEDO = co.rgb * a; ALPHA = a * (1.0 - cu.y);
}
