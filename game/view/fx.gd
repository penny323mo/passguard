class_name Fx extends Node3D
## Pooled effects in two MultiMeshes: billboard puffs and sparks, and arrows with trails.
const N := 1100
const BLADES := [Sim.Kind.LIGHT, Sim.Kind.AXE, Sim.Kind.GUARD, Sim.Kind.GIANT, Sim.Kind.GENERAL]
const FLAME_ROW := 1536 ## where the looping flame starts in the sheet: the torches and the brazier of the home page read it there too
const BOOM := 10.0; const FLAME := 11.0; const SMOKE := 12.0 ## moving pictures
enum { GLOW = 20, FLARE, SHOCK, SIGN, FROST, SCORCH, CRACK, SHAFT, BOLT, MOTE = 32, SLASH, STREAK, WHIRL } ## stills; BOLT has four
var mm := MultiMesh.new(); var buf := PackedFloat32Array(); var P: Array = []; var ar := MultiMesh.new(); var tr := MultiMesh.new(); var cam: Camera3D; var rng := RandomNumberGenerator.new()
func _init() -> void:
	rng.seed = 9; settled.resize(Sim.MAXU); var q := quad; q.size = Vector2(1, 1); mt.shader = load("res://shaders/fx.gdshader"); mt_add.shader = load("res://shaders/fx_add.gdshader"); mt_line.shader = mt_add.shader; mt_line.set_shader_parameter("hug", 0.0); for m: ShaderMaterial in [mt, mt_add, mt_line]: m.set_shader_parameter("sheet", load("res://assets/fx_sheet.png"))
	_solids(); _rock()
	for m: MultiMesh in [mm, lit, tr]: m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = q; m.instance_count = N if m != tr else 320; m.visible_instance_count = 0; var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = mt if m == mm else (mt_add if m == lit else mt_line); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-8, -2, -31), Vector3(16, 9, 41)); add_child(mi)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_arrow(st)
	ar.transform_format = MultiMesh.TRANSFORM_3D; ar.mesh = st.commit(); ar.instance_count = 280; ar.visible_instance_count = 0; var am := StandardMaterial3D.new(); am.vertex_color_use_as_albedo = true; am.vertex_color_is_srgb = true; am.roughness = 0.6; am.cull_mode = BaseMaterial3D.CULL_DISABLED; var n2 := MultiMeshInstance3D.new(); n2.multimesh = ar; n2.material_override = am; add_child(n2); buf.resize(N * 20); buf_lit.resize(N * 20)
## One arrow, point towards -Z: a round shaft that thins to the nock, a leaf-shaped iron head and three cut goose feathers.
func _arrow(st: SurfaceTool) -> void:
	var tri := func(c: Color, a: Vector3, b: Vector3, d: Vector3) -> void:
		var n := (d - a).cross(b - a).normalized()
		for v: Vector3 in [a, b, d]: st.set_color(c); st.set_normal(n); st.add_vertex(v)
	var wood := Color(0.42, 0.29, 0.17); var iron := Color(0.38, 0.40, 0.43); var bind := Color(0.36, 0.10, 0.07)
	for i in 6:
		var a := i * TAU / 6.0; var b := (i + 1) * TAU / 6.0; var A := Vector3(cos(a), sin(a), 0); var B := Vector3(cos(b), sin(b), 0)
		for s: Array in [[-0.40, -0.10, 0.0065, 0.0065, wood], [-0.10, -0.085, 0.0085, 0.0085, bind], [-0.085, 0.0, 0.006, 0.005, wood], [-0.425, -0.385, 0.0065, 0.0095, iron]]:
			var q := [A * s[2] + Vector3(0, 0, s[0]), B * s[2] + Vector3(0, 0, s[0]), A * s[3] + Vector3(0, 0, s[1]), B * s[3] + Vector3(0, 0, s[1])]
			tri.call(s[4], q[0], q[1], q[2]); tri.call(s[4], q[1], q[3], q[2])
	var tip := Vector3(0, 0, -0.50); var root := Vector3(0, 0, -0.405) # four facets each side of a raised spine
	for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]:
		var edge := Vector3(x * 0.021, 0, -0.432); var spine := Vector3(0, y * 0.0075, -0.440); var c := iron.lightened(0.14) if x * y > 0 else iron.darkened(0.18)
		tri.call(c, tip, edge, spine); tri.call(c, spine, edge, root)
	for i in 3: # feathers: low at the front, high at the back, with a slanted cut and a darker outer edge
		var a := i * TAU / 3.0 + PI / 2.0; var o := Vector3(cos(a), sin(a), 0); var c := Color(0.62, 0.57, 0.49) if i > 0 else Color(0.40, 0.32, 0.25)
		var r := [o * 0.005 + Vector3(0, 0, -0.085), o * 0.005 + Vector3(0, 0, -0.012), o * 0.017 + Vector3(0, 0, -0.045), o * 0.015 + Vector3(0, 0, -0.010), o * 0.027 + Vector3(0, 0, -0.022), o * 0.026 + Vector3(0, 0, 0.004)]
		tri.call(c, r[0], r[1], r[2]); tri.call(c, r[1], r[3], r[2]); tri.call(c.darkened(0.30), r[2], r[3], r[4]); tri.call(c.darkened(0.30), r[3], r[5], r[4])
var mt := ShaderMaterial.new(); var mt_add := ShaderMaterial.new(); var quad := QuadMesh.new(); var mt_line := ShaderMaterial.new(); var lit := MultiMesh.new(); var buf_lit := PackedFloat32Array() ## dust covers, light adds: drawn apart
func bend(on: bool) -> void: quad.subdivide_width = 5 if on else 0; quad.subdivide_depth = 5 if on else 0 ## on ground with heights a flat picture has to fold
func calm(on: bool) -> void:
	hush = 0.4 if on else 1.0
	for m: ShaderMaterial in [mt, mt_add, mt_line]: m.set_shader_parameter("calm", 1.0 if on else 0.0)
## Dust is the dearest thing to draw, many soft layers over one another: a phone that has had to give up pixels gets less of it, and there is an end to how much hangs in the air. Men, blows and fire are never thinned.
var wind := 0.0 ## how hard it blows to the right: flames lean, smoke and embers are carried off (PG-REQ-317)
var airy := 1.0 ## the part of the dust that is let through
static func dust_for(share: float, hanging: int) -> float: return (1.0 if share > 0.93 else (0.6 if share > 0.75 else 0.35)) * clampf((280.0 - hanging) / 100.0, 0.0, 1.0)
func add(p: Vector3, v: Vector3, life: float, s0: float, s1: float, c: Color, shape := 0.0, addv := 0.0, grav := 0.0, flat := false) -> void:
	if shape == SMOKE and airy < 1.0 and rng.randf() > airy: return
	if P.size() < N: P.append([p, v, 0.0, life, s0, s1, c, shape, addv, grav, flat, rng.randf() * TAU, 1.0, 0.0])
## A picture of the sheet standing on the ground at p, `tall` high. Light adds up; the rest covers.
func stand(p: Vector3, life: float, wide: float, tall: float, c: Color, shape: float, addv := 0.2) -> void:
	add(p, Vector3.ZERO, life, tall, tall, c, shape, addv)
	if not P.is_empty(): P[-1][12] = wide / tall; P[-1][13] = 1.0
## A picture lying on the ground; turn < 0 leaves it at any angle.
func lay(p: Vector3, life: float, s0: float, s1: float, c: Color, shape: float, addv := 0.0, turn := -1.0) -> void:
	add(Vector3(p.x, 0.035, p.z), Vector3.ZERO, life, s0, s1, c, shape, addv, 0.0, true)
	if turn >= 0.0 and not P.is_empty(): P[-1][11] = turn
## Real light from an effect: it falls on the ground, the walls and the men near by. beat = how much it flickers.
var settled := PackedByteArray(); var lamps: Array = []; var lamps_on := -1; var hush := 1.0
func lamp(p: Vector3, c: Color, reach: float, power: float, life: float, beat := 0.0) -> void:
	if lamps.size() < 40: lamps.append([Land.on(p), c, reach, power * 0.5, 0.0, life, beat, rng.randf() * 9.0])
var hearths: Array = [] ## fires that burn on: [where, colour, reach, power], the nearest first
func shine(mats: Array, most := 8) -> void: # the eight strongest, handed to every material that can take light
	var now: Array = []
	for z: Array in lamps: var u: float = z[4] / z[5]; now.append([z[3] * minf(1.0, z[4] * 30.0 + 0.4) * (1.0 - u) * (1.0 - z[6] * (0.5 + 0.5 * sin(clock * 31.0 + z[7]) * sin(clock * 19.0 + z[7] * 2.0))) * hush, z])
	for z: Array in hearths: now.append([z[3], [z[0], z[1], z[2]]])
	now.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); var n := mini(most, now.size())
	if n == 0 and lamps_on == 0: return
	var at := PackedVector4Array(); var col := PackedVector4Array(); at.resize(8); col.resize(8); lamps_on = n
	for i in n: var z: Array = now[i][1]; var c: Color = z[1]; var k: float = now[i][0]; at[i] = Vector4(z[0].x, z[0].y, z[0].z, z[2]); col[i] = Vector4(c.r * k, c.g * k, c.b * k, 0.0)
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("lamps", n)
		if n > 0: m.set_shader_parameter("lamp_at", at); m.set_shader_parameter("lamp_col", col)
var falls: Array = [] ## arrows of a storm on their way down: [where it strikes, which way it flies, its clock, how long it falls]
var spikes: Array = []; var ice := MultiMesh.new(); var funnels: Array = []; var iced := {}
func _solids() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1) # a six-sided crystal with an off-centre point
	for i in 6:
		var a := i * TAU / 6.0; var b := (i + 1) * TAU / 6.0; var A := Vector3(cos(a), 0, sin(a)) * 0.13; var B := Vector3(cos(b), 0, sin(b)) * 0.13; var up := Vector3(0, 0.70, 0); var t := Vector3(0.03, 1.0, 0.02)
		for v: Vector3 in [A, A * 0.80 + up, B, B, A * 0.80 + up, B * 0.80 + up, A * 0.80 + up, t, B * 0.80 + up]: st.add_vertex(v)
	st.generate_normals(); ice.transform_format = MultiMesh.TRANSFORM_3D; ice.use_custom_data = true; ice.mesh = st.commit(); ice.instance_count = 160; ice.visible_instance_count = 0; ice.custom_aabb = AABB(Vector3(-8, -2, -31), Vector3(16, 9, 41)); var m := ShaderMaterial.new(); m.shader = load("res://shaders/crystal.gdshader"); var n := MultiMeshInstance3D.new(); n.multimesh = ice; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 12: for x in 28: for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: var u := (x + q.x) / 28.0; var h := (y + q.y) / 12.0; st.set_uv(Vector2(u, h)); st.add_vertex(Vector3(u * TAU, h, 0))
	var fm := st.commit()
	for i in 6: var f := MeshInstance3D.new(); f.mesh = fm; f.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4)); var w := ShaderMaterial.new(); w.shader = load("res://shaders/twister.gdshader"); w.set_shader_parameter("layer", float(i % 2)); f.material_override = w; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.visible = false; add_child(f); funnels.append(f)
