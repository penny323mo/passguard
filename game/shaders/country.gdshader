shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// The ground of a free camp, drawn as it is needed: grass, bare earth, fallen leaves, living rock and water, run into one another by what the map says.
#include "res://shaders/mist.gdshaderinc"
#include "res://shaders/lamps.gdshaderinc"
float grey(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }
uniform sampler2D map : filter_linear, repeat_disable; // r = wood, g = cliff, b = water, a = trodden
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform vec4 box; // where the map begins (x, z) and what one step of the world is on it
varying vec3 wp; varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec2 p = wp.xz; float big = texture(noise, p * 0.021).r - 0.5, mid = texture(noise, p * 0.083 + 0.3).r - 0.5, fine = texture(noise, p * 0.31).r - 0.5;
	vec4 m = texture(map, (p + vec2(mid, fine) * 1.3 - box.xy) * box.zw); float rough = mid * 0.5 + fine * 0.55;
	vec3 g = mix(texture(grass, p * 0.19).rgb, texture(grass, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 0.083).rgb, 0.42); float gl = dot(g, vec3(0.3, 0.6, 0.1)); g = mix(vec3(gl), g, 0.66) * vec3(0.40, 0.50, 0.33); g *= 1.0 + big * 0.9; g = mix(g, g * vec3(1.16, 1.03, 0.86), smoothstep(0.06, 0.34, mid + big * 0.4)); // dry where it lies high
	vec3 e = texture(earth, p * 0.21).rgb; e = mix(vec3(dot(e, vec3(0.3, 0.6, 0.1))), e, 0.55) * vec3(0.56, 0.53, 0.49); vec3 l = texture(leaves, p * 0.20).rgb; l = mix(vec3(dot(l, vec3(0.3, 0.6, 0.1))), l, 0.6) * vec3(0.34, 0.33, 0.26);
	vec3 c = mix(g, e, smoothstep(0.34, 0.66, m.a + rough * 0.7)); c = mix(c, l, smoothstep(0.28, 0.62, m.r + rough * 0.5));
	vec3 n = abs(wn); vec3 r = (n.y > 0.72 ? texture(rock, p * 0.30) : n.x > n.z ? texture(rock, wp.zy * vec2(0.34, 0.5)) : texture(rock, wp.xy * vec2(0.34, 0.5))).rgb; r = mix(vec3(dot(r, vec3(0.3, 0.6, 0.1))), r, 0.45) * vec3(0.60, 0.58, 0.55) * (0.86 + 0.5 * smoothstep(0.0, 1.4, wp.y));
	float steep = smoothstep(0.93, 0.74, wn.y + fine * 0.22) * smoothstep(-0.12, 0.10, wp.y); c = mix(c, c * 0.80, smoothstep(0.15, 0.5, m.g) * (1.0 - smoothstep(0.1, 0.5, wp.y))); c = mix(c, r, steep);
	float wet = smoothstep(0.26, 0.44, m.b + rough * 0.22), deep = smoothstep(0.42, 0.92, m.b + rough * 0.10), pool = smoothstep(0.38, 0.50, m.b + rough * 0.16);
	c = mix(c, e * 0.62, wet * (1.0 - pool)); vec3 nn = wn; ROUGHNESS = 0.96; SPECULAR = 0.18;
	if (pool > 0.0) { vec2 a = vec2(texture(noise, p * 0.16 + vec2(TIME * 0.011, TIME * 0.008)).r, texture(noise, p * 0.19 + vec2(-TIME * 0.009, TIME * 0.012) + 0.5).r) - 0.5; float foam = smoothstep(0.06, 0.0, abs(m.b + rough * 0.16 - 0.455 + 0.012 * sin(TIME * 0.9 + big * 30.0))) * smoothstep(-0.1, 0.25, a.x + fine);
		vec3 w = mix(vec3(0.150, 0.170, 0.120), vec3(0.052, 0.098, 0.104), deep) * (1.0 + a.x * 0.5) + vec3(0.050, 0.065, 0.080) * smoothstep(-0.15, 0.45, a.x + a.y * 0.7); c = mix(c, w, pool); c = mix(c, vec3(0.42, 0.44, 0.40), foam * 0.35 * pool); nn = normalize(mix(wn, vec3(a.x * 0.5, 1.0, a.y * 0.5), pool)); ROUGHNESS = mix(0.96, 0.30, pool); SPECULAR = mix(0.18, 0.6, pool); c += pool * vec3(0.060, 0.058, 0.085) * (0.6 + 1.2 * smoothstep(-0.2, 0.4, a.x + a.y)); }
	// the ground has a grain: what is pale in the picture stands up, and low light finds it
	float bare = smoothstep(0.34, 0.66, m.a + rough * 0.7); vec2 q = p * (bare > 0.5 ? 0.21 : 0.19); float h0, hx, hz; const float S = 0.006;
	if (bare > 0.5) { h0 = grey(texture(earth, q).rgb); hx = grey(texture(earth, q + vec2(S, 0.0)).rgb); hz = grey(texture(earth, q + vec2(0.0, S)).rgb); } else { h0 = grey(texture(grass, q).rgb); hx = grey(texture(grass, q + vec2(S, 0.0)).rgb); hz = grey(texture(grass, q + vec2(0.0, S)).rgb); }
	nn = normalize(nn - vec3(hx - h0, 0.0, hz - h0) * 5.0 * (1.0 - pool) * (1.0 - steep)); float damp = smoothstep(0.10, 0.42, big + mid * 0.6) * bare * (1.0 - pool); ROUGHNESS = mix(ROUGHNESS, 0.45, damp); SPECULAR = mix(SPECULAR, 0.5, damp); c *= 1.0 - 0.35 * damp;
	if (lamps > 0) EMISSION = mist_over((c + 0.012) * lamp_light(wp, nn, 0.18), p);
	ALBEDO = mist_over(c, p); NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
