shader_type canvas_item;
// The commander's medal: a face in a bevelled ring. The ring fills with gold as the skill gathers, then the whole medal shines
uniform sampler2D face : source_color, filter_linear_mipmap; uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0); // which part of the picture: corner, size
uniform float charge = 0.0; uniform float beat = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float e = fwidth(r); vec2 n = p / max(r, 0.001); float light = dot(n, normalize(vec2(-0.5, -0.86))); // lit from above
	float full = step(1.0, charge);
	vec4 f = texture(face, part.xy + part.zw * UV); vec3 back = mix(vec3(0.24, 0.33, 0.50), vec3(0.07, 0.10, 0.17), smoothstep(0.0, 0.9, length(p - vec2(-0.15, -0.25))));
	vec3 c = mix(back, f.rgb, f.a); float g = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(mix(vec3(g), c, 0.6) * 0.92, c * (1.05 + 0.18 * beat), full); c *= 1.0 - 0.55 * smoothstep(0.52, 0.76, r); // shade under the rim
	float a = atan(p.x, -p.y) / TAU; a = a < 0.0 ? a + 1.0 : a; float da = e / (TAU * max(r, 0.1)); float on = max(full, 1.0 - smoothstep(charge - da, charge + da, a));
	vec3 track = mix(vec3(0.05, 0.06, 0.09), vec3(0.98, 0.74, 0.28) * (0.85 + 0.35 * full * beat), on);
	vec3 gold = vec3(0.62, 0.45, 0.20) * (0.75 + 0.75 * light) + vec3(0.35, 0.28, 0.16) * pow(max(light, 0.0), 6.0); vec3 lip = vec3(0.62, 0.45, 0.20) * (0.75 - 0.65 * light);
	c = mix(c, lip, smoothstep(0.76 - e, 0.76 + e, r)); c = mix(c, track, smoothstep(0.80 - e, 0.80 + e, r)); c = mix(c, gold, smoothstep(0.89 - e, 0.89 + e, r)); c = mix(c, vec3(0.03, 0.025, 0.02), smoothstep(0.965 - e, 0.965 + e, r));
	COLOR = vec4(c, 1.0 - smoothstep(1.0 - 2.0 * e, 1.0, r));
}
