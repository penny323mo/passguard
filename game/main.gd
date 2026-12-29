extends Node3D
## M0 prototype. Modes: play (default), demo, bench, shot. Arguments after "--": mode= count= crowd=r3|r1 secs= out= seed= lod= shots=t1,t2 scale=
var sim: Sim; var conf: Dictionary; var env: BattleEnv; var fx: Fx; var crowd: Node3D; var cam: Camera3D; var arg := {"mode": "play", "count": "160", "crowd": "r3", "secs": "60", "out": "", "seed": "12345", "lod": "1", "shots": "", "scale": "1.0", "skip": "0", "load": "1", "dense": "0", "auto": "0", "shoton": "", "look": "", "fixed": "1", "phone": "0", "top": "0", "live": "", "x": ""}
static var again := {} # options chosen with the on-screen test buttons, kept across a restart
var acc := 0.0; var clock := 0.0; var held := -1; var touch_at := -1; var lat: Array[float] = []; var hud: Label; var rng := RandomNumberGenerator.new(); var script_i := 0; var rec := {}; var target := 160; var wave := 0; var hand: Node2D; var hand_pos := Vector2(-999, -999); var shots: Array = []; var saved_at := -1.0; var drag_to := Vector2.ZERO

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("=", true, 1); arg[p[0]] = p[1] if p.size() > 1 else "1"
	arg.merge(again, true)
	if arg.phone == "1": get_window().borderless = true; get_window().size = Vector2i(1206, 2622); get_window().position = Vector2i.ZERO
	if arg.top == "1": get_window().always_on_top = true; get_window().position = Vector2i(80, 160)
	save = SaveData.load_from(Platform.load_save())
	conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); rng.seed = int(arg.seed); sim = Sim.new(conf, int(arg.seed)); target = int(arg.count)
	var A := UnitAssets.all(arg.crowd == "r1")
	CrowdR3.cheap = not "full" in String(arg.x); UnitAssets.half = not "float" in String(arg.x); if "soft" in String(arg.x): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	CrowdR3.mid = 1 if "fine" in String(arg.x) else 3; env = BattleEnv.new(arg.get("scene", "forest")); add_child(env); crowd = CrowdR3.new(A, int(arg.lod)) if arg.crowd == "r3" else CrowdR1.new(A, int(arg.lod)); add_child(crowd); fx = Fx.new(); add_child(fx)
	var x := String(arg.x).split(",", false) # controlled experiments: switch one cost off at a time
	if "noshadow" in x: env.sun.shadow_enabled = false
	if "nocrowd" in x: crowd.visible = false
	if "nofx" in x: fx.visible = false
	for g in ["plants", "ground", "castle", "rocks"]:
		if "no" + g in x: get_tree().call_group(g, "hide")
	cam = Camera3D.new(); cam.fov = 30.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT; cam.near = 1.0; cam.far = 60.0; add_child(cam); cam.current = true; fx.cam = cam; get_viewport().size_changed.connect(_frame); _frame()
	if arg.mode != "bench": get_viewport().scaling_3d_scale = float(arg.scale)
	var ui := CanvasLayer.new(); add_child(ui); var tr_ := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = [Color(0.05, 0.055, 0.07, 0.0), Color(0.05, 0.055, 0.07, 0.92)]; gt.gradient = gr; gt.fill_to = Vector2(0, 1); tr_.texture = gt; tr_.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); tr_.offset_top = -330; tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(tr_); hud = Label.new(); hud.position = Vector2(48, 150); hud.add_theme_font_size_override("font_size", 40); hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); hud.add_theme_constant_override("outline_size", 12); ui.add_child(hud); hand = _hand(); ui.add_child(hand)
	for s in String(arg.shots).split(",", false): shots.append(float(s))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if "attack" in String(arg.x): # the field as the attacker sees it, to measure what the gatehouse and the lit wall cost
		env.sides(true)
		if "nogate" in String(arg.x): for g in env.gatehouse: g.visible = false
	if arg.mode == "bench": sim.gate_infinite = true; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); _bench_setup()
	elif arg.mode == "demo": sim.gate_infinite = true; _demo_setup()
	else: _play_setup(); _buttons(ui)
	if arg.mode == "bench" and arg.fixed == "1": # draw at the exact phone pixel count, whatever the desktop window size; extra copies find the GPU limit above the display refresh rate
		get_viewport().disable_3d = true
		for i in int(arg.load):
			var sv := SubViewport.new(); sv.size = Vector2i(1206, 2622); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.msaa_3d = Viewport.MSAA_DISABLED if "msaa0" in String(arg.x) else Viewport.MSAA_2X; sv.scaling_3d_scale = float(arg.scale); sv.world_3d = get_viewport().world_3d; add_child(sv); var c := Camera3D.new(); c.fov = cam.fov; c.near = cam.near; c.far = cam.far; c.transform = cam.transform; sv.add_child(c); c.current = true; views.append(sv)
		var tr2 := TextureRect.new(); tr2.texture = views[0].get_texture(); tr2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tr2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr2.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(tr2); RenderingServer.viewport_set_measure_render_time(views[0].get_viewport_rid(), true)
	RenderingServer.frame_post_draw.connect(_drawn)
	Platform.ready(ProjectSettings.get_setting("application/config/version"), RenderingServer.get_current_rendering_method())
	for i in int(float(arg.skip) * 60): _script(); sim.step(); sim.events.clear(); clock += Sim.DT

