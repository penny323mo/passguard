shader_type spatial;
render_mode diffuse_burley;
// Worn paving with blown sand, darker along the walls
uniform sampler2D path_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D path_n : hint_normal, filter_linear_mipmap;
uniform sampler2D soil_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D soil_n : hint_normal, filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.10).r; float n2 = texture(noise, wp.xz * 0.37 + 0.3).r; vec2 a = wp.zx * 0.19;
	vec3 p = mix(textureLod(path_d, a, 5.0).rgb, texture(path_d, a).rgb, 0.62); float lum = dot(p, vec3(0.333)); p = mix(vec3(0.20), vec3(lum), 0.62) * vec3(1.02, 1.0, 0.95) * (0.92 + 0.45 * n); // cool grey slabs, so that red and blue troops stand out
	float s = smoothstep(0.52, 0.70, n * 0.6 + n2 * 0.5) * 0.62; vec3 so = texture(soil_d, wp.xz * 0.30).rgb * vec3(0.62, 0.60, 0.54); so = mix(vec3(dot(so, vec3(0.333))), so, 0.40);
	float wall = smoothstep(2.5, 3.2, abs(wp.x)); vec3 c = mix(p, so, max(s, wall * 0.45)); c *= 1.0 - 0.42 * wall;
	ALBEDO = c; NORMAL_MAP = mix(texture(path_n, a).rgb, texture(soil_n, wp.xz * 0.30).rgb, s); NORMAL_MAP_DEPTH = 0.8; ROUGHNESS = 0.9; SPECULAR = 0.25;
}
