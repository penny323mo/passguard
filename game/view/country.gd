class_name Country extends Node3D
## The land of a free camp on the screen (PG-REQ-359): ground, water, rock, woods, what can be gathered and every building, all drawn live, for the eye goes where it likes. Everything of one kind is one draw.
const RIM := 12 ## woods beyond the edge of the map, in cells
const KINDS := ["stone", "clay", "wood", "iron", "roof", "burlap", "cloth", "rope", "straw", "ember", "ore", "hide"]
const COLS := {"stone": Color(0.36, 0.33, 0.28), "wood": Color(0.165, 0.112, 0.070), "iron": Color(0.10, 0.10, 0.105), "roof": Color(0.20, 0.21, 0.24), "burlap": Color(0.50, 0.42, 0.31), "cloth": Color(0.5, 0.5, 0.5), "rope": Color(0.34, 0.25, 0.13), "straw": Color(0.52, 0.34, 0.09), "ember": Color(1, 0.4, 0.1), "ore": Color(0.78, 0.50, 0.12), "clay": Color(0.34, 0.185, 0.115), "hide": Color(0.06, 0.04, 0.025)}
const DYES: Array[Color] = [Color(0.045, 0.125, 0.36), Color(0.40, 0.045, 0.030), Color(0.42, 0.27, 0.035), Color(0.045, 0.22, 0.075), Color(0.20, 0.055, 0.29), Color(0.05, 0.24, 0.25), Color(0.40, 0.37, 0.31)] ## the last for what is nobody's
const MODEL := {"tower": "mark_tower", "store": "mark_market", "shop": "mark_foundry", "barracks": "mark_drill", "range": "hall_range", "stable": "hall_stable", "college": "hall_college", "wall": "hall_wall", "gate": "hall_gate"}
const SIZE := {"tower": 1.05, "store": 0.95, "shop": 1.25, "barracks": 1.25, "range": 1.15, "stable": 1.15, "college": 1.1, "wall": 1.0, "gate": 1.0, "house": 1.1, "pride": 1.0, "keep": 1.2, "castle": 1.2}
var mist: Mist ## what we see of it; none = everything
var r: Camp; var sun: DirectionalLight3D; var air: Environment; var ground: ShaderMaterial; var trees: ShaderMaterial; var stuff: ShaderMaterial; var noise: ImageTexture; var mask: Image; var tex: ImageTexture; var sets := {}; var ring := MultiMesh.new(); var ghost: MeshInstance3D; var N := 0; var D := 0 ## across and deep, the rim with it
static var baked := {} ## name -> [mesh, how tall]
func _init(c: Camp) -> void:
	r = c; N = r.map.size + RIM * 2; D = r.map.deep + RIM * 2; var we := WorldEnvironment.new(); var e := Environment.new(); air = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.05, 0.07, 0.05); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.66, 0.74, 0.88); e.ambient_light_energy = 0.46; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.22; e.tonemap_white = 6.0; e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = Color(0.64, 0.61, 0.52); e.fog_density = 0.42; e.fog_depth_curve = 1.3; e.fog_sky_affect = 0.0; we.environment = e; add_child(we)
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 58, 0); sun.light_color = Color(1.0, 0.92, 0.78); sun.light_energy = 2.4; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 0.9; sun.shadow_blur = 1.4; sun.shadow_opacity = 0.82; sun.directional_shadow_fade_start = 0.97; add_child(sun)
	var fn := FastNoiseLite.new(); fn.seed = 4; fn.frequency = 0.018; fn.fractal_octaves = 4; var im := fn.get_seamless_image(256, 256); im.generate_mipmaps(); noise = ImageTexture.create_from_image(im)
	_ground(); _wild(); _reeds()
	stuff = ShaderMaterial.new(); stuff.shader = load("res://shaders/hall.gdshader"); stuff.set_shader_parameter("t_stone", load("res://assets/env/rock_wall_08_diff_1k.jpg")); stuff.set_shader_parameter("t_wood", load("res://assets/env/dead_tree_trunk_diff.jpg")); stuff.set_shader_parameter("dye", DYES.map(func(v: Color) -> Vector3: return Vector3(v.r, v.g, v.b)))
	var q := PlaneMesh.new(); q.size = Vector2.ONE; ring.transform_format = MultiMesh.TRANSFORM_3D; ring.use_colors = true; ring.mesh = q; ring.instance_count = 512; ring.visible_instance_count = 0; var rn := MultiMeshInstance3D.new(); rn.multimesh = ring; var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/foot.gdshader"); rm.render_priority = -1; rn.material_override = rm; rn.custom_aabb = whole(); rn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rn)
	show_halls(); hearth = Hearth.new(self); add_child(hearth); _dusk()
	var cl := CanvasLayer.new(); cl.layer = -1; var vr := ColorRect.new(); vr.set_anchors_preset(Control.PRESET_FULL_RECT); vr.mouse_filter = Control.MOUSE_FILTER_IGNORE; var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/veil.gdshader"); vr.material = vm; cl.add_child(vr); add_child(cl)