func _frame() -> void:
	var vs := get_viewport().get_visible_rect().size; env.place(cam, vs)
	if button_box: var half := minf(vs.x - 60.0, 1300.0) * 0.5; button_box.offset_left = -half; button_box.offset_right = half
	if arg.look != "": var v := String(arg.look).split_floats(","); _look(v[0], v[1], v[2])

func _hand() -> Node2D:
	var n := Node2D.new(); n.visible = false; var c := Polygon2D.new(); var p := PackedVector2Array(); for i in 32: p.append(Vector2(cos(i * TAU / 32), sin(i * TAU / 32)) * 46.0)
	c.polygon = p; c.color = Color(1, 1, 1, 0.38); n.add_child(c); var l := Line2D.new(); l.points = p; l.closed = true; l.width = 6; l.default_color = Color(1, 1, 1, 0.9); n.add_child(l); return n

func _look(lx: float, ld: float, zoom: float) -> void: # same camera angle and lens, only closer
	var f := -cam.basis.z; cam.position = Vector3(lx, 0.25, -ld) - f * 15.0 * zoom; cam.near = 0.3

func ground(p: Vector2) -> Vector2:
	var o := cam.project_ray_origin(p); var r := cam.project_ray_normal(p); var q := o + r * (-o.y / r.y); return Vector2(q.x, -q.z)

# ------------------------------------------------------------ input: drag a squad at any time, also in melee
var finger := -1
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and (e.index == finger or finger < 0 and e.pressed):
		finger = e.index if e.pressed else -1
		var g := ground(e.position)
		if e.pressed:
			held = sim.friend_squad_near(g.x, g.y)
			if held >= 0: sim.cmd_lift(held); touch_at = Time.get_ticks_usec(); _hover(g)
		elif held >= 0: sim.cmd_drop(held, g.x, g.y); held = -1; _hover(Vector2(99, 99))
	elif e is InputEventScreenDrag and e.index == finger and held >= 0: var g := ground(e.position); sim.cmd_drag(held, g.x, g.y + 0.15); _hover(g)
	elif e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_5: sim.cmd_cavalry(e.keycode - KEY_1)

func _hover(g: Vector2) -> void:
	var c := sim.cell_at(g.x, g.y); var state := 0.0
	if c >= 0 and held >= 0: var o := sim.squad_at(c, held); state = 0.0 if o < 0 else (1.0 if sim.squads[o].kind == sim.squads[held].kind and sim.squads[o].tier == 1 and sim.squads[held].tier == 1 else 0.0)
	env.grid_mat.set_shader_parameter("lit", Vector4(c % 5, c / 5, state, 0) if c >= 0 else Vector4(-1, -1, 0, 0))

func _drawn() -> void:
	if touch_at > 0: lat.append((Time.get_ticks_usec() - touch_at) / 1000.0); touch_at = -1

