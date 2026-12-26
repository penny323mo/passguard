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
	float s = smoothstep(0.52, 0.70, n * 0.6 + n2 * 0.5) * 0.62; 
	float wall = smoothstep(2.5, 3.2, abs(wp.x)); float w = max(s, wall * 0.45); vec2 v = wp.xz * 0.30, vx = dFdx(v), vy = dFdy(v); vec3 c = p; vec3 nm = texture(path_n, a).rgb;
	if (w > 0.002) { vec3 so = textureGrad(soil_d, v, vx, vy).rgb * vec3(0.62, 0.60, 0.54); so = mix(vec3(dot(so, vec3(0.333))), so, 0.40); c = mix(p, so, w); if (s > 0.002) nm = mix(nm, textureGrad(soil_n, v, vx, vy).rgb, s); } // bare paving reads no sand
	 c *= 1.0 - 0.42 * wall;
	ALBEDO = c; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.8; ROUGHNESS = 0.9; SPECULAR = 0.25;
}
