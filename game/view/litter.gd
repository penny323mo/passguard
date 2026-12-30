class_name Litter extends Node3D
## What a battle leaves on the ground: burnt and trodden earth, spent arrows, dropped arms. Looks only; the rules never see it.
## Every kind has a fixed number of places. The oldest gives way to the newest, and everything sinks away in the end.
enum { STAIN, ARROW, SHIELD, SWORD, SPEAR, AXE }
const ROOM := [56, 60, 12, 14, 8, 10]; const LAST := [50.0, 34.0, 46.0, 46.0, 46.0, 46.0]; const GO := 2.5
const YARD := -2.2
const BURNT := Color(0.36, 0.31, 0.28); const TROD := Color(0.60, 0.52, 0.47); const SPLIT := Color(0.42, 0.39, 0.38)
var pools: Array[MultiMesh] = []; var held: Array = []; var next := PackedInt32Array(); var rng := RandomNumberGenerator.new(); var clock := 0.0; var tick := 0.0; var mat := ShaderMaterial.new(); var attack := false; var holes: Array[Vector2] = []; var gone := PackedInt32Array()
func _init(arrow: Mesh) -> void:
	rng.seed = 5; next.resize(ROOM.size()); gone.resize(Sim.MAXU); gone.fill(-1); mat.shader = load("res://shaders/stain.gdshader"); mat.render_priority = -2
	flat = PlaneMesh.new(); flat.size = Vector2.ONE; var solid := StandardMaterial3D.new(); solid.vertex_color_use_as_albedo = true; solid.vertex_color_is_srgb = true; solid.roughness = 0.62; solid.metallic_specular = 0.35; solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	var meshes := [flat, arrow, _shield(), _sword(), _spear(), _axe()]
	for k in ROOM.size():
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = k == STAIN; m.mesh = meshes[k]; m.instance_count = ROOM[k]; m.visible_instance_count = 0; m.custom_aabb = AABB(Vector3(-8, -1, -31), Vector3(16, 4, 41)); pools.append(m)
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mat if k == STAIN else solid; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k <= ARROW else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(n)
	clear()
var flat: PlaneMesh
func bend(on: bool) -> void: flat.subdivide_width = 7 if on else 0; flat.subdivide_depth = 7 if on else 0
func clear() -> void:
	held.clear(); holes.clear(); next.fill(0); clock = 0.0; gone.fill(-1)
	for k in ROOM.size(): held.append([]); pools[k].visible_instance_count = 0
func ground(noise: Texture2D) -> void: mat.set_shader_parameter("noise", noise)
func _put(k: int, t: Transform3D, c: Color) -> void:
	if not attack and t.origin.z > YARD: return # the squares where squads stand and works are read stay clear
	for w in holes: if Vector2(t.origin.x - w.x, t.origin.z - w.y).length() < 0.62: return
	if k == STAIN: # one upon another they would turn the ground black
		var over := 0; for z: Array in held[STAIN]: if clock - float(z[2]) < LAST[STAIN] and Vector2(z[0].origin.x - t.origin.x, z[0].origin.z - t.origin.z).length() < 0.8: over += 1
		c.a /= 1.0 + 0.9 * over
	var j := next[k]; next[k] = (j + 1) % int(ROOM[k]); var h: Array = held[k]
	if j < h.size(): h[j] = [t, c, clock]
	else: h.append([t, c, clock]); pools[k].visible_instance_count = h.size()
	if k == STAIN: pools[k].set_instance_custom_data(j, Color(rng.randf(), rng.randf(), 0.0))
	_show(k, j)
func _show(k: int, j: int) -> void:
	var z: Array = held[k][j]; var u := clampf((clock - float(z[2]) - LAST[k]) / GO, 0.0, 1.0); var t: Transform3D = z[0]; var c: Color = z[1]
	if k == STAIN: c.a *= 1.0 - u
	else: t.origin.y -= 0.30 * u * u; if u >= 1.0: t = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0))
	if k != STAIN: t.origin = Land.on(t.origin)
	pools[k].set_instance_transform(j, t); pools[k].set_instance_color(j, c)