# ------------------------------------------------------------ scenarios
func _foes_at(k: int, cx: float, dep: float, c: int, r: int) -> void: sim.add_foes(k, cx, dep, c, r)
func _wave(dep := 15.0) -> void:
	var L := [-1.9, -0.65, 0.65, 1.9]; var pick := wave % 6; wave += 1
	match pick:
		0: _foes_at(3, L[0], dep, 3, 3); _foes_at(4, L[2], dep, 3, 2)
		1: _foes_at(4, L[1], dep, 3, 3); _foes_at(3, L[3], dep, 3, 3)
		2: _foes_at(5, L[0] + 0.3, dep, 2, 1); _foes_at(3, L[2], dep, 3, 3)
		3: _foes_at(3, L[1], dep, 3, 3); _foes_at(4, L[3], dep, 3, 2)
		4: _foes_at(4, L[0], dep, 3, 3); _foes_at(5, L[3] - 0.3, dep, 2, 1)
		5: _foes_at(3, L[3], dep, 3, 3); _foes_at(3, L[0], dep, 3, 2)
var button_box: HBoxContainer; var tele := Telemetry.new()
func _buttons(ui: CanvasLayer) -> void:
	## Test buttons for the prototype only. Cards and kill drops (DEC-001) are M1 work and are not simulated here.
	var box := HBoxContainer.new(); box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); box.offset_top = -230; box.offset_bottom = -110; button_box = box; box.add_theme_constant_override("separation", 16); ui.add_child(box); _frame()
	for b: Array in [["弓兵", func() -> void: _reserve(0)], ["盾兵", func() -> void: _reserve(1)], ["騎兵", _best_charge], ["一般", func() -> void: again = {"dense": "0"}; get_tree().reload_current_scene()], ["160 人", func() -> void: again = {"dense": "1"}; get_tree().reload_current_scene()], ["測試", Platform.open_tests]]:
		if b[0] == "測試" and not Platform.web(): continue
		var n := Button.new(); n.text = b[0]; n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; n.focus_mode = Control.FOCUS_NONE; n.add_theme_font_size_override("font_size", 40); n.pressed.connect(b[1]); box.add_child(n)
func _reserve(k: int, tier := 1) -> bool:
	for c: int in ([1, 3, 2, 0, 4, 6, 8] if k == 1 else [6, 8, 7, 5, 9, 2]):
		if sim.squad_at(c) < 0 and not (held >= 0 and sim.squads[held].origin == c): sim.add_friend(k, c, tier); sim.events.append([Sim.Ev.DROP, sim.cell_x(c), sim.cell_d(c), 0]); return true
	return false
func _best_charge() -> void:
	var n := [0, 0, 0, 0, 0]
	for i in sim.n: if sim.foe[i] and sim.alive[i] and sim.d[i] < 8.0: n[clampi(int(floor(sim.x[i] + 2.5)), 0, 4)] += 1
	sim.cmd_cavalry(n.find(n.max()), 3)

# ------------------------------------------------------------ autoplay: a scripted player that only uses touch events and the test buttons
var bot := {"next": 1.5, "t0": -1.0, "a": Vector2.ZERO, "b": Vector2.ZERO, "charge": 5.0, "help": 3.0, "n": 0}
func _touch(g: Vector2, down: bool, move := false) -> void:
	var p := get_viewport().get_final_transform() * cam.unproject_position(Vector3(g.x, 0, -g.y)); var e: InputEvent
	if move: e = InputEventScreenDrag.new()
	else: e = InputEventScreenTouch.new(); e.pressed = down
	e.index = 0; e.position = p; Input.parse_input_event(e); hand.visible = down or move; hand.position = cam.unproject_position(Vector3(g.x, 0, -g.y))
func _bot() -> void:
	if bot.t0 >= 0.0:
		var u := clampf((clock - bot.t0) / 0.8, 0.0, 1.0); u = u * u * (3.0 - 2.0 * u); var g: Vector2 = bot.a.lerp(bot.b, u)
		if clock - bot.t0 > 0.95: _touch(bot.b, false); bot.t0 = -1.0; bot.next = clock + 2.6
		else: _touch(g, true, true)
		return
	if clock > bot.charge: _best_charge(); bot.charge = clock + 9.0
	elif clock > bot.help:
		bot.help = clock + 2.0
		if sim.live_friend < 30: _reserve(bot.n % 2); bot.n += 1
	elif clock > bot.next:
		var own := {}; for id: int in sim.mine: if not sim.squads[id].dead and sim.squads[id].kind != 2: own[sim.squads[id].cell] = sim.squads[id]
		for a: int in own: # merge equal small squads first
			for b: int in own:
				if a != b and own[a].kind == own[b].kind and own[a].tier == 1 and own[b].tier == 1: bot.a = Vector2(sim.cell_x(a), sim.cell_d(a)); bot.b = Vector2(sim.cell_x(b), sim.cell_d(b)); bot.t0 = clock; _touch(bot.a, true); return
		for a: int in own: # otherwise pull an engaged guard squad to a free front cell
			if own[a].kind == 1:
				for c: int in [2, 1, 3, 0, 4]: if not own.has(c) and c != a: bot.a = Vector2(sim.cell_x(a), sim.cell_d(a)); bot.b = Vector2(sim.cell_x(c), sim.cell_d(c)); bot.t0 = clock; _touch(bot.a, true); return
		bot.next = clock + 1.0

