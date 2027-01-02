// What our side sees of the land (game/sim/mist.gd, PG-REQ-403): from one look to the next it changes softly. Everything is in sight where no mist is laid.
global uniform sampler2D mist_was : filter_linear, repeat_disable; global uniform sampler2D mist_now : filter_linear, repeat_disable; global uniform vec2 mist_on; /* is there any, how far from the last look to this one */ global uniform vec4 mist_box;
vec3 mist_over(vec3 c, vec2 xz) {
	if (mist_on.x < 0.5) return c;
	vec2 u = vec2(xz.x - mist_box.x, -xz.y) * mist_box.zw; float v = mix(textureLod(mist_was, u, 0.0).r, textureLod(mist_now, u, 0.0).r, mist_on.y);
	float l = mix(0.42, 0.62, smoothstep(0.05, 0.43, v)) + 0.38 * smoothstep(0.45, 0.95, v); return mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(0.82, 0.96, 1.14), c, smoothstep(0.35, 0.95, v)) * l + vec3(0.007, 0.010, 0.013) * (1.0 - smoothstep(0.05, 0.43, v));
}
