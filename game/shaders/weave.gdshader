shader_type spatial;
// Coarse cloth: sacks and a standard. Threads, stains and damp at the foot come from the place on the model; nothing shines.
render_mode cull_disabled, specular_disabled;
uniform vec3 dye : source_color = vec3(0.5, 0.4, 0.27); uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap; uniform float fine = 40.0; uniform float badge = 0.0;
varying vec3 at; varying vec3 up;
void vertex() { at = VERTEX; up = abs(NORMAL); }
void fragment() {
	vec2 q = up.x > max(up.y, up.z) ? at.zy : (up.y > up.z ? at.xz : at.xy); float t = texture(dirt, q * 1.3).g; float s = texture(dirt, q * 4.7 + 0.3).r;
	vec2 w = q * fine * 6.28318; float soft = clamp(1.0 - fwidth(w.x) * 0.35, 0.0, 1.0); float weave = 1.0 + 0.16 * soft * (sin(w.x) * sin(w.y)); // threads fade out before they can shimmer
	vec3 c = dye * weave * mix(0.55, 1.30, smoothstep(0.10, 0.55, t)) * mix(0.80, 1.15, s);
	if (badge > 0.5) { vec2 p = (at.xy - vec2(0.05, 0.86)) / vec2(0.255, 0.255); float edge = smoothstep(0.80, 0.84, abs(p.x)) * smoothstep(0.96, 0.92, abs(p.x)); float d = max(abs(p.x) * 1.15 + max(-p.y, 0.0) * 0.75, abs(p.y)); float shield = smoothstep(0.60, 0.57, d) * smoothstep(0.42, 0.45, d) + smoothstep(0.07, 0.05, abs(p.x)) * smoothstep(0.36, 0.33, abs(p.y)) + smoothstep(0.07, 0.05, abs(p.y - 0.06)) * smoothstep(0.30, 0.27, abs(p.x)); c = mix(c, vec3(0.42, 0.29, 0.10) * weave * mix(0.6, 1.2, t), clamp(max(edge, shield), 0.0, 1.0) * 0.9); }
	else c *= mix(0.62, 1.0, smoothstep(0.02, 0.20, at.y));
	ALBEDO = c; ROUGHNESS = 1.0;
}
