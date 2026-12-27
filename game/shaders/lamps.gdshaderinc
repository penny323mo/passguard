// Light thrown by fire, lightning, ice and spells: Fx.shine() fills these each frame. xyz = where, w = reach; rgb = strength.
uniform vec4 lamp_at[8]; uniform vec4 lamp_col[8]; uniform int lamps = 0;
vec3 lamp_light(vec3 at, vec3 n, float wrap) {
	vec3 s = vec3(0.0);
	for (int i = 0; i < lamps; i++) { vec3 v = lamp_at[i].xyz - at; float d = length(v), k = max(0.0, 1.0 - d / lamp_at[i].w); s += lamp_col[i].rgb * k * k * (wrap + (1.0 - wrap) * max(0.0, dot(n, v / max(d, 0.05)))); }
	return s / (1.0 + 0.75 * max(s.r, max(s.g, s.b))); // many fires together do not burn the picture out
}
