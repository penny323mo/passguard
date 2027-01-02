class_name Machines extends Node3D
## Stone throwers, their stones, and the marks on the ground (sweep warning, stone target, column cards).
const PIVOT := Vector3(0, 0.46, -0.02)
const RELEASE := 0.93                        ## arm angle in radians when the stone leaves, 53 degrees above the rest position
const CENTRE := Vector3(0, 0.075, -0.88)     ## middle of the stone inside its mesh
const GRAVITY := 16.0                        ## cells per second squared, the same for near and far shots
## Position of a flying stone, t seconds after release: level speed is constant and only gravity bends the path.
static func path(p: Dictionary, t: float) -> Vector3:
	var h0 := PIVOT.y + 0.88 * sin(RELEASE) + 0.075 * cos(RELEASE); var vy: float = (0.09 - h0) / p.dur + 0.5 * GRAVITY * p.dur; var u: float = t / p.dur
	return Vector3(lerpf(p.x0, p.x1, u), lerpf(Land.up(p.x0, -p.d0), Land.up(p.x1, -p.d1), u) + h0 + vy * t - 0.5 * GRAVITY * t * t, -lerpf(p.d0, p.d1, u))
var pool: Array = []; var stones: Array = []; var parts: Dictionary; var mats := {}; var marks: Array = []; var live: Array = []; var column: MeshInstance3D; var built: Array = [[], [], []]; var ghost: Node3D; var spot: MeshInstance3D; var shaken := {}
func _init() -> void:
	var g: Node = load("res://assets/env/catapult.glb").instantiate()
	for m in g.find_children("*", "MeshInstance3D", true, false): parts[String(m.name)] = m.mesh
	g.free()
	for k: Array in [["wood", Color(0.46, 0.31, 0.19), 0.0, 0.8], ["iron", Color(0.17, 0.165, 0.165), 0.45, 0.72], ["rope", Color(0.72, 0.62, 0.42), 0.0, 0.95], ["stone", Color(0.52, 0.51, 0.49), 0.0, 0.9]]:
		var m := StandardMaterial3D.new(); m.albedo_color = k[1]; m.metallic = k[2]; m.roughness = k[3]
		if k[0] == "iron": m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 3.5; m.albedo_texture = load("res://assets/env/rock_wall_08_diff_1k.jpg"); m.albedo_color = Color(0.36, 0.34, 0.34) # forged and rusted, not chromed
		if k[0] != "iron": m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 2.2; m.albedo_texture = load("res://assets/env/%s.jpg" % ("dead_tree_trunk_diff" if k[0] != "stone" else "rock_wall_08_diff_1k")); m.albedo_color = k[1].lightened(0.45)
		mats[k[0]] = m
	for k: Array in [["burlap", Color(0.50, 0.40, 0.27), 40.0], ["cloth", Color(0.085, 0.145, 0.27), 26.0]]: var m := ShaderMaterial.new(); m.shader = load("res://shaders/weave.gdshader"); m.set_shader_parameter("dye", k[1]); m.set_shader_parameter("dirt", load("res://assets/env/rock_wall_08_diff_1k.jpg")); m.set_shader_parameter("fine", k[2]); m.set_shader_parameter("badge", 1.0 if k[0] == "cloth" else 0.0); mats[k[0]] = m
	column = mark(2, Color(0.45, 0.8, 1.0, 0.9)); column.visible = false
