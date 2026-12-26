shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D path_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D path_n : hint_normal, filter_linear_mipmap;
uniform sampler2D soil_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D soil_n : hint_normal, filter_linear_mipmap;
uniform sampler2D grass_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D grass_n : hint_normal, filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.11).r; float n2 = texture(noise, wp.xz * 0.43 + 0.3).r;
	float edge = abs(wp.x - 0.10 * sin(wp.z * 0.55)) + (n - 0.5) * 1.7 + (n2 - 0.5) * 0.55 + 0.0;
	float g = smoothstep(2.95, 3.45, edge); float s = smoothstep(2.30, 3.05, edge) * (1.0 - g);
	vec2 a = wp.xz * 0.21; vec2 a2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp.xz * 0.33;
	// Only what shows at this point is read: the road holds no grass and the wood no road. Slopes are taken outside the branches, where they are defined.
	vec2 ax = dFdx(a), ay = dFdy(a), bx = dFdx(a2), by = dFdy(a2), sv = wp.xz * 0.36, sx = dFdx(sv), sy = dFdy(sv), gv = wp.xz * 0.40, gx = dFdx(gv), gy = dFdy(gv); float r = 1.0 - s - g; vec3 col = vec3(0.0), nm = vec3(0.0);
	if (r > 0.002) {
	float t = smoothstep(0.35, 0.65, n2); vec3 p = vec3(0.0); if (t < 0.998) p += textureGrad(path_d, a, ax, ay).rgb * (1.0 - t); if (t > 0.002) p += textureGrad(path_d, a2, bx, by).rgb * t;
	p = mix(vec3(dot(p, vec3(0.333))), p, 0.30) * vec3(0.96, 0.88, 0.83); p *= 0.78 + 0.42 * n; // worn, dry, pale
	float rut = smoothstep(0.62, 0.72, n2 * 0.6 + n * 0.5); p *= 1.0 - rut * 0.10;
	p = mix(textureLod(path_d, a, 6.0).rgb * vec3(0.98, 0.92, 0.95) * (0.80 + 0.36 * n), p, 0.34); p = mix(vec3(dot(p, vec3(0.333))), p, 0.30) * vec3(1.06, 1.01, 1.02); // trodden earth: broad soft tones, little grain
	col += p * r; nm += textureGrad(path_n, a, ax, ay).rgb * r; }
	if (s > 0.002) { vec3 so = textureGrad(soil_d, sv, sx, sy).rgb * vec3(0.72, 0.74, 0.66); so = mix(textureLod(soil_d, sv, 5.0).rgb * vec3(0.66, 0.66, 0.60), so, 0.5); col += so * s; nm += textureGrad(soil_n, sv, sx, sy).rgb * s; }
	if (g > 0.002) { vec3 gr = mix(textureLod(grass_d, gv, 5.0).rgb, textureGrad(grass_d, gv, gx, gy).rgb, 0.55) * vec3(0.46, 0.53, 0.40); gr = mix(vec3(dot(gr, vec3(0.333))), gr, 0.75); col += gr * g; nm += textureGrad(grass_n, gv, gx, gy).rgb * g; }
	ALBEDO = col; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.6; ROUGHNESS = 0.93; SPECULAR = 0.2;
}
