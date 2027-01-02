class_name SagaWar extends CampWar
## A chapter of the campaign on the screen (PG-REQ-372 to 375): the captains in their own bodies, the eye that goes to a duel, and what is said.
var s: Saga; var was := 0.0; var aim := 0.0; var fast := 1 ## how fast the time went before a duel, in which there must be time to read the man
func _init(a: Node, c: Saga) -> void: super(a, c); s = c
func _ready() -> void:
	for w: String in s.S.chapters[s.chap].get("on_field", s.S.chapters[s.chap].cast): var D: Dictionary = s.S.officers[w]; app.crowd.guest(D.pic, D.moves)
	super(); _bodies()
func _exit_tree() -> void: app.crowd.an.skin.clear(); super()
func _face() -> CampHud: return SagaHud.new(self)
func _result() -> void: app.menus.saga_result(s)
func _told(won: bool) -> void: app.saga_told(s, won)
func keep() -> void: snap = 0.0; remember(); if r.out == Camp.Out.RUN: app.save.body.saga_on = r.freeze(); app._store()
func _bodies() -> void:
	var l: Dictionary = app.crowd.an.skin; l.clear()
	for w: String in s.officers:
		var i: int = s.officers[w].i; if i < 0 or s.kind[i] != Sim.Kind.GENERAL: continue
		var D: Dictionary = s.S.officers[w]; var k: int = app.crowd.guest(D.pic, D.moves); l[i] = {"kind": k, "scale": float(D.scale), "contact": float(app.crowd.assets[k].clips.attack.events.contact), "own": float(s.K[Sim.Kind.GENERAL].contact), "pace": s._pace(i, s.squads[s.officers[w].id]), "pass": s.passing() and w in [s.duel.m, s.duel.h]}
func _process(dt: float) -> void:
	_bodies(); if aim > 0.0: tall = lerpf(tall, aim, minf(1.0, dt * 4.0)); if absf(tall - aim) < 0.2: aim = 0.0
	_river(minf(dt, 0.1)); super(dt); _mark()
	if not s.duel.is_empty() and at == At.PLAY and down.is_empty(): to_ = Vector2(s.duel.x, s.duel.d + (0.4 if _vs().y > _vs().x else 1.5))
var due := false ## a new scene has begun: it is written down, so that a defeat does not send him back to the first
func _mark() -> void:
	if not due or at != At.PLAY or s.out != Camp.Out.RUN or not s.duel.is_empty(): return
	due = false; app.save.body.saga_mark = {"id": s.chap, "goal": s.goal, "text": s.freeze()}; app._store()
# ---------------------------------------------------------------- the great river (PG-REQ-387, 388)
var crew: Array = [] ## those of our boats that are meant; empty = all of them
var mood := [0.0, 0.0, 0.0]; var day := {} ## how far it is misty, and how far it is night, and how much of the sky is lit by fire
var volley: Array = []; var shafts: MultiMesh ## arrows out of the mist: [from, to, how far it has gone]
func boats() -> Array: return s.fleet.filter(func(b: Dictionary) -> bool: return not b.gone and b.own == 0 and b.k in ["straw", "fire"])
func meant() -> Array: var l := boats().filter(func(b: Dictionary) -> bool: return b.lit < 0.0 and (crew.is_empty() or b.id in crew)); return l if not l.is_empty() else boats().filter(func(b: Dictionary) -> bool: return b.lit < 0.0)
func all_boats() -> void:
	crew = []; var c := Vector2.ZERO; var l := meant()
	for b: Dictionary in l: c += Vector2(b.x, b.d) / l.size()
	if not l.is_empty(): go(c)
func _boat_at(p: Vector2) -> Dictionary:
	var best := {}; var bv: float = 78.0 * hud.k
	for b: Dictionary in boats(): var v := spot(Vector2(b.x, b.d), 0.3).distance_to(p); if v < bv: bv = v; best = b
	return best