func stain(p: Vector3, wide: float, c: Color, deep: float) -> void: _put(STAIN, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, 1, wide)), Vector3(p.x, 0.012, p.z)), Color(c, deep))
func shaft(p: Vector3, from: float) -> void: ## an arrow standing in the ground; from: 1 it came from the wall's side, -1 from the far side
	var b := Basis(Vector3.UP, rng.randfn(0.0, 0.22) + (0.0 if from > 0.0 else PI)) * Basis(Vector3.RIGHT, -rng.randf_range(0.80, 1.15)); _put(ARROW, Transform3D(b, Vector3(p.x, 0.0, p.z) - b * Vector3(0, 0, -0.44)), Color.WHITE)
func arms(kind: int, p: Vector3, foe: bool) -> void:
	var red := foe != attack; var cloth := Color(0.52, 0.17, 0.12) if red else Color(0.23, 0.33, 0.50); var q := p + Vector3(rng.randfn(0, 0.13), 0, rng.randfn(0, 0.13)); var turn := Basis(Vector3.UP, rng.randf() * TAU); var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.10, 0.10))
	match kind:
		Sim.Kind.GUARD, Sim.Kind.GIANT: var s := 1.0 if kind == Sim.Kind.GUARD else 1.55; _put(SHIELD, Transform3D((turn * Basis(Vector3.RIGHT, rng.randf_range(0.05, 0.28))).scaled(Vector3.ONE * s), q + Vector3(0, 0.035 * s, 0)), WOOD.lerp(cloth, 0.38).darkened(0.30))
		Sim.Kind.LIGHT: _put(SWORD, Transform3D((turn * lean).scaled(Vector3.ONE * 0.78), q + Vector3(0, 0.025, 0)), Color.WHITE)
		Sim.Kind.LANCER: _put(SPEAR, Transform3D(turn, q + Vector3(0, 0.03, 0)), Color.WHITE)
		Sim.Kind.AXE: _put(AXE, Transform3D(turn * lean, q + Vector3(0, 0.03, 0)), Color.WHITE)
func event(e: Array) -> void:
	var p := Vector3(float(e[1]), 0.0, -float(e[2]))
	match int(e[0]):
		Sim.Ev.BUILD: # a new work covers what lay there
			for k in ROOM.size(): for j in held[k].size():
				var z: Array = held[k][j]; if Vector2(z[0].origin.x - p.x, z[0].origin.z - p.z).length() < 0.62: z[2] = -999.0; _show(k, j)
		Sim.Ev.RAIN: for i in 9: shaft(Vector3(p.x + rng.randf_range(-0.6, 0.6), 0, -rng.randf_range(2.4, 13.0)), 1.0)
		Sim.Ev.FIRE: stain(p, 0.80 if e[3] == 0 else (1.7 if e[3] == 1 else 2.3), BURNT, 0.22 if e[3] == 0 else 0.62)
		Sim.Ev.ZAP: if e[5] == 1: stain(Vector3(e[3], 0, -float(e[4])), 0.9, BURNT, 0.55)
		Sim.Ev.BOOM: stain(p, 1.7, SPLIT, 0.45)
		Sim.Ev.SLAM: stain(p, 1.2, TROD, 0.7)
		Sim.Ev.HIT: if int(e[6]) < 0 and rng.randf() < 0.30: shaft(p + Vector3(rng.randfn(0, 0.22), 0, rng.randfn(0, 0.22)), 1.0)
func refresh(s: Sim, dt: float) -> void:
	clock += dt; tick += dt; holes.clear()
	for w: Dictionary in s.works: if w.kind == Sim.PIT: holes.append(Vector2(w.x, -w.d))
	for i in s.n: # when a body goes under, what it carried stays
		if s.used[i] and s.st[i] == Sim.St.DEAD and s.st_t[i] > Sim.CORPSE and not s.sunk[i] and gone[i] != s.gen[i]:
			gone[i] = s.gen[i]; var p := Vector3(s.x[i], 0, -s.d[i]); stain(p, rng.randf_range(0.7, 1.0) * (1.7 if s.kind[i] == Sim.Kind.GIANT else 1.0), TROD, 0.65)
			if rng.randf() < (1.0 if s.kind[i] == Sim.Kind.GIANT else 0.4): arms(s.kind[i], p, s.foe[i])
	if tick < 0.05: return
	tick = 0.0
	for k in ROOM.size(): for j in held[k].size(): if clock - float(held[k][j][2]) > LAST[k] and clock - float(held[k][j][2]) < LAST[k] + GO + 0.3: _show(k, j)
