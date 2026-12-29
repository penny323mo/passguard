class_name Arena extends Node3D
## One war of the strategy mode on the screen: it steps a Realm, shows it with the game's own crowd and effects, and turns one finger into orders.
enum At { PLAY, PAUSE, OVER }
var app: Node; var r: Realm; var hud: RealmHud; var at := At.PLAY; var acc := 0.0; var speed := 1; var over := 0.0; var beat := 0.0; var snap := 0.0; var jolt := 0.0
var held := -1; var horn := false; var finger := Vector2.ZERO; var grab := Vector2.ZERO; var rings: Array[MeshInstance3D] = []; var poles: Array[Node3D] = []; var spot: MeshInstance3D; var cloth := {}; var index := -1
func _init(a: Node, realm: Realm) -> void: app = a; r = realm
func _ready() -> void:
	app.get_viewport().disable_3d = false; app._scene("vale"); app._sides(false); app.env.weather("day"); app.crowd.mixed = true; app.crowd.far_from = 99.0; app.crowd.an.cheer = false; app.env.grid.visible = false
	var fx: Fx = app.fx; fx.P.clear(); fx.segs.clear(); fx.spikes.clear(); fx.shards.clear(); fx.lamps.clear(); app.litter.clear(); app.litter.ground(app.env.noise); app.litter.attack = false; app.machines.clear(); app.env.place(app.cam, _vs()); app.scrim.visible = true; app.sfx.muted = false; app.sfx.weather("day"); app.sfx.song("siege")
	hud = RealmHud.new(self); app.layer.add_child(hud); app.layer.move_child(hud, 1); get_viewport().size_changed.connect(_frame)
	for z: Dictionary in r.sites: var m: MeshInstance3D = app.machines.mark(4, Color.WHITE); m.reparent(self); m.position = Vector3(z.x, 0.03, -z.d); m.scale = Vector3(1.28, 1, 1.28); rings.append(m); poles.append(_pole(z))
	spot = app.machines.mark(3, Color.WHITE); spot.reparent(self); spot.visible = false; speed = clampi(int(app.opt.speed), 1, 3); hud.say(Tx.t("r_start"), 4.0); app.sfx.play("start")
func _exit_tree() -> void: app.crowd.far_from = 7.0; if hud: hud.queue_free()
func _vs() -> Vector2: return get_viewport().get_visible_rect().size
func _frame() -> void: app.env.place(app.cam, _vs()); app.env.grid.visible = false
func _pole(z: Dictionary) -> Node3D: ## the standard of whoever holds the ring
	var n := Node3D.new(); add_child(n); n.position = Vector3(z.x, 0, -z.d); var g: Node = load("res://assets/env/spoil_flag.glb").instantiate()
	for m in g.find_children("*", "MeshInstance3D", true, false):
		var c := MeshInstance3D.new(); c.mesh = m.mesh; var k := String(m.name).get_slice("_", 1); c.material_override = app.machines.mats[k]; n.add_child(c)
		if k == "cloth": var own: ShaderMaterial = app.machines.mats[k].duplicate(); c.material_override = own; cloth[n] = own
	g.free(); n.scale = Vector3.ONE * 1.25; return n

func _process(dt: float) -> void:
	dt = minf(dt, 0.1); var run := at != At.PAUSE; var n := 0; var rate := float(speed if held < 0 and not horn else 1) * (0.35 if at == At.OVER and over < 1.2 else 1.0)
	if run:
		acc += dt * rate
		while acc >= Sim.DT and n < 4 * speed: acc -= Sim.DT; n += 1; _step()
		if n >= 4 * speed: acc = 0.0
	var a := acc / Sim.DT if run else 1.0; var v := dt * rate if run else 0.0
	app.crowd.stand_on(app.env.lit); app.crowd.refresh(r, a, v); app.fx.refresh(r, a, v); app.litter.refresh(r, v); app.machines.refresh(r, a, v); app.fx.shine(app.crowd.mats + [app.env.field, app.env.masonry], app.lamps_for(get_viewport().scaling_3d_scale)); _marks(v)
	beat -= dt
	if beat <= 0.0: beat = 0.2; _noise()
	jolt = maxf(0.0, jolt - dt * 3.2); var j := jolt * jolt * 0.055 if app.opt.shake and held < 0 else 0.0; var t := Time.get_ticks_msec() * 0.001; app.cam.h_offset = j * sin(t * 61.0); app.cam.v_offset = j * sin(t * 73.0)
	if at == At.PLAY:
		snap += dt; if snap > 8.0: keep()
	elif at == At.OVER:
		over += dt; if over > 3.0 and over - dt <= 3.0: _result()
