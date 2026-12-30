// The lie of the land (game/sim/land.gd): how high the ground is at a place of the world. Nothing where the field is flat.
global uniform sampler2D land_map : filter_linear, repeat_disable; global uniform float land_on; global uniform vec4 land_box;
// A flat picture laid on bent ground: set on it, then drawn a little towards the eye, so that no fold of the earth cuts it.
#define LAND_LAY(more) VERTEX.y += land_up(VERTEX.xz); VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * (more) * land_on
float land_up(vec2 xz) { return land_on < 0.5 ? 0.0 : textureLod(land_map, (vec2(xz.x - land_box.x, -land_box.y - xz.y) / land_box.z + 0.5) / vec2(textureSize(land_map, 0)), 0.0).r * 2.55 - 1.0; }
