class_name TaleField extends Arena
## A chapter of the hero story on the screen: the finger leads one commander, and four skills are cast by a tap or dragged to a place.
var t: Tale; var pick := -1; var leading := false; var again := 0.0; var talk: Array = []
var foot: MeshInstance3D; var goal_mark: MeshInstance3D; var reach_: MeshInstance3D; var marked := 0.0
func _init(a: Node, tale: Tale) -> void: super(a, tale); t = tale
func _sky() -> String: return t.tale.sky
func _hud() -> RealmHud: return TaleHud.new(self)
func _ready() -> void:
	super(); hud.taught = 9; hud.line_t = 0.0; speed = 1
	foot = _ring(Color(1.0, 0.80, 0.36, 0.95), 0.62); goal_mark = _ring(Color(0.45, 0.82, 1.0, 0.9), 0.5); reach_ = _ring(Color(0.45, 0.82, 1.0, 0.5), 1.0)
	t.hush = false
	if t.clock() < 0.5 and not Tale.won(app.save.body, t.war): talk = (t.tale["in"] as Array).duplicate(); t.hush = not talk.is_empty()
	if talk.is_empty() and t.clock() < 0.5: _opening()
## The camera never leaves the place the ground was painted from; only the part of its picture that is shown grows narrower and follows the commander.
## Near him about eleven paces are seen across an upright phone and twice that on its side; while they talk, the whole country.
func _look(dt: float) -> void:
	var cam: Camera3D = app.cam; var vs := _vs(); var asp := vs.x / vs.y; var full: Vector2 = app.env.span * cam.near; var close := at != At.OVER and talk.is_empty()
	var all := minf(full.y, full.x / asp); var want_ := minf(all, sqrt(0.00756 / asp) * cam.near) if close else all; tall = want_ if tall == 0.0 else lerpf(tall, want_, minf(1.0, dt * 2.6)); var here := t.at_me(); var u := acc / Sim.DT
	if t.alive_me(): here = Vector2(lerpf(t.px[t.me], t.x[t.me], u), lerpf(t.pd[t.me], t.d[t.me], u))
	var p := cam.transform.affine_inverse() * Vector3(here.x, 0.4 + Land.up(here.x, -here.y), -here.y); var c := Vector2(p.x, p.y) / maxf(0.1, -p.z) * cam.near - Vector2(0, 0.08 * tall)
	mid = c if mid == Vector2.INF else mid.lerp(c, minf(1.0, dt * 5.0)); var room := (full - Vector2(tall * asp, tall)).max(Vector2.ZERO); cam.set_frustum(2.0 * tall, mid.clamp(-room, room), cam.near, cam.far)
## The road home: the wagon on the slopes, the place it is bound for, and the stores in the camps, whole or in flames.
var port: MeshInstance3D; var stores: Array = []; var hit_t := 0.0
func _cart(v: float) -> void:
	super(v); if r.cart.is_empty() or t.goal.type != "escort": return
	wagon.position = Land.on(Vector3(r.cart.x, 0.0, -r.cart.d)); pool.scale = Vector3.ONE * 2.8; var m: ShaderMaterial = pool.material_override; m.set_shader_parameter("k", 1.0)
	m.set_shader_parameter("col", Color(1.0, 0.30, 0.14, 0.9) if hit_t > 0.0 else Color(1.0, 0.80, 0.36, 0.8) if r.cart.halt else Color(0.35, 0.68, 1.0, 0.9))
func _store(at_: Vector2) -> Node3D: ## sacks and a chest heaped up in a camp
	var n := Node3D.new(); add_child(n); n.position = Land.on(Vector3(at_.x, 0.0, -at_.y))
	for v: Array in [["grain", -0.55, 0.1, 0.4, 1.5], ["grain", 0.5, -0.25, 2.1, 1.7], ["chest", 0.1, 0.55, 5.6, 1.3]]:
		var h := Node3D.new(); n.add_child(h); h.position = Vector3(v[1], 0.0, v[2]); h.rotation.y = v[3]; h.scale = Vector3.ONE * float(v[4]); h.position.y = Land.on(n.position * Vector3(1, 0, 1) + h.position).y - n.position.y
		var g: Node = load("res://assets/env/spoil_%s.glb" % v[0]).instantiate()
		for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = q.mesh; c.material_override = app.machines.mats[String(q.name).get_slice("_", 1)]; h.add_child(c)
		g.free()
	return n
func _burnt_down(n: Node3D) -> void: ## what is left of it is black and lower
	var coal := StandardMaterial3D.new(); coal.albedo_color = Color(0.035, 0.030, 0.028); coal.roughness = 1.0
	for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.material_override = coal
	for h: Node3D in n.get_children(): h.scale.y *= 0.55
	n.set_meta("ash", true)
func _road(v: float) -> void:
	hit_t = maxf(0.0, hit_t - v)
	if t.goal.type == "escort":
		if not port: port = _ring(Color(0.62, 1.0, 0.50, 0.95), 1.5)
		port.visible = true; port.position = Vector3(t.goal.to[0], 0.036, -t.goal.to[1]); port.material_override.set_shader_parameter("k", 1.0)
		if v > 0.0 and randf() < v * 3.0: app.fx.stand(port.position, 0.9, 1.0, 2.6, Color(0.60, 0.95, 0.45, 0.35), Fx.SHAFT)
	_carry(v)
	if t.goal.type != "burn": return
	if stores.is_empty(): for c: Dictionary in t.dens: stores.append(_store(Vector2(c.x, c.d)))
	for i in stores.size():
		var c: Dictionary = t.dens[i]; var o := Vector3(c.x, 0.0, -c.d); var lit := float(c.get("fire", 0.0))
		if c.has("ash") and not stores[i].has_meta("ash"): _burnt_down(stores[i])
		if v <= 0.0 or lit <= 0.0: continue
		var big := 1.0 if c.has("ash") else lit
		if randf() < v * 14.0 * big: app.fx.stand(o + Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.4, 0.6)), randf_range(0.5, 0.9), 0.8, randf_range(0.9, 1.9) * (0.4 + 0.6 * big), Color.WHITE, Fx.FLAME, 0.0)
		if randf() < v * 5.0 * big: app.fx.add(o + Vector3(randf_range(-0.4, 0.4), 1.0, 0.0), Vector3(0.22, randf_range(0.8, 1.3), 0.0), randf_range(1.8, 2.8), 0.6, 2.2, Color(0.12, 0.11, 0.10, 0.45), Fx.SMOKE)
		if randf() < v * 4.0: app.fx.lamp(o + Vector3(0, 0.9, 0), Color(1.0, 0.48, 0.12), 4.2 * big + 0.8, 2.6 * big, 0.5, 0.35)