func freeze(p: Vector3, n: int, s: float) -> void:
	for i in n:
		if spikes.size() >= 160: return
		var a := i * TAU / n + rng.randf() * 0.7; var o := Vector3(cos(a), 0, sin(a)); var b := Basis(o.cross(Vector3.UP).normalized(), -rng.randf_range(0.25, 0.65)).rotated(Vector3.UP, 0.0) * Basis(Vector3.UP, rng.randf() * TAU); var k := s * rng.randf_range(0.55, 1.1); spikes.append([Transform3D(b.scaled(Vector3.ONE * k), Vector3(p.x, -0.03 + Land.up(p.x, p.z), p.z) + o * s * rng.randf_range(0.20, 0.42)), 0.0, rng.randf_range(1.0, 1.5)])
## Broken stone: solid pieces that tumble, bounce once or twice and lie still before they go.
var shards: Array = []; var rubble := MultiMesh.new(); var planks := MultiMesh.new()
func shatter(p: Vector3, n: int) -> void:
	for i in n:
		if shards.size() >= 96: return
		var a := rng.randf() * TAU; var far := rng.randf_range(0.8, 2.8); shards.append([p + Vector3(cos(a), 0.6, sin(a)) * 0.18, Vector3(cos(a) * far, rng.randf_range(1.8, 4.6), sin(a) * far), Vector3(rng.randfn(), rng.randfn(), rng.randfn() + 0.01).normalized(), rng.randf_range(6.0, 15.0), 0.0, rng.randf_range(1.5, 2.3), rng.randf_range(0.045, 0.125), rng.randf() * TAU])
## The enemy commander shows himself, or loses his temper: the ground gives under him, a red wave, embers.
func rage(p: Vector3) -> void:
	lamp(p + Vector3(0, 0.9, 0), Color(1.0, 0.20, 0.06), 3.6, 3.4, 1.8); lay(p, 3.2, 1.6, 2.3, Color(1, 1, 1, 0.9), CRACK); lay(p, 0.9, 0.8, 4.4, Color(0.95, 0.16, 0.04, 1.0), SHOCK, 0.2); dust(p, 14, 1.8)
	for i in 26: var a := rng.randf() * TAU; add(p + Vector3(cos(a) * 0.5, 0.2, sin(a) * 0.5), Vector3(cos(a) * 0.9, rng.randf_range(0.8, 2.6), sin(a) * 0.9), rng.randf_range(0.7, 1.6), 0.11, 0.03, Color(1.0, 0.42, 0.12, 1.0), MOTE, 1.0, 0.4)
## A gate bursts: planks and splinters thrown at the attackers, a rolling cloud out of the arch, light from the yard behind.
func breach(p: Vector3) -> void:
	for i in 28:
		if shards.size() >= 96: break
		var a := rng.randf_range(-1.1, 1.1); var far := rng.randf_range(1.2, 4.4); shards.append([p + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.2, 1.1), -0.15), Vector3(sin(a) * far, rng.randf_range(1.6, 5.2), -cos(a) * far), Vector3(rng.randfn(), rng.randfn(), rng.randfn() + 0.01).normalized(), rng.randf_range(5.0, 14.0), 0.0, rng.randf_range(2.8, 4.0), rng.randf_range(0.045, 0.095), rng.randf() * TAU, true])
	lamp(p + Vector3(0, 0.6, -0.7), Color(1.0, 0.62, 0.28), 4.5, 3.4, 1.1); lay(p + Vector3(0, 0, -0.9), 3.4, 1.8, 2.4, Color(1, 1, 1, 0.9), CRACK); add(p + Vector3(0, 0.05, -0.8), Vector3.ZERO, 0.55, 0.6, 4.2, Color(0.95, 0.80, 0.55, 0.9), SHOCK, 0.2, 0.0, true)
	for i in 16: var a := rng.randf_range(-1.35, 1.35); add(p + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.1, 0.8), -0.3), Vector3(sin(a) * 2.6, rng.randf_range(0.2, 1.3), -cos(a) * rng.randf_range(1.0, 3.2)), rng.randf_range(0.9, 1.7), 0.7, 2.3, Color(0.78, 0.64, 0.49, 0.55), SMOKE)
	for i in 14: add(p + Vector3(rng.randf_range(-0.6, 0.6), 0.6, -0.3), Vector3(rng.randfn(0, 1.8), rng.randf_range(0.8, 3.4), -rng.randf_range(0.6, 3.0)), rng.randf_range(0.5, 1.1), 0.12, 0.03, Color(1.0, 0.62, 0.24, 1.0), MOTE, 1.0, 5.0)
	chips(p, 26, 1.5)
func planks_fly(p: Vector3, n: int) -> void: # stakes burst: a smaller breach, towards the gate
	var had := shards.size(); breach(p); shards.resize(mini(shards.size(), had + n))
	for i in range(had, shards.size()): shards[i][1] *= Vector3(0.5, 0.55, -0.45)
func _tumble(dt: float) -> void:
	var w := 0; var wood := 0
	for z: Array in shards:
		z[4] += dt
		if z[4] >= z[5]: continue
		z[1].y -= 11.0 * dt; z[0] += z[1] * dt; z[7] += z[3] * dt
		if z[0].y < z[6] * 0.45: # what it keeps after a bounce
			z[0].y = z[6] * 0.45; z[1] = Vector3(z[1].x * 0.45, absf(z[1].y) * 0.30, z[1].z * 0.45) if absf(z[1].y) > 0.5 else Vector3.ZERO; z[3] *= 0.4 if z[1] != Vector3.ZERO else 0.0
		var k: float = z[6] * clampf((z[5] - z[4]) * 4.0, 0.0, 1.0); shards[w] = z; w += 1
		if z.size() > 8: planks.set_instance_transform(wood, Transform3D(Basis(z[2], z[7]) * Basis.from_scale(Vector3(k * 0.62, k * 0.55, k * 6.0)), Land.on(z[0]))); wood += 1
		else: rubble.set_instance_transform(w - 1 - wood, Transform3D(Basis(z[2], z[7]).scaled(Vector3(k, k * 0.8, k * 1.15)), Land.on(z[0])))
	shards.resize(w); rubble.visible_instance_count = w - wood; planks.visible_instance_count = wood
func _rock() -> void: # a block with its corners knocked off
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var v: Array[Vector3] = [Vector3(1, 0.1, 0.1), Vector3(-0.9, 0.2, -0.1), Vector3(0.1, 0.95, -0.1), Vector3(-0.1, -0.8, 0.2), Vector3(0.2, 0.1, 1.05), Vector3(-0.2, -0.1, -0.9)]
	for f: Array in [[0, 2, 4], [2, 1, 4], [1, 3, 4], [3, 0, 4], [2, 0, 5], [1, 2, 5], [3, 1, 5], [0, 3, 5]]:
		var a := v[f[0]]; var b := v[f[1]]; var c := v[f[2]]; var m := (a + b + c) * 0.42 # each side bulges to a blunt point
		for q: Vector3 in [a, m, b, b, m, c, c, m, a]: st.add_vertex(q)
	st.generate_normals(); rubble.transform_format = MultiMesh.TRANSFORM_3D; rubble.mesh = st.commit(); rubble.instance_count = 96; rubble.visible_instance_count = 0; rubble.custom_aabb = AABB(Vector3(-24, -2, -44), Vector3(48, 12, 56))
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.23, 0.19, 0.165); mat.roughness = 0.95; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; var n := MultiMeshInstance3D.new(); n.multimesh = rubble; n.material_override = mat; add_child(n)
	var board := BoxMesh.new(); board.size = Vector3.ONE; planks.transform_format = MultiMesh.TRANSFORM_3D; planks.mesh = board; planks.instance_count = 96; planks.visible_instance_count = 0; planks.custom_aabb = rubble.custom_aabb
	var bark := StandardMaterial3D.new(); bark.albedo_texture = load("res://assets/env/dead_tree_trunk_diff.jpg"); bark.albedo_color = Color(0.58, 0.36, 0.21); bark.roughness = 0.95; var bn := MultiMeshInstance3D.new(); bn.multimesh = planks; bn.material_override = bark; add_child(bn)
## A ring of smoke thrown outwards along the ground: what every heavy magic leaves where it strikes.
func billow(p: Vector3, n: int, out: float, s: float, c: Color, rise := 0.35) -> void:
	for i in n:
		var a := (i + rng.randf()) * TAU / n
		add(p + Vector3(cos(a) * 0.22, 0.16 + 0.22 * maxf(0.0, s - 1.0), sin(a) * 0.22), Vector3(cos(a) * out, rise * rng.randf_range(0.7, 1.4), sin(a) * out), rng.randf_range(0.7, 1.15), 0.38 * s, 1.25 * s, c, SMOKE)
func dust(p: Vector3, n: int, s := 1.0) -> void:
	for i in n: var a := rng.randf() * TAU; add(p + Vector3(cos(a), 0.15, sin(a)) * 0.10 * s, Vector3(cos(a) * 0.5, 0.25 + rng.randf() * 0.3, sin(a) * 0.5) * s, 0.6 + rng.randf() * 0.5, 0.28 * s, 0.80 * s, Color(0.74, 0.64, 0.50, 0.42), SMOKE)
func spark(p: Vector3, dir: Vector3, n: int, c: Color) -> void:
	add(p, Vector3.ZERO, 0.12, 0.60, 0.30, Color(c, 0.95), FLARE, 1.0)
	for i in n: add(p, dir * rng.randf_range(0.6, 2.2) + Vector3(rng.randfn(0, 0.8), rng.randf_range(0.4, 1.9), rng.randfn(0, 0.8)), 0.16 + rng.randf() * 0.16, 0.075, 0.02, Color(c, 1.0), 1.0, 1.0, 6.0)
const EL := [Color(0.08, 0.50, 1.0), Color(1.0, 0.62, 0.06), Color(1.0, 0.24, 0.03), Color(0.48, 0.12, 1.0)]
var segs: Array = []                         # short bright lines: [a, b, width, colour, age, life]
func seg(a: Vector3, b: Vector3, w: float, c: Color, life: float, shape := 3.0) -> void:
	if segs.size() < 310: segs.append([Land.on(a), Land.on(b), w, c, 0.0, life, shape])
## A leaping arc: a thin white thread bent at every scale, a soft blue light round it, and forks that die in the air.
func lightning(a: Vector3, b: Vector3) -> void:
	var line: Array[Vector3] = [a, b]; var far := a.distance_to(b); var wild := 0.17 * far; var blue := Color(0.22, 0.42, 1.0, 1.0)
	for halve in 4:
		var next: Array[Vector3] = [line[0]]
		for i in line.size() - 1: next.append((line[i] + line[i + 1]) * 0.5 + Vector3(rng.randfn(0, wild), rng.randfn(0, wild * 0.8), rng.randfn(0, wild))); next.append(line[i + 1])
		line = next; wild *= 0.52
	for i in line.size() - 1: seg(line[i], line[i + 1], 0.30, blue, 0.24, 4.0)
	for fork in 3:
		var p := line[rng.randi_range(2, line.size() - 4)]; var way := (b - a) * 0.16 + Vector3(rng.randfn(0, 0.22), rng.randf_range(-0.10, 0.30), rng.randfn(0, 0.22))
		for i in 4: var q := p + way * 0.5 + Vector3(rng.randfn(0, 0.05), rng.randfn(0, 0.05), rng.randfn(0, 0.05)); seg(p, q, 0.20 - 0.04 * i, blue, 0.17, 4.0); p = q
