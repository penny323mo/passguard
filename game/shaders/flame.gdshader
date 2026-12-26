shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
// Torch flames that face the camera, and the warm light they throw on the ground
uniform int glow = 0; varying float id;
void vertex() {
	id = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5) * 6.28;
	if (glow == 0) { vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float t = TIME * 7.0 + id;
	if (glow == 1) { float a = max(0.0, 1.0 - length(p)); ALBEDO = vec3(1.0, 0.46, 0.14) * a * a * (0.34 + 0.05 * sin(t) + 0.03 * sin(t * 2.3)); if (OUTPUT_IS_SRGB) ALBEDO = pow(vec3(0.42, 0.30, 0.15) * a * (1.0 + 0.14 * sin(t) + 0.09 * sin(t * 2.3)), vec3(2.2)); } // the web renderer adds after the gamma curve: keep the pool of light as faint as it is meant to be
	else { float y = 1.0 - UV.y; p.x += (0.16 * sin(y * 5.0 - t) + 0.08 * sin(y * 11.0 - t * 1.7)) * y; float w = mix(0.62, 0.05, pow(y, 0.8)) * smoothstep(0.0, 0.14, y); float a = smoothstep(w, w * 0.25, abs(p.x)) * smoothstep(1.0, 0.75, y); ALBEDO = mix(vec3(1.0, 0.86, 0.42), vec3(1.0, 0.28, 0.05), y) * a * 1.5; }
}