func _play_setup() -> void:
	if arg.dense == "1": sim.gate_infinite = true; sim.add_friend(1, 1); sim.add_friend(1, 2); sim.add_friend(1, 3); sim.add_friend(0, 6, 2); sim.add_friend(0, 8, 2); _fill(136); return
	sim.add_friend(0, 5); sim.add_friend(0, 6); sim.add_friend(1, 2); sim.add_friend(1, 3); sim.add_friend(0, 8, 2)
	for i in 7: _wave(6.0 + i * 1.45)

func _fill(foes: int) -> void:
	## Squads of 9, 6 and 2 giants in staggered ranks over the whole visible depth.
	var left := foes; var dep := 2.9; var r := 0; var ranks := maxi(1, ceili(foes / 21.0)); var gap := clampf(11.6 / ranks, 1.35, 2.0)
	while left > 0:
		for c in 3:
			if left <= 0: break
			var cx: float = [-1.95, 0.0, 1.95][c] + [0.0, 0.45, -0.4][r % 3] * (0.6 if c != 1 else 1.0); var k: int = [3, 4, 5, 4, 3, 3, 4, 5][(r * 3 + c) % 8]
			if k == 5 and left >= 2: _foes_at(5, clampf(cx, -1.8, 1.8), dep + 0.3, 2, 1); left -= 2
			else: var q := mini(left, 9); k = mini(k, 4); _foes_at(k, cx, dep + (0.35 if c == 1 else 0.0), 3 if q % 3 == 0 else q, q / 3 if q % 3 == 0 else 1); left -= q
		dep += gap; r += 1
func _bench_setup() -> void:
	## 160 = 32 friends (2 x 9 archers, 9 guards, 3 guards, 2 lancers on average) and at least 128 enemies
	var f: int = {30: 9, 60: 15, 120: 24, 160: 30, 200: 36}.get(target, 30); rec.friends = f; var plan := [[1, 2, 2], [0, 7, 2], [0, 5, 2], [1, 3, 1], [0, 9, 1], [1, 1, 1]]; rec.plan = []; var n := 0
	for p: Array in plan:
		var c: int = 9 if p[2] == 2 else 3
		if n + c <= f: rec.plan.append(p); n += c
	for p: Array in rec.plan: sim.add_friend(p[0], p[1], p[2])
	rec.friends = n; _fill(target - n); rec.t0 = Time.get_ticks_usec()
	for k: String in SER: var p := PackedFloat32Array(); p.resize(int(arg.secs) * 126 + 4000); ser.append(p) # fixed size, so that logging does not look like a memory leak
	if arg.out != "": csv = FileAccess.open(String(arg.out).get_basename() + "_per_second.csv", FileAccess.WRITE)
	_row("t_s,frames,frame_ms_max,live_min,live_max,friend_min,foe_min,heavy_min,arrows_min,arrows_real_max,blasts_last_1s,corpses,attacking,kills,static_mem_mb,video_mem_mb")
const SER: Array[String] = ["frame", "render_cpu", "render_gpu", "anim_update", "instance_write", "sim_step"]
var ser: Array[PackedFloat32Array] = []; var ri := 0; var csv: FileAccess; var rows := PackedStringArray(); var save: SaveData; var last_us := 0; var now := {}; var sec := {}; var allmin := {}; var blast_ticks: Array[int] = []

func _bench_keep() -> void:
	for p: Array in rec.plan: if sim.squad_at(p[1]) < 0: sim.add_friend(p[0], p[1], p[2])
	_refill(5) # P02 needs about 27-32 friends at all times
	if sim.tick % 420 == 200: sim.cmd_cavalry(int(sim.tick / 420) % 5, 3)