## The path of a lance: a straight pale line through the man it strikes, thickest at the point.
func thrust(p: Vector3, dir: Vector3) -> void:
	if segs.size() > 200: return
	p += (cam.global_position - p).normalized() * 0.7; var w := Vector3(dir.x, 0.0, dir.z).normalized(); if w == Vector3.ZERO: return
	for i in 4: seg(p + w * (-0.75 + 0.28 * i), p + w * (-0.47 + 0.28 * i), 0.05 + 0.035 * i, Color(1.0, 0.86, 0.62, 0.16 + 0.2 * i), 0.12 + 0.02 * i, 4.0)
## The path of a blade: a pale crescent drawn across the man it strikes, k = size of the weapon.
func swing(p: Vector3, dir: Vector3, k: float) -> void:
	if segs.size() > 200: return
	var over := Vector3(-dir.z, 0.0, dir.x) * (1.0 if rng.randf() < 0.5 else -1.0); var tilt := rng.randf_range(0.10, 0.42); var last := Vector3.ZERO; p += (cam.global_position - p).normalized() * 0.7 * k # in front of the bodies: a blade is seen, not hidden by the man it strikes
	for i in 6:
		var a := lerpf(-1.15, 1.15, i / 5.0); var q := p + (over * sin(a) * 0.46 + dir * (cos(a) * 0.30 - 0.34) + Vector3(0, -sin(a) * tilt, 0)) * k
		if i > 0: seg(last, q, (0.06 + 0.045 * i) * k, Color(1.0, 0.74, 0.44, 0.20 + 0.16 * i), 0.13 + 0.018 * i, 4.0)
		last = q
## Iron on iron: hot splinters that fly off as short bright lines.
func splinters(p: Vector3, dir: Vector3, n: int) -> void:
	if segs.size() > 220: return
	p += (cam.global_position - p).normalized() * 0.5
	for i in n: var v := (dir * rng.randf_range(0.3, 1.0) + Vector3(rng.randfn(0, 0.55), rng.randf_range(0.1, 1.0), rng.randfn(0, 0.55))).normalized(); var far := pow(rng.randf(), 2.0) * 0.42 + 0.10; seg(p + v * far * 0.45, p + v * far, 0.055, Color(1.0, rng.randf_range(0.55, 0.85), 0.30, 1.0), rng.randf_range(0.08, 0.20))
## The feats of the commanders in the story: each one has a shape of its own, so that a glance tells which it was.
func late(secs: float) -> void: if not P.is_empty(): P[-1][2] = -secs ## the last piece waits its turn
func feat(type: String, a: Vector3, b: Vector3) -> void:
	var way := Vector3(b.x - a.x, 0.0, b.z - a.z); var far := way.length(); way = way / far if far > 0.05 else Vector3(0, 0, -1); var side := Vector3(-way.z, 0.0, way.x)
	match type:
		"dash": # a lance of light along the whole charge, torn earth under it, and a burst where it ends
			var c := Color(1.0, 0.72, 0.30); lamp(a.lerp(b, 0.6) + Vector3(0, 0.8, 0), c, 5.0, 4.4, 0.5)
			for i in 13:
				var o := side * rng.randf_range(-0.62, 0.62) + Vector3(0, rng.randf_range(0.15, 0.95), 0); var from := rng.randf_range(0.0, 0.45); var to := rng.randf_range(0.75, 1.12)
				for k in 4: seg(a + o * (1.0 - 0.7 * k / 4.0) + way * far * lerpf(from, to, k / 4.0), a + o * (1.0 - 0.7 * (k + 1) / 4.0) + way * far * lerpf(from, to, (k + 1) / 4.0), 0.09 + 0.05 * k, Color(1.0, 0.86 - 0.02 * i, 0.50, 0.40 + 0.18 * k), 0.38 + 0.06 * k + rng.randf() * 0.14, 4.0)
			for k in 9: var q := a.lerp(b, k / 8.0); lay(q, 0.65 + 0.03 * k, 1.7, 0.9, Color(c, 0.90), GLOW, 1.0); add(q + Vector3(0, 0.2, 0) + side * rng.randf_range(-0.3, 0.3), side * rng.randf_range(-0.9, 0.9) + Vector3(0, 0.4, 0), rng.randf_range(0.7, 1.1), 0.5, 1.5, Color(0.74, 0.62, 0.46, 0.55), SMOKE)
			add(b + Vector3(0, 0.6, 0), Vector3.ZERO, 0.28, 3.2, 1.0, Color(1.0, 0.86, 0.56, 1.0), FLARE, 1.0); late(0.12); lay(b, 0.55, 0.8, 4.2, Color(1.0, 0.80, 0.46, 1.0), SHOCK, 0.4); late(0.12); lay(b, 3.6, 1.7, 2.1, Color(1, 1, 1, 0.9), CRACK); late(0.12); shatter(b, 5)
			for i in 26: var z := way.rotated(Vector3.UP, rng.randfn(0, 0.6)) * rng.randf_range(1.2, 4.6); add(b + Vector3(0, 0.4, 0), z + Vector3(0, rng.randf_range(0.6, 3.0), 0), rng.randf_range(0.4, 0.9), 0.15, 0.03, Color(1.0, 0.74, 0.34, 1.0), MOTE, 1.0, 6.0); late(0.10)
		"leap": # gone with the wind: a whirl where the archer stood, pale ribbons after
			var c := Color(0.62, 0.92, 0.88); lay(a, 0.7, 1.0, 3.6, Color(c, 0.95), WHIRL, 0.5); lay(a, 0.5, 0.8, 4.0, Color(c, 0.9), SHOCK, 0.4); lamp(a + Vector3(0, 0.8, 0), c, 3.6, 2.6, 0.5)
			for i in 8:
				var o := side * rng.randf_range(-0.45, 0.45); var h := rng.randf_range(0.3, 0.8); var last := a + o + Vector3(0, h, 0)
				for k in 5: var u := (k + 1) / 5.0; var q := a.lerp(b, u) + o * (1.0 - u) + Vector3(0, h + sin(u * PI) * 0.7, 0); seg(last, q, 0.06 + 0.02 * k, Color(0.80, 1.0, 0.96, 0.35 + 0.12 * k), 0.30 + 0.05 * k, 4.0); last = q
			billow(a, 9, 2.4, 1.1, Color(0.80, 0.84, 0.78, 0.55), 0.5); dust(b, 8, 1.3)
			for i in 16: var u := rng.randf(); add(a.lerp(b, u) + Vector3(0, 0.4 + sin(u * PI) * 0.7, 0), Vector3(rng.randfn(0, 0.5), rng.randf_range(0.1, 0.8), rng.randfn(0, 0.5)), rng.randf_range(0.5, 1.0), 0.13, 0.03, Color(0.80, 1.0, 0.94, 1.0), MOTE, 1.0, 1.0)
		"heal": # the drum: three beats run out over the grass, and green-gold light climbs round everyone inside
			var c := Color(0.58, 1.0, 0.46); lamp(a + Vector3(0, 1.2, 0), c, 6.5, 3.6, 1.1, 0.2); lay(a, 1.4, 2.0, 5.2, Color(c, 0.95), SIGN, 0.3)
			for i in 3: lay(a, 0.7, 0.6, 6.2, Color(0.80, 1.0, 0.56, 0.95 - 0.2 * i), SHOCK, 0.4); late(0.22 * i)
			for i in 8: var g := i * TAU / 8.0; stand(a + Vector3(cos(g) * 1.9, 0, sin(g) * 1.6), rng.randf_range(0.8, 1.2), 0.7, rng.randf_range(2.0, 3.2), Color(0.66, 1.0, 0.44, 0.60), SHAFT); late(rng.randf() * 0.2)
			for i in 40: var g := rng.randf() * TAU; var q := sqrt(rng.randf()) * 2.4; add(a + Vector3(cos(g) * q, 0.1, sin(g) * q), Vector3(0, rng.randf_range(0.8, 2.2), 0), rng.randf_range(0.8, 1.5), 0.17, 0.04, Color(0.80, 1.0, 0.50, 1.0), MOTE, 1.0); late(rng.randf() * 0.35)
		"call": # the horn: a pillar of light on each side of him, and the reserve comes out of the dust
			var c := Color(1.0, 0.80, 0.40); lamp(a + Vector3(0, 1.4, 0), c, 7.0, 4.4, 1.2, 0.1); lay(a, 1.5, 1.8, 5.0, Color(c, 0.95), SIGN, 0.3); lay(a, 0.8, 0.8, 6.0, Color(c, 0.95), SHOCK, 0.4)
			for i: float in [-1.0, 1.0]: var q := a + side * i + way * 0.9; stand(q, 1.3, 1.3, 5.4, Color(c, 0.95), SHAFT); stand(q, 0.7, 0.5, 5.8, Color(1.0, 0.96, 0.84, 0.8), SHAFT); billow(q, 9, 1.9, 1.2, Color(0.78, 0.67, 0.50, 0.65), 0.6)
			for i in 34: var g := rng.randf() * TAU; add(a + way * 0.6 + Vector3(cos(g), 0.1, sin(g)) * rng.randf_range(0.4, 1.8), Vector3(0, rng.randf_range(1.0, 3.0), 0), rng.randf_range(0.8, 1.6), 0.16, 0.04, Color(1.0, 0.86, 0.50, 1.0), MOTE, 1.0)
		"shock": # the ground gives a second time, as wide as `far`
			var c := Color(1.0, 0.66, 0.28); lamp(a + Vector3(0, 0.8, 0), c, 5.0, 4.6, 0.5); lay(a, 0.6, 0.8, far * 2.3, Color(c, 1.0), SHOCK, 0.4); lay(a, 0.4, 0.6, far * 1.5, Color(1.0, 0.90, 0.66, 0.9), SHOCK, 0.4); lay(a, 4.0, far * 0.9, far * 1.15, Color(1, 1, 1, 0.95), CRACK); shatter(a, 10); billow(a, 14, far * 1.1, 1.3, Color(0.72, 0.60, 0.44, 0.65), 0.7)
			for i in 26: var g := rng.randf() * TAU; add(a + Vector3(cos(g) * 0.4, 0.2, sin(g) * 0.4), Vector3(cos(g) * far, rng.randf_range(1.0, 3.4), sin(g) * far), rng.randf_range(0.4, 0.9), 0.15, 0.03, Color(1.0, 0.70, 0.30, 1.0), MOTE, 1.0, 7.0)
		"volley": # one draw, a fan of light: it shows the whole breadth that is struck
			var c := Color(1.0, 0.84, 0.50); lamp(a + way + Vector3(0, 0.8, 0), c, 4.6, 3.4, 0.35); add(a + way * 0.5 + Vector3(0, 0.6, 0), Vector3.ZERO, 0.22, 2.2, 0.8, Color(1.0, 0.92, 0.70, 1.0), FLARE, 1.0); lay(a, 0.35, 0.7, 2.6, Color(c, 0.8), SHOCK, 0.4)
			for i in 9:
				var z := way.rotated(Vector3.UP, lerpf(-0.60, 0.60, i / 8.0)); var h := Vector3(0, 0.55, 0); var out := rng.randf_range(3.6, 5.0)
				for k in 4: seg(a + h + z * lerpf(0.5, out, k / 4.0), a + h + z * lerpf(0.5, out, (k + 1) / 4.0), 0.17 - 0.02 * k, Color(1.0, 0.86, 0.52, 0.95 - 0.16 * k), 0.22 + 0.08 * k, 4.0)
				add(a + h + z * 0.6, z * rng.randf_range(4.0, 7.0), rng.randf_range(0.35, 0.6), 0.16, 0.04, Color(1.0, 0.86, 0.50, 1.0), MOTE, 1.0, 1.0)
