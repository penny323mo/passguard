class_name Hearth extends Node3D
## Iron fire baskets before the halls of a camp (PG-REQ-438): each burns, and the nearest of them throw real light on the ground, the walls and the men. What they light is told through Fx.shine().
const MOST := 48 ## baskets that are drawn
const WARM := Color(1.0, 0.60, 0.30)
var land: Country; var r: Camp; var flames := MultiMesh.new(); var bowls := MultiMesh.new(); var spots: Array = [] ## [where the flame is, how strong, its own beat]
var lit: Array = [] ## those that count now, for Fx.shine(): [pos, color, reach, power]
var seen := -1; var t := 0.0
func _init(l: Country) -> void:
	land = l; r = l.r
	var q := QuadMesh.new(); q.size = Vector2.ONE; q.center_offset = Vector3(0, 0.42, 0); _lay(flames, q, "torch")
	(get_child(0) as MultiMeshInstance3D).material_override.set_shader_parameter("sheet", load("res://assets/fx_sheet.png"))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := CylinderMesh.new(); c.top_radius = 0.17; c.bottom_radius = 0.09; c.height = 0.16; c.radial_segments = 8; c.rings = 1; st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 0.62, 0)))
	for k in 3: var leg := CylinderMesh.new(); leg.top_radius = 0.018; leg.bottom_radius = 0.022; leg.height = 0.64; leg.radial_segments = 4; leg.rings = 1; var a := TAU * k / 3.0; st.append_from(leg, 0, Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), 0.28), Vector3(cos(a) * 0.13, 0.30, sin(a) * 0.13)))
	_lay(bowls, st.commit(), ""); (get_child(1) as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func _lay(m: MultiMesh, mesh: Mesh, shade: String) -> void:
	m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = mesh; m.instance_count = MOST; m.visible_instance_count = 0
	var n := MultiMeshInstance3D.new(); n.multimesh = m; n.custom_aabb = land.whole(); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shade != "": var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % shade); s.render_priority = 2; n.material_override = s
	else: var b := StandardMaterial3D.new(); b.albedo_color = Color(0.045, 0.040, 0.038); b.roughness = 0.7; b.metallic = 0.5; n.material_override = b
	add_child(n)
func _gather(sees: Callable) -> void: ## who has a fire before his door: the keep two, the halls of war one; and the beacon while somebody holds it
	spots.clear()
	for h: Dictionary in r.halls:
		if h.built < 1.0 or not h.k in ["keep", "barracks", "range", "stable", "castle", "college", "tower", "gate"] or not r.ally(h.own, 0) and not sees.call(Vector2(h.x, h.d)): continue
		var half := float(r.C.buildings[h.k].half); var at_: Array = [Vector2(-half - 0.15, half + 0.25), Vector2(half + 0.15, half + 0.25)] if h.k == "keep" else [Vector2(half + 0.2, half * 0.9)]
		for o: Vector2 in at_: var p := Vector2(float(h.x) + o.x, float(h.d) - o.y); spots.append([Vector3(p.x, land.up(p.x, p.y), -p.y), 1.0 if h.k == "keep" else 0.8, fposmod(p.x * 3.7 + p.y * 1.9, TAU)])
	seen = r.halls.size()
func refresh(dt: float, focus: Vector2, tall: float, sees: Callable) -> void:
	t += dt; if Engine.get_process_frames() % 20 == 0 or seen < 0: _gather(sees)
	var near_: Array = []
	for s: Array in spots: var v := Vector2(s[0].x, -s[0].z).distance_to(focus + Vector2(0, tall * 0.08)); if v < tall * 1.15: near_.append([v, s])
	near_.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var n := mini(MOST, near_.size()); flames.visible_instance_count = n; bowls.visible_instance_count = n; lit.clear()
	for i in n:
		var s: Array = near_[i][1]; var beat := 0.88 + 0.12 * sin(t * 9.0 + s[2]) * sin(t * 5.3 + s[2] * 2.0); var p: Vector3 = s[0]
		flames.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(0.62, 0.86 * (0.9 + 0.1 * beat), 1.0)), p + Vector3(0, 0.66, 0))); bowls.set_instance_transform(i, Transform3D(Basis(Vector3.UP, s[2]), p))
		if lit.size() < 8: lit.append([p + Vector3(0, 1.15, 0), WARM, 8.0, 2.9 * float(s[1]) * beat * (1.0 - smoothstep(tall * 0.75, tall * 1.1, float(near_[i][0])))])