var hearth: Hearth; var reeds_: ShaderMaterial
func lit_by() -> Array: return [ground, stuff, trees, reeds_].filter(func(m: Variant) -> bool: return m != null) ## whatever takes the light of a fire
func _dusk() -> void: ## the last hour of the day (PG-REQ-438): a low warm sun, a cold sky, and fires that count
	sun.rotation_degrees = Vector3(-27, 62, 0); sun.light_color = Color(1.0, 0.66, 0.40); sun.light_energy = 2.5; sun.shadow_opacity = 0.84
	air.ambient_light_color = Color(0.44, 0.54, 0.84); air.ambient_light_energy = 0.66; air.fog_light_color = Color(0.20, 0.20, 0.31); air.fog_density = 0.62; air.tonemap_exposure = 1.32; air.adjustment_contrast = 1.08; air.adjustment_saturation = 0.96
	air.glow_enabled = true; air.glow_intensity = 0.5; air.glow_strength = 1.0; air.glow_bloom = 0.04; air.glow_hdr_threshold = 0.95; air.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	trees.set_shader_parameter("hour", Vector3(0.74, 0.64, 0.66)); if reeds_: reeds_.set_shader_parameter("hour", Vector3(0.92, 0.84, 0.86))
func whole() -> AABB: return AABB(Vector3(-N * 0.5, -2, -r.map.deep - RIM), Vector3(N, 12, D))
# ---------------------------------------------------------------- the ground
var high := PackedFloat32Array()
func _cell(i: int, j: int) -> int: ## the map with its rim, d grows with j
	var a := i - RIM; var b := j - RIM; var s := r.map.size
	if r.map.spans.has(Vector2i(a, b)): return CampMap.G.WATER
	if a >= 0 and b >= 0 and a < s and b < r.map.deep: return r.map.ground[b * s + a]
	return CampMap.G.WOOD