func wade(p: Vector3, big: bool) -> void: ## one step through water
	var s := 1.5 if big else 1.0; var w := Color(0.80, 0.90, 0.93, 0.8); lay(p, 1.2, 0.30 * s, 1.35 * s, Color(w, 0.56), SHOCK); lay(p, 0.5, 0.35 * s, 0.7 * s, Color(w, 0.40), SMOKE)
	for i in 5 if big else 2: var a := rng.randf() * TAU; add(p + Vector3(0, 0.05, 0), Vector3(cos(a) * rng.randf_range(0.2, 0.7) * s, rng.randf_range(0.7, 1.5) * s, sin(a) * 0.4), rng.randf_range(0.3, 0.5), 0.11 * s, 0.05, w, MOTE, 0.3, 6.0)
func ring(p: Vector3, c: Color, s1: float, life := 0.4) -> void: add(p + Vector3(0, 0.05, 0), Vector3.ZERO, life, 0.3, s1 * 1.15, c, SHOCK, 0.2, 0.0, true)
func chips(p: Vector3, n: int, s := 1.0) -> void: # splinters of a wooden gate, thrown at the attacker
	for i in n: add(p + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.1, 0.7), 0.05), Vector3(rng.randfn(0, 0.9), rng.randf_range(1.0, 2.8), -rng.randf_range(0.4, 1.8)) * s, rng.randf_range(0.4, 0.8), 0.09 * s, 0.05, Color(0.42, 0.27, 0.15, 1.0), 0.0, 0.0, 7.0)