func _refill(every: int) -> void:
	for id: int in sim.mine: # squads are topped up so that the load stays constant
		var s: Dictionary = sim.squads[id]; var full: int = 3 if s.get("tier", 1) == 1 else 9
		if s.dead or s.kind == 2: continue
		var have := {}; for i: int in s.m: if sim.alive[i]: have[sim.slot[i]] = 1
		if have.size() < full and sim.tick % every == 0:
			for sl in full: if not have.has(sl): var i := sim.spawn(s.kind, false, sim.cell_x(s.cell) + sim.slot_off(s.tier, sl).x, -0.2, id, sl); if i >= 0: s.m.append(i); break

func _top_up() -> void:
	## Holds the approved P02 load after every simulation step. Extra arrows and blasts are drawn like real ones but do no damage.
	var fr := 0; var lf := 0; var heavy := 0; var corpses := 0; var attacking := 0
	for i in sim.n:
		if not sim.used[i]: continue
		if not sim.alive[i]: corpses += 1; continue
		if sim.st[i] == Sim.St.ATTACK or sim.st[i] == Sim.St.CHARGE or sim.tgt[i] >= 0: attacking += 1
		if sim.foe[i]: lf += 1; heavy += 1 if sim.kind[i] == Sim.Kind.GIANT else 0
		else: fr += 1
	var real := sim.proj.size()
	if target >= 120:
		while sim.proj.size() < 48: var fx_ := rng.randf_range(-2.4, 2.4); sim.proj.append({"x0": fx_, "d0": 0.6, "x1": fx_ + rng.randf_range(-1.0, 1.0), "d1": rng.randf_range(4.0, 8.0), "t": rng.randf() * 0.4, "dur": 0.55, "tgt": 0, "gen": -1, "dmg": 0.0, "h1": 0.1, "extra": true})
		if sim.tick % 24 == 0:
			for q in 2: sim.events.append([Sim.Ev.SLAM, rng.randf_range(-2.4, 2.4), rng.randf_range(2.0, 8.0), 0]); blast_ticks.append(sim.tick)
	real = 0
	for p: Dictionary in sim.proj: if not p.has("extra"): real += 1
	while not blast_ticks.is_empty() and blast_ticks[0] <= sim.tick - 60: blast_ticks.pop_front()
	var want_heavy := int(20.0 * target / 160.0) + 1; var miss := maxi(maxi(target - fr - lf, int(target * 130 / 160.0) - lf), want_heavy - heavy)
	for j in maxi(miss, 0): # reinforcements enter at the far edge in the same step, so the load never dips
		var k: int = [3, 4][int(sim.rnd() * 2.0)]; if heavy < want_heavy: k = 5; heavy += 1
		sim.add_foes(k, sim.rnd() * 5.0 - 2.5, 13.0 + sim.rnd() * 2.2, 1, 1); lf += 1
	now = {"live": fr + lf, "friend": fr, "foe": lf, "heavy": heavy, "arrows": sim.proj.size(), "real": real, "corpses": corpses, "attacking": attacking}

var tl: Array = []
func _demo_setup() -> void:
	if arg.dense == "1": # 27 friends against at least 128 enemies in formations
		sim.add_friend(1, 1); sim.add_friend(1, 2); sim.add_friend(1, 3); sim.add_friend(0, 6, 2); sim.add_friend(0, 8, 2); _fill(136); tl = [[2.2, "cav", 2], [4.2, "drag", 3, 1], [6.6, "cav", 3], [8.6, "drag", 1, 3], [11.0, "cav", 1]]; return
	sim.add_friend(0, 5); sim.add_friend(0, 6); sim.add_friend(1, 1); sim.add_friend(1, 3); sim.add_friend(0, 8)
	_foes_at(3, -1.0, 5.6, 3, 2); _foes_at(4, 1.1, 6.2, 3, 2); _foes_at(3, 1.9, 8.0, 3, 3); _foes_at(4, -1.6, 8.2, 3, 3); _foes_at(5, 0.4, 9.2, 2, 1); _foes_at(3, -0.6, 10.6, 3, 3); _foes_at(4, 1.4, 11.2, 3, 3); _foes_at(3, -2.0, 11.4, 3, 3); _foes_at(3, 0.6, 13.0, 3, 3); _foes_at(4, -1.2, 13.6, 3, 3); _foes_at(5, 1.8, 14.2, 2, 1)
	# time, action, from cell, to cell
	tl = [[3.0, "drag", 5, 6], [7.5, "drag", 8, 9], [10.5, "cav", 1], [13.0, "drag", 1, 3], [16.5, "drag", 6, 7], [19.0, "add", 1, 1], [20.0, "cav", 3], [22.5, "drag", 3, 2], [25.0, "add", 0, 8], [27.0, "drag", 9, 8], [29.0, "cav", 2], [33.0, "drag", 1, 0]]