func _ground() -> void:
	mask = Image.create_empty(N, D, false, Image.FORMAT_RGBA8)
	for j in D: for i in N: var g := _cell(i, j); mask.set_pixel(i, j, Color(float(g == CampMap.G.WOOD), float(g == CampMap.G.CLIFF), float(g == CampMap.G.WATER), 0.0))
	var big := mask.duplicate() as Image; big.resize(N * 2, D * 2, Image.INTERPOLATE_CUBIC); tex = ImageTexture.create_from_image(mask)
	var K := N * 2 + 1; var L := D * 2 + 1; high.resize(K * L); var v := PackedVector3Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array(); v.resize(K * L); nn.resize(K * L); var f := FastNoiseLite.new(); f.seed = 12; f.frequency = 0.16
	for j in L:
		for i in K:
			var c := Color(0, 0, 0, 0); for o: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]: c += big.get_pixel(clampi(i + o.x, 0, N * 2 - 1), clampi(j + o.y, 0, D * 2 - 1)) * 0.25
			var w := f.get_noise_2d(i, j); var hill := r.map.up(i * 0.5 - N * 0.5, j * 0.5 - RIM); high[j * K + i] = smoothstep(0.44, 0.80, c.g) * (1.25 + w * 0.7) * (1.0 - 0.86 * smoothstep(0.0, 0.5, hill)) - smoothstep(0.45, 0.95, c.b) * 0.30 + hill # the side of a hill is rock already, no wall stands on it
	for j in L:
		for i in K:
			var o := j * K + i; v[o] = Vector3(i * 0.5 - N * 0.5, high[o], -(j * 0.5 - RIM)); var a := high[j * K + mini(i + 1, K - 1)] - high[j * K + maxi(i - 1, 0)]; var b := high[mini(j + 1, L - 1) * K + i] - high[maxi(j - 1, 0) * K + i]; nn[o] = Vector3(-a, 1.0, b).normalized()
			if i < K - 1 and j < L - 1: ix.append_array([o, o + K, o + 1, o + 1, o + K, o + K + 1])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_NORMAL] = nn; A[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	ground = ShaderMaterial.new(); ground.shader = load("res://shaders/country.gdshader"); for k: Array in [["map", tex], ["noise", noise], ["grass", load("res://assets/env/leafy_grass.jpg")], ["earth", load("res://assets/env/park_dirt.jpg")], ["leaves", load("res://assets/env/forest_leaves_03.jpg")], ["rock", load("res://assets/env/rock_wall_08_diff_1k.jpg")], ["box", Vector4(-N * 0.5, RIM, 1.0 / N, -1.0 / D)]]: ground.set_shader_parameter(k[0], k[1])
	var g := MeshInstance3D.new(); g.mesh = m; g.material_override = ground; add_child(g)
	for a: Array in r.map.ramps: for i in 13: tread((a[0] as Vector2).lerp(a[1], i / 12.0) + Vector2(sin(i * 0.9), cos(i * 0.7)) * 0.3, 1.9, 0.62)
func up(x: float, d: float) -> float:
	var K := N * 2 + 1; var u := clampf((x + N * 0.5) * 2.0, 0.0, K - 1.001); var w := clampf((d + RIM) * 2.0, 0.0, D * 2 - 0.001); var i := int(u); var j := int(w); return lerpf(lerpf(high[j * K + i], high[j * K + i + 1], u - i), lerpf(high[(j + 1) * K + i], high[(j + 1) * K + i + 1], u - i), w - j)
func tread(p: Vector2, rad: float, much: float) -> void: ## grass does not grow where people live and work
	var c := p + Vector2(N * 0.5, RIM)
	for j in range(floori(c.y - rad), ceili(c.y + rad) + 1):
		for i in range(floori(c.x - rad), ceili(c.x + rad) + 1):
			if i < 0 or j < 0 or i >= N or j >= D: continue
			var l := Vector2(i + 0.5, j + 0.5).distance_to(c); if l > rad: continue
			var w := mask.get_pixel(i, j); w.a = maxf(w.a, much * smoothstep(rad, rad * 0.45, l)); mask.set_pixel(i, j, w)
	worn = true
var worn := false
func _wild() -> void: ## trees, bushes and stones
	var g := RandomNumberGenerator.new(); g.seed = r.map.size * 31 + int(r.map.ground[0]); var l: Array = []
	for j in D:
		for i in N:
			var k := _cell(i, j); var p := Vector2(i - N * 0.5, j - RIM); var out := i < RIM or j < RIM or i >= N - RIM or j >= D - RIM
			if k == CampMap.G.WOOD:
				for q in (1 if out and g.randf() < 0.55 else 2 if g.randf() < 0.35 else 1): l.append([p + Vector2(g.randf(), g.randf()), [0, 1, 2, 2, 3, 3, 4, 4, 5][g.randi() % 9], g.randf_range(0.82, 1.2), 1.0])
				if g.randf() < 0.3: l.append([p + Vector2(g.randf(), g.randf()), 6, g.randf_range(0.5, 0.85), 0.9])
			elif k == CampMap.G.CLIFF:
				var on := r.map.up(p.x + 0.5, p.y + 0.5) > 0.3 # on the side of a hill fewer and smaller stones
				if g.randf() < (0.2 if on else 0.42): l.append([p + Vector2(g.randf(), g.randf()), 8 + g.randi() % 4, g.randf_range(0.7, 1.35) * (0.7 if on else 1.0), 1.0])
				if g.randf() < 0.18: l.append([p + Vector2(g.randf(), g.randf()), [4, 5, 6][g.randi() % 3], g.randf_range(0.55, 0.9), 1.0])
			elif k == CampMap.G.GRASS and g.randf() < 0.03: l.append([p + Vector2(g.randf(), g.randf()), [6, 6, 11][g.randi() % 3], g.randf_range(0.28, 0.5), 1.0])
			elif k == CampMap.G.WATER and g.randf() < 0.05: l.append([p + Vector2(g.randf(), g.randf()), 11, g.randf_range(0.35, 0.7), 0.8])
	l = l.filter(func(o: Array) -> bool: return not (int(o[1]) == 11 and r.map.nodes.any(func(z: Dictionary) -> bool: return Vector2(z.x, z.d).distance_to(o[0]) < 1.6)))
	var q := QuadMesh.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = _card(); m.instance_count = l.size(); q = null
	for i in l.size(): var o: Array = l[i]; var c: int = o[1]; m.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(o[0].x, up(o[0].x, o[0].y) - 0.02, -o[0].y))); m.set_instance_custom_data(i, Color(c, (2.6 if c < 6 else 1.3) * float(o[2]), float(g.randf() < 0.5), float(o[3]) * g.randf_range(0.84, 1.12)))
	trees = ShaderMaterial.new(); trees.shader = load("res://shaders/copse.gdshader"); trees.set_shader_parameter("gain", 1.55); trees.set_shader_parameter("sheet", load("res://assets/env/copse.png")); var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = trees; n.custom_aabb = whole(); add_child(n)
