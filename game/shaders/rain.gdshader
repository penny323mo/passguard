shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Rain before the eye: some hundred thin streaks placed straight on the screen, so that only the pixels of the streaks cost anything
uniform float flake = 0.0; // 1: snow, slow and drifting
varying float bright;
float h(float p) { return fract(sin(p * 127.1) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID) + 1.0, near = h(id * 1.7); float fall = TIME * mix(1.5, 2.6, near) + h(id * 3.1) * 7.0; float turn = floor(fall); // a new place each time it falls
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y; float tall = mix(0.07, 0.20, near); vec2 at = vec2(h(id + turn * 17.3) * 2.3 - 1.15, 1.25 - fract(fall) * 2.5);
	vec2 v = VERTEX.xy; at.y += v.y * tall; at.x += (v.x * mix(2.6, 4.6, near) / 1100.0 + v.y * tall * 0.10) / asp; bright = mix(0.14, 0.38, near);
	if (flake > 0.5) {
		fall = TIME * mix(0.10, 0.22, near) + h(id * 3.1) * 7.0; turn = floor(fall); float wide = mix(5.0, 13.0, near * near) / 1100.0; at = vec2(h(id + turn * 17.3) * 2.3 - 1.15 + 0.05 * sin(TIME * mix(0.5, 1.1, near) + id) - 0.16 * fract(fall), 1.1 - fract(fall) * 2.2) + v * wide * vec2(1.0 / asp, 1.0); bright = mix(0.35, 0.95, near);
	}
	POSITION = vec4(at, 0.5, 1.0);
}
void fragment() { if (flake > 0.5) { ALBEDO = vec3(0.88, 0.94, 1.0) * bright * smoothstep(1.0, 0.1, length(UV * 2.0 - 1.0)); } else { float x = 1.0 - abs(UV.x * 2.0 - 1.0); ALBEDO = vec3(0.62, 0.70, 0.80) * bright * x * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.8, UV.y); } }
