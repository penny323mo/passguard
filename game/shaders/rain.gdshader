shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Rain before the eye: two curtains, the near one long and quick. A sheet over the whole view, in the picture but under the cards
uniform float calm = 0.0; varying vec2 at;
void vertex() { at = VERTEX.xy * 2.0; POSITION = vec4(at, 0.5, 1.0); }
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4571.3); }
void fragment() {
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y; vec2 p = vec2(at.x * asp, at.y); p.x += p.y * 0.10; float s = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = float(i); vec2 g = vec2(p.x * (26.0 + 15.0 * k) + k * 7.7, p.y * (1.5 + 0.7 * k)); float c = floor(g.x), u = h(vec2(c, k)); g.y += TIME * (5.2 - 0.9 * k) * (0.85 + 0.3 * u) + u * 91.0;
		float r = h(vec2(c, floor(g.y) + k * 13.0)); vec2 f = fract(g); float x = abs(f.x - 0.25 - 0.5 * fract(u * 17.0)); s += step(0.42, r) * (1.0 - smoothstep(0.02, 0.09, x)) * smoothstep(0.0, 0.10, f.y) * (1.0 - smoothstep(0.10, 0.36 - 0.05 * k, f.y)) * (0.60 - 0.13 * k);
	}
	ALBEDO = vec3(0.62, 0.70, 0.80) * s * 0.34 * (1.0 - 0.5 * calm);
}