var blades := {} ## cell -> [the piece it is in, which of its tufts]
func char_(k: int) -> void: ## burnt down to black stubble
	if not blades.has(k): return
	for i: int in blades[k][1]: var t: Transform3D = blades[k][0].get_instance_transform(i); t.basis = t.basis.scaled(Vector3(1.0, 0.24, 1.0)); blades[k][0].set_instance_transform(i, t)
	blades.erase(k)
func _reeds() -> void: ## the high grass, in pieces of sixteen cells so that what is out of sight costs nothing
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = 71
	for b in 9:
		var a := g.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * g.randf_range(0.0, 0.19); var lean := Vector3(cos(a), 0, sin(a)) * g.randf_range(0.06, 0.26); var h := g.randf_range(0.42, 0.74); var w := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * 0.024
		var p := [o - w, o + w, o + lean * 0.35 + Vector3(0, h * 0.6, 0) - w * 0.8, o + lean * 0.35 + Vector3(0, h * 0.6, 0) + w * 0.8, o + lean + Vector3(0, h, 0)]; var u := [0.0, 0.0, 0.6, 0.6, 1.0]
		for j: int in [0, 1, 2, 2, 1, 3, 2, 3, 4]: st.set_uv(Vector2(0, u[j])); st.set_normal(Vector3.UP); st.add_vertex(p[j])
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/reed.gdshader"); reeds_ = s; s.set_shader_parameter("root", Color(0.20, 0.23, 0.11)); s.set_shader_parameter("tip", Color(0.41, 0.42, 0.22)); var blade := st.commit(); var lots := {}
	for c in r.map.reeds.size():
		if r.map.reeds[c] == 0: continue
		var at_ := Vector2i(c % r.map.size, c / r.map.size); var key := at_ / 16; if not lots.has(key): lots[key] = []
		blades[c] = [key, range(lots[key].size(), lots[key].size() + 12)]
		for q in 12: var p := Vector2(at_.x - r.map.half + g.randf_range(-0.15, 1.15), at_.y + g.randf_range(-0.15, 1.15)); lots[key].append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3.ONE * g.randf_range(0.85, 1.25)), Vector3(p.x, up(p.x, p.y) - r.map.up(p.x, p.y), -p.y))) # the shader lifts them with the land
	for key: Vector2i in lots:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = blade; m.instance_count = lots[key].size(); for i in lots[key].size(): m.set_instance_transform(i, lots[key][i])
		for c: int in blades: if blades[c][0] is Vector2i and blades[c][0] == key: blades[c][0] = m
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
func _card() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for u: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_uv(u); st.add_vertex(Vector3(u.x - 0.5, u.y, 0))
	return st.commit()
