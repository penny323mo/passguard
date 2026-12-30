shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// The soft dark patch where a body meets the ground: what ambient light cannot reach.
#include "res://shaders/land.gdshaderinc"
void vertex() { LAND_LAY(0.05); }
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.045, 0.035, 0.03); ALPHA = COLOR.a * pow(max(0.0, 1.0 - r), 1.6); }
