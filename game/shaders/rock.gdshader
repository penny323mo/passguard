shader_type spatial;
render_mode diffuse_burley;
// Boulders that have lain in a wet wood: grey, dark at the foot, moss where the sky falls on them, a pale worn crown
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tex_n : hint_normal, filter_linear_mipmap; uniform sampler2D noise : filter_linear_mipmap;
uniform float moss = 0.8; uniform float gain = 0.72;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 c = texture(tex_d, UV).rgb; float lum = dot(c, vec3(0.3, 0.59, 0.11)); float up = normalize(wn).y; float a = texture(noise, wp.xz * 0.42 + wp.y * 0.21).r; float b = texture(noise, wp.xz * 1.7 + wp.y * 0.9).r;
	c = mix(vec3(lum), c, 0.45) * vec3(0.95, 0.98, 1.0) * gain * (0.72 + 0.5 * a);
	float m = moss * smoothstep(0.42, 0.62, a * 0.55 + b * 0.25 + up * 0.22); c = mix(c, vec3(0.150, 0.165, 0.070) * (0.45 + 1.1 * lum) * (0.7 + 0.6 * b), m);
	float foot = 1.0 - smoothstep(-0.02, 0.26, wp.y + (b - 0.5) * 0.12); c = mix(c, c * vec3(0.42, 0.37, 0.30), foot);
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.1 - 0.4 * m; ROUGHNESS = 0.92; SPECULAR = 0.25;
}