var act: Array = []
func _hold_160() -> void:
	## Test mode: both sides are reinforced. Friends stay near the 27-32 of P02.
	if sim.live_friend < 33: _refill(20)
	if sim.tick % 45 == 0 and sim.live_friend < 27: _reserve(0 if sim.squad_at(6) < 0 or sim.squad_at(8) < 0 else 1, 2)
	## New squads march in at the far edge whenever fewer than 160 are alive or fewer than 128 are enemies.
	if sim.tick < 2: return
	var L := [-1.9, -0.65, 0.65, 1.9]; var need := maxi(maxi(128 - sim.live_foe, 160 - sim.live_foe - sim.live_friend), 0)
	while need > 0:
		wave += 1; var k: int = [3, 4, 3, 5, 4, 3, 4][wave % 7]; var c := 2 if k == 5 else 3; var rows := 1 if k == 5 else 3; _foes_at(k, L[(wave * 3) % 4] * (0.85 if k == 5 else 1.0), 13.4 + sim.rnd() * 1.4, c, rows); need -= c * rows; sim.live_foe += c * rows
func _script() -> void:
	if arg.mode == "bench": _bench_keep(); return
	if arg.mode == "play":
		if arg.auto == "1": _bot()
		if arg.dense == "1": _hold_160(); return
		if sim.gate_hp > 0 and sim.tick % 270 == 0 and sim.live_foe < 110: _wave()
		return
	if arg.dense == "1" and sim.tick > 1:
		_hold_160()
	elif arg.dense != "1" and sim.tick % 210 == 0 and sim.live_foe < 118: _wave()
	if not tl.is_empty() and clock >= tl[0][0]:
		var a: Array = tl.pop_front()
		match a[1]:
			"cav": sim.cmd_cavalry(a[2])
			"add": if sim.squad_at(a[3]) < 0: sim.add_friend(a[2], a[3]); sim.events.append([Sim.Ev.DROP, sim.cell_x(a[3]), sim.cell_d(a[3]), 0])
			"drag": var id := sim.squad_at(a[2]); if id >= 0: held = id; act = [clock, a[2], a[3]]; sim.cmd_lift(id)
	if held >= 0 and not act.is_empty():
		var u := clampf((clock - act[0]) / 0.75, 0.0, 1.0); u = u * u * (3.0 - 2.0 * u); var g := Vector2(lerpf(sim.cell_x(act[1]), sim.cell_x(act[2]), u), lerpf(sim.cell_d(act[1]), sim.cell_d(act[2]), u) + 0.5 * sin(PI * u)); sim.cmd_drag(held, g.x, g.y); _hover(g); hand.visible = true; hand.position = cam.unproject_position(Vector3(g.x, 0.1, -g.y + 0.1))
		if clock - act[0] > 0.85: sim.cmd_drop(held, g.x, g.y); held = -1; act = []; hand.visible = false; _hover(Vector2(99, 99))

