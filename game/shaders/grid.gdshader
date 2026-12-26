shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float shown = 0.0; // 1 while something is being placed; otherwise chalk marks worn into the ground
uniform vec4 lit = vec4(-1.0); // hovered column, row, state, pulse
void fragment() {
	vec2 g = UV * vec2(5.0, 2.0); vec2 f = fract(g); vec2 c = floor(g); vec2 e = min(f, 1.0 - f); float m = min(e.x, e.y);
	float l = smoothstep(0.022, 0.034, m) * smoothstep(0.062, 0.050, m); float worn = 0.55 + 0.45 * sin(g.x * 23.0 + 2.0 * sin(g.y * 17.0)) * sin(g.y * 31.0 + g.x * 5.0); float a = l * mix(0.17 * worn, 0.62, shown); vec3 col = vec3(1.0, 0.98, 0.92);
	if (c.x == lit.x && c.y == lit.y) { vec3 k = lit.z < 0.5 ? vec3(0.45, 0.8, 1.0) : (lit.z < 1.5 ? vec3(1.0, 0.82, 0.35) : vec3(1.0, 0.35, 0.25)); col = k; a = max(l, 0.34 * step(0.03, m)); }
	ALBEDO = col; ALPHA = a;
}
