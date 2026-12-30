shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// High grass that men lie in wait in: real blades standing over the painted ones, bending in the wind.
uniform vec3 root : source_color = vec3(0.20, 0.23, 0.08); uniform vec3 tip : source_color = vec3(0.60, 0.56, 0.27);
varying float up; varying float odd; varying vec3 sky;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; up = UV.y; odd = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 437.5);
	float gust = sin(TIME * 1.3 + o.x * 0.9 + o.z * 0.6) * 0.6 + sin(TIME * 2.9 + o.x * 2.3 - o.z * 1.7) * 0.25;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(0.09, 0.0, 0.03)) * gust * up * up; sky = normalize(mat3(VIEW_MATRIX) * vec3(0.25, 1.0, 0.25));
}
void fragment() { ALBEDO = mix(root, tip, smoothstep(0.05, 0.95, up)) * mix(0.75, 1.2, odd); ROUGHNESS = 1.0; NORMAL = normalize(sky); }
