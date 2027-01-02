shader_type canvas_item;
// Beaten gold on the letters of the title: light from above, a dark waist, warm light from the fires below, and a gleam that passes now and then.
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	float a = texture(TEXTURE, UV).a; float y = clamp((at.y - 30.0) / 290.0, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.965, 0.80), vec3(0.96, 0.74, 0.34), smoothstep(0.0, 0.46, y)); c = mix(c, vec3(0.50, 0.235, 0.075), smoothstep(0.44, 0.53, y)); c = mix(c, vec3(1.0, 0.72, 0.30), smoothstep(0.55, 1.0, y));
	float n = sin(at.x * 0.9 + sin(at.y * 0.31) * 2.0) * sin(at.y * 1.1 + at.x * 0.07); c *= 1.0 + 0.045 * n;
	float s = at.x + at.y * 0.45 - mod(TIME * 420.0, 2900.0); c += vec3(1.0, 0.92, 0.70) * 0.75 * exp(-s * s / 1800.0);
	COLOR = vec4(c, a * COLOR.a);
}
