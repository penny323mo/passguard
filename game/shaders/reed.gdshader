shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// High grass that men lie in wait in: real blades standing over the painted ones, bending in the wind.
#include "res://shaders/land.gdshaderinc"
#include "res://shaders/mist.gdshaderinc"
#include "res://shaders/lamps.gdshaderinc"
varying flat vec3 warm;
uniform vec3 root : source_color = vec3(0.21, 0.25, 0.13); uniform vec3 tip : source_color = vec3(0.50, 0.53, 0.33);
uniform vec3 hour = vec3(1.0); uniform float pale = 0.0; // the light of the hour, as the ground round it has it
uniform float gale = 0.0; // how hard it blows (PG-REQ-311)
uniform vec4 burst = vec4(0.0); // where men have just broken out of it (x, z), how hard it still sways, and for how long it has
varying float up; varying float burnt; varying float odd; varying vec3 sky; varying vec2 stood;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; stood = o.xz; warm = lamps > 0 ? lamp_light(o + vec3(0.0, 0.4, 0.0), vec3(0.0, 1.0, 0.0), 0.8) : vec3(0.0); up = UV.y; burnt = 1.0 - smoothstep(0.36, 0.60, length(MODEL_MATRIX[1].xyz)); VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, land_up(o.xz), 0.0); odd = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 437.5);
	float gust = sin(TIME * 1.3 + o.x * 0.9 + o.z * 0.6) * 0.6 + sin(TIME * 2.9 + o.x * 2.3 - o.z * 1.7) * 0.25;
	gust = mix(gust, 2.6 + 1.5 * sin(TIME * 4.6 - o.x * 0.8 + o.z * 0.5) + 0.5 * sin(TIME * 9.0 + o.x * 2.0), gale);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(0.09, 0.0, 0.03)) * gust * up * up;
	vec2 off = o.xz - burst.xy; float l = length(off); float push = burst.z * smoothstep(2.0, 0.3, l) * (0.55 + 0.45 * cos(burst.w * 13.0 - l * 2.0)); VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(off.x / (l + 0.05) * 0.42, -0.16, off.y / (l + 0.05) * 0.42)) * push * up; sky = normalize(mat3(VIEW_MATRIX) * vec3(0.25, 1.0, 0.25));
}
void fragment() { vec3 c = mix(root, tip, smoothstep(0.05, 0.95, up)) * mix(0.72, 1.12, odd); c = mix(c, c * vec3(1.16, 1.0, 0.84), step(0.72, fract(odd * 7.3)) * up); ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), pale) * hour * mix(1.0, 0.13, burnt); /* a dry blade here and there */ EMISSION = mist_over(ALBEDO * warm, stood); ALBEDO = mist_over(ALBEDO, stood); ROUGHNESS = 1.0; NORMAL = normalize(sky); }
