shader_type spatial;
// Spikes of ice that shoot out of the ground, stand, and sink away. INSTANCE_CUSTOM.x = age 0-1.
render_mode cull_back, shadows_disabled, specular_schlick_ggx, blend_mix, depth_draw_opaque;
varying vec3 at; varying flat float own;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1130, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { own = float(INSTANCE_ID) * 3.7; at = VERTEX; float u = INSTANCE_CUSTOM.x; float g = smoothstep(0.0, 0.10, u) * (1.0 + 0.25 * smoothstep(0.16, 0.08, u)) * (1.0 - smoothstep(0.78, 1.0, u)); VERTEX.y *= g; VERTEX.xz *= mix(0.6, 1.0, g); }
void fragment() {
	// looking into it: two depths of flaws slide against each other as the eye moves, so the block has an inside
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; vec3 p = at * vec3(9.0, 4.0, 9.0) + own; float deep = noise(p - eye * 1.6), near = noise(p * 2.3 - eye * 0.5);
	float crack = smoothstep(0.045, 0.0, abs(near - 0.5)) * smoothstep(0.35, 0.65, deep), cloud = smoothstep(0.45, 0.85, deep);
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5), rime = smoothstep(0.20, 0.0, at.y + (near - 0.5) * 0.12), tip = smoothstep(0.55, 1.0, at.y);
	vec3 c = mix(vec3(0.015, 0.10, 0.21), vec3(0.10, 0.36, 0.55), deep); c = mix(c, vec3(0.48, 0.72, 0.84), clamp(cloud * 0.45 + crack * 0.8 + tip * 0.35, 0.0, 1.0)); c = mix(c, vec3(0.72, 0.82, 0.88), rime * 0.8);
	ALBEDO = c; ROUGHNESS = mix(0.06, 0.7, max(rime, crack * 0.6)); SPECULAR = 0.9; EMISSION = c * 0.22 + vec3(0.30, 0.58, 0.75) * f * 0.55 + vec3(0.02, 0.10, 0.18); ALPHA = clamp(0.80 + f * 0.2 + rime + cloud * 0.12, 0.0, 0.97);
}