func event(e: Array) -> void:
	var p := Vector3(e[1], 0.0, -float(e[2]))
	match e[0]:
		Sim.Ev.SHOT:
			var el: int = e[4] if e.size() > 4 else -1; add(p + Vector3(0, 0.75, -0.3), Vector3.ZERO, 0.07 if el < 0 else 0.14, 0.20 if el < 0 else 0.45, 0.08, Color(0.8, 0.9, 1.0, 0.45) if el < 0 else Color(EL[el], 0.8), 0.0, 1.0)
		Sim.Ev.ICE: # frost runs over the ground and spikes break out of it
			if float(iced.get(e[3], -9.0)) > clock - 0.45: add(p + Vector3(0, 0.5, 0), Vector3.ZERO, 0.18, 0.8, 0.4, Color(0.55, 0.88, 1.0, 0.9), FLARE, 1.0); return
			lamp(p + Vector3(0, 0.5, 0), Color(0.25, 0.65, 1.0), 2.4, 2.4, 0.8); iced[e[3]] = clock; lay(p, 1.8, 1.4, 2.5, Color(0.80, 0.92, 1.0, 0.62), FROST); freeze(p, 11, 1.0); billow(p, 7, 2.2, 1.0, Color(0.72, 0.88, 1.0, 0.46), 0.25); lay(p, 0.4, 0.4, 2.6, Color(0.55, 0.88, 1.0, 0.7), SHOCK, 0.6)
			for i in 9: add(p + Vector3(0, 0.4, 0), Vector3(rng.randfn(0, 1.1), rng.randf_range(0.9, 2.4), rng.randfn(0, 1.1)), rng.randf_range(0.35, 0.6), 0.16, 0.05, Color(0.75, 0.95, 1.0, 1.0), MOTE, 1.0, 6.0)
		Sim.Ev.ZAP: # the first strike falls from the sky, the rest leap from man to man
			var q := Vector3(e[3], 0.0, -float(e[4])); var mid := q + Vector3(0, 0.55, 0)
			if e[5] == 1:
				for k in 2: stand(q + Vector3(0, -0.12, 0), 0.16 + 0.12 * k, 2.5, 7.5, Color(0.24, 0.42, 1.0, 1.0) if k == 0 else Color(0.62, 0.66, 1.0, 0.75), BOLT + rng.randi() % 4)
				lay(q, 2.4, 1.0, 1.3, Color(1, 1, 1, 0.75), SCORCH); lay(q, 0.32, 0.4, 2.8, Color(0.60, 0.74, 1.0, 0.8), SHOCK, 0.6); billow(q, 6, 2.0, 0.85, Color(0.50, 0.50, 0.58, 0.50))
			else: lightning(p + Vector3(0, 0.55, 0), mid)
			lamp(mid + Vector3(0, 0.5, 0), Color(0.55, 0.70, 1.0), 5.0 if e[5] == 1 else 2.6, 5.0 if e[5] == 1 else 2.6, 0.30, 0.5)
			add(mid, Vector3.ZERO, 0.22, 1.7, 0.7, Color(1.0, 0.93, 0.62, 1.0), FLARE, 1.0)
			for i in 7: add(mid, Vector3(rng.randfn(0, 1.8), rng.randf_range(0.6, 2.8), rng.randfn(0, 1.8)), rng.randf_range(0.2, 0.45), 0.13, 0.04, Color(1.0, 0.92, 0.55, 1.0), MOTE, 1.0, 8.0)
		Sim.Ev.ART: _art(p, e[3], e[4])
		Sim.Ev.FIRE when e[3] == 0: # one burning arrow of a volley: it takes hold, it does not burst
			lamp(p + Vector3(0, 0.4, 0), Color(1.0, 0.45, 0.08), 1.6, 1.4, 0.5, 0.3); stand(p + Vector3(rng.randfn(0, 0.08), 0, rng.randfn(0, 0.08)), rng.randf_range(0.5, 0.8), 0.45, 0.85, Color(1, 1, 1, 0.95), FLAME, 0.0); lay(p, 1.6, 0.45, 0.6, Color(1, 1, 1, 0.6), SCORCH)
			for i in 4: add(p + Vector3(0, 0.3, 0), Vector3(rng.randfn(0, 0.8), rng.randf_range(0.9, 2.2), rng.randfn(0, 0.8)), rng.randf_range(0.35, 0.6), 0.08, 0.02, Color(1.0, 0.55, 0.15, 1.0), MOTE, 1.0, 3.0)
		Sim.Ev.FIRE: # a rolling fireball, scorched ground that burns on
			var k := 1.0 if e[3] == 1 else 1.45; lamp(p + Vector3(0, 0.9, 0), Color(1.0, 0.47, 0.06), 4.0 * k, 4.2, 0.8, 0.25); lamp(p + Vector3(0, 0.4, 0), Color(1.0, 0.42, 0.05), 2.2 * k, 1.6, 1.9, 0.5); stand(p, 1.25, 2.7 * k, 2.7 * k, Color(1, 1, 1, 1), BOOM, 0.0); lay(p, 0.5, 0.5, 3.6 * k, Color(1.0, 0.52, 0.16, 0.8), SHOCK, 0.6)
			for i in 12: # burning gobs are thrown out and drag a tail of fire behind them
				var a := (i + rng.randf()) * TAU / 12.0; var v := Vector3(cos(a) * 4.6, rng.randf_range(2.4, 5.4), sin(a) * 4.6) * k
				for q in 3: add(p + Vector3(0, 0.35, 0) + v * 0.03 * q, v * (1.0 - 0.13 * q), 0.95 - 0.12 * q, 0.62 - 0.12 * q, 0.14, Color(1.0, 0.46 - 0.10 * q, 0.10 - 0.03 * q, 1.0), MOTE, 1.0, 7.0)
			for i in 3: var a := rng.randf() * TAU; stand(p + Vector3(cos(a), 0, sin(a)) * 0.34 * k, rng.randf_range(0.9, 1.5), 0.42, 0.62 * k, Color(1, 1, 1, 0.95), FLAME, 0.0); if not P.is_empty(): P[-1][2] = -0.42 # left burning once the ball has rolled up
			for i in 10: add(p + Vector3(0, 0.3, 0), Vector3(rng.randfn(0, 1.2), rng.randf_range(1.2, 3.2), rng.randfn(0, 1.2)), rng.randf_range(0.5, 0.9), 0.11, 0.03, Color(1.0, 0.55, 0.15, 1.0), MOTE, 1.0, 3.0)
		Sim.Ev.ARCANE: # a sign flares under each man the bolt passes through
			lamp(p + Vector3(0, 0.6, 0), Color(0.50, 0.18, 1.0), 2.6, 2.8, 0.5); lay(p, 0.7, 0.9, 2.3, Color(0.46, 0.10, 1.0, 1.0), SIGN, 0.2); stand(p, 0.45, 1.0, 2.8, Color(0.46, 0.12, 1.0, 0.95), SHAFT); add(p + Vector3(0, 0.55, 0), Vector3.ZERO, 0.24, 1.8, 0.6, Color(0.86, 0.62, 1.0, 1.0), FLARE, 1.0); billow(p, 5, 1.7, 0.85, Color(0.42, 0.24, 0.66, 0.50), 0.7)
			for i in 5: add(p + Vector3(0, 0.55, 0), Vector3(rng.randfn(0, 1.4), rng.randfn(0.8, 0.9), rng.randfn(0, 1.4)), 0.42, 0.15, 0.03, Color(0.80, 0.5, 1.0, 1.0), MOTE, 1.0)
		Sim.Ev.ENCHANT: # the archer takes the element: a turning sign, a shaft of light, rising motes
			var c: Color = EL[e[3]]; lamp(p + Vector3(0, 0.8, 0), c, 4.2, 3.0, 1.1, 0.1); lay(p, 1.3, 1.0, 2.5, c, SIGN, 0.2); stand(p, 1.0, 1.5, 4.2, Color(c, 0.95), SHAFT); stand(p, 0.5, 0.7, 4.6, Color(1, 1, 1, 0.7), SHAFT); ring(p, c, 2.6, 0.55)
			for i in 26: var a := i / 26.0 * TAU; add(p + Vector3(cos(a) * 0.6, 0.05, sin(a) * 0.6), Vector3(-cos(a) * 0.3, rng.randf_range(1.4, 3.6), -sin(a) * 0.3), rng.randf_range(0.6, 1.1), 0.20, 0.04, c, MOTE, 1.0)
			if e[3] == 0: freeze(p, 9, 0.9)
			elif e[3] == 1: stand(p, 0.25, 3.4, 7.5, Color(0.95, 0.60, 0.08, 1.0), BOLT + rng.randi() % 4)
			elif e[3] == 2: for i in 6: var a := i / 6.0 * TAU; stand(p + Vector3(cos(a), 0, sin(a)) * 0.6, 0.9, 0.5, 0.95, Color(1, 1, 1, 1), FLAME, 0.0)
		Sim.Ev.DRUM: # the beat runs up the road and shakes the dust out of it
			for q in 6:
				var o := Vector3(p.x, 0.02, -0.8 - q * 1.7); lay(o, 0.55 + 0.05 * q, 0.9, 2.6, Color(1.0, 0.70, 0.30, 0.42), GLOW, 1.0)
				for i in 5: var a := rng.randf() * TAU; add(o + Vector3(cos(a) * 0.35, 0.08, sin(a) * 0.35), Vector3(cos(a) * 0.9, rng.randf_range(0.5, 1.1), sin(a) * 0.9), rng.randf_range(0.5, 0.9), 0.22, 0.75, Color(0.80, 0.66, 0.50, 0.40), SMOKE)
				add(o + Vector3(rng.randfn(0, 0.3), 0.2, 0), Vector3(0, 1.6, 0), 0.6, 0.12, 0.03, Color(1.0, 0.78, 0.40, 1.0), MOTE, 1.0)
		Sim.Ev.MEND: # warmth rises round a man; no sign, no beam
			lamp(p + Vector3(0, 0.5, 0), Color(0.45, 0.85, 0.30), 1.6, 1.2, 0.9); lay(p, 0.9, 0.7, 1.2, Color(0.40, 0.85, 0.30, 0.55), GLOW, 1.0)
			for i in 7: var a := rng.randf() * TAU; add(p + Vector3(cos(a) * 0.24, rng.randf_range(0.05, 0.5), sin(a) * 0.24), Vector3(-sin(a) * 0.35, rng.randf_range(0.7, 1.6), cos(a) * 0.35), rng.randf_range(0.6, 1.2), 0.13, 0.03, Color(0.78, 1.0, 0.55, 1.0), MOTE, 1.0)
		Sim.Ev.RAIN: # a sheet of arrows, and the ground jumps where they land
			var side := 1.0 if int(e[3]) == 1 else -1.0
			for i in 34: if falls.size() < 150: falls.append([Vector3(p.x + rng.randf_range(-0.62, 0.62), 0.04, -rng.randf_range(0.2, 13.0)), Vector3(rng.randfn(0.0, 0.05), -1.0, -side * rng.randf_range(0.42, 0.58)).normalized(), -rng.randf() * 0.24, rng.randf_range(0.17, 0.24)])
		Sim.Ev.DREAD: # dread: a dark breath out of the ground round every man it holds
			lamp(p + Vector3(0, 0.5, 0), Color(1.0, 0.06, 0.03), 1.8, 1.8, 0.7); lay(p, 0.8, 0.7, 1.5, Color(0.80, 0.05, 0.02, 0.55), GLOW, 1.0)
			for i in 4: var a := rng.randf() * TAU; add(p + Vector3(cos(a) * 0.22, 0.15 + 0.2 * i, sin(a) * 0.22), Vector3(cos(a) * 0.15, 0.7, sin(a) * 0.15), rng.randf_range(0.8, 1.3), 0.45, 1.30, Color(0.17, 0.05, 0.06, 0.68), SMOKE)
		Sim.Ev.SPOIL: # carried off, or lost in the dust
			dust(p, 7, 1.1)
			if e[3] == 1:
				lamp(p + Vector3(0, 0.6, 0), Color(1.0, 0.72, 0.30), 2.2, 2.4, 0.7); lay(p, 0.8, 0.8, 1.9, Color(1.0, 0.70, 0.28, 0.55), GLOW, 1.0)
				for i in 14: var a := rng.randf() * TAU; add(p + Vector3(cos(a) * 0.3, 0.15, sin(a) * 0.3), Vector3(cos(a) * 0.5, rng.randf_range(1.2, 2.6), sin(a) * 0.5), rng.randf_range(0.5, 1.0), 0.15, 0.03, Color(1.0, 0.80, 0.40, 1.0), MOTE, 1.0)
		Sim.Ev.THROW: dust(p, 6, 0.9)
		Sim.Ev.BUILD: dust(p, 10, 1.1); add(p + Vector3(0, 0.05, 0), Vector3.ZERO, 0.34, 0.4, 1.7, Color(0.95, 0.85, 0.62, 0.7), SHOCK, 0.2, 0.0, true)
		Sim.Ev.BREAK:
			splinters(p + Vector3(0, 0.35, -0.1), Vector3(0, 0.4, 1), 7); dust(p, 2, 0.8)
			if e[3] == 1: planks_fly(p, 12); dust(p, 9, 1.4)
		Sim.Ev.KINDLE: # the whole pool goes up at once
			lamp(p + Vector3(0, 0.7, 0), Color(1.0, 0.45, 0.12), 3.6, 4.0, 0.7); ring(p, Color(1.0, 0.55, 0.2, 0.9), 2.2, 0.35)
			for i in 9: var a := i * TAU / 9.0; stand(p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.55), rng.randf_range(0.5, 0.9), 0.9, rng.randf_range(1.2, 1.9), Color(1, 1, 1, 1), FLAME, 0.0)
		Sim.Ev.BOND: # two squads close ranks
			var c: Color = [Color(0.45, 0.78, 1.0, 0.9), Color(1.0, 0.80, 0.40, 0.9), Color(0.82, 0.55, 1.0, 0.9)][0 if e[3] & 1 else (1 if e[3] & 2 else 2)]; ring(p, c, 1.5, 0.4); lamp(p + Vector3(0, 0.6, 0), c, 1.6, 1.6, 0.4)
		Sim.Ev.PROMOTE: # the squad takes up its new arms
			var c: Color = [Color(1.0, 0.45, 0.15, 0.9), Color(0.45, 1.0, 0.65, 0.9), Color(1.0, 0.78, 0.35, 0.9), Color(0.65, 0.82, 1.0, 0.9)][int(e[3]) - 1]; lamp(p + Vector3(0, 0.7, 0), c, 3.0, 2.4, 0.7); ring(p, c, 2.4, 0.5); stand(p, 0.8, 1.4, 3.2, c, SHAFT)
		Sim.Ev.FALLIN: dust(p, 7, 1.2); shatter(p, 4)
		Sim.Ev.BOOM: # a stone lands: no fire, only its weight. Dust leaps up and rolls outwards, broken pieces fly and bounce
			lamp(p + Vector3(0, 0.3, 0), Color(1.0, 0.70, 0.40), 1.8, 1.4, 0.16); lay(p, 3.6, 2.2, 2.4, Color(1, 1, 1, 0.95), CRACK); ring(p, Color(0.90, 0.80, 0.64, 0.24), 3.0, 0.34); shatter(p, 24); lay(p, 0.42, 0.6, 3.4, Color(0.95, 0.86, 0.72, 0.55), SHOCK, 0.3)
			for i in 8: add(p + Vector3(rng.randfn(0, 0.16), 0.20 + 0.18 * i, 0), Vector3(rng.randfn(0, 0.45), 4.4 - 0.40 * i, 0.2), rng.randf_range(0.8, 1.3), 0.70, 2.1, Color(0.74, 0.58, 0.45, 0.72), SMOKE)
			for i in 12: var a := (i + rng.randf()) * TAU / 12.0; add(p + Vector3(cos(a), 0.25, sin(a)) * 0.35, Vector3(cos(a) * 3.6, 0.35, sin(a) * 3.6), rng.randf_range(0.8, 1.3), 0.55, 1.7, Color(0.72, 0.57, 0.44, 0.60), SMOKE)
			for i in 8: var a := rng.randf() * TAU; add(p + Vector3(0, 0.12, 0), Vector3(cos(a) * 2.6, rng.randf_range(0.6, 2.2), sin(a) * 2.6), rng.randf_range(0.14, 0.28), 0.10, 0.03, Color(1.0, 0.72, 0.36, 1.0), MOTE, 1.0, 8.0) # stone on stone strikes sparks
		Sim.Ev.SWEEP:
			var f := float(e[3]); lay(p, 0.34, 2.5, 3.2, Color(0.86, 0.78, 0.70, 0.80), SLASH, 0.2, fposmod(PI * 1.5 + f, TAU)); lay(p, 0.20, 2.6, 3.3, Color(0.92, 0.94, 1.0, 0.45), SLASH, 0.2, fposmod(PI * 1.5 + f, TAU))
			for i in 7: var a := f + deg_to_rad(-55.0 + i * 18.0); var v := Vector3(sin(a), 0, cos(a)); dust(p + v * 1.2, 1, 1.3)
			if p.distance_to(lord_at) < 0.6: # the commander's own blow: the ground splits along the arc and burns for a moment
				var v := Vector3(sin(f), 0, cos(f)); lamp(p + v * 0.9 + Vector3(0, 0.8, 0), Color(1.0, 0.34, 0.10), 3.4, 3.0, 0.5); lay(p + v * 0.9, 2.8, 1.6, 2.1, Color(1, 1, 1, 0.95), CRACK); lay(p + v * 0.5, 0.5, 0.8, 4.2, Color(1.0, 0.30, 0.08, 1.0), SHOCK, 0.2)
				for i in 9: var a := f + deg_to_rad(-56.0 + i * 14.0); var w := Vector3(sin(a), 0, cos(a)); add(p + w * 1.3 + Vector3(0, 0.15, 0), w * 2.4 + Vector3(0, 0.9, 0), rng.randf_range(0.6, 1.0), 0.5, 1.3, Color(0.70, 0.52, 0.40, 0.55), SMOKE); spark(p + w * 1.2 + Vector3(0, 0.3, 0), w + Vector3(0, 0.7, 0), 3, Color(1.0, 0.55, 0.20))
				shatter(p + v * 1.1, 10)
		Sim.Ev.HIT:
			var h := 1.05 if e.size() > 6 and e[6] == Sim.Kind.GIANT else 0.6; var dir := Vector3(e[4], 0.2, -float(e[5])) if e.size() > 5 else Vector3.UP
			if e[3] == -1: dust(p, 2, 0.6)
			else: spark(p + Vector3(0, h, 0) - dir * 0.10, dir, 4 if e[3] != Sim.Kind.LANCER else 8, Color(1.0, 0.62, 0.25))
			if e[3] in BLADES: swing(p + Vector3(0, h, 0), dir, 1.9 if e[3] == Sim.Kind.GIANT or e[3] == Sim.Kind.GENERAL else 1.0)
			if e[3] == Sim.Kind.LANCER: dust(p, 3, 1.1); thrust(p + Vector3(0, h, 0), dir)
		Sim.Ev.STEEL: var dir := Vector3(-float(e[4]), 0.0, float(e[5])); spark(p + Vector3(0, 0.55, 0) + dir * 0.22, dir, 4, Color(1.0, 0.86, 0.5)); splinters(p + Vector3(0, 0.55, 0) + dir * 0.24, dir, 6)
		Sim.Ev.PLUNGE: # a body strikes the river: a white column, drops thrown up, rings that widen
			var f := CrowdR3.below(get_viewport().get_camera_3d().global_position, Vector3(p.x, -1.55, p.z)); var q := Vector3(f.x, 0.04, f.z); var w := Color(0.86, 0.94, 0.96, 0.9)
			if absf(clock - wave) > 0.25: wave = clock; lay(q, 1.4, 0.4, 2.0, Color(w, 0.30), SHOCK) # men who fall together share one ring
			for i in 3: lay(q + Vector3(rng.randfn(0, 0.18), 0, rng.randfn(0, 0.18)), rng.randf_range(0.8, 1.4), 0.4, 1.0, Color(w, 0.42), SMOKE)
			for i in 6: add(q + Vector3(rng.randfn(0, 0.10), 0.1, 0.0), Vector3(rng.randfn(0, 0.25), rng.randf_range(1.2, 2.4), 0.0), rng.randf_range(0.45, 0.75), 0.30, 0.75, Color(w, 0.62), SMOKE, 0.0, 4.5)
			for i in 20: var a := rng.randf() * TAU; add(q, Vector3(cos(a) * rng.randf_range(0.3, 1.3), rng.randf_range(1.6, 3.6), sin(a) * 0.7), rng.randf_range(0.5, 0.95), 0.10, 0.05, w, MOTE, 0.3, 6.5)
		Sim.Ev.DEATH: dust(p, 4 if e[3] != Sim.Kind.GIANT else 10, 1.0 if e[3] != Sim.Kind.GIANT else 1.8)
		Sim.Ev.SLAM: dust(p, 8, 1.7); lay(p, 2.6, 1.5, 1.7, Color(1, 1, 1, 0.9), CRACK); add(p + Vector3(0, 0.05, 0), Vector3.ZERO, 0.38, 0.4, 2.1, Color(0.85, 0.74, 0.58, 0.26), SHOCK, 0.0, 0.0, true); for i in 9: var a := i * TAU / 9.0 + rng.randf() * 0.5; add(p + Vector3(cos(a), 0.15, sin(a)) * 0.4, Vector3(cos(a) * 2.0, 0.25, sin(a) * 2.0), rng.randf_range(0.5, 0.9), 0.30, 0.95, Color(0.78, 0.63, 0.48, 0.42), SMOKE)
		Sim.Ev.MERGE: lamp(p + Vector3(0, 0.7, 0), Color(0.45, 0.65, 1.0), 2.8, 1.8, 0.6); stand(p, 0.7, 1.3, 3.0, Color(0.12, 0.42, 1.0, 0.85), SHAFT); lay(p, 0.8, 0.9, 1.9, Color(0.95, 0.56, 0.06, 1.0), SIGN, 0.2); add(p + Vector3(0, 0.05, 0), Vector3.ZERO, 0.50, 0.5, 1.9, Color(0.40, 0.75, 1.0, 0.9), SHOCK, 0.2, 0.0, true); dust(p, 9, 1.0)
		Sim.Ev.DROP: add(p + Vector3(0, 0.05, 0), Vector3.ZERO, 0.32, 0.4, 1.5, Color(0.75, 0.88, 1.0, 0.7), SHOCK, 0.2, 0.0, true); dust(p, 8, 0.9)
		Sim.Ev.CHARGE:
			for q in 3: dust(p + Vector3((q - 1) * 0.5, 0, 0.2), 7, 1.2)
			add(p + Vector3(0, 0.05, 0), Vector3.ZERO, 0.4, 0.6, 2.4, Color(0.45, 0.72, 1.0, 0.9), SHOCK, 0.2, 0.0, true)
		Sim.Ev.GATE: spark(p + Vector3(0, 0.5, 0), Vector3.UP, 14, Color(1.0, 0.3, 0.2))