# ------------------------------------------------------------ shapes. All lie flat on the ground
func _tri(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, d: Vector3) -> void:
	var n := (d - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, d]: st.set_color(c); st.set_normal(n); st.add_vertex(v)
func _rod(st: SurfaceTool, c: Color, z0: float, z1: float, r0: float, r1: float, squash := 1.0) -> void: # a six-sided bar along Z
	for i in 6:
		var a := i * TAU / 6.0; var b := (i + 1) * TAU / 6.0; var A := Vector3(cos(a), sin(a) * squash, 0); var B := Vector3(cos(b), sin(b) * squash, 0); var q := [A * r0 + Vector3(0, 0, z0), B * r0 + Vector3(0, 0, z0), A * r1 + Vector3(0, 0, z1), B * r1 + Vector3(0, 0, z1)]
		_tri(st, c, q[0], q[1], q[2]); _tri(st, c, q[1], q[3], q[2])
func _new() -> SurfaceTool: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
func _shield() -> Mesh:
	var st := _new(); var iron := Color(0.80, 0.80, 0.82); var rings := [[0.0, 0.062, iron], [0.045, 0.050, iron], [0.055, 0.034, Color(0.95, 0.92, 0.90)], [0.165, 0.014, Color(0.80, 0.76, 0.72)], [0.172, 0.018, Color(0.36, 0.38, 0.42)], [0.200, 0.0, Color(0.50, 0.52, 0.56)], [0.205, -0.02, Color(0.4, 0.36, 0.32)]]
	for i in 16:
		var a := i * TAU / 16.0; var b := (i + 1) * TAU / 16.0
		for k in rings.size() - 1:
			var u: Array = rings[k]; var v: Array = rings[k + 1]; var c: Color = v[2]; if k == 2: c = c.darkened([0.0, 0.34, 0.08, 0.26, 0.04, 0.40, 0.14, 0.30][i % 8]) # painted boards, none quite like the next
			var q := [Vector3(cos(a) * u[0], u[1], sin(a) * u[0]), Vector3(cos(b) * u[0], u[1], sin(b) * u[0]), Vector3(cos(a) * v[0], v[1], sin(a) * v[0]), Vector3(cos(b) * v[0], v[1], sin(b) * v[0])]
			_tri(st, c, q[0], q[1], q[2]); _tri(st, c, q[1], q[3], q[2])
	return st.commit()
const STEEL := Color(0.33, 0.33, 0.34); const WOOD := Color(0.36, 0.25, 0.16)
func _sword() -> Mesh:
	var st := _new(); _rod(st, STEEL, -0.36, 0.05, 0.022, 0.026, 0.28); _rod(st, STEEL, -0.43, -0.36, 0.001, 0.022, 0.28); _rod(st, WOOD, 0.07, 0.17, 0.013, 0.013); _rod(st, STEEL.darkened(0.3), 0.17, 0.20, 0.020, 0.016)
	for x: float in [-1.0, 1.0]: var a := Vector3(0, 0.012, 0.05); var b := Vector3(0, 0.012, 0.075); var c := Vector3(0.085 * x, 0.012, 0.0625); _tri(st, STEEL.darkened(0.3), a, b, c)
	return st.commit()
func _spear() -> Mesh:
	var st := _new(); _rod(st, WOOD, -0.55, 0.60, 0.014, 0.016); _rod(st, STEEL, -0.64, -0.55, 0.034, 0.016, 0.35); _rod(st, STEEL, -0.78, -0.64, 0.001, 0.034, 0.35); return st.commit()
func _axe() -> Mesh:
	var st := _new(); _rod(st, WOOD, -0.24, 0.26, 0.014, 0.016); var h := Color(0.30, 0.30, 0.32)
	for y: float in [0.012, -0.012]: var a := Vector3(0.0, y, -0.21); var b := Vector3(0.0, y, -0.13); var c := Vector3(0.13, 0.0, -0.27); var d := Vector3(0.13, 0.0, -0.07); _tri(st, h, a, c, b); _tri(st, h.lightened(0.12), b, c, d)
	return st.commit()