var clash := 0.0; var walk := 0.0
func _noise() -> void:
	var men := 0; walk = 0.0
	if at == At.PLAY: for i in r.n: if r.alive[i]: men += int(r.st[i] in [Sim.St.ATTACK, Sim.St.HIT, Sim.St.BLOCK] and r.kind[i] != Sim.Kind.PEASANT); walk += 0.02 * int(r.st[i] == Sim.St.MOVE)
	app.sfx.rumble(Sfx.heat(men), 0.2); app.sfx.tramp(minf(1.0, sqrt(walk)), 0.2)
func _step() -> void:
	if r.out == Realm.Out.RUN: r.step()
	else: r.tick += 1; for i in r.n: r.px[i] = r.x[i]; r.pd[i] = r.d[i]; r.pyaw[i] = r.yaw[i]; if r.used[i]: r.st_t[i] += Sim.DT
	for e: Array in r.events:
		if e[0] == Sim.Ev.GATE:
			if randf() < 0.5: app.fx.chips(Vector3(e[1], 0.3, -float(e[2])), 1, 0.6)
			if randf() < 0.12: app.sfx.play("ram%d" % (randi() % 3), -9.0)
			continue
		app.fx.event(e); app.litter.event(e); app.machines.event(e); if e[0] != Sim.Ev.DROP or app.arg.has("x"): app.sfx.event(e)
		jolt = maxf(jolt, float(app.JOLT.get(int(e[0]), 0.0)) * 0.5)
	r.events.clear()
	for e: Dictionary in r.notes: _note(e)
	r.notes.clear()
func _note(e: Dictionary) -> void:
	var us: bool = e.side == 0; var s: Sfx = app.sfx
	match e.type:
		"ready": if us: s.play("place", -4.0); hud.say(Tx.t("r_ready", Tx.t("r_" + e.what)), 1.4)
		"struck": if us: s.play("horn", 0.0, 1.3); hud.say(Tx.t("r_struck"), 2.4, true); Platform.vibrate(40)
		"age": s.play("enchant" if us else "horn", 0.0, 1.0 if us else 0.7); var n: String = Tx.t("r_age_%d" % r.side[e.side].age); hud.say(Tx.t("r_age_us", n) if us else Tx.t("r_age_foe", [n, Tx.t("r_" + e.mark)]), 3.0, not us); _raise(e.side, e.mark)
		"site": s.play("merge" if us else "deny"); hud.say(Tx.t("r_site_us" if us else "r_site_foe"), 2.0, not us)
		"holding": s.play("horn"); hud.say(Tx.t("r_hold_us" if us else "r_hold_foe"), 3.0, not us)
		"end": _end(us)
func _raise(_s: int, _m: String) -> void: pass
func _end(won: bool) -> void:
	at = At.OVER; over = 0.0; _drop(); app.save.body.erase("realm"); app._store(); app.sfx.song(""); app.sfx.play("win" if won else "lose"); app.sfx.play("cheer" if won else "fall"); app.crowd.an.cheer = won
	if r.why == "keep": var p := r.keep_at(1 if won else 0); app.fx.breach(Vector3(p.x, 0.3, -p.y)); app.sfx.play("breach"); jolt = 1.0; for q in 3: app.fx.event([Sim.Ev.BOOM, p.x + (q - 1) * 0.7, p.y, 0])
func _result() -> void: hud.visible = false; app.menus.realm_result(r)
func keep() -> void: snap = 0.0; if r.out == Realm.Out.RUN and not app.arg.has("tour"): app.save.body.realm = r.freeze(); app._store()
func pause() -> void: if at == At.PLAY: _drop(); at = At.PAUSE; keep(); app.menus.realm_paused()
func resume() -> void: app.menus.close(); at = At.PLAY
func faster() -> void: speed = speed % 3 + 1; app.opt.speed = speed; app.save.body.settings = app.opt.duplicate(); app._store(); app.sfx.play("tap")