var stands: Array = [] ## [pole, ring] of each banner
func _carry(v: float) -> void: ## a banner stands, lies, or goes on the back of whoever bears it
	if t.staves.is_empty(): return
	if stands.is_empty(): for s in 2: var c := Color(0.42, 0.72, 1.0, 0.9) if s == 0 else Color(1.0, 0.36, 0.16, 0.9); var g := _pole({"x": 0.0, "d": 0.0}); cloth[g].set_shader_parameter("dye", DYE[s]); stands.append([g, _ring(c, 1.05)])
	for s in 2:
		var z: Dictionary = t.staves[s]; var n: Node3D = stands[s][0]; var ring_: MeshInstance3D = stands[s][1]; var i := t.bearer(s); var u := acc / Sim.DT if at != At.PAUSE else 1.0; var p := Vector3(z.x, 0.0, -z.d)
		if i >= 0: p = Vector3(lerpf(t.px[i], t.x[i], u), 0.0, -lerpf(t.pd[i], t.d[i], u))
		n.position = Land.on(p) + Vector3(0.42 if i >= 0 else 0.0, 0.45 if i >= 0 else 0.0, 0.0); n.rotation = Vector3(0.0, 0.0, -0.30 if i >= 0 else 0.0 if t.stave_home(s) else 1.05); n.scale = Vector3.ONE * (1.9 if i >= 0 else 2.1)
		ring_.visible = true; ring_.position = p + Vector3(0, 0.036, 0); ring_.scale = Vector3.ONE * (0.8 if i >= 0 else 1.05); ring_.material_override.set_shader_parameter("k", 1.0)
		if v > 0.0 and not t.stave_home(s) and randf() < v * 6.0: app.fx.stand(p, 0.8, 0.8, 2.6, Color(0.45, 0.75, 1.0, 0.45) if s == 0 else Color(1.0, 0.62, 0.25, 0.45), Fx.SHAFT)
func _exit_tree() -> void: super(); app.crowd.an.skin.clear(); app.crowd.an.pose.clear(); app.crowd.star = -1; app.cam.projection = Camera3D.PROJECTION_PERSPECTIVE; app.cam.frustum_offset = Vector2.ZERO
func _ring(c: Color, s: float) -> MeshInstance3D: var m: MeshInstance3D = app.machines.mark(4, c); m.reparent(self); m.scale = Vector3(s, 1, s); m.visible = false; return m
func _opening() -> void:
	if t.rule != "": hud.say(Tx.t("t_rule_" + t.rule), 4.5); app.sfx.play("horn", -3.0, 0.8); return
	hud.say(Tx.t("w_goal_rings" if t.goal.type == "hold" else "w_goal_" + t.goal.type, hud.aim_of()) if t.war != "H1" else Tx.t("t_learn_0"), 4.5); app.sfx.play("horn", -3.0)
func _next_line() -> void:
	talk.pop_front(); app.sfx.play("tap"); hud.key = []
	if talk.is_empty(): t.hush = false; _opening()
func skip_talk() -> void: talk = [talk[-1]] if not talk.is_empty() else []; if not talk.is_empty(): _next_line()
func _toil() -> void: pass
func faster() -> void: speed = speed % 3 + 1; app.sfx.play("tap")
func _process(dt: float) -> void:
	app.crowd.star = t.me; _dress(); super(dt); _look(dt)
	if at != At.PLAY: return
	if leading and not t.hush: again -= dt; if again <= 0.0: again = 0.08; _walk(finger, false)
	marked = maxf(0.0, marked - dt); _climb(); _wealth()
	if t.war == "H1" and not Tale.won(app.save.body, "H1"): _learn()
var climbed := false
func _climb() -> void: ## the first time in a war that he stands on a height, a word on what it is worth
	if climbed or not t.lie or not t.alive_me() or t.hush or hud.line_t > 0.0 or t.at_me().distance_to(t.keep_at(0)) < 6.0 or t.at_me().distance_to(t.keep_at(1)) < 6.0: return
	if t.lie.at(t.at_me().x, t.at_me().y) > 0.95: climbed = true; hud.say(Tx.t("t_high"), 3.0)
var lesson := 0
func _learn() -> void: ## the first chapter teaches by doing: walk, strike, cast, retreat
	if lesson > 2 or hud.line_t > 0.0 or t.hush: return
	var done: bool = [t.at_me().distance_to(t.keep_at(0)) > 5.0, t.level > 1, t.fallen > 0 or t.clock() > 45.0][lesson]
	if done: lesson += 1; if lesson < 4: hud.say(Tx.t("t_learn_%d" % lesson), 4.5)