func _steer(p: Vector2) -> void: ## a finger on a boat takes her alone; anywhere else, those that are meant row there
	var b := _boat_at(p)
	if not b.is_empty() and b.lit < 0.0 and not (crew.size() == 1 and crew[0] == b.id): crew = [b.id]; app.sfx.play("pick"); return
	var g := ground(p); if Fleet.row(s, meant().map(func(o: Dictionary) -> int: return o.id), g): _sign(g); app.sfx.play("place"); Platform.vibrate(12)
func _take(b: Rect2) -> void:
	if boats().is_empty(): super(b); return
	var l := boats().filter(func(o: Dictionary) -> bool: return b.has_point(spot(Vector2(o.x, o.d), 0.3))).map(func(o: Dictionary) -> int: return o.id); if not l.is_empty(): crew = l; app.sfx.play("pick")
func _look() -> void:
	super(); if day.is_empty(): day = {"fog": land.air.fog_light_color, "much": land.air.fog_density, "sun": land.sun.light_color, "power": land.sun.light_energy, "amb": land.air.ambient_light_color, "amp": land.air.ambient_light_energy, "glow": land.air.tonemap_exposure}
	var m: float = mood[0]; var n: float = mood[1]; if m < 0.002 and n < 0.002 and not s.S.chapters[s.chap].has("bank"): return
	var a := land.air; a.fog_light_color = (day.fog as Color).lerp(Color(0.66, 0.69, 0.71), m).lerp(Color(0.060, 0.085, 0.150), n).lerp(Color(0.30, 0.115, 0.045), 0.75 * mood[2]); a.fog_density = lerpf(lerpf(day.much, 0.86, m), 0.62, n); a.fog_depth_begin *= 1.0 - 0.10 * m; a.fog_depth_end *= 1.0 - 0.14 * m
	land.sun.light_color = (day.sun as Color).lerp(Color(0.80, 0.86, 0.92), m).lerp(Color(0.56, 0.70, 1.0), n).lerp(Color(1.0, 0.52, 0.24), 0.62 * mood[2]); land.sun.light_energy = float(day.power) * (1.0 - 0.55 * m) * (1.0 - 0.42 * n); a.ambient_light_color = (day.amb as Color).lerp(Color(0.80, 0.86, 0.92), m).lerp(Color(0.42, 0.55, 0.95), n).lerp(Color(0.95, 0.56, 0.36), 0.40 * mood[2]); a.ambient_light_energy = float(day.amp) * (1.0 + 0.35 * m) * (1.0 + 0.30 * n)
