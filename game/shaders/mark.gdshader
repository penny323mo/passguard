shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Ground warnings and targets. shape: 0 fan, 1 ring, 2 column. k = progress 0..1
uniform int shape = 0; uniform vec4 col : source_color = vec4(1.0, 0.25, 0.12, 1.0); uniform float k = 0.0; uniform float half_arc = 0.96; uniform float fade = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = 0.0; vec3 c = col.rgb;
	if (shape == 0) {
		float an = abs(atan(p.x, -p.y)); float in_ = smoothstep(half_arc, half_arc - 0.03, an) * smoothstep(1.0, 0.985, r);
		float edge = max(smoothstep(half_arc - 0.09, half_arc - 0.03, an), smoothstep(0.92, 0.97, r)); a = in_ * (0.22 + 0.38 * step(r, k) + 0.75 * edge);
		float rim = min(1.0 - r, (half_arc - an) * r); // light line inside a dark one: readable without colour
		c = mix(c, vec3(0.10, 0.0, 0.0), smoothstep(0.10, 0.06, rim)); c = mix(c, vec3(1.0, 0.93, 0.80), smoothstep(0.045, 0.03, rim)); a = max(a, in_ * 0.92 * smoothstep(0.10, 0.07, rim));
	} else if (shape == 1) { a = smoothstep(0.09, 0.03, abs(r - 0.9)) + 0.22 * step(r, 0.9) * step(r, k); a += 0.8 * smoothstep(0.05, 0.02, min(abs(p.x), abs(p.y))) * step(0.55, r) * step(r, 0.9); }
	else { float e = smoothstep(0.80, 0.94, abs(p.x)); float ch = step(0.5, fract(p.y * 5.0 + abs(p.x) * 0.55 + k * 3.0)); a = (0.16 + 0.20 * ch) * step(abs(p.x), 0.94) + 0.7 * e; a *= smoothstep(-1.0, -0.55, p.y); }
	ALBEDO = c; ALPHA = clamp(a, 0.0, 1.0) * col.a * fade;
}