func _marks(v: float) -> void:
	super(v); if SWAY.has(String(t.tale.lord)): halos[1].material_override.set_shader_parameter("col", SWAY[String(t.tale.lord)])
	_road(v); _arms(v); var up := t.alive_me(); var o := Vector3(t.at_me().x, 0.036, -t.at_me().y)
	if up: var u := acc / Sim.DT if at != At.PAUSE else 1.0; o.x = lerpf(t.px[t.me], t.x[t.me], u); o.z = -lerpf(t.pd[t.me], t.d[t.me], u)
	foot.visible = up; foot.position = o; foot.material_override.set_shader_parameter("k", 1.0); foot.material_override.set_shader_parameter("col", Color(0.45, 0.80, 1.0, 1.0) if t.ward > 0.0 else Color(1.0, 0.42, 0.14, 1.0) if t.fury > 0.0 else Color(1.0, 0.80, 0.36, 0.95)); foot.scale = Vector3.ONE * (0.95 if t.ward > 0.0 else 0.62)
	if up and t.ward > 0.0 and v > 0.0 and randf() < v * 22.0: var a := randf() * TAU; app.fx.add(o + Vector3(cos(a) * 0.5, 0.1, sin(a) * 0.5), Vector3(0, 1.1, 0), 0.7, 0.16, 0.03, Color(0.55, 0.85, 1.0), Fx.MOTE, 1.0)
	goal_mark.visible = up and (t.walking or t.lock >= 0) and (leading or marked > 0.0)
	if goal_mark.visible: var g := t.want if t.lock < 0 else Vector2(t.x[t.lock], t.d[t.lock]); goal_mark.position = Vector3(g.x, 0.036, -g.y); goal_mark.material_override.set_shader_parameter("col", Color(0.45, 0.82, 1.0, 0.9) if t.lock < 0 else Color(1.0, 0.36, 0.16, 1.0))
	reach_.visible = false
	if pick < 0 or not up: return
	var S: Dictionary = t.H.skills[pick]; var far_ := float(S.range); var rr := float(S.get("r", S.get("wide", 0.8)))
	reach_.visible = far_ > 0.0; reach_.position = o; reach_.scale = Vector3.ONE * far_
	var to := _target(finger); spot.visible = hud.over(finger) == "" or far_ == 0.0; spot.position = Vector3(to.x, 0.04, -to.y) if far_ > 0.0 else o; spot.scale = Vector3(rr, 1, rr); spot.material_override.set_shader_parameter("col", Color(1.0, 0.72, 0.28)); spot.material_override.set_shader_parameter("k", 0.3)
func _target(p: Vector2) -> Vector2: return t.at_me() + (goal(p) - t.at_me()).limit_length(float(t.H.skills[maxi(pick, 0)].range))
func _drop() -> void: super(); pick = -1; leading = false
func _walk(p: Vector2, first: bool) -> void:
	if not t.alive_me(): return
	var g: Vector2 = app.ground(p)
	if first:
		var best := 0.95; var j := -1
		for i in t.n: if t.alive[i] and t.foe[i] and not t.veil[i]: var l := Vector2(t.x[i], t.d[i]).distance_to(g); if l < best: best = l; j = i
		if j >= 0: t.strike(j); marked = 0.8; return
		leading = true
	t.go(g); marked = 0.8
func _press(p: Vector2) -> void:
	finger = p; grab = p
	if not talk.is_empty(): skip_talk() if (hud as TaleHud).skip_at().has_point(p) else _next_line(); return
	var what := hud.over(p); hud.pressed(what)
	if hud.choosing or (hud as TaleHud).shop: return
	if what.begins_with("skill_"): var i := int(what.trim_prefix("skill_")); if t.why_not(i) == "": pick = i; app.sfx.play("pick")
	if what == "map" and t.alive_me(): t.go((hud as TaleHud).place(p)); marked = 1.2; app.sfx.play("tap") # a finger on the small map sends him there
	if what == "": again = 0.12; _walk(p, true)
func _release(p: Vector2) -> void:
	finger = p; var what := hud.over(p); var was := hud.down
	if (hud as TaleHud).shop:
		if was == what and was == "shut": browse(false)
		elif was == what and was.begins_with("ware_"): _buy(was.trim_prefix("ware_"))
	elif hud.choosing:
		if was != "" and was == what and was.begins_with("perk_"): t.take(int(was.trim_prefix("perk_"))); app.sfx.play("enchant"); Platform.vibrate(20)
	elif pick >= 0:
		if what == "": _cast(pick, _target(p))
		elif what == was: _cast(pick, t.aim_for(pick))
	elif was.begins_with("skill_") and was == what: var i := int(was.trim_prefix("skill_")); var no := t.why_not(i); app.sfx.play("deny"); hud.say(Tx.t("t_no_" + no, int(t.H.skills[i].at) if no == "level" else null), 1.5, true)
	elif was == "purse" and was == what and t.rule == "bare": app.sfx.play("deny"); hud.say(Tx.t("t_rule_bare"), 1.6, true)
	elif was == "purse" and was == what: browse(true)
	elif was.begins_with("mate_") and was == what: _hand(int(was.trim_prefix("mate_")))
	elif was == "gather" and was == what: _call()
	elif was == "home" and was == what: t.go(t.keep_at(0) + Vector2(0.0, 1.6)); app.sfx.play("horn", -6.0, 0.85); hud.say(Tx.t("t_home"), 1.4)
	_drop()
func _hand(n: int) -> void: if not t.switch((hud as TaleHud).others()[n]): app.sfx.play("deny")
func _call() -> void: t.close = not t.close; app.sfx.play("horn", -4.0, 1.1 if t.close else 0.9); hud.say(Tx.t("t_close_d" if t.close else "t_apart_d"), 1.6)
func browse(yes: bool) -> void: (hud as TaleHud).shop = yes; t.hush = yes; app.sfx.play("tap") ## the war waits while he looks through the armoury
func _buy(g: String) -> void:
	var no := t.buy(g); app.sfx.play("deny" if no != "" else "merge"); if no != "": return
	app.sfx.play("enchant", -5.0); Platform.vibrate(20); var o := Vector3(t.at_me().x, 0.0, -t.at_me().y); if t.alive_me(): app.fx.ring(o, Color(1.0, 0.84, 0.42, 0.95), 2.6, 0.5)
var rich := false
func _wealth() -> void: ## once in a war: he has the price of something and is far from the armoury
	if rich or t.hush or hud.line_t > 0.0 or t.clock() < 20.0 or t.near_shop(): return
	if t.gear.size() < 3 and TaleHud.GEAR.any(func(g: String) -> bool: return t.why_not_buy(g) == "far"): rich = true; hud.say(Tx.t("t_rich"), 3.0)