func _river(dt: float) -> void:
	mood[0] = move_toward(mood[0], float(s.feats.has("_mist")), dt * 0.35 if day.size() > 0 and s.clock() > 3.0 else 1.0); mood[1] = move_toward(mood[1], float(s.feats.has("_night")), dt * 0.30 if ["fire", "night", "siege"].any(func(b: String) -> bool: return s.done.has(b) and s.tick - int(s.done[b]) < 1200) else 1.0)
	gust = 1.9 if s.feats.has("_wind") else 1.0; mood[2] = move_toward(mood[2], clampf(s.fires.size() / 45.0 + s.halls.filter(func(h_: Dictionary) -> bool: return h_.get("fire", 0.0) > 0.0).size() * 0.16, 0.0, 0.85) if s.fleet.is_empty() else clampf(s.fleet.filter(func(b: Dictionary) -> bool: return b.k == "war" and b.lit >= 0.0).size() / 14.0, 0.0, 1.0) * (1.0 if s.goal == "s4_g5" else 0.45), dt * 0.25) # once over the water it is a glow in the sky behind them
	if s.fleet.is_empty(): return
	land.sail(s.fleet, s.clock() + acc); app.fx.wind = 0.0 if not s.feats.has("_wind") else 0.32
	if shafts == null:
		shafts = MultiMesh.new(); shafts.transform_format = MultiMesh.TRANSFORM_3D; shafts.mesh = app.fx.ar.mesh; shafts.instance_count = 220; var m := MultiMeshInstance3D.new(); m.multimesh = shafts; var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.albedo_color = Color(0.55, 0.50, 0.46); mt.disable_fog = true; m.material_override = mt; m.custom_aabb = land.whole(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	if at == At.PLAY: for v: Array in volley: v[2] += dt * float(speed) / 1.15
	volley = volley.filter(func(v: Array) -> bool: return v[2] < 1.0); var k := 0
	for v: Array in volley:
		if v[2] < 0.0 or k >= 220: continue
		var f := func(t: float) -> Vector3: return (v[0] as Vector3).lerp(v[1], t) + Vector3(0, 4.0 * 2.6 * t * (1.0 - t), 0)
		var p: Vector3 = f.call(v[2]); var q: Vector3 = f.call(v[2] + 0.03); shafts.set_instance_transform(k, Transform3D(Basis.looking_at(q - p, Vector3.RIGHT).scaled(Vector3.ONE * 2.1), p)); k += 1
	shafts.visible_instance_count = k
func _alive(v: float) -> void:
	super(v); if v <= 0.0 or s.fleet.is_empty(): return
	var bank: float = Fleet.bank(s); var heard := false
	if mood[0] > 0.1: # the mist goes over the water in banks
		for i in 2: if randf() < 0.55: var o := Vector3(focus.x + randf_range(-1.0, 1.0) * tall, 0.7, -focus.y + randf_range(-0.7, 0.7) * tall); app.fx.add(o, Vector3(0.45, 0.0, 0), 5.0, tall * 0.22, tall * 0.36, Color(0.80, 0.83, 0.85, 0.20 * mood[0]), 0.0, 0.0, 0.0, true)
	for b: Dictionary in s.fleet:
		if b.gone: continue
		var o := Vector3(b.x, 0.25, -float(b.d)); var see := Vector2(b.x, b.d).distance_to(focus) < tall * 1.25
		if b.k == "straw" and bank - b.d < 21.0 and volley.size() < 200 and float(b.s0 if b.face > 0 else b.s1) < Fleet.FULL + 1.0:
			for i in 3: var side := Vector3(randf_range(-1.2, 1.1), randf_range(0.15, 0.75), -0.35); volley.append([Vector3(float(b.x) + randf_range(-5, 5), 1.6, -maxf(60.0, float(b.d) + 7.0) - randf_range(0, 3)), o + side, -randf() * 0.25])
			heard = heard or see
		if b.lit < 0.0 or not see: continue
		var war: bool = b.k == "war"; var far_ := 2.0 if war else 1.0; var ax := Vector3(cos(b.f), 0, -sin(b.f)); var fade := clampf(1.6 - float(b.lit) / (Fleet.SINK if war else Fleet.BURN), 0.35, 1.0)
		for i in (3 if war else 2): app.fx.stand(o + ax * randf_range(-far_, far_) + Vector3(0, randf_range(0.0, 1.1 if war else 0.1), randf_range(-0.3, 0.3)), 0.6, 1.5 if war else 0.9, (2.9 if war else 1.7) * fade, Color(1, 0.60, 0.26, 1), Fx.FLAME, 1.0)
		if randf() < 0.35: app.fx.add(Vector3(o.x + randf_range(-1, 1), -0.12, o.z + 1.6), Vector3.ZERO, 0.9, 4.5 if war else 2.6, 6.0 if war else 3.4, Color(1.0, 0.36, 0.08, 0.34), 0.0, 1.0, 0.0, true)
		if randf() < 0.30: app.fx.billow(o + Vector3(0, 1.8 if war else 1.0, 0), 1, 0.4, 2.2, Color(0.09, 0.08, 0.08, 0.5), 1.8)
		if randf() < (0.30 if war else 0.5): app.fx.lamp(o + Vector3(0, 0.9, 0), Color(1.0, 0.46, 0.15), 7.0 if war else 4.5, 1.5, 0.7, 0.3)
	if heard and randf() < 0.5: app.sfx.play("bow", -13.0, randf_range(0.85, 1.1))
func _rings(a: float) -> void:
	super(a); var l := boats(); if l.is_empty(): return
	var m := land.ring; var n := m.visible_instance_count
	for b: Dictionary in meant(): if n < 511: m.set_instance_transform(n, Transform3D(Basis(Vector3.UP, b.f).scaled(Vector3(1, 1, 1)) * Basis.from_scale(Vector3(4.2, 1, 1.9)), Vector3(b.x, -0.18, -float(b.d)))); m.set_instance_color(n, Color(0.55, 0.85, 1.0, 0.95)); n += 1
	m.visible_instance_count = n
func zoom(k: float, about: Vector2) -> void: aim = 0.0; super(k, about)
func choose(l: Array) -> void: super(l.filter(func(id: int) -> bool: return _mine(id) or s.squads[id].own != 0))
func _hand_over() -> void: ## who now keeps his post leaves the hand; when one squad alone is ours it is taken up at once
	sel = sel.filter(_mine); var l: Array = s.squads_of(0, true).filter(_mine)
	if sel.is_empty() and l.size() == 1: choose(l)
func _mine(id: int) -> bool: return not s.apart_(id) ## a finger on a captain who keeps his own post means the ground he stands on
func tap(p: Vector2) -> void:
	var h := hud as SagaHud; if h.hush(p): return
	if not boats().is_empty(): _steer(p); return
	super(p)
func _note(e: Dictionary) -> void:
	var h := hud as SagaHud; var name_ := Tx.t("who_" + String(e.who)) if e.has("who") else ""
	match String(e.type):
		"say": h.hear(e.who, e.t)
		"goal": hud.ping(s.goal_at if s.goal_at != Vector2.INF else s.map.starts[0]); app.sfx.play("place"); crew = []; _hand_over(); sel = sel if boats().is_empty() else []; due = not s.goal.ends_with("_g1")
		"lit": app.fx.billow(Vector3(e.x, 0.8, -float(e.d)), 5, 0.8, 1.2, Color(0.2, 0.15, 0.1, 0.6), 1.2); app.sfx.play("horn", -4.0, 1.2); hud.say(Tx.t("bo_lit"), 1.6); Platform.vibrate(25)
		"ablaze":
			app.sfx.play("breach", -6.0); jolt = maxf(jolt, 0.4 * float(app.opt.shake)); if e.k == "war": hud.say(Tx.t("bo_ablaze"), 1.8)
		"sunk": if int(e.own) == 0 and not s.fleet.any(func(b: Dictionary) -> bool: return b.k == "war" and b.lit >= 0.0): hud.say(Tx.t("bo_sunk"), 2.4, true); app.sfx.play("fall", -8.0)
		"look": go(Vector2(e.x, e.d)); hud.ping(Vector2(e.x, e.d)); app.sfx.play("horn", -2.0, 0.8)
		"earned": hud.say(Tx.t("sa_feat", Tx.t("saga_f_" + String(e.id))), 4.0); app.sfx.play("merge")
		"duel": sel = []; pick = {}; lay(""); was = tall; fast = speed; speed = 1; h.said.clear(); aim = 11.0 if _vs().x > _vs().y else 13.0; go(Vector2(e.x, e.d)); hud.say(Tx.t("du_begins", [Tx.t("who_" + String(e.m)), Tx.t("who_" + String(e.h))]), 2.4); app.sfx.play("horn", -2.0); Platform.vibrate(40)
		"joined": hud.say(Tx.t("du_joined", name_), 2.0); app.sfx.play("horn", -4.0, 1.15)
		"bout":
			h.struck(int(e.k)); app.fx.chips(Vector3(e.x, 0.8, -float(e.d)), 14, 1.3); app.sfx.play("breach" if int(e.k) != 0 else "place", -8.0); if app.opt.shake: jolt = 0.7 if int(e.k) != 0 else 0.35
			Platform.vibrate(25)
		"parted": speed = maxi(speed, fast); aim = was if was > 0.0 else 21.0; if at == At.PLAY and s.out == Camp.Out.RUN: hud.say(Tx.t("du_parted"), 1.4)
		"slain": hud.say(Tx.t("sa_slain", name_), 3.5); app.sfx.play("cheer"); jolt = 0.8 * float(app.opt.shake)
		"wounded": hud.say(Tx.t("sa_wounded", name_), 3.5, true); app.sfx.play("horn", -4.0, 0.75)
		"beaten": hud.say(Tx.t("sa_beaten", [Tx.t("fc_" + String(s.players[int(e.own)].faction)), name_]), 3.5); app.sfx.play("cheer", -4.0)
		"came": if int(e.own) == 0: hud.say(Tx.t("sa_came", name_), 3.0); app.sfx.play("horn", -2.0)
		"risen": if int(e.own) == 0: hud.say(Tx.t("sa_risen", name_), 2.4); app.sfx.play("merge")
		"plan": hud.say(Tx.t("sa_plan", Tx.t("pl_" + String(e.k))), 4.0); app.sfx.play("merge")
		"guise": hud.say(Tx.t("pl_guise_on"), 2.6); app.sfx.play("place")
		"bared": hud.say(Tx.t("pl_bared"), 2.2); app.sfx.play("horn", -4.0, 1.1)
		"fled": h.said.clear(); hud.say(Tx.t("sa_fled", name_), 3.5); app.sfx.play("cheer")
		"feat":
			var o := Vector3(e.x, 0.3, -float(e.d)); app.fx.billow(o, 10, 1.6, 1.2, Color(0.62, 0.55, 0.44, 0.6), 0.7); app.fx.chips(o + Vector3(0, 0.5, 0), 18, 1.6); app.sfx.play("horn" if e.kind != "sweep" else "breach", -5.0, 0.9); if int(e.own) == 0: hud.say(name_ + "：" + Tx.t("feat_" + String(e.who)), 1.8); Platform.vibrate(30)
		_: super(e)
func probe() -> Dictionary: ## for the browser tests
	var vs := _vs(); var l := {}; for w: String in s.officers: if s.here(w): var p := spot(s.at_of(w), 0.5); var m: Vector2 = hud.small.position + hud.small.at(s.at_of(w)); l[w] = [s.officers[w].id, snappedf(s.part(w), 0.01), snappedf(p.x / vs.x, 0.001), snappedf(p.y / vs.y, 0.001), snappedf(m.x / vs.x, 0.001), snappedf(m.y / vs.y, 0.001), s.officers[w].state]
	var g: Vector2 = hud.small.position + hud.small.at(s.goal_at if s.goal_at != Vector2.INF else s.map.starts[0]); return {"at": [snappedf(g.x / vs.x, 0.001), snappedf(g.y / vs.y, 0.001)], "goal": s.goal, "duel": {"t": s.duel.t, "tell": s.duel.tell, "his": s.duel.his, "n": s.duel.n, "help": s.duel.help.size()} if not s.duel.is_empty() else {}, "men": l, "feats": s.feats.keys(), "boats": boats().map(func(b: Dictionary) -> Array: var p := spot(Vector2(b.x, b.d), 0.3); return [b.id, b.k, snappedf(b.d, 0.1), snappedf(b.s0, 1), snappedf(b.s1, 1), b.face, b.lit, snappedf(p.x / vs.x, 0.001), snappedf(p.y / vs.y, 0.001)]), "arrows": Fleet.arrows(s), "said": (hud as SagaHud).said.size()}