## The arts of war (PG-REQ-203), each as wide as the ground it takes.
func _art(p: Vector3, what: String, left: int) -> void:
	match what:
		"tower": # shafts of ice out of the sky, and the grass goes white
			lamp(p + Vector3(0, 1.2, 0), Color(0.35, 0.70, 1.0), 4.6, 3.4, 0.5); if left == 3: lay(p, 4.2, 2.6, 4.4, Color(0.82, 0.93, 1.0, 0.85), FROST); ring(p, Color(0.60, 0.88, 1.0, 0.9), 4.0, 0.6)
			for i in 16: var q := p + Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)) * 1.35; var up := rng.randf_range(0.1, 2.6); var lean := Vector3(0.16, 1.0, 0.12); seg(q + lean * (up + 1.5), q + lean * up, 0.075, Color(0.70, 0.92, 1.0, 1.0), rng.randf_range(0.12, 0.30)); if i % 4 == 0: freeze(q, 4, rng.randf_range(0.6, 1.1)); add(q + Vector3(0, 0.2, 0), Vector3(0, 0.5, 0), 0.9, 0.4, 1.3, Color(0.82, 0.94, 1.0, 0.45), SMOKE)
			for i in 12: add(p + Vector3(rng.randfn(0, 0.8), 0.3, rng.randfn(0, 0.8)), Vector3(rng.randfn(0, 0.8), rng.randf_range(0.8, 2.2), rng.randfn(0, 0.8)), rng.randf_range(0.5, 0.9), 0.15, 0.04, Color(0.78, 0.95, 1.0, 1.0), MOTE, 1.0, 5.0)
		"foundry": # one great ball of fire and a crown of lesser ones; what was thrown up comes down burning
			for b: Array in [[0.0, 0.0, 3.6, 1.0, 1.1], [-0.85, 0.45, 2.3, 0.82, 0.8], [0.80, 0.30, 2.6, 0.70, 0.95], [0.10, 0.95, 1.9, 0.90, 0.7], [-0.35, -0.75, 2.8, 0.60, 1.3]]: stand(p + Vector3(b[0], 0, b[1]), b[4], b[2], b[2], Color(b[3], b[3] * 0.94, b[3] * 0.88, 1), BOOM, 0.0)
			lamp(p + Vector3(0, 1.4, 0), Color(1.0, 0.50, 0.12), 7.0, 6.0, 0.7, 0.3); ring(p, Color(1.0, 0.72, 0.40, 0.9), 5.2, 0.45); lay(p, 5.0, 2.8, 3.1, Color(1, 1, 1, 0.8), SCORCH); shatter(p, 14)
			for i in 7: var a := i * TAU / 7.0 + rng.randf() * 0.6; var q := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.7, 1.25); stand(q, rng.randf_range(1.2, 2.4), 0.8, rng.randf_range(1.0, 1.7), Color(1, 1, 1, 1), FLAME, 0.0); if not P.is_empty(): P[-1][2] = -rng.randf_range(0.1, 0.4)
			for i in 34: var a := rng.randf() * TAU; var v := rng.randf_range(1.2, 4.4); add(p + Vector3(0, 0.4, 0), Vector3(cos(a) * v, rng.randf_range(2.2, 5.6), sin(a) * v), rng.randf_range(0.7, 1.3), 0.15, 0.04, Color(1.0, 0.58, 0.18, 1.0), MOTE, 1.0, 7.0)
			for i in 6: add(p + Vector3(rng.randfn(0, 0.5), 1.0, rng.randfn(0, 0.4)), Vector3(rng.randfn(0, 0.2), 1.3, 0), rng.randf_range(1.6, 2.4), 0.9, 2.4, Color(0.13, 0.11, 0.10, 0.55), SMOKE); P[-1][2] = -0.45
		"drill": # the sky opens over the place
			for k in 4: var q := p + (Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9)) if k else Vector3.ZERO); for j in 2: stand(q + Vector3(0, -0.12, 0), 0.20 + 0.14 * j + 0.06 * k, 3.0, 9.0, Color(0.30, 0.46, 1.0, 1.0) if j == 0 else Color(0.72, 0.76, 1.0, 0.85), BOLT + rng.randi() % 4)
			lamp(p + Vector3(0, 1.6, 0), Color(0.62, 0.74, 1.0), 8.0, 7.0, 0.4, 0.6); ring(p, Color(0.66, 0.78, 1.0, 0.95), 4.6, 0.4); lay(p, 4.0, 2.0, 2.3, Color(1, 1, 1, 0.95), CRACK); add(p + Vector3(0, 0.6, 0), Vector3.ZERO, 0.25, 3.6, 1.2, Color(0.86, 0.90, 1.0, 1.0), FLARE, 1.0); shatter(p, 10)
			for i in 26: var a := rng.randf() * TAU; add(p + Vector3(0, 0.3, 0), Vector3(cos(a) * 3.4, rng.randf_range(0.8, 3.0), sin(a) * 3.4), rng.randf_range(0.25, 0.6), 0.13, 0.03, Color(0.78, 0.86, 1.0, 1.0), MOTE, 1.0, 8.0)
		"huo": # courage: a golden wheel opens under the whole host and light climbs out of it
			var c := Color(1.0, 0.78, 0.34); lamp(p + Vector3(0, 1.6, 0), c, 8.0, 5.0, 1.1, 0.1); lay(p, 1.5, 2.4, 6.4, Color(c, 0.95), SIGN, 0.2); lay(p, 1.1, 1.2, 3.4, Color(1.0, 0.92, 0.66, 0.8), SIGN, 0.2); ring(p, c, 7.0, 0.8); ring(p, Color(1.0, 0.95, 0.75, 0.8), 4.6, 0.5)
			for i in 10: var a := i * TAU / 10.0; stand(p + Vector3(cos(a) * 2.2, 0, sin(a) * 1.5), rng.randf_range(0.7, 1.2), 0.9, rng.randf_range(2.6, 4.2), Color(c, 0.55), SHAFT)
			for i in 46: var a := rng.randf() * TAU; var q := sqrt(rng.randf()); add(p + Vector3(cos(a) * 2.7 * q, 0.1, sin(a) * 1.9 * q), Vector3(0, rng.randf_range(1.0, 2.8), 0), rng.randf_range(0.8, 1.6), 0.17, 0.04, Color(1.0, 0.86, 0.50, 1.0), MOTE, 1.0)
		"yue": # dread: a black and red wave rolls over the field and the ground splits
			lamp(p + Vector3(0, 1.6, 0), Color(1.0, 0.10, 0.05), 9.0, 6.0, 0.9, 0.3); ring(p, Color(1.0, 0.16, 0.08, 1.0), 8.5, 0.75); ring(p, Color(1.0, 0.42, 0.22, 0.8), 5.0, 0.45); lay(p, 1.3, 1.6, 5.4, Color(0.95, 0.08, 0.04, 0.95), SIGN, 0.2)
			for i in 4: lay(p + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-2.4, 2.4)), 3.4, 1.5, 1.9, Color(1, 1, 1, 0.9), CRACK)
			for i in 26: var a := i * TAU / 26.0; add(p + Vector3(cos(a) * 0.6, 0.25, sin(a) * 0.6), Vector3(cos(a) * 4.0, 0.4, sin(a) * 4.0), rng.randf_range(0.7, 1.1), 0.5, 1.5, Color(0.12, 0.04, 0.05, 0.62), SMOKE)
			for i in 22: var a := rng.randf() * TAU; add(p + Vector3(cos(a), 0.2, sin(a)) * rng.randf_range(0.4, 2.2), Vector3(0, rng.randf_range(0.9, 2.4), 0), rng.randf_range(0.6, 1.2), 0.13, 0.03, Color(1.0, 0.26, 0.12, 1.0), MOTE, 1.0)
		"su": # the sky darkens with arrows over a whole column
			lamp(p + Vector3(0, 2.2, 0), Color(1.0, 0.86, 0.60), 7.0, 2.6, 0.7, 0.2)
			for i in 9: var q := Vector3(p.x, 0.0, -1.0 - i * 1.35); lay(q, 0.9 + 0.05 * i, 1.0, 1.7, Color(1.0, 0.80, 0.45, 0.50), GLOW, 1.0); stand(q, 0.35 + 0.04 * i, 1.3, 5.2, Color(1.0, 0.90, 0.66, 0.42), SHAFT)
			for i in 44: var q := Vector3(p.x + rng.randf_range(-0.65, 0.65), 0, -rng.randf_range(0.4, 13.0)); var up := rng.randf_range(0.6, 4.6); var lean := Vector3(0.107, 1.0, 0.143); seg(q + lean * (up + 1.8), q + lean * up, 0.07, Color(1.0, 0.93, 0.72, 1.0), rng.randf_range(0.16, 0.42))
		"market": # warm light out of the ground
			var c := Color(1.0, 0.80, 0.36); lamp(p + Vector3(0, 0.9, 0), c, 4.4, 2.6, 0.9, 0.1); lay(p, 1.1, 2.0, 4.4, Color(c, 0.9), SIGN, 0.2); ring(p, c, 4.4, 0.7)
			for i in 20: var a := rng.randf() * TAU; var q := p + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 1.9; add(q, Vector3(0, rng.randf_range(0.9, 2.0), 0), rng.randf_range(0.8, 1.4), 0.17, 0.04, Color(1.0, 0.86, 0.50, 1.0), MOTE, 1.0)