func _cast(i: int, to: Vector2) -> void:
	var no := t.use(i, to)
	if no == "": Platform.vibrate(20); hud.say(Tx.t("t_" + t.H.skills[i].id), 1.0)
	elif no == "none": app.sfx.play("deny"); hud.say(Tx.t("t_no_none"), 1.4, true)
func _note(e: Dictionary) -> void:
	var us: bool = e.side == 0; var s: Sfx = app.sfx; var fx: Fx = app.fx; var o := Vector3(t.at_me().x, 0.0, -t.at_me().y)
	match e.type:
		"level": s.play("enchant", -2.0, 1.2); fx.ring(o, Color(1.0, 0.84, 0.42, 0.95), 3.0, 0.6); fx.lamp(o + Vector3(0, 0.8, 0), Color(1.0, 0.78, 0.35), 3.0, 3.0, 0.8); fx.stand(o, 0.8, 1.0, 3.2, Color(1.0, 0.82, 0.40, 0.8), Fx.SHAFT); hud.say(Tx.t("t_level", int(e.level)), 1.6)
		"skill": _show_skill(e)
		"push_soon": s.play("horn", 0.0, 0.62); jolt = maxf(jolt, 0.25); hud.say(Tx.t("t_push_soon"), 3.4, true); var pk := t.keep_at(1); hud.ping(pk); fx.ring(Vector3(pk.x, 0.0, -pk.y), Color(1.0, 0.3, 0.18), 4.2, 1.4)
		"push": s.play("horn", 1.0, 0.8); s.play("drum", 0.0, 0.8); jolt = maxf(jolt, 0.45); hud.say(Tx.t("t_push", int(e.n)), 3.0, true); Platform.vibrate(40)
		"air": # whom it favours is said with it (PG-REQ-314)
			var ours: Array = (range(t.team.size()).map(func(i: int) -> String: return String(t.his(i, "who"))) if not t.team.is_empty() else [t.who]).filter(func(w: String) -> bool: return t.suits(w)).map(func(w: String) -> String: return Tx.t("lead_" + w)); var his: bool = t.suits(t.tale.lord)
			if ours.is_empty() and not his: super(e); return
			hud.say(Tx.t("t_suits", [Tx.t("r_is_" + e.k), "、".join(ours + ([Tx.t("t_lord_" + t.tale.lord)] if his else []))]), 3.4, his and ours.is_empty())
		"shock": app.sfx.play("slam", 1.0, 0.8); app.fx.feat("shock", Vector3(e.x, 0.0, -e.d), Vector3(e.x + e.r, 0.0, -e.d)); jolt = maxf(jolt, 0.8)
		"down" when not e.led: s.play("deny"); hud.say(Tx.t("t_mate_down", Tx.t("lead_" + e.who)), 1.8, true)
		"risen" when not e.led: pass
		"lead": _drop(); s.play("pick"); Platform.vibrate(15); hud.say(Tx.t("t_led", Tx.t("lead_" + e.who)), 1.2); fx.ring(o, Color(1.0, 0.84, 0.42, 0.95), 2.4, 0.45)
		"down" when t.out != Realm.Out.RUN: s.play("breach", -3.0, 1.1); jolt = 0.8
		"down": s.play("breach", -3.0, 1.1); hud.say(Tx.t("t_down"), 2.4, true); jolt = 0.8; Platform.vibrate(60); _drop()
		"risen": s.play("horn", -3.0, 1.15); hud.say(Tx.t("t_risen"), 1.8)
		"lord_art": s.play("dread", -4.0); hud.say(Tx.t("t_great_" + t.tale.lord) if e.great else Tx.t("t_dodge"), 1.6, true); if e.great: jolt = maxf(jolt, 0.5)
		"snag": s.play("slam", -3.0, 1.4); fx.chips(Vector3(e.x, 0.6, -e.d), 10, 1.1); fx.ring(Vector3(e.x, 0.1, -e.d), Color(0.75, 0.88, 1.0, 0.9), 2.6, 0.4); jolt = maxf(jolt, 0.5); hud.say(Tx.t("t_snag"), 1.2)
		"boat_us": s.play("cheer", -2.0); s.play("splash", -2.0, 0.7); jolt = maxf(jolt, 0.6); hud.say(Tx.t("t_boat_us", 90), 2.4)
		"camp": s.play("cheer", -2.0); s.play("merge"); fx.ring(o, Color(0.62, 1.0, 0.50, 0.9), 3.6, 0.6); fx.stand(o, 0.8, 1.2, 3.2, Color(0.60, 0.95, 0.45, 0.7), Fx.SHAFT); if t.goal.type not in ["bring", "burn"]: hud.say(Tx.t("t_camp"), 2.6)
		"fount": var g := Vector3(e.x, 0.0, -e.d); s.play("enchant", -3.0, 0.8); fx.ring(g, FOUNT[e.k], 3.4, 0.8); hud.ping(Vector2(e.x, e.d)); hud.say(Tx.t("t_fount", Tx.t("t_fount_" + e.k)), 2.6)
		"fount_won":
			var g := Vector3(e.x, 0.0, -e.d); s.play("enchant" if us else "dread", -1.0, 1.15 if us else 0.9); fx.ring(g, FOUNT[e.k], 5.0, 0.7); fx.stand(g, 0.9, 1.4, 3.6, Color(FOUNT[e.k], 0.8), Fx.SHAFT); hud.say(Tx.t("t_fount_us" if us else "t_fount_foe", Tx.t("t_fount_%s_d" % e.k)), 2.6, not us); if us: Platform.vibrate(30)
		"chief": s.play("horn", -1.0, 0.65); hud.say(Tx.t("t_chief_in"), 3.0, true)
		"chief_fell": var g := Vector3(e.x, 0.0, -e.d); s.play("cheer"); s.play("horn", -2.0, 1.1); jolt = maxf(jolt, 0.7); fx.ring(g, Color(1.0, 0.55, 0.20, 1.0), 5.0, 0.8); fx.stand(g, 1.0, 1.6, 4.0, Color(1.0, 0.55, 0.20, 0.8), Fx.SHAFT); Platform.vibrate(40); hud.say(Tx.t("t_chief_out"), 3.2)
		"gear":
			var g := Vector3(e.x, 0.0, -e.d)
			if e.id == "mail": s.play("enchant", 0.0, 0.8); fx.ring(g, Color(0.80, 0.88, 1.0, 0.95), 2.6, 0.5); fx.stand(g, 0.7, 1.0, 2.6, Color(0.70, 0.84, 1.0, 0.75), Fx.SHAFT)
			else: s.play("slam", -6.0, 1.3); fx.ring(g, Color(1.0, 0.72, 0.34, 0.95), 2.8, 0.35); fx.billow(g, 5, 1.8, 0.9, Color(0.78, 0.66, 0.48, 0.6), 0.45)
		"joint":
			var a := Vector3(e.x, 0.0, -e.d); var big := float(e.k) - 1.0; s.play("breach", -4.0 + big, 1.1 - 0.1 * big); s.play("enchant", -5.0, 0.8); jolt = maxf(jolt, 0.5 + 0.2 * big); fx.feat("shock", a, a + Vector3(2.0 + 0.3 * big, 0, 0)); fx.ring(a, Color(1.0, 0.80, 0.34, 1.0), 4.2 + big, 0.55)
			for q in int(e.k): var g := q * TAU / float(e.k); fx.stand(a + Vector3(cos(g), 0, sin(g)) * 0.8, 0.6, 0.8, 2.4 + 0.5 * big, Color(1.0, 0.80, 0.36, 0.75), Fx.SHAFT)
			fx.lamp(a + Vector3(0, 1.0, 0), Color(1.0, 0.75, 0.35), 4.5, 2.4, 0.5); Platform.vibrate(30); hud.say(Tx.t("t_joint_%d" % mini(4, int(e.k))), 1.5)
		"sap":
			if t.rival >= 0: var q := Vector3(t.x[t.rival], 0.0, -t.d[t.rival]); var a := Vector3(e.x, 0.0, -e.d); fx.seg(a + Vector3(0, 0.4, 0), q + Vector3(0, 0.8, 0), 0.10, Color(1.0, 0.22, 0.10, 0.9), 0.35, 2.0); fx.ring(q, Color(1.0, 0.25, 0.12, 0.9), 1.8, 0.4); fx.stand(q, 0.5, 0.7, 1.9, Color(1.0, 0.25, 0.10, 0.6), Fx.SHAFT)
		"stamp": s.play("slam", -4.0, 0.7)
		"rage": var q := Vector3(t.x[t.rival], 0.0, -t.d[t.rival]) if t.rival >= 0 else o; s.play("horn", 0.0, 0.6); fx.ring(q, Color(1.0, 0.30, 0.12, 1.0), 4.0, 0.7); fx.stand(q, 0.9, 1.2, 3.6, Color(1.0, 0.30, 0.10, 0.8), Fx.SHAFT); hud.say(Tx.t("t_rage", Tx.t("t_lord_" + t.tale.lord)), 1.8, true)
		"oath": var q := Vector3(e.x, 0.0, -e.d); s.play("horn", 0.0, 0.7); fx.ring(q, Color(1.0, 0.78, 0.30, 1.0), 3.4, 0.8); fx.stand(q, 0.9, 1.4, 3.6, Color(1.0, 0.74, 0.28, 0.8), Fx.SHAFT); hud.say(Tx.t("t_oath", Tx.t("t_lord_" + t.tale.lord)), 3.4, true, true); jolt = maxf(jolt, 0.4)
		"oath_beat": fx.ring(Vector3(e.x, 0.0, -e.d), Color(1.0, 0.78, 0.30, 0.75), 1.5, 0.7)
		"oath_gone": s.play("cheer", -4.0); hud.say(Tx.t("t_oath_gone"), 2.4, false, true)
		"lord_fell": if not us: s.play("cheer", -1.0); hud.say(Tx.t("t_felled", Tx.t("t_lord_" + t.tale.lord)), 2.6); jolt = maxf(jolt, 0.7)
		"ready": if e.what == "general": s.play("horn", -2.0, 0.75); hud.say(Tx.t("t_lord_back", Tx.t("t_lord_" + t.tale.lord)), 2.2, true)
		"site": s.play("merge" if us else "deny"); hud.say(Tx.t("t_site_us" if us else "t_site_foe"), 2.0, not us)
		"fort", "fort_lost", "ground": pass
		"convoy": s.play("horn", -3.0, 0.9); fx.dust(Vector3(e.x, 0.0, -e.d), 8, 1.4); if t.clock() > 9.0: hud.say(Tx.t("t_convoy"), 2.4)
		"convoy_in": var g := Vector3(e.x, 0.0, -e.d); s.play("cheer"); s.play("merge"); fx.ring(g, Color(0.62, 1.0, 0.50, 0.95), 4.0, 0.7); fx.stand(g, 1.0, 1.4, 3.6, Color(0.60, 0.95, 0.45, 0.8), Fx.SHAFT); Platform.vibrate(30); hud.say(Tx.t("t_convoy_in"), 2.4)
		"convoy_lost": var g := Vector3(e.x, 0.0, -e.d); s.play("breach"); jolt = 1.0; fx.chips(g + Vector3(0, 0.4, 0), 22, 1.6); fx.billow(g, 12, 2.4, 1.5, Color(0.66, 0.56, 0.42, 0.75), 0.7); Platform.vibrate(80)
		"cart_hit":
			var g := Vector3(e.x, 0.0, -e.d); fx.chips(g + Vector3(randf_range(-0.2, 0.2), 0.5, 0), 3, 0.7); s.play("slam", -12.0, 1.5)
			if e.shot: fx.seg(Vector3(e.fx, 0.6, -e.fd), g + Vector3(0, 0.6, 0), 0.03, Color(1.0, 0.9, 0.7, 0.7), 0.12)
			if hit_t <= 0.0 and hud.line_t <= 0.0: hud.say(Tx.t("t_cart_hit"), 1.8, true)
			hit_t = 1.2
		"retake": s.play("horn", -4.0, 0.8); hud.ping(Vector2(e.x, e.d)); hud.say(Tx.t("t_retake", [int(e.nth), int(t.goal.back.n)]), 2.6, true, true)
		"raid": s.play("horn", -9.0, 0.7); if t.goal.type != "escort" and hud.line_t <= 0.0: hud.say(Tx.t("t_raid"), 1.8, true)
		"freed": var g := Vector3(e.x, 0.0, -e.d); s.play("cheer", -1.0); fx.ring(g, Color(0.62, 1.0, 0.50, 0.95), 3.6, 0.6); fx.stand(g, 0.9, 1.2, 3.2, Color(0.60, 0.95, 0.45, 0.7), Fx.SHAFT); hud.say(Tx.t("t_freed"), 2.6)
		"saved": var g := Vector3(e.x, 0.0, -e.d); s.play("merge", -4.0, 1.2); fx.ring(g, Color(0.62, 1.0, 0.50, 0.9), 1.8, 0.4)
		"thieves": s.play("horn", -4.0, 0.8); hud.say(Tx.t("t_thieves"), 2.6, true)
		"flag_up": var g := Vector3(e.x, 0.0, -e.d); s.play("merge" if not us else "horn", -1.0, 1.0 if not us else 0.6); fx.ring(g, Color(0.45, 0.80, 1.0, 1.0) if not us else Color(1.0, 0.36, 0.16, 1.0), 3.4, 0.6); hud.say(Tx.t("t_flag_up_%d" % e.side), 2.8, us); Platform.vibrate(30)
		"flag_down": s.play("breach", -6.0, 1.2); hud.say(Tx.t("t_flag_down_%d" % e.side), 2.4, not us)
		"flag_home": s.play("merge", -4.0); hud.say(Tx.t("t_flag_home_%d" % e.side), 2.2, not us)
		"flag_in": var g := Vector3(e.x, 0.0, -e.d); s.play("cheer" if not us else "dread", -1.0); fx.ring(g, Color(0.62, 1.0, 0.50, 1.0) if not us else Color(1.0, 0.30, 0.12, 1.0), 4.4, 0.7); fx.stand(g, 0.9, 1.2, 3.4, Color(0.60, 0.95, 0.45, 0.8) if not us else Color(1.0, 0.30, 0.10, 0.8), Fx.SHAFT); jolt = maxf(jolt, 0.4); hud.say(Tx.t("t_flag_in_%d" % e.side), 2.8, us)
		"burnt": var g := Vector3(e.x, 0.0, -e.d); s.play("breach", -1.0, 0.8); jolt = maxf(jolt, 0.7); fx.ring(g, Color(1.0, 0.50, 0.14, 1.0), 5.0, 0.7); fx.billow(g, 14, 2.8, 1.7, Color(0.16, 0.14, 0.13, 0.7), 1.0); fx.lay(g, 60.0, 3.0, 3.2, Color(1, 1, 1, 0.8), Fx.SCORCH); Platform.vibrate(40); hud.say(Tx.t("t_burnt"), 2.4)
		_: super(e)
