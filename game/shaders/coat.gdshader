shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled;
// A second coat over the landmarks: snow lying on whatever faces the sky, or the pale stripes and dirt of an awning.
uniform float snow = 0.0; uniform float stripes = 0.0; uniform sampler2D noise : filter_linear_mipmap;
varying vec3 wp; varying vec3 wn; varying vec3 at;
void vertex() { at = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	float up = normalize(wn).y; float n = texture(noise, wp.xz * 0.55).r; float m = texture(noise, wp.xz * 0.17 + wp.y * 0.2).r;
	float s = snow * smoothstep(0.55, 0.80, up) * smoothstep(0.40, 0.62, n * 0.55 + m * 0.45) * 0.85;
	float w = 0.13; float band = smoothstep(0.23, 0.27, abs(fract(at.x / (w * 2.0)) - 0.5)); float a = stripes * band * 0.80;
	vec3 c = vec3(0.50, 0.44, 0.33) * mix(0.62, 1.05, n); float dirt = stripes * (1.0 - band) * smoothstep(0.45, 0.70, m) * 0.45; c = mix(c, vec3(0.10, 0.075, 0.05), dirt / max(dirt + a, 0.001)); a = max(a, dirt);
	ALBEDO = mix(c, vec3(0.50, 0.57, 0.68), s); ALPHA = max(a, s); ROUGHNESS = 1.0;
}
