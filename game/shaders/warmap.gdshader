shader_type spatial;
// Ground of the campaign map: green lowland in the south, dry highland in the north, a river cut into it. Only used to render the picture.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grass_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D road : filter_linear, repeat_disable; // r = road, painted over the whole plane
uniform float north; uniform float south;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, w.xz * 0.045).r; float m = texture(noise, w.xz * 0.17 + 0.3).r;
	float up = smoothstep(0.30, 0.70, (south - w.z) / (south - north) + (n - 0.5) * 0.7);
	vec3 g = texture(grass_d, w.xz * 0.55).rgb * vec3(0.62, 0.72, 0.46) * (0.75 + 0.6 * m); vec3 d = texture(dry_d, w.xz * 0.40).rgb * vec3(0.62, 0.60, 0.56) * (0.6 + 0.8 * n) * (0.75 + 0.5 * m);
	vec3 c = mix(g, d, max(up, smoothstep(0.60, 0.74, m) * 0.6)); float r = texture(road, UV).r;
	r = smoothstep(0.25, 0.75, r + (m - 0.5) * 0.35); c = mix(c, texture(dirt_d, w.xz * 0.6).rgb * vec3(0.98, 0.90, 0.78), r * 0.85);
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.2;
}