## Each commander has a body of his own (PG-REQ-293): the old general is the giant with blade and shield, the riverman carries axes. And whoever is thrown, dragged or whirling is posed here.
var chains: Array = [] ## chains thrown out: {t, a (whose), i, gen (whom it caught), x, z}
var iron := {} ## the links and the axe, by name: a pool of nodes
var spun := 0.0
## The three enemy commanders (PG-REQ-295): the butcher with his axe, the frost knight, the giant thunderer, each with his element about him.
const LORDS := {"fire": {"kind": Sim.Kind.AXE, "scale": 0.84, "contact": 0.42, "own": 0.9, "tint": Color(1.42, 0.80, 0.52)}, "frost": {"kind": Sim.Kind.GENERAL, "scale": 0.86, "contact": 0.9, "own": 0.9, "tint": Color(0.66, 1.04, 1.52)}, "thunder": {"kind": Sim.Kind.GIANT, "scale": 0.94, "contact": 0.8, "own": 0.9, "tint": Color(0.92, 0.78, 1.50)}}
const SWAY := {"fire": Color(1.0, 0.36, 0.06, 0.80), "frost": Color(0.74, 0.97, 1.0, 0.85), "thunder": Color(0.70, 0.36, 1.0, 0.85)} ## the ground each of them holds, in the colour of the element (PG-REQ-318)
const FOUNT := {"swift": Color(0.45, 0.85, 1.0), "might": Color(1.0, 0.45, 0.20), "mend": Color(0.55, 1.0, 0.50)}
var welling := 0.0
func _well(v: float) -> void: ## the spring itself, and the shine on an army that has drunk from it
	welling -= v
	if not t.fount.is_empty():
		var g := Vector3(t.fount.x, 0.0, -t.fount.d); var c: Color = FOUNT[t.fount.k]
		if welling <= 0.0:
			welling = 0.4; var pale := c.lerp(Color.WHITE, 0.45); app.fx.ring(g, Color(c, 1.0), 3.0, 1.1); app.fx.lamp(g + Vector3(0, 0.7, 0), c, 3.6, 3.2, 0.8)
			for q in 2: app.fx.stand(g, 0.9, 1.9 - 0.9 * q, 3.6 + 0.6 * q, Color(c if q == 0 else pale, 0.95), Fx.SHAFT, 0.55)
		for q in 2:
			if randf() < v * 40.0: var a := randf() * TAU; var o := randf_range(0.1, 0.75); app.fx.add(g + Vector3(cos(a) * o, 0.1, sin(a) * o), Vector3(cos(a) * 0.5, randf_range(1.6, 3.4), sin(a) * 0.5), randf_range(0.6, 1.1), 0.24, 0.05, c.lerp(Color.WHITE, randf() * 0.5), Fx.MOTE, 1.0, 2.2)
	for i in t.n:
		if not t.alive[i] or t.gift_k[t.foe[i]] == "" or t.veil[i] or randf() > v * 3.0: continue
		app.fx.add(Vector3(t.x[i], 0.15, -t.d[i]), Vector3(randf_range(-0.15, 0.15), 0.9, 0), 0.6, 0.12, 0.03, FOUNT[t.gift_k[t.foe[i]]], Fx.MOTE, 1.0, 1.0)