const DYE := [Color(0.085, 0.145, 0.27), Color(0.30, 0.045, 0.035), Color(0.30, 0.28, 0.24)]
func _marks(_dt: float) -> void:
	for i in r.sites.size():
		var z: Dictionary = r.sites[i]; var m: ShaderMaterial = rings[i].material_override; var c := Color(0.35, 0.68, 1.0, 0.9) if z.take > 0.0 else Color(1.0, 0.30, 0.14, 0.9); if absf(z.take) < 0.02: c = Color(0.9, 0.82, 0.62, 0.5)
		m.set_shader_parameter("col", c); m.set_shader_parameter("k", absf(z.take)); var n: Node3D = poles[i]; n.visible = z.own >= 0; if z.own >= 0: cloth[n].set_shader_parameter("dye", DYE[z.own])
	var on := held >= 0 or horn; spot.visible = on and hud.over(finger) == ""
	if spot.visible: var g := goal(finger); var hot := aim(g); spot.position = Vector3(g.x, 0.035, -g.y); spot.scale = Vector3(0.8, 1, 0.8) if held >= 0 else Vector3(1.7, 1, 0.9); spot.material_override.set_shader_parameter("col", Color(1.0, 0.45, 0.12) if hot == "r_storm" else Color(0.30, 0.72, 1.0)); spot.material_override.set_shader_parameter("k", 0.3)
func goal(p: Vector2) -> Vector2: var g: Vector2 = app.ground(p + Vector2(0, -60)); return Vector2(clampf(g.x, -3.7, 3.7), clampf(g.y, 1.5, Realm.LONG - 1.5))
func aim(g: Vector2) -> String: ## what the order under the finger would mean
	if held >= 0 and r.squads[held].kind == Sim.Kind.PEASANT: var nd := r.node_near(g, 0); return "r_" + Realm.STOCK[r.nodes[nd].what] if nd >= 0 else "r_go"
	if g.distance_to(r.keep_at(1)) < 3.0: return "r_storm"
	for z: Dictionary in r.sites: if g.distance_to(Vector2(z.x, z.d)) < 1.0: return "r_take"
	return "r_go"
func _drop() -> void: held = -1; horn = false; index = -1; hud.pressed("")
func _unhandled_input(e: InputEvent) -> void:
	if at == At.OVER and over > 1.0 and over < 3.0 and e is InputEventScreenTouch and e.pressed: over = 2.99; return
	if at != At.PLAY: return
	if e is InputEventScreenTouch:
		if e.pressed and index < 0: index = e.index; _press(e.position)
		elif not e.pressed and e.index == index: index = -1; _release(e.position)
	elif e is InputEventScreenDrag and e.index == index: finger = e.position
func _press(p: Vector2) -> void:
	finger = p; grab = p; var what := hud.over(p); hud.pressed(what)
	if what == "all": horn = true; app.sfx.play("pick"); return
	if what != "": return
	var q := r.squad_near(app.ground(p), 0, 0.85)
	if q >= 0: held = q; app.sfx.play("pick")
func _release(p: Vector2) -> void:
	finger = p; var what := hud.over(p); var was := hud.down; var tap := p.distance_to(grab) < 40.0
	if horn:
		if what == "": r.send_all(0, goal(p)); app.sfx.play("horn", -4.0); Platform.vibrate(20)
		elif tap: r.send_all(0, Vector2(0, 3.2)); app.sfx.play("horn", -6.0, 0.85); hud.say(Tx.t("r_home"), 1.4)
	elif held >= 0:
		if tap:
			var k: String = Realm.kind_name(r.squads[held].kind); hud.say(Tx.t("r_" + k) + "：" + Tx.t("r_" + k + "_d"), 2.4)
		elif what == "": _said(r.send(held, goal(p)), "place")
	elif was != "" and was == what:
		if was == "rise": hud.choosing = not hud.choosing and r.side[0].age < 3 and r.side[0].rise.is_empty(); app.sfx.play("tap")
		elif was.begins_with("mark_"):
			_said(r.rise(0, was.trim_prefix("mark_")), "place"); hud.choosing = r.side[0].rise.is_empty()
		else: _said(r.train(0, was), "card")
	elif was == "" and hud.choosing: hud.choosing = false
	_drop()
func _said(no: String, good: String) -> void: ## an order was carried out, or why not
	if no == "": app.sfx.play(good, -3.0); Platform.vibrate(12)
	else: app.sfx.play("deny"); hud.say(Tx.t("r_no_" + no), 1.5, true)