# ---------------------------------------------------------------- buildings and what is gathered
static func bake(n: String) -> Array: ## a model of many stuffs made into one piece
	if baked.has(n): return baked[n]
	var g: Node = load("res://assets/env/%s.glb" % n).instantiate(); var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var tall := 0.0
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var w := String(m.name).split("_"); var k := "stone"; for i in range(w.size() - 1, -1, -1): if COLS.has(w[i]): k = w[i]; break
		var col: Color = COLS[k]; col.a = mini(KINDS.find(k), 9 if k == "ember" else 8) / 10.0 if k != "ore" and k != "hide" else 0.3 if k == "ore" else 0.8
		for s in m.mesh.get_surface_count(): var A := m.mesh.surface_get_arrays(s); var o := v.size(); var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; v.append_array(m.transform * P); nn.append_array(A[Mesh.ARRAY_NORMAL]); var cc := PackedColorArray(); cc.resize(P.size()); cc.fill(col); c.append_array(cc); for q: int in A[Mesh.ARRAY_INDEX]: ix.append(o + q)
	g.free(); for p in v: tall = maxf(tall, p.y)
	var B := []; B.resize(Mesh.ARRAY_MAX); B[Mesh.ARRAY_VERTEX] = v; B[Mesh.ARRAY_NORMAL] = nn; B[Mesh.ARRAY_COLOR] = c; B[Mesh.ARRAY_INDEX] = ix; var r_ := ArrayMesh.new(); r_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B); baked[n] = [r_, tall]; return baked[n]
func model(k: String, p: int) -> String: return "hall_prop_tent" if k == "house" and r.tented else MODEL[k] if MODEL.has(k) else "hall_%s_%s" % [k, r.C.factions[r.players[p].faction].get("look", r.players[p].faction)]
func body(h: Dictionary) -> String: return "hall_pride_%s_%s" % [r.C.factions[r.players[h.own].faction].get("look", r.players[h.own].faction), h.look] if h.k == "pride" else model(h.k, h.own)
func big(h: Dictionary) -> float: return float(SIZE[h.k]) * (0.80 + 0.10 * float(h.get("rank", 2)) if h.k == "pride" else 1.0) ## a later age builds higher
func tall(h: Dictionary) -> float: return float(bake(body(h))[1]) * big(h)
func _most(n: String) -> int: return {"hall_wall": 420, "hall_parapet": 900}.get(n, 128)
func _lot(n: String) -> MultiMesh:
	if not sets.has(n):
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = bake(n)[0]; m.instance_count = _most(n); for i in _most(n): m.set_instance_color(i, Color.WHITE)
		m.visible_instance_count = 0; var o := MultiMeshInstance3D.new(); o.multimesh = m; o.material_override = stuff; o.custom_aabb = whole(); add_child(o); sets[n] = m; if n in ["hall_prop_quills", "hall_prop_warship"]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sets[n]
func show_halls() -> void: ## a few times a second is enough
	var cnt := {}; for n: String in sets: if not n.begins_with("wagon") and not n in HULLS: cnt[n] = 0
	for h: Dictionary in r.halls: if mist == null or mist.knows(h): _stand(cnt, body(h), Vector2(h.x, h.d), big(h) * (1.3 if h.k == "house" and r.tented else 1.0), Color(h.own, h.built, clampf(1.0 - h.hp / h.full, 0.0, 1.0) * float(h.built >= 1.0), 1.0))
	var line := {}; for h: Dictionary in r.halls: if h.k in Camp.WALLS: line[r.map.cell(Vector2(h.x, h.d))] = true
	for h: Dictionary in r.halls: # a parapet where the wall has an outside
		if h.k in Camp.WALLS and (mist == null or mist.knows(h)): for q in 4: if not line.has(r.map.cell(Vector2(h.x, h.d)) + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][q]): _stand(cnt, "hall_parapet", Vector2(h.x, h.d), 1.0, Color(h.own, h.built, clampf(1.0 - h.hp / h.full, 0.0, 1.0) * float(h.built >= 1.0), 1.0), q * PI * 0.5, 0.27 if h.k == "gate" else 0.0)
	for z: Dictionary in r.map.nodes: if z.left > 0.0: _stand(cnt, "node_" + String(["food", "wood", "gold"][z.what]), Vector2(z.x, z.d), 0.72 + 0.36 * minf(1.0, float(z.left) / 2200.0), Color(0, 1, 0, 1))
	for o: Dictionary in r.posts: _stand(cnt, "hall_prop_" + String(o.k), Vector2(o.x, o.d), 1.15, Color(post_own(o) if post_own(o) >= 0 else 6, 1, 0, 1))
	for o: Array in r.map.bridges: _stand(cnt, "hall_prop_bridge", o[0], 1.0, Color(0, 1, 0, 1), atan2(-o[1].x, o[1].y), 0.07)
	for o: Array in r.C.get("plan", {}).get("props", []): _stand(cnt, o[0], Vector2(o[1], o[2]), 1.0, Color(0, 1, 0, 1), deg_to_rad(float(o[3])))
	for n: String in cnt: sets[n].visible_instance_count = cnt[n]
	if worn: worn = false; tex.update(mask)