func _aura(v: float) -> void:
	if t.rival < 0 or not t.alive[t.rival] or t.veil[t.rival]: return
	var o := Vector3(t.x[t.rival], 0.0, -t.d[t.rival]); var side_ := Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.3, 0.3)); var hot := 2.0 if t.raged else 1.0
	match String(t.tale.lord):
		"fire":
			if randf() < v * 14.0 * hot: app.fx.spark(o + side_ + Vector3(0, 0.5, 0), Vector3(0, 1, 0), 1, Color(1.0, 0.52, 0.16))
			if randf() < v * 5.0 * hot: app.fx.lamp(o + Vector3(0, 0.7, 0), Color(1.0, 0.45, 0.15), 1.9, 0.7, 0.35)
		"frost":
			if randf() < v * 6.0 * hot: app.fx.billow(o + side_, 1, 0.35, 0.8, Color(0.80, 0.93, 1.0, 0.30), 0.05)
			if randf() < v * 3.0 * hot: app.fx.lay(o, 0.9, 0.9, 1.7, Color(0.70, 0.90, 1.0, 0.35), Fx.FROST)
		"thunder":
			if randf() < v * 5.0 * hot: var a := o + side_ + Vector3(0, 1.1, 0); app.fx.seg(Land.on(a), Land.on(o - side_ * 1.6 + Vector3(0, 0.15, 0)), 0.05, Color(0.72, 0.80, 1.0, 0.9), 0.09, 2.0); app.fx.lamp(o + Vector3(0, 0.8, 0), Color(0.60, 0.72, 1.0), 2.0, 0.8, 0.12)
