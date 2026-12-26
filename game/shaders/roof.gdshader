shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Overlapping glazed tiles on any slope: rows follow the height, each tile has its own tone, the lower lip casts a dark line, soot and lichen gather by the ribs
uniform sampler2D noise : filter_linear_mipmap; uniform float size = 1.0; uniform vec3 tint : source_color = vec3(0.16, 0.25, 0.42);
varying vec3 wp; varying flat vec3 wn; // one direction for a whole face
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); if (n.y < 0.0) n = -n; vec3 t = normalize(vec3(n.z, 0.0, -n.x) + vec3(1e-4, 0.0, 0.0)); vec3 s = cross(n, t); // across and down the slope
	vec2 q = vec2(dot(wp, t) / (0.115 * size), dot(wp, s) / (0.150 * size)); float row = floor(q.y); q.x += 0.5 * mod(row, 2.0); vec2 f = fract(q); float fw = clamp(fwidth(q.y) * 1.4, 0.02, 0.5); float far = smoothstep(0.22, 0.55, fwidth(dot(wp, t)) / (0.115 * size) + fwidth(dot(wp, s)) / (0.150 * size));
	float id = h1(vec2(floor(q.x), row)); float big = texture(noise, wp.xz * 0.5 + wp.y * 0.3).r; float lip = max(1.0 - smoothstep(0.0, 0.16 + fw, f.y), 1.0 - smoothstep(0.0, 0.08 + fw * 0.6, min(f.x, 1.0 - f.x))); lip *= 1.0 - far;
	vec3 c = tint * mix(0.74 + 0.44 * id, 0.96, far) * (0.55 + 0.80 * big); float lu = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(c, vec3(lu) * vec3(1.25, 1.15, 0.95), 0.18 + 0.40 * smoothstep(0.52, 0.70, big + 0.12 * id)); c *= 1.0 - 0.62 * lip;
	vec3 round_ = normalize(n + t * (f.x - 0.5) * 0.75 * (1.0 - far) - s * 0.10); ALBEDO = c; NORMAL = normalize((VIEW_MATRIX * vec4(round_, 0.0)).xyz); ROUGHNESS = 0.62 + 0.28 * big; SPECULAR = 0.35;
}