var fallen := PackedInt32Array()
func _death(s: Sim, i: int) -> void: # the element that weakened a soldier shows in how it falls
	var p := Vector3(s.x[i], 0.0, -s.d[i]); var big := 1.8 if s.kind[i] == Sim.Kind.GIANT or s.kind[i] == Sim.Kind.GENERAL else 1.0
	if s.slow_t[i] > 0.0:
		for q in 9: var a := rng.randf() * TAU; spark(p + Vector3(0, rng.randf_range(0.2, 0.8) * big, 0), Vector3(cos(a), 0.7, sin(a)), 1, Color(0.70, 0.92, 1.0))
		add(p + Vector3(0, 0.4 * big, 0), Vector3(0, 0.2, 0), 0.5, 0.3 * big, 0.9 * big, Color(0.80, 0.94, 1.0, 0.5), SMOKE); freeze(p, 3, 0.5 * big)
	elif s.burn_n[i] > 0:
		for q in 5: add(p + Vector3(rng.randfn(0, 0.12), rng.randf_range(0.2, 0.7) * big, rng.randfn(0, 0.12)), Vector3(0, 0.8, 0), rng.randf_range(0.6, 1.1), 0.34 * big, 0.9 * big, Color(0.13, 0.11, 0.10, 0.6), SMOKE)
## The air itself: sparks from the torches, fireflies over dark grass, dust in the sun. Few, slow and small, so that they never pass for an effect of the battle.
func breathe(e: BattleEnv, dt: float) -> void:
	if dt <= 0.0 or hush < 1.0: return
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	if not e.heaps.is_empty(): # a burning city: black smoke leans over the walls, sparks climb, ash comes down over everything
		var h: Vector3 = e.heaps[rng.randi() % e.heaps.size()]
		if rng.randf() < dt * 7.0: add(h + Vector3(rng.randfn(0, 0.15), 0.9, rng.randfn(0, 0.2)), Vector3(signf(h.x) * rng.randf_range(0.10, 0.35), rng.randf_range(0.6, 1.0), 0.0), rng.randf_range(1.8, 3.0), 0.5, 1.9, Color(0.07, 0.06, 0.06, 0.36), SMOKE)
		if rng.randf() < dt * 9.0: add(h + Vector3(rng.randfn(0, 0.2), 0.5, rng.randfn(0, 0.2)), Vector3(rng.randfn(-signf(h.x) * 0.25, 0.25), rng.randf_range(0.8, 1.9), rng.randfn(0, 0.2)), rng.randf_range(1.0, 2.2), 0.07, 0.02, Color(1.0, 0.46, 0.12, 1.0), MOTE, 1.0, -0.1)
		if rng.randf() < dt * 6.0: add(Vector3(rng.randf_range(-3.2, 3.2), rng.randf_range(2.0, 3.4), -rng.randf_range(0.0, 13.0)), Vector3(rng.randf_range(0.05, 0.3), -rng.randf_range(0.35, 0.6), rng.randfn(0, 0.08)), rng.randf_range(3.0, 4.6), 0.05, 0.05, Color(0.62, 0.58, 0.55, 0.55), MOTE)
	if not e.flames.is_empty() and rng.randf() < dt * (5.0 if e.mood in ["night", "dusk", "eve"] else 1.5):
		var f: Vector3 = e.flames[rng.randi() % e.flames.size()]; add(f + Vector3(0, 0.35, 0), Vector3(rng.randfn(-signf(f.x) * 0.18, 0.12), rng.randf_range(0.5, 1.1), rng.randfn(0, 0.15)), rng.randf_range(1.0, 2.0), 0.07, 0.02, Color(1.0, 0.52, 0.16, 0.9), MOTE, 1.0, -0.1)
	elif e.scene == "forest" and e.mood == "night" and rng.randf() < dt * 3.0:
		add(Vector3(side * rng.randf_range(2.6, 4.2), rng.randf_range(0.2, 0.9), -rng.randf_range(0.0, 13.0)), Vector3(rng.randfn(0, 0.12), rng.randfn(0, 0.05), rng.randfn(0, 0.12)), rng.randf_range(1.6, 3.0), 0.10, 0.06, Color(0.72, 1.0, 0.30, 0.8), MOTE, 1.0)
	elif e.scene in ["forest", "fort"] and e.mood in ["day", "dusk", "eve"] and rng.randf() < dt * 3.5:
		add(Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(0.5, 2.0), -rng.randf_range(0.0, 13.0)), Vector3(rng.randf_range(0.05, 0.22), rng.randfn(0, 0.04), rng.randfn(0, 0.06)), rng.randf_range(2.5, 4.5), 0.045, 0.045, Color(1.0, 0.86, 0.58, 0.40), MOTE, 1.0)