## One piece of work: stakes are a model, oil and a pit are pictures painted for this camera's angle and laid on the ground.
func _work(k: int) -> Node3D:
	var r := Node3D.new(); add_child(r)
	if k == Sim.STAKES:
		var g: Node = load("res://assets/env/stakes.glb").instantiate()
		for m in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = m.mesh; c.material_override = mats[String(m.name).get_slice("_", 1)]; r.add_child(c)
		g.free()
	else:
		var m := MeshInstance3D.new(); var p := PlaneMesh.new(); var w: float = [0.0, 2.0, 1.9][k] * (0.80 if k == Sim.OIL else 0.62); p.size = Vector2(w, w / sin(deg_to_rad(55.0))); m.mesh = p; m.position = Vector3(0, 0.02, 0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_texture = load("res://assets/env/%s.png" % Battle.WORKS[k]); s.render_priority = -2; m.material_override = s; r.add_child(m)
	return r
func _stand(l: Array) -> void:
	var n := [0, 0, 0]
	for w: Dictionary in l:
		var k: int = w.kind; if n[k] >= built[k].size(): built[k].append(_work(k))
		var r: Node3D = built[k][n[k]]; n[k] += 1; var grow := smoothstep(0.0, 0.28, float(w.t)); var hit: float = shaken.get(Vector2(w.x, w.d), 0.0); r.visible = true
		r.position = Vector3(w.x, (grow - 1.0) * 0.45 if k == Sim.STAKES else 0.0, -w.d); r.rotation = Vector3(-0.16 * hit * sin(hit * 24.0), 0, 0); r.scale = Vector3(1.08, 1.35, 1.25) if k == Sim.STAKES else Vector3.ONE * (0.4 + 0.6 * grow)
		if k != Sim.STAKES: r.get_child(0).material_override.albedo_color = Color(0.82, 0.80, 0.78).lerp(Color(0.25, 0.2, 0.18), clampf(float(w.lit) * 0.4, 0.0, 1.0) if k == Sim.OIL else 0.0)
	for k in 3: for q in range(n[k], built[k].size()): built[k][q].visible = false
## What each cell of the board stands on (PG-REQ-142)
var floors: Array[Node] = []; var floored: Sim
func _floor(s: Sim) -> void:
	for n: Node in floors: n.queue_free()
	floors.clear(); floored = s; if not s.bonded: return
	for c in 10:
		if s.soil[c] == Sim.Soil.PLAIN: continue
		var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(1.2, 1.2 / sin(deg_to_rad(55.0))); m.mesh = p; m.position = Vector3(s.cell_x(c), 0.008, -s.cell_d(c)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.albedo_texture = load("res://assets/env/soil_%s.png" % Battle.SOIL[s.soil[c]]); t.albedo_color = Color(0.80, 0.78, 0.76); t.render_priority = -3; m.material_override = t; add_child(m); floors.append(m)
## While the player carries a piece of work: where it would stand, green light or red.
func plan(k: int, p: int, good: bool) -> void:
	if spot == null: spot = mark(3, Color.WHITE)
	if ghost: ghost.queue_free(); ghost = null
	spot.visible = p >= 0; if p < 0: return
	spot.position = Vector3(Sim.road_x(p), 0.026, -Sim.road_d(p)); spot.scale = Vector3(0.6, 1, 0.6); spot.material_override.set_shader_parameter("col", Color(0.30, 0.72, 1.0) if good else Color(1.0, 0.2, 0.08)); spot.material_override.set_shader_parameter("k", 0.3)
	if good: ghost = _work(k); ghost.position = Vector3(Sim.road_x(p), 0.10, -Sim.road_d(p))
## While a squad is carried over the road: where it would run to (PG-REQ-166)
func sally(at: Vector2, good: bool, on: bool) -> void:
	if spot == null: spot = mark(3, Color.WHITE)
	spot.visible = on; if not on: return
	spot.position = Vector3(clampf(at.x, -2.0, 2.0), 0.026, -at.y); spot.scale = Vector3(0.62, 1, 0.62); spot.material_override.set_shader_parameter("col", Color(0.30, 0.72, 1.0) if good else Color(1.0, 0.2, 0.08)); spot.material_override.set_shader_parameter("k", 0.3)
## Supplies on the road (PG-REQ-167): the thing itself, and a ring that fills while it is held
var prizes := {}; var ring: MeshInstance3D; var prize_k := 0.0
func _prize(k: String) -> Node3D:
	var r := Node3D.new(); add_child(r); var g: Node = load("res://assets/env/spoil_%s.glb" % k).instantiate()
	for m in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = m.mesh; c.material_override = mats[String(m.name).get_slice("_", 1)]; r.add_child(c)
	g.free(); return r
func prize(p: Dictionary, hold: float, dt: float) -> void:
	for k: String in prizes: prizes[k].visible = not p.is_empty() and p.kind == k
	if ring: ring.visible = not p.is_empty()
	if p.is_empty(): prize_k = 0.0; return
	if not prizes.has(p.kind): prizes[p.kind] = _prize(p.kind)
	if ring == null: ring = mark(4, Color(1.0, 0.72, 0.28, 0.95))
	prize_k = minf(1.0, prize_k + dt * 3.0); var r: Node3D = prizes[p.kind]; var up := 1.0 - pow(1.0 - prize_k, 3.0); r.position = Vector3(p.x, 0.0, -p.d); r.scale = Vector3.ONE * (1.05 * (0.6 + 0.4 * up)); r.visible = float(p.left) > 5.0 or fposmod(float(p.left), 0.6) > 0.18 # it blinks when it is nearly gone
	ring.position = Vector3(p.x, 0.024, -p.d); ring.scale = Vector3(0.82, 1, 0.82); var m: ShaderMaterial = ring.material_override; m.set_shader_parameter("k", clampf(float(p.held) / hold if float(p.held) > 0.0 else float(p.get("lost", 0.0)) / 2.0, 0.0, 1.0)); m.set_shader_parameter("col", Color(1.0, 0.30, 0.14, 0.95) if p.met or float(p.held) <= 0.0 and float(p.get("lost", 0.0)) > 0.0 else Color(1.0, 0.72, 0.28, 0.95))
func _part(p: Node3D, n: String) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = parts[n]; m.material_override = mats[n.get_slice("_", 1)]; p.add_child(m); return m
func _machine() -> Dictionary:
	var r := Node3D.new(); add_child(r); _part(r, "base_wood"); _part(r, "base_iron"); var arm := Node3D.new(); arm.position = PIVOT; r.add_child(arm)
	for n in ["arm_wood", "arm_iron", "arm_rope"]: _part(arm, n)
	return {"root": r, "arm": arm, "stone": _part(arm, "arm_stone")}
func mark(shape: int, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(2, 2); m.mesh = p; if Land.now: p.subdivide_width = 23; p.subdivide_depth = 23
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/mark.gdshader"); s.set_shader_parameter("shape", shape); s.set_shader_parameter("col", c); s.render_priority = -1; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m
func _put(shape: int, c: Color, x: float, d: float, sz: float, yaw: float, life: float, arc := 110.0) -> void:
	var m: MeshInstance3D = null
	for q: Array in marks: if q[1] == shape and not q[0].visible: m = q[0]
	if m == null: m = mark(shape, c); marks.append([m, shape])
	m.visible = true; m.position = Vector3(x, 0.03, -d); m.rotation.y = yaw + PI; m.scale = Vector3(sz, 1, sz); m.material_override.set_shader_parameter("half_arc", deg_to_rad(arc * 0.5)); live.append([m, 0.0, life])
func event(e: Array) -> void:
	match e[0]:
		Sim.Ev.WARN: _put(0, Color(1.0, 0.22, 0.10, 0.95), e[1], e[2], e[4], e[3], e[6], e[5])
		Sim.Ev.BREAK: shaken[Vector2(e[1], e[2])] = 1.0
		Sim.Ev.VORTEX: aim(int(e[1] + 2.0), Color(0.7, 0.95, 0.85, 0.8)); live.append([column, 0.0, 0.45])
		Sim.Ev.CHARGE: aim(int(round(e[1] + 2.0)), Color(0.45, 0.8, 1.0, 0.8)); live.append([column, 0.0, 0.45])
func aim(col: int, c := Color(0.45, 0.8, 1.0, 0.9)) -> void:
	column.visible = col >= 0
	if col >= 0: column.position = Vector3(col - 2.0, 0.025, -4.4); column.scale = Vector3(0.5, 1, 4.6); column.material_override.set_shader_parameter("col", c); column.material_override.set_shader_parameter("fade", 1.0)
func sides(attack: bool) -> void: from_far = attack
var from_far := false
func warn_column(col: int) -> void: # the enemy gate opens and riders come down this column
	for q in 4: _put(1, Color(1.0, 0.22, 0.10, 0.95), col - 2.0, 2.2 + q * 1.5, 0.62, 0.0, 2.0)
var cells: Array = []
## The cells the enemy commander's stones will hit, and how near the blow is (0 to 1).
func danger(l: Array, s: Sim, k: float) -> void:
	while cells.size() < l.size(): cells.append(mark(3, Color(1.0, 0.20, 0.07, 1.0)))
	for i in cells.size():
		cells[i].visible = i < l.size()
		if i < l.size(): cells[i].position = Vector3(s.cell_x(l[i]), 0.028, -s.cell_d(l[i])); cells[i].scale = Vector3(0.62, 1, 0.62); cells[i].material_override.set_shader_parameter("k", k)
func clear() -> void:
	plan(0, -1, false); prize({}, 1.0, 0.0); shaken.clear(); _stand([]); for n: Node in floors: n.queue_free()
	floors.clear(); floored = null
	for c: Node3D in cells: c.visible = false
	for l: Array in live: l[0].visible = false
	live.clear(); column.visible = false
var murk := {} ## squads that are out of sight (PG-REQ-403)
func refresh(s: Sim, alpha: float, dt: float) -> void:
	for k: Vector2 in shaken.keys(): shaken[k] -= dt * 3.0; if shaken[k] <= 0.0: shaken.erase(k)
	_stand(s.works); if floored != s: _floor(s)
	var w := 0
	for l: Array in live:
		l[1] += dt; l[0].material_override.set_shader_parameter("k", minf(1.0, l[1] / l[2])); l[0].material_override.set_shader_parameter("fade", clampf((l[2] + 0.12 - l[1]) / 0.12, 0.0, 1.0))
		if l[1] >= l[2] + 0.12: l[0].visible = false; continue
		live[w] = l; w += 1
	live.resize(w); var n := 0
	for i in s.n:
		if not s.used[i] or s.kind[i] != Sim.Kind.CATAPULT or murk.has(s.squad[i]): continue
		if n >= pool.size(): pool.append(_machine())
		var p: Dictionary = pool[n]; n += 1; var t := s.st_t[i] + alpha * Sim.DT; var a := 0.06; var st := s.st[i]
		if st == Sim.St.ATTACK: # winch down, release at 0.65 s, swing and settle
			if t < 0.48: a = lerpf(0.06, -0.10, smoothstep(0.0, 0.42, t))      # winch tight
			elif t < 0.65: a = lerpf(-0.10, RELEASE, pow((t - 0.48) / 0.17, 2.0)) # speeds up until the stone leaves
			elif t < 0.70: a = lerpf(RELEASE, 1.62, (t - 0.65) / 0.05)           # the arm hits the crossbar
			else: a = lerpf(1.62, 0.06, smoothstep(0.90, 1.3, t)) - 0.12 * absf(sin((t - 0.70) * 22.0)) * exp(-(t - 0.70) * 8.0)
		p.arm.rotation.x = a; p.stone.visible = not (st == Sim.St.ATTACK and t >= 0.65) and st != Sim.St.DEAD; p.root.visible = true; var lift := 0.0
		if st == Sim.St.LIFT: lift = 0.38 * minf(1.0, t * 9.0)
		var fall := clampf(t / 0.5, 0.0, 1.0) if st == Sim.St.DEAD else 0.0
		p.root.position = Vector3(lerpf(s.px[i], s.x[i], alpha), lift - fall * 0.10 - maxf(0.0, t - 1.6) * 0.4 * float(st == Sim.St.DEAD), -lerpf(s.pd[i], s.d[i], alpha)); p.root.position = Land.on(p.root.position); p.root.rotation = Vector3(0, lerp_angle(s.pyaw[i], s.yaw[i], alpha), fall * 0.28)
	for q in range(n, pool.size()): pool[q].root.visible = false
	while stones.size() < s.stones.size() * 2: var m := MeshInstance3D.new(); m.mesh = parts.arm_stone; m.material_override = mats.stone; add_child(m); stones.append(m); stones.append(mark(1, Color(1.0, 0.62, 0.22, 0.75)))
	for q in stones.size() / 2:
		var on := q < s.stones.size(); stones[q * 2].visible = on; stones[q * 2 + 1].visible = on
		if not on: continue
		var p: Dictionary = s.stones[q]; var u: float = clampf((p.t + alpha * Sim.DT) / p.dur, 0.0, 1.0); var at := path(p, u * p.dur)
		var axis := Vector3(p.d1 - p.d0, 0, p.x1 - p.x0).normalized() * -1.0; var b := Basis(axis, p.t * 5.0); stones[q * 2].transform = Transform3D(b.scaled(Vector3.ONE * 1.5), at - b * CENTRE * 1.5)
		var k: MeshInstance3D = stones[q * 2 + 1]; k.position = Vector3(p.x1, 0.03, -p.d1); k.scale = Vector3(1.05, 1, 1.05); k.material_override.set_shader_parameter("k", u); k.material_override.set_shader_parameter("rim", 0.0 if p.has("own") else 1.0) # stones thrown at us fall on a cell already marked