func _process(dt: float) -> void:
	var step_dt := minf(dt, 0.1); acc += step_dt; var us := 0.0; var k := 0
	if "freeze" in String(arg.x): acc = 0.0; step_dt = 0.0 # a fixed picture for visual comparison
	while acc >= Sim.DT and k < 5:
		_script(); sim.step(); us += sim.us_last; acc -= Sim.DT; clock += Sim.DT; k += 1
		if arg.mode == "bench": _top_up()
	if k == 5: acc = 0.0
	for e: Array in sim.events: fx.event(e)
	sim.events.clear(); var a := acc / Sim.DT; crowd.refresh(sim, a, step_dt); fx.refresh(sim, a, step_dt)
	if arg.mode == "bench": _measure(us, k)
	else:
		var row := tele.frame(us, k, crowd.us_anim, crowd.us_write, get_viewport())
		if not row.is_empty(): row.merge({"live": sim.live_foe + sim.live_friend, "foe": sim.live_foe, "kills": sim.kills, "clock": snappedf(clock, 0.1), "squads": sim.squads.size(), "gate": sim.gate_hp}); Platform.tick(JSON.stringify(row))
		hud.text = "PassGuard M0　技術試作　%s\n敵 %d　我 %d　活兵 %d　擊殺 %d\n%d FPS" % [ProjectSettings.get_setting("application/config/version"), sim.live_foe, sim.live_friend, sim.live_foe + sim.live_friend, sim.kills, Engine.get_frames_per_second()]
		if arg.mode == "play": hud.text += "　測試模式：自動補兵、城門不扣血" if sim.gate_infinite else ("　城門 %d　最佳 %d" % [sim.gate_hp, save.best_kills("normal")] if sim.gate_hp > 0 else "　城門失守，按「一般」重開")
	if arg.shoton != "" and clock > float(arg.skip) + 0.3 and shots.is_empty():
		for i in sim.n:
			if sim.alive[i] and arg.shoton == "slam" and sim.kind[i] == Sim.Kind.GIANT and sim.st[i] == Sim.St.ATTACK and sim.st_t[i] > 0.82 and sim.tgt[i] >= 0: shots = [clock]; arg.shoton = ""; print("slam at %.2f" % clock); if arg.look != "": _look(sim.x[i], sim.d[i] - 0.3, float(String(arg.look).split(",")[2])); break
	if arg.mode == "play" and arg.auto != "1" and sim.kills > save.best_kills("dense" if arg.dense == "1" else "normal") and (saved_at < 0.0 or clock - saved_at > 5.0 or sim.gate_hp <= 0): saved_at = clock; save.set_best_kills("dense" if arg.dense == "1" else "normal", sim.kills); Platform.store_save(save.pack())
	if not shots.is_empty() and clock >= shots[0]: var t: float = shots.pop_front(); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s_%05.1f.png" % [arg.out, t])
	if arg.mode == "bench" and Engine.get_process_frames() % 300 == 0: print("t=%.1f clock=%.1f frame=%d live=%d squads=%d fx=%d proj=%d" % [(Time.get_ticks_usec() - int(rec.t0)) / 1e6, clock, Engine.get_process_frames(), sim.live_foe + sim.live_friend, sim.squads.size(), fx.P.size(), sim.proj.size()])
	if arg.live != "" and clock > float(arg.live): get_tree().quit()
	if arg.mode != "play" and clock > float(arg.secs) or arg.mode == "bench" and Time.get_ticks_usec() - int(rec.t0) > (float(arg.secs) * 1.5 + 10) * 1e6: _finish()

func _row(s: String) -> void:
	rows.append(s); if csv: csv.store_line(s); csv.flush()
