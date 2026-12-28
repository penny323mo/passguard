shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float shown = 0.0; // 1 while something is being placed; otherwise chalk marks worn into the ground
uniform vec4 lit = vec4(-1.0); // hovered column, row, state, pulse
uniform float side[10]; // a squad and the one to its right: 1 shields together, 2 two elements
uniform float back[5]; // a shield squad and the shooters behind it
void fragment() {
	vec2 g = UV * vec2(5.0, 2.0); vec2 f = fract(g); vec2 c = floor(g); vec2 e = min(f, 1.0 - f); float m = min(e.x, e.y);
	float l = smoothstep(0.022, 0.034, m) * smoothstep(0.062, 0.050, m); float worn = 0.55 + 0.45 * sin(g.x * 23.0 + 2.0 * sin(g.y * 17.0)) * sin(g.y * 31.0 + g.x * 5.0); float a = l * mix(0.17 * worn, 0.62, shown); vec3 col = vec3(1.0, 0.98, 0.92);
	if (c.x == lit.x && c.y == lit.y) { vec3 k = lit.z < 0.5 ? vec3(0.45, 0.8, 1.0) : (lit.z < 1.5 ? vec3(1.0, 0.82, 0.35) : vec3(1.0, 0.35, 0.25)); col = k; a = max(l, 0.34 * step(0.03, m)); }
	float t = TIME * 2.2; int ci = int(c.x); int ri = int(c.y); // squads that help each other: a band of light across the border they share
	float s = 0.0; float du = 1.0; if (f.x > 0.5 && ci < 4) { s = side[ri * 5 + ci]; du = 1.0 - f.x; } else if (f.x < 0.5 && ci > 0) { s = side[ri * 5 + ci - 1]; du = f.x; }
	float glow = step(0.5, s) * smoothstep(0.26, 0.0, du) * smoothstep(0.0, 0.18, f.y) * smoothstep(1.0, 0.82, f.y) * (0.62 + 0.18 * sin(t + f.y * 9.0));
	float dv = ri == 0 ? 1.0 - f.y : f.y; float cv = step(0.5, back[ci]) * smoothstep(0.26, 0.0, dv) * smoothstep(0.0, 0.18, f.x) * smoothstep(1.0, 0.82, f.x) * (0.62 + 0.18 * sin(t + f.x * 9.0));
	vec3 kc = s > 1.5 ? vec3(0.82, 0.55, 1.0) : vec3(0.42, 0.76, 1.0); if (glow > a) { a = glow; col = kc; } if (cv > a) { a = cv; col = vec3(1.0, 0.80, 0.40); }
	ALBEDO = col; ALPHA = a;
}