func post_own(o: Dictionary) -> int: return o.own if o.own < 0 or r.reign_by >= 0 or r.ally(o.own, 0) or mist == null or mist.sees(Vector2(o.x, o.d)) else -1 ## whose we know it to be
func _stand(cnt: Dictionary, n: String, p: Vector2, s: float, c: Color, turn := 0.0, lift := 0.0) -> void:
	var m := _lot(n); var i: int = cnt.get(n, 0); if i >= _most(n): return
	c.a = bake(n)[1]; m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), Vector3(p.x, lift + r.map.up(p.x, p.y), -p.y))); m.set_instance_custom_data(i, c); cnt[n] = i + 1
const HULLS := ["hall_prop_strawboat", "hall_prop_quills", "hall_prop_fireboat", "hall_prop_guardboat", "hall_prop_raft", "hall_prop_warship"]; const KEEL := -0.47 ## how deep the models lie, the river bed being the picture of the water
func sail(l: Array, t: float) -> void: ## every frame: the boats of a chapter on the great river (PG-REQ-387)
	var cnt := {}; for n: String in HULLS: if sets.has(n): cnt[n] = 0
	for b: Dictionary in l:
		if b.gone: continue
		var n := "hall_prop_" + String({"straw": "strawboat", "fire": "fireboat", "guard": "guardboat", "raft": "raft", "war": "warship"}[b.k]); var big: float = 0.35 if b.k == "war" else 1.0; var w: float = t * 1.1 + float(b.id) * 1.7
		var list_: float = sin(w) * 0.035 * big + (clampf((float(b.s0) - float(b.s1)) / 100.0, -1.0, 1.0) * -0.13 * float(b.face) if b.k == "straw" else 0.0); var sink := maxf(0.0, float(b.lit) - (Fleet.SINK - 5.0 if b.k == "war" else Fleet.BURN - 2.0)) * 0.34 if b.lit >= 0.0 else 0.0
		var at_ := Basis(Vector3.UP, b.f) * Basis(Vector3.RIGHT, list_) * Basis(Vector3.BACK, sin(w * 0.73) * 0.022 * big + sink * 0.10); var o := Vector3(b.x, KEEL + sin(w * 0.9) * 0.03 * big - sink, -float(b.d))
		_afloat(cnt, n, at_, o, Color(b.own, 1.0 if b.lit < 0.0 else 1.0 + clampf(float(b.lit) * 0.7, 0.05, 1.0), clampf(float(b.lit) / 9.0, 0.0, 0.8) if b.lit >= 0.0 else 0.0, 1.0))
		if b.k == "straw":
			for q in 2: # the more she has taken, the thicker they stand
				var v: float = b.s1 if q else b.s0; var turn := Basis(Vector3.UP, PI * q)
				if v > 12.0: _afloat(cnt, "hall_prop_quills", at_ * turn * Basis.from_scale(Vector3(0.96, 1.0, 1.0)), o, Color(b.own, 1.0, 0.0, 1.0))
				if v > 45.0: _afloat(cnt, "hall_prop_quills", at_ * turn * Basis.from_scale(Vector3(-0.90, 1.07, 0.98)), o + Vector3(0, -0.04, 0), Color(b.own, 1.0, 0.0, 1.0))
				if v > 78.0: _afloat(cnt, "hall_prop_quills", at_ * turn * Basis.from_scale(Vector3(0.80, 0.90, 1.04)), o + Vector3(0, 0.05, 0), Color(b.own, 1.0, 0.0, 1.0))
	for n: String in cnt: sets[n].visible_instance_count = cnt[n]
func _afloat(cnt: Dictionary, n: String, b: Basis, o: Vector3, c: Color) -> void:
	var m := _lot(n); var i: int = cnt.get(n, 0); if i >= _most(n): return
	c.a = bake(n)[1]; m.set_instance_transform(i, Transform3D(b, o)); m.set_instance_custom_data(i, c); cnt[n] = i + 1