var wave := -1.0; var clock := 0.0; var lick := {}; var lord_at := Vector3(0, 0, 99)
func refresh(s: Sim, alpha: float, dt: float) -> void:
	clock += dt; var hanging := 0; for q: Array in P: hanging += int(q[7] == SMOKE)
	airy = dust_for(get_viewport().scaling_3d_scale if is_inside_tree() else 1.0, hanging)
	if fallen.size() < Sim.MAXU: fallen.resize(Sim.MAXU); fallen.fill(-1)
	for i in s.n:
		if s.used[i] and s.st[i] == Sim.St.DEAD and s.st_t[i] < 0.1 and fallen[i] != s.gen[i] and not s.sunk[i]: fallen[i] = s.gen[i]; _death(s, i)
	lord_at = Vector3(s.x[s.lord], 0, -s.d[s.lord]) if s.lord >= 0 else Vector3(0, 0, 99)
	if s.lord >= 0 and s.alive[s.lord] and dt > 0.0: # he walks in a red light, and embers rise from him
		var i := s.lord; var at := Vector3(s.x[i], 0.0, -s.d[i]); if lamps.is_empty() or fmod(clock, 0.30) < dt: lamp(at + Vector3(0, 0.8, 0), Color(1.0, 0.22, 0.07), 2.4, 3.0, 0.6)
		if rng.randf() < dt * 14.0: add(at + Vector3(rng.randfn(0, 0.28), rng.randf_range(0.2, 1.5), rng.randfn(0, 0.28)), Vector3(rng.randfn(0, 0.2), rng.randf_range(0.6, 1.4), 0.0), rng.randf_range(0.5, 1.1), 0.10, 0.03, Color(1.0, 0.45, 0.14, 1.0), MOTE, 1.0)
	for i in s.n:
		if s.alive[i] and s.burn_n[i] > 0 and dt > 0.0: # a man on fire carries one flame, and embers leave him
			var bp := Vector3(s.x[i], 0.08, -s.d[i]); if float(lick.get(i, -9.0)) < clock - 0.22: lick[i] = clock; lamp(bp + Vector3(0, 0.6, 0.1), Color(1.0, 0.42, 0.10), 1.8, 1.5, 0.42, 0.4); stand(bp + Vector3(rng.randfn(0, 0.05), 0, 0.10), 0.42, 0.62, 1.05 if s.kind[i] != Sim.Kind.GIANT else 1.7, Color(1, 1, 1, 0.92), FLAME, 0.0)
			if rng.randf() < dt * 7.0: add(bp + Vector3(0, 0.6, 0), Vector3(rng.randfn(0, 0.3), 1.2, 0), 0.7, 0.10, 0.03, Color(1.0, 0.55, 0.15, 1.0), MOTE, 1.0)
		if s.alive[i] and s.kind[i] == Sim.Kind.HERO and s.squad[i] >= 0:
			var q: Dictionary = s.squads[s.squad[i]]
			if q.el >= 0 and q.etier == 2 and dt > 0.0: # second tier: three lights circle the archer over a pulsing ring
				var tm := s.tick * Sim.DT; var hp := Vector3(s.x[i], 0, -s.d[i]) if s.st[i] != Sim.St.LIFT else Vector3(s.x[i], 0.38, -s.d[i])
				for m in 3: var oa := tm * 3.2 + m * TAU / 3.0; add(hp + Vector3(cos(oa) * 0.40, 0.55 + 0.12 * sin(tm * 2.0 + m), sin(oa) * 0.40), Vector3.ZERO, 0.18, 0.30, 0.06, EL[q.el], MOTE, 1.0)
				if fmod(tm, 0.9) < dt: add(hp + Vector3(0, 0.03, 0), Vector3.ZERO, 0.9, 0.55, 1.15, Color(EL[q.el], 0.75), SIGN, 0.2, 0.0, true)
			if q.el >= 0 and rng.randf() < dt * (4.0 if q.etier == 1 else 12.0): var a := rng.randf() * TAU; add(Vector3(s.x[i] + cos(a) * 0.3, 0.1, -s.d[i] + sin(a) * 0.3), Vector3(0, 0.9, 0), 0.8, 0.17, 0.03, EL[q.el], MOTE, 1.0)
	for w: Dictionary in s.works:
		if w.kind != Sim.OIL or w.lit < 0.0 or dt <= 0.0: continue
		var wp := Vector3(w.x, 0.0, -w.d); var left: float = clampf((float(s.cfg.works.oil_time) - w.lit) / 0.8, 0.15, 1.0)
		if rng.randf() < dt * 16.0 * left: var a := rng.randf() * TAU; stand(wp + Vector3(cos(a), 0.02, sin(a)) * sqrt(rng.randf()) * 0.62, rng.randf_range(0.45, 0.8), 0.75, rng.randf_range(0.8, 1.45) * left, Color(1, 1, 1, 1), FLAME, 0.0)
		if rng.randf() < dt * 5.0: add(wp + Vector3(rng.randfn(0, 0.3), 0.9, 0), Vector3(0.1, 1.1, 0), 1.3, 0.5, 1.4, Color(0.14, 0.12, 0.11, 0.5), SMOKE)
		if fmod(w.lit, 0.25) < dt: lamp(wp + Vector3(0, 0.6, 0), Color(1.0, 0.42, 0.10), 2.6, 2.6 * left, 0.4, 0.4)
	for z: Dictionary in s.stones:
		if rng.randf() < dt * 40.0: add(Machines.path(z, minf(z.t, z.dur)), Vector3(0, 0.1, 0), 0.45, 0.16, 0.34, Color(0.72, 0.66, 0.56, 0.45), SMOKE)
	for k in 3: # the tornado walks up the column with dust and leaves round its foot
		var on: bool = k < s.vortex.size(); for q in 2: funnels[k * 2 + q].visible = on
		if not on: continue
		var v: Dictionary = s.vortex[k]; var c := Vector3(float(v.col) - 2.0, 0, -maxf(0.0, (v.t - 0.4) / 1.1 * 10.0))
		for q in 2: funnels[k * 2 + q].position = c; funnels[k * 2 + q].material_override.set_shader_parameter("age", float(v.t) + alpha * Sim.DT)
		if rng.randf() < dt * 20.0: dust(c + Vector3(rng.randfn(0, 0.2), 0, 0), 1, 1.7)
		if rng.randf() < dt * 8.0: lay(c, 0.45, 1.2, 1.9, Color(0.66, 0.55, 0.42, 0.30), WHIRL)
		for q in 2: var a := rng.randf() * TAU; add(c + Vector3(cos(a) * 0.5, rng.randf() * 2.0, sin(a) * 0.5), Vector3(-sin(a) * 4.0, 1.6, cos(a) * 4.0), 0.5, 0.10, 0.07, Color(0.26, 0.24, 0.14, 1.0), 0.0)
	var ni := 0; var wi := 0
	for z: Array in spikes:
		z[1] += dt / z[2]
		if z[1] >= 1.0: continue
		if ni < 160: ice.set_instance_transform(ni, z[0]); ice.set_instance_custom_data(ni, Color(z[1], 0, 0, 0)); ni += 1
		spikes[wi] = z; wi += 1
	spikes.resize(wi); ice.visible_instance_count = ni
	_tumble(dt)
	for i in s.n: # gallop dust follows the hooves
		if s.st[i] == Sim.St.CHARGE and s.alive[i] and rng.randf() < dt * 34.0: dust(Vector3(s.x[i] + rng.randfn(0, 0.08), 0.02, -s.d[i] + 0.4), 1, 1.0)
	for i in s.n: # a little dust hides the moment a fallen soldier leaves the field
		var over := s.st[i] == Sim.St.DEAD and s.used[i] and s.kind[i] != Sim.Kind.CATAPULT and not s.sunk[i] and s.st_t[i] > Sim.CORPSE + 0.12
		if over and not settled[i]: for k in 2: add(Vector3(s.x[i] + rng.randfn(0, 0.16), 0.08, -s.d[i] + rng.randfn(0, 0.16)), Vector3(rng.randfn(0, 0.12), 0.10, 0.05), 0.95, 0.35, 0.95, Color(0.76, 0.63, 0.49, 0.34), SMOKE)
		settled[i] = 1 if over else 0
	var li := 0
	for z: Array in lamps:
		z[4] += dt
		if z[4] < z[5]: lamps[li] = z; li += 1
	lamps.resize(li)
	var b := cam.global_basis; var w := 0; var no := 0; var nl := 0
	for p: Array in P:
		p[2] += dt
		if p[2] >= p[3]: continue
		if p[2] < 0.0: P[w] = p; w += 1; continue
		p[0] += p[1] * dt; p[1] *= 1.0 - minf(1.0, 2.6 * dt); p[1].y -= p[9] * dt; var u: float = p[2] / p[3]; var sz := lerpf(p[4], p[5], sqrt(u)); var ca := cos(p[11]) * sz; var sa := sin(p[11]) * sz; var X := b.x; var Y := b.y
		if p[10]: X = Vector3.RIGHT; Y = Vector3.FORWARD
		elif p[7] > 0.5 and p[7] != SMOKE: ca = sz; sa = 0.0
		if p[7] == SIGN: ca = cos(p[11] + p[2] * 1.4) * sz; sa = sin(p[11] + p[2] * 1.4) * sz
		var A: Vector3 = X * ca + Y * sa; var B: Vector3 = Y * ca - X * sa; var q: Vector3 = p[0]
		if wind > 0.0 and (p[7] == SMOKE or p[7] == MOTE) and not p[10]: p[1].x += wind * 5.0 * dt
		if wind > 0.0 and p[7] == FLAME: var tilt := X * (wind * sz * (0.62 + 0.14 * sin(clock * 7.0 + p[11]))); B += tilt; q += tilt * 0.54
		if p[13] > 0.0: A *= p[12]; q += B * (0.46 if p[7] != BOOM else 0.21) + b.z * (0.25 if p[7] != BOOM else 1.9)
		var sh: float = p[7]; var film := fposmod(p[2] * 1.15 + p[11], 1.0) if sh == FLAME else u; var a1: float = 1.0 if sh == BOOM or sh == SMOKE else (minf(1.0, minf(u, 1.0 - u) * 6.0) if sh == FLAME else (pow(1.0 - u, 1.6) * 0.85 if sh == SHOCK else 1.0 - pow(u, 5.0) if p[10] and p[8] < 0.4 else 1.0 - u * u)); var c: Color = p[6]; var light: bool = p[8] >= 0.4; var o := (nl if light else no) * 20; var B_ := buf_lit if light else buf
		B_[o] = A.x; B_[o+1] = B.x; B_[o+2] = b.z.x; B_[o+3] = q.x; B_[o+4] = A.y; B_[o+5] = B.y; B_[o+6] = b.z.y; B_[o+7] = q.y; B_[o+8] = A.z; B_[o+9] = B.z; B_[o+10] = b.z.z; B_[o+11] = q.z
		nl += int(light); no += int(not light)
		B_[o+12] = c.r; B_[o+13] = c.g; B_[o+14] = c.b; B_[o+15] = c.a * a1; B_[o+16] = p[7]; B_[o+17] = p[8]; B_[o+18] = p[11]; B_[o+19] = film; P[w] = p; w += 1
	P.resize(w); mm.visible_instance_count = no; lit.visible_instance_count = nl
	if no > 0: mm.buffer = buf
	if nl > 0: lit.buffer = buf_lit
	var k := mini(s.proj.size(), 128)
	for i in k:
		var p: Dictionary = s.proj[i]; var u := clampf((p.t + alpha * Sim.DT) / p.dur, 0.0, 1.0); var lo := Land.up(p.x0, -p.d0); var hi := Land.up(p.x1, -p.d1); var f := func(t: float) -> Vector3: var L := Vector2(p.x1 - p.x0, p.d1 - p.d0).length(); return Vector3(lerpf(p.x0, p.x1, t), lerpf(0.78 + lo + p.get("h0", 0.0), p.h1 + hi, t) + 4.0 * t * (1.0 - t) * L * 0.10, -lerpf(p.d0, p.d1, t))
		var a: Vector3 = f.call(u); var v: Vector3 = (f.call(u + 0.02) - f.call(u - 0.02)).normalized(); var bs := Basis.looking_at(v); ar.set_instance_transform(i, Transform3D(bs, a)); var side := v.cross(cam.global_position - a).normalized(); var ln := minf(1.3, u * p.dur * 13.0)
		var el: int = p.get("el", -1); tr.set_instance_transform(i, Transform3D(Basis(side * (0.05 if el < 0 else 0.20), v * ln, side.cross(v)), a - v * ln * 0.5)); tr.set_instance_color(i, Color(0.72, 0.86, 1.0, 0.42) if el < 0 else Color(EL[el], 0.9)); tr.set_instance_custom_data(i, Color(3.0, 0.6, 0, 0))
	var n := k; var na := k
	for z: Dictionary in s.bolts:
		if na >= 128: break
		var a := Vector3(z.x + z.vx * alpha * Sim.DT, 0.55, -(z.d + z.vd * alpha * Sim.DT)); var v := Vector3(z.vx, 0, -z.vd).normalized(); ar.set_instance_transform(na, Transform3D(Basis.looking_at(v), a)); na += 1
		_line(n, a - v * minf(1.5, z.t * 13.0), a, 0.32, Color(EL[3], 1.0)); n += 1
	w = 0
	for g: Array in falls: # real arrows, one after another; the ground jumps where each goes in
		g[2] += dt; var u: float = g[2] / g[3]
		if u >= 1.0: dust(g[0], 1, 0.9); spark(g[0], Vector3(0, 1.0, 0), 1, Color(1.0, 0.86, 0.62)); continue
		falls[w] = g; w += 1
		if u < 0.0 or na >= 280: continue
		var v: Vector3 = g[1]; var tip: Vector3 = Land.on(g[0]) - v * 6.5 * (1.0 - u); ar.set_instance_transform(na, Transform3D(Basis.looking_at(v).scaled(Vector3.ONE * 2.1), tip)); na += 1
		if n < 320: _line(n, tip - v * 1.9, tip - v * 0.6, 0.075, Color(0.92, 0.93, 1.0, 0.55)); n += 1
	falls.resize(w); ar.visible_instance_count = na; w = 0
	for g: Array in segs:
		g[4] += dt
		if g[4] >= g[5]: continue
		if n < 320: _line(n, g[0], g[1], g[2], Color(g[3], g[3].a * (1.0 - g[4] / g[5])), g[6]); n += 1
		segs[w] = g; w += 1
	segs.resize(w); tr.visible_instance_count = n
func _line(i: int, a: Vector3, b: Vector3, w: float, c: Color, shape := 3.0) -> void:
	var v := b - a; var m := (a + b) * 0.5; var side := v.cross(cam.global_position - m).normalized(); tr.set_instance_transform(i, Transform3D(Basis(side * w, v, side.cross(v.normalized())), m)); tr.set_instance_color(i, c); tr.set_instance_custom_data(i, Color(shape, 0.8, 0, 0))
