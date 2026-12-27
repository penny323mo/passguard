shader_type spatial;
// Spikes of ice that shoot out of the ground, stand, and sink away. INSTANCE_CUSTOM.x = age 0-1.
render_mode cull_back, shadows_disabled, specular_schlick_ggx, blend_mix, depth_draw_opaque;
varying float up;
void vertex() { float u = INSTANCE_CUSTOM.x; float g = smoothstep(0.0, 0.10, u) * (1.0 + 0.25 * smoothstep(0.16, 0.08, u)) * (1.0 - smoothstep(0.78, 1.0, u)); up = VERTEX.y; VERTEX.y *= g; VERTEX.xz *= mix(0.6, 1.0, g); }
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); ALBEDO = mix(vec3(0.20, 0.52, 0.78), vec3(0.80, 0.95, 1.0), clamp(up * 0.7 + f, 0.0, 1.0));
	ROUGHNESS = 0.12; SPECULAR = 0.8; EMISSION = vec3(0.10, 0.36, 0.62) * (0.35 + 0.9 * f) + vec3(0.25, 0.5, 0.6) * up * 0.35; ALPHA = 0.90;
}