const CART := 0.40; var wagons := {} ## the cart of a squad -> [where it is, how far it has gone]
static func bake_wagon(k: int) -> String: ## the ox cart at one of the twelve moments of a stride, its wheels turned to suit
	var n := "wagon%d" % k; if baked.has(n): return n
	var g: Node = load("res://assets/env/caravan.glb").instantiate(); var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var w := String(m.name); if w.begins_with("step") and not w.begins_with("step%02d" % k): continue
		var stuff_ := w.get_slice("_", 1); var col: Color = COLS[stuff_] if stuff_ != "hide" else Color(0.15, 0.085, 0.045); col.a = mini(KINDS.find(stuff_), 8) / 10.0 if stuff_ != "hide" else 0.8
		var t := m.transform; if w.begins_with("wheel"): t = t * Transform3D(Basis(Vector3.RIGHT, k / 12.0 * TAU * 0.5))
		for s in m.mesh.get_surface_count(): var A := m.mesh.surface_get_arrays(s); var o := v.size(); var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; v.append_array(t * P); nn.append_array(Transform3D(t.basis) * (A[Mesh.ARRAY_NORMAL] as PackedVector3Array)); var cc := PackedColorArray(); cc.resize(P.size()); cc.fill(col); c.append_array(cc); for q: int in A[Mesh.ARRAY_INDEX]: ix.append(o + q)
	g.free(); var B := []; B.resize(Mesh.ARRAY_MAX); B[Mesh.ARRAY_VERTEX] = v; B[Mesh.ARRAY_NORMAL] = nn; B[Mesh.ARRAY_COLOR] = c; B[Mesh.ARRAY_INDEX] = ix; var r_ := ArrayMesh.new(); r_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B); baked[n] = [r_, 2.2]; return n
func haul() -> void: ## every frame: each cart is drawn along behind its two drivers
	var cnt := {}; for n: String in sets: if n.begins_with("wagon"): cnt[n] = 0
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.u != "cart": continue
		if q.dead: wagons.erase(id); continue
		var c := r.centre(q); if c == Vector2.INF: continue
		if not wagons.has(id): wagons[id] = [c - q.get("face", Vector2(0, 1)) * 1.5, 0.0]
		var w: Array = wagons[id]; var v: Vector2 = w[0] - c; if v.length() > 1.5: var to := c + v.normalized() * 1.5; w[1] += w[0].distance_to(to); w[0] = to
		v = c - w[0]; if mist and not r.ally(q.own, 0) and not mist.sees(c): continue
		_stand(cnt, bake_wagon(int(w[1] / (CART * 1.35) * 12.0) % 12), w[0], CART, Color(q.own, 1.0, 0.0, 1.0), atan2(v.x, -v.y))
	for n: String in cnt: sets[n].visible_instance_count = cnt[n]
var row: Array[MeshInstance3D] = []; var row_mat: ShaderMaterial
func plan_line(l: Array, good: bool) -> void: ## a wall as it would run
	if row_mat == null: row_mat = stuff.duplicate(); row_mat.set_shader_parameter("ghost", 1.0)
	row_mat.set_shader_parameter("ghostly", Color(0.25, 0.70, 1.0) if good else Color(1.0, 0.16, 0.06))
	while row.size() < l.size(): var m := MeshInstance3D.new(); m.material_override = row_mat; add_child(m); row.append(m)
	for i in row.size(): row[i].visible = i < l.size(); if i < l.size(): row[i].mesh = bake(MODEL[l[i][0]])[0]; row[i].position = Vector3(l[i][1].x, 0.02 + r.map.up(l[i][1].x, l[i][1].y), -l[i][1].y)
func plan(k: String, p: Vector2, good: bool) -> void: ## where it would stand
	if k == "": if ghost: ghost.queue_free(); ghost = null
	if k == "": return
	var n := model(k, 0); if ghost == null or ghost.get_meta("n") != n:
		if ghost: ghost.queue_free()
		ghost = MeshInstance3D.new(); ghost.mesh = bake(n)[0]; ghost.set_meta("n", n); var m: ShaderMaterial = stuff.duplicate(); m.set_shader_parameter("ghost", 1.0); ghost.material_override = m; ghost.scale = Vector3.ONE * float(SIZE[k]); add_child(ghost)
	ghost.position = Vector3(p.x, 0.02 + r.map.up(p.x, p.y), -p.y); ghost.material_override.set_shader_parameter("ghostly", Color(0.25, 0.70, 1.0) if good else Color(1.0, 0.16, 0.06))