func _dress() -> void:
	var an: AnimState = app.crowd.an; an.skin.clear(); an.pose.clear()
	for j in maxi(1, t.team.size()):
		var b := t.body(j); if b < 0: continue
		var S: Dictionary = t.T.heroes[String(t.his(j, "who"))]
		if S.has("skin"): an.skin[b] = {"kind": Sim.NAMES.find(S.skin.kind), "scale": float(S.skin.scale), "contact": float(S.skin.contact), "own": float(S.contact)}
		if t.spins.has(j): an.pose[b] = {"clip": "attack", "at": 0.40, "yaw": -spun * 15.0, "up": 0.0}
	if t.rival >= 0 and t.alive[t.rival] and LORDS.has(String(t.tale.lord)): an.skin[t.rival] = LORDS[String(t.tale.lord)]
	for z: Dictionary in t.tugs:
		var u := clampf(float(z.t) / float(z.dur), 0.0, 1.0); var over_him := float(z.up) > 0.0; an.pose[z.i] = {"clip": "hit", "at": 0.12, "yaw": t.yaw[z.i] + (u * 9.0 if over_him else 0.0), "up": float(z.up) * 4.0 * u * (1.0 - u) + (0.5 * (1.0 - u) if over_him else 0.0), "pitch": -1.2 * sin(u * PI) if over_him else -0.35}
func _piece(k: String, i: int) -> Node3D: ## the i-th link or axe in sight
	if not iron.has(k): iron[k] = []
	while iron[k].size() <= i:
		var n := Node3D.new(); add_child(n); var g: Node = load("res://assets/env/%s.glb" % k).instantiate()
		for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = q.mesh; c.material_override = _lit(String(q.name).get_slice("_", 1)); n.add_child(c)
		g.free(); iron[k].append(n)
	return iron[k][i]
func _arms(v: float) -> void: ## the chain and the axes in the air
	_well(v); _aura(v)
	for l: Dictionary in t.links: if fposmod(float(l.t), 0.45) < v: app.fx.ring(Vector3(l.x, 0.0, -l.d), Color(1.0, 0.82, 0.38, 0.85), 2.3, 0.42) # the place is open: strike here too
	spun += v; var links := 0; var flown := 0
	for z: Dictionary in chains:
		z.t += v; var b := t.body(z.a); if b < 0: continue
		var a := Land.on(Vector3(t.x[b], 0.0, -t.d[b])) + Vector3(0, 0.62, 0); var u := clampf(z.t / 0.10, 0.0, 1.0); var tip := Vector3(z.x, 0.0, z.z)
		if z.i >= 0 and t.gen[z.i] == z.gen: tip = Vector3(t.x[z.i], 0.0, -t.d[z.i])
		elif z.t > 0.10: u = 1.0 - clampf((z.t - 0.10) / 0.24, 0.0, 1.0)
		var e := a.lerp(Land.on(tip) + Vector3(0, 0.55, 0), u); var l := a.distance_to(e); var m := mini(60, int(l / 0.105)); if m < 1: continue
		var way := (e - a) / l; var B := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
		for i in m: var n := _piece("link", links); links += 1; n.visible = true; n.position = a + way * (i + 0.5) * 0.105 - Vector3(0, 0.10 * sin((i + 0.5) / m * PI) * minf(1.0, z.t * 4.0), 0); n.basis = B * Basis(Vector3.FORWARD, PI * 0.5 * (i % 2))
	chains = chains.filter(func(z: Dictionary) -> bool: return z.t < 0.38)
	for z: Dictionary in t.axes:
		var n := _piece("axe", flown); flown += 1; n.visible = true; var o := Land.on(Vector3(z.at[0], 0.0, -float(z.at[1]))) + Vector3(0, 0.55, 0); n.position = o; n.basis = Basis(Vector3.UP, -spun * 24.0).scaled(Vector3.ONE * 1.25)
		if v > 0.0:
			for q in 2: var g := -spun * 24.0 + q * PI; app.fx.seg(o + Vector3(cos(g), 0, -sin(g)) * 0.42, o + Vector3(cos(g + 1.1), 0, -sin(g + 1.1)) * 0.42, 0.05, Color(0.92, 0.96, 1.0, 0.55), 0.10, 2.0)
	for k: String in iron: for i in range(links if k == "link" else flown, iron[k].size()): iron[k][i].visible = false
	for j: int in t.spins:
		var b := t.body(j); if b < 0 or v <= 0.0: continue
		var o := Land.on(Vector3(t.x[b], 0.0, -t.d[b])); var rr := float(t.T.heroes.cang.skills[3].r)
		for q in 2:
			var g := -spun * 15.0 + q * PI; for w in 3: app.fx.seg(o + Vector3(cos(g + w * 0.35), 0, -sin(g + w * 0.35)) * rr * (0.62 + 0.18 * q) + Vector3(0, 0.45 + 0.2 * q, 0), o + Vector3(cos(g + (w + 1) * 0.35), 0, -sin(g + (w + 1) * 0.35)) * rr * (0.62 + 0.18 * q) + Vector3(0, 0.45 + 0.2 * q, 0), 0.22, Color(1.0, 0.90, 0.70, 0.95 - 0.22 * w), 0.14, 4.0)
		if randf() < v * 9.0: app.fx.lay(o, 0.30, rr * 1.5, rr * 2.2, Color(1.0, 0.80, 0.52, 0.24), Fx.WHIRL, 0.15); app.fx.lamp(o + Vector3(0, 0.8, 0), Color(1.0, 0.72, 0.40), 2.6, 0.5, 0.25)
		if randf() < v * 16.0: app.fx.dust(o + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * rr * 0.7, 1, 0.9)