func _measure(us: float, k: int) -> void:
	## Frame time is the wall-clock interval between frames, not the engine delta, which may be smoothed.
	var u := Time.get_ticks_usec(); var ms := (u - last_us) / 1000.0; last_us = u; var t := (u - int(rec.t0)) / 1e6; hud.text = ""
	if t < 3.0 or now.is_empty(): return
	if t > 5.0 and int(t * 2.0) != rec.get("tp", 0): # a scripted touch lifts an engaged squad every two seconds, through the real input path
		rec.tp = int(t * 2.0); var ph := int(rec.tp) % 4
		if ph < 2: var ev := InputEventScreenTouch.new(); ev.position = get_viewport().get_final_transform() * cam.unproject_position(Vector3(0, 0, -1.5)); ev.pressed = ph == 0; Input.parse_input_event(ev)
	var vp := _view().get_viewport_rid(); var v := [ms, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vp), crowd.us_anim / 1000.0, crowd.us_write / 1000.0, us / maxi(k, 1) / 1000.0 if k > 0 else rec.get("ls", 0.0)]
	rec.ls = v[5]
	if ri < ser[0].size():
		for q in 6: ser[q][ri] = v[q]
		ri += 1
	rec.draws = maxf(rec.get("draws", 0), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)); rec.prims = maxf(rec.get("prims", 0), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if sec.is_empty(): sec = {"at": int(t), "f": 0, "mx": 0.0, "live": 9999, "livemax": 0, "friend": 9999, "foe": 9999, "heavy": 9999, "arrows": 9999, "real": 0}
	sec.f += 1; sec.mx = maxf(sec.mx, ms); sec.livemax = maxi(sec.livemax, now.live); sec.real = maxi(sec.real, now.real)
	for key: String in ["live", "friend", "foe", "heavy", "arrows"]: sec[key] = mini(sec[key], now[key]); allmin[key] = mini(allmin.get(key, 9999), now[key])
	allmin.livemax = maxi(allmin.get("livemax", 0), now.live)
	if int(t) != sec.at:
		if t > 5.0: allmin.blasts = mini(allmin.get("blasts", 9999), blast_ticks.size()); allmin.corpse_sum = allmin.get("corpse_sum", 0) + now.corpses; allmin.att_sum = allmin.get("att_sum", 0) + now.attacking; allmin.secs = allmin.get("secs", 0) + 1
		_row("%d,%d,%.2f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.2f,%.1f" % [sec.at, sec.f, sec.mx, sec.live, sec.livemax, sec.friend, sec.foe, sec.heavy, sec.arrows, sec.real, blast_ticks.size(), now.corpses, now.attacking, sim.kills, OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		sec = {}

static func stats(a: PackedFloat32Array, n: int) -> Dictionary:
	var b := a.slice(0, n); var s := 0.0
	for v in b: s += v
	b.sort(); var q := func(p: float) -> float: return b[clampi(int(p * (n - 1)), 0, n - 1)]
	return {"mean": s / maxi(n, 1), "p50": q.call(0.5), "p95": q.call(0.95), "p99": q.call(0.99), "p999": q.call(0.999), "max": q.call(1.0)}
static func pct(a: Array, p: float) -> float: var b := a.duplicate(); b.sort(); return b[clampi(int(p * (b.size() - 1)), 0, b.size() - 1)] if b.size() > 0 else 0.0
var views: Array[SubViewport] = []
func _view() -> Viewport: return views[0] if not views.is_empty() else get_viewport()
func _pixels() -> Vector2i: return views[0].size if not views.is_empty() else get_window().size
var ended := false
func _finish() -> void:
	if ended: return
	ended = true
	if arg.mode == "bench":
		var fr := stats(ser[0], ri); var c := [0, 0, 0, 0]
		for q in ri: var v := ser[0][q]; c[0] += int(v > 16.7); c[1] += int(v > 25.0); c[2] += int(v > 33.5); c[3] += int(v > 50.0)
		var ns: int = maxi(allmin.get("secs", 1), 1)
		var o := {"count": target, "crowd": arg.crowd, "lod": int(arg.lod), "load": int(arg.load), "sim_seconds": clock, "wall_seconds": (Time.get_ticks_usec() - int(rec.t0)) / 1e6, "measured_frames": ri, "render_px": [int(_pixels().x * float(arg.scale)), int(_pixels().y * float(arg.scale))], "renderer": RenderingServer.get_current_rendering_method(), "build": ProjectSettings.get_setting("application/config/version"), "fps_mean": 1000.0 / fr.mean, "frames_over_16_7ms": c[0], "frames_over_25ms": c[1], "frames_over_33_5ms": c[2], "frames_over_50ms": c[3], "load_min": {"live": allmin.live, "friend": allmin.friend, "foe": allmin.foe, "heavy": allmin.heavy, "arrows": allmin.arrows, "blasts_per_second": allmin.get("blasts", 0)}, "live_max": allmin.livemax, "corpses_mean": allmin.get("corpse_sum", 0) / float(ns), "attacking_or_engaged_mean": allmin.get("att_sum", 0) / float(ns), "kills": sim.kills, "leaks": sim.gate_leaks, "draw_calls": rec.draws, "primitives": rec.prims, "gpu": RenderingServer.get_video_adapter_name(), "engine": Engine.get_version_info().string, "display_refresh_hz": DisplayServer.screen_get_refresh_rate(), "touch_n": lat.size(), "touch_to_frame_submit_ms": {"p50": pct(lat, 0.5), "p95": pct(lat, 0.95), "max": pct(lat, 1.0)}}
		for q in 6: o[SER[q] + "_ms"] = stats(ser[q], ri)
		if Platform.web(): o.per_second = Array(rows); Platform.report(JSON.stringify(o)); return
		var raw := FileAccess.open(String(arg.out).get_basename() + "_frame_ms.f32", FileAccess.WRITE); if raw: raw.store_buffer(ser[0].slice(0, ri).to_byte_array()); raw.close()
		var f := FileAccess.open(arg.out, FileAccess.WRITE); if f == null: printerr("ERROR cannot write ", arg.out); get_tree().quit(1); return
		f.store_string(JSON.stringify(o, " ")); f.close(); print("BENCH ", target, " ", arg.crowd, " fps ", "%.1f" % o.fps_mean, " p95 ", "%.2f" % o.frame_ms.p95)
	get_tree().quit()