func _show_skill(e: Dictionary) -> void:
	var fx: Fx = app.fx; var s: Sfx = app.sfx; var a := Vector3(e.x, 0.0, -e.d); var b := Vector3(e.tx, 0.0, -e.td)
	var kind_ := String(t.T.heroes[e.who].skills[e.i].type)
	match kind_:
		"dash", "leap":
			s.play("sweep", 0.0, 0.85); s.play("hoof", -2.0); jolt = maxf(jolt, 0.6)
		"slam": s.play("slam", 2.0, 0.7); fx.ring(a, Color(1.0, 0.74, 0.40, 1.0), 4.4, 0.5); fx.lay(a, 4.0, 2.2, 2.6, Color(1, 1, 1, 0.95), Fx.CRACK); fx.billow(a, 14, 3.0, 1.5, Color(0.72, 0.60, 0.44, 0.75), 0.8); jolt = 0.9
		"heal": s.play("drum", 0.0); s.play("cheer", -5.0, 1.1); s.play("mend", -2.0)
		"ward": s.play("enchant"); fx.ring(a, Color(0.50, 0.82, 1.0, 0.95), 2.6, 0.5)
		"call": s.play("horn"); s.play("cheer", -5.0); jolt = maxf(jolt, 0.4)
		"volley": s.play("sweep", -2.0, 1.35); s.play("volley", -2.0)
		"hook":
			s.play("sweep", 0.0, 1.5); s.play("merge", -6.0, 0.7); var got: Array = e.got if not (e.got as Array).is_empty() else [-1]
			for i: int in got: chains.append({"t": 0.0, "a": t.lead if t.who == e.who or t.team.is_empty() else range(t.team.size()).filter(func(j: int) -> bool: return t.his(j, "who") == e.who)[0], "i": i, "gen": t.gen[i] if i >= 0 else 0, "x": b.x, "z": b.z})
			for i: int in e.got: fx.chips(Vector3(t.x[i], 0.5, -t.d[i]), 4, 0.8)
			if not (e.got as Array).is_empty(): jolt = maxf(jolt, 0.45)
		"axe": s.play("sweep", 0.0, 0.9); s.play("sweep", -5.0, 1.4)
		"toss": s.play("sweep", 1.0, 0.7); s.play("cheer", -9.0, 0.8); jolt = maxf(jolt, 0.3)
		"whirl": s.play("horn", -4.0, 1.2); s.play("sweep", 2.0, 0.8); fx.ring(a, Color(1.0, 0.80, 0.50, 0.95), 3.2, 0.4)
	fx.feat(kind_, a, b)
func _end(won: bool) -> void:
	at = At.OVER; over = 0.0; _drop(); var trek_ := Trek.on_road(t.T, t.war); var w := {"gold": Trek.over(t.T, app.save.body.get("trek", {}), t.war, won, t.clock()), "fresh": false, "shields": 0} if trek_ else Tale.settle(app.save.body, t) if won else {"gold": 30 if t.clock() >= 120.0 else 0, "fresh": false, "shields": 0}; prize = w.gold; fresh = w.fresh; shields = w.shields; Merits.tale(app.save.body, won, t.kills, t.joined); Merits.add(app.save.body, "burnt", t.scorched)
	app.war.s.gold = int(app.war.s.gold) + prize; app.save.body.erase("tale_war"); app._store(); app.sfx.song(""); app.sfx.play("win" if won else "lose"); app.sfx.play("cheer" if won else "fall"); app.crowd.an.cheer = won
	if t.why == "keep": var p := t.keep_at(1 if won else 0); app.fx.breach(Vector3(p.x, 0.3, -p.y)); app.sfx.play("breach"); jolt = 1.0; for q in 3: app.fx.event([Sim.Ev.BOOM, p.x + (q - 1) * 0.7, p.y, 0])
func _result() -> void: hud.visible = false; app.menus.tale_result(t, prize, fresh, shields)
func keep() -> void: snap = 0.0; if t.out == Realm.Out.RUN and not app.arg.has("tour"): app.save.body.tale_war = t.freeze(); app._store()
func pause() -> void: if at == At.PLAY: _drop(); (hud as TaleHud).shop = false; t.hush = not talk.is_empty(); at = At.PAUSE; hud.line_t = 0.0; hud.line.visible = false; hud.queue_redraw(); keep(); app.menus.tale_paused(t)
