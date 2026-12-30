class_name TaleHud extends RealmHud
## What the hero story shows over the field: the aim, the two keeps, the commander's strength, his four skills, and the choice of a talent.
const SKILL_PICS := {"lunge": "way_blade", "rally": "card_drum", "bulwark": "way_wall", "reserve": "card_guard", "volley": "card_archer", "frost": "el_ice", "spring": "way_swift", "rain": "el_fire", "quake": "card_rocks", "awe": "el_arcane", "charge": "card_cavalry", "storm": "el_thunder"}
const PERK_PICS := {"hp": "res_food", "dmg": "way_blade", "cool": "way_swift", "foot": "card_cavalry", "leech": "el_tornado", "art": "el_arcane", "men": "card_guard", "tough": "way_wall"}
const FACES := {"huo": "lead_huo", "su": "lead_su", "yue": "lead_yue", "fire": "foe_general", "frost": "foe_general", "thunder": "foe_general", "elder": "card_peasant", "scout": "card_light"}
var f: TaleField; var t_: Tale; var live: Live
func _init(a: TaleField) -> void: super(a); f = a; t_ = a.t; live = Live.new(self); add_child(live); aim.visible = false
func skip(id: int) -> bool: return id == t_.band or r.squads[id].kind == Sim.Kind.GENERAL
func aim_of() -> Variant: return int(t_.goal.n) if t_.goal.type == "duel" else [int(t_.goal.n), int(t_.goal.secs)] if t_.goal.type == "hold" else super()
func _aim_line() -> String: return Tx.t("t_now_duel", [t_.felled, int(t_.goal.n)]) if t_.goal.type == "duel" else Tx.t("w_goal_rings", aim_of()) if t_.goal.type == "hold" else super()
func _said() -> float: return size.y * 0.60 if turned else top + 150.0 * k
# ---- where things are
func disc(i: int) -> Vector2: ## the middle of a skill
	if turned: return Vector2(size.x - Platform.sides().y * size.x - (130.0 + 230.0 * (1 - i % 2)) * k, size.y - low - (445.0 - 295.0 * (i / 2)) * k)
	return Vector2((size.x - 1206.0 * k) * 0.5 + (398.0 + 218.0 * i) * k, size.y - low - 150.0 * k)
func rad() -> float: return 98.0 * k
func face() -> Vector2: return Vector2(30.0 * k + Platform.sides().x * size.x + 110.0 * k, size.y - low - 150.0 * k) if turned else Vector2((size.x - 1206.0 * k) * 0.5 + 146.0 * k, size.y - low - 150.0 * k)
func perk(i: int) -> Rect2: var s := minf(k, 1.5); var sz := Vector2(1000, 230) * s; return Rect2(Vector2((size.x - sz.x) * 0.5, size.y * (0.5 if turned else 0.42) + (i - 1) * (sz.y + 22.0 * s) - sz.y * 0.5 + (50.0 * s if turned else 0.0)), sz)
func map_() -> Rect2: var s := Vector2(290, 290) * k; return Rect2(Vector2(24.0 + Platform.sides().x * size.x, top + 126.0 * k), s)
func place(p: Vector2) -> Vector2: var q := map_(); var l := t_.lie; return Vector2(l.x0 + (p.x - q.position.x) / q.size.x * l.inch * (l.nx - 1), l.d0 + (q.end.y - p.y) / q.size.y * l.inch * (l.nd - 1))
func skip_at() -> Rect2: var q := _book(); return Rect2(q.end - Vector2(240, 100) * k, Vector2(240, 100) * k)
func _book() -> Rect2: var wide := minf(size.x - 40.0, 1160.0 * k); return Rect2((size.x - wide) * 0.5, size.y - low - 460.0 * k, wide, 440.0 * k)
func over(p: Vector2) -> String:
	if not f.talk.is_empty(): return "talk"
	if choosing:
		for i in t_.offer.size(): if perk(i).has_point(p): return "perk_%d" % i
		return "none"
	for i in 4: if disc(i).distance_to(p) < rad() + 10.0: return "skill_%d" % i
	if face().distance_to(p) < 122.0 * k: return "home"
	if map_().has_point(p): return "map"
	return ""
# ---- drawing
func _process(dt: float) -> void:
	t += dt; line_t -= dt; line.visible = line_t > 0.0 and f.talk.is_empty() and not choosing; line.modulate.a = clampf(line_t * 4.0, 0.0, 1.0); line.size = Vector2.ZERO; line.position = Vector2((size.x - line.get_minimum_size().x) * 0.5, _said()); quick.t = "×%d" % w.speed; aim.visible = false; choosing = not t_.offer.is_empty()
	var now := [size, down, choosing, w.speed, f.talk.size(), _aim_line(), int(r.clock()), int(r.side[0].hp / 13.0), int(r.side[1].hp / 13.0), int(r.hold[0] * 4.0), int(r.hold[1] * 4.0), int(t_.hp[t_.me]) if t_.alive_me() else ceili(t_.back) - 9999, t_.level, int(t_.xp), t_.cool.map(func(v: float) -> int: return ceili(v * 8.0)), line.visible, line.get_minimum_size(), f.pick]
	if now != key: key = now; queue_redraw(); quick.queue_redraw()
	live.queue_redraw()
func _draw() -> void:
	var x0 := 24.0 + Platform.sides().x * size.x; var h := 112.0 * k; var wide := btn.position.x - x0 - 14.0 if not turned else 900.0 * k
	Ui.frame(self, "fr_panel", Rect2(x0, top, wide, h), Color.WHITE, 34.0); draw_string(Ui.serif, Vector2(x0 + 34.0 * k, top + 72.0 * k), _aim_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * k), Ui.PAPER); Ui.text(self, Ui.sans, Tx.clock(int(r.clock())), Vector2(x0 + wide - 90.0 * k, top + h * 0.5), int(44 * k), Ui.GOLD)
	for s in 2:
		if r.hold[s] <= 0.0: continue
		var c := Vector2(size.x * 0.5, size.y * 0.30); var bw := 420.0 * minf(k, 1.4); Ui.gauge(self, Rect2(c.x - bw * 0.5, c.y, bw, 24.0 * k), r.hold[s] / r.hold_need(s), Ui.GOLD if s == 0 else Color("d8442e")); Ui.text(self, Ui.sans, str(ceili(r.hold_need(s) - r.hold[s])), c + Vector2(0, -30.0 * k), int(52 * k), Ui.PAPER if s == 0 else Color("ffb09a"), 12)
	if not f.talk.is_empty(): return
	_person(); for i in 4: _skill(i)
	if line.visible: var m := line.get_minimum_size(); Ui.frame(self, "fr_panel", Rect2(size.x * 0.5 - m.x * 0.5 - 34.0, _said() - 12.0, m.x + 68.0, m.y + 24.0), Color.WHITE, 30.0)
	if choosing: _talents()
func _person() -> void: ## his face, his level, his strength and how far to the next level
	var c := face(); var rr := 112.0 * k; var up := t_.alive_me(); Ui.disc(self, c, rr + 8.0 * k, Color(0, 0, 0, 0.6)); Ui.disc(self, c, rr, Color("1b2740")); var s := rr * 1.62; _pic(FACES[t_.who], Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), Color.WHITE if up else Color(0.34, 0.35, 0.40))
	draw_arc(c, rr, 0, TAU, 56, Color(0.10, 0.12, 0.16), 14.0 * k, true); var full := t_.max_hp(0, t_.hero_kind()); var part := clampf(t_.hp[t_.me] / full, 0.0, 1.0) if up else 0.0
	if part > 0.0: draw_arc(c, rr, -PI * 0.5, -PI * 0.5 + TAU * part, 56, Color("6fd06a") if part > 0.35 else Color("e2553a"), 12.0 * k, true)
	if t_.level <= t_.T.xp.need.size(): draw_arc(c, rr + 13.0 * k, -PI * 0.5, -PI * 0.5 + TAU * clampf(t_.xp / t_.need(), 0.0, 1.0), 56, Ui.GOLD, 6.0 * k, true)
	var b := c + Vector2(80, 78) * k; Ui.disc(self, b, 37.0 * k, Ui.GOLD); Ui.disc(self, b, 32.0 * k, Color("2a1a06")); Ui.text(self, Ui.sans, str(t_.level), b, int(44 * k), Ui.GOLD)
	if not up: Ui.text(self, Ui.sans, str(ceili(t_.back)), c, int(92 * k), Ui.PAPER, 16)
	Ui.text(self, Ui.serif, Tx.t("t_go_home" if up else "t_waiting"), c + Vector2(0, rr + 34.0 * k), int(36 * k), Ui.PAPER, 10)
func _skill(i: int) -> void:
	var S: Dictionary = t_.H.skills[i]; var c := disc(i); var rr := rad(); var no := t_.why_not(i); var shut := no == "level"; var hot := no == ""; var on := down == "skill_%d" % i
	Ui.disc(self, c, rr + 6.0 * k, Color(0, 0, 0, 0.6)); Ui.disc(self, c, rr, Ui.GOLD if hot else Color(0.36, 0.32, 0.26)); Ui.disc(self, c, rr * 0.91, Color("35568c") if on else (Color("24406e") if hot else Color("1a2130"))); var s := rr * 1.42; _pic(SKILL_PICS[S.id], Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(1, 1, 1, 1.0) if hot else Color(0.55, 0.58, 0.66, 0.35 if shut else 0.8))
	var cd := float(S.cd) * (1.0 - minf(0.5, t_.perk("cool"))); var left: float = t_.cool[i]
	if left > 0.0:
		var pts := PackedVector2Array([c]); var a := TAU * clampf(left / cd, 0.0, 1.0); for q in 25: var u := -PI * 0.5 - a * q / 24.0; pts.append(c + Vector2(cos(u), sin(u)) * rr * 0.91)
		if a > 0.05: draw_colored_polygon(pts, Color(0.02, 0.03, 0.06, 0.66))
		Ui.text(self, Ui.sans, str(ceili(left)), c, int(68 * k), Ui.PAPER, 14)
	if shut: Ui.text(self, Ui.sans, Tx.t("t_at", int(S.at)), c, int(40 * k), Ui.PAPER, 12)
	Ui.text(self, Ui.serif, Tx.t("t_" + S.id), c + Vector2(0, rr + 34.0 * k), int(42 * k), Ui.GOLD if hot else Ui.MUTED, 10)
func _talents() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.62)); var s := minf(k, 1.5); Ui.text(self, Ui.serif, Tx.t("t_choose", t_.level), Vector2(size.x * 0.5, perk(0).position.y - 70.0 * s), int(64 * s), Ui.GOLD, 14)
	for i in t_.offer.size():
		var q := perk(i); var id: String = t_.offer[i]; var c := q.position + Vector2(130, 115) * s; Ui.frame(self, "fr_plain", q, Color(0.72, 0.72, 0.76) if down == "perk_%d" % i else Color.WHITE, 40.0); Ui.disc(self, c, 86.0 * s, Ui.GOLD); Ui.disc(self, c, 79.0 * s, Color("1b2740")); _pic(PERK_PICS[id], Rect2(c - Vector2(58, 58) * s, Vector2(116, 116) * s))
		draw_string(Ui.serif, q.position + Vector2(250, 100) * s, Tx.t("t_p_" + id), HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * s), Ui.GOLD); draw_string(Ui.sans, q.position + Vector2(250, 172) * s, Tx.t("t_p_%s_d" % id), HORIZONTAL_ALIGNMENT_LEFT, -1, int(42 * s), Ui.PAPER)
class Live extends Control: ## what moves with the men: the bars over the two commanders, the line of a skill, and the talk before a chapter
	var h: TaleHud
	func _init(a: TaleHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func bar(i: int, name_: String, lv: int, part: float, c: Color) -> void:
		var r := h.r; var p := h.spot(r.x[i], r.d[i], 1.45) - Vector2(0, 20.0 * h.k); var bw := 168.0 * h.k; Ui.gauge(self, Rect2(p.x - bw * 0.5, p.y, bw, 20.0 * h.k), part, c, 3.0); Ui.text(self, Ui.serif, "%s %d" % [name_, lv], p - Vector2(0, 24.0 * h.k), int(34 * h.k), Ui.PAPER, 10)
	func _draw() -> void:
		var t: Tale = h.t_
		if not h.f.talk.is_empty(): _talk(h.f.talk[0]); return
		if h.choosing: return
		_plan(t); for s in 2: if h.life(s).position.y > h.top + 120.0 * h.k and h.life(s).end.y < h.disc(0).y - h.rad() - 20.0 * h.k: Ui.gauge(self, h.life(s), float(t.side[s].hp) / float(t.side[s].full), Color("3f78c4") if s == 0 else Color("b8362a"), 3.0)
		if t.rival >= 0 and t.alive[t.rival] and not t.veil[t.rival]: bar(t.rival, Tx.t("t_lord_" + t.tale.lord), t.lord_level, t.hp[t.rival] / t.max_hp(1, Sim.Kind.GENERAL), Color("d8442e"))
		if not t.alive_me(): return
		bar(t.me, Tx.t("lead_" + t.who), t.level, t.hp[t.me] / t.max_hp(0, t.hero_kind()), Color("5fc45a"))
		if h.f.pick >= 0 and h.over(h.f.finger) == "":
			var g := h.f._target(h.f.finger); var a := h.spot(t.x[t.me], t.d[t.me], 0.2); var b := h.spot(g.x, g.y); if a.distance_to(b) < 30.0: return
			for i in 10: var u := fposmod(i / 10.0 + h.t * 0.5, 1.0); Ui.disc(self, a.lerp(b, u), 8.0 * h.k, Color(1.0, 0.80, 0.40, minf(1.0, minf(u, 1.0 - u) * 6.0)))
	static var charts := {}
	static func _chart(l: Land) -> Texture2D: ## heights pale, cliffs dark, water blue
		if charts.has(l.name_): return charts[l.name_]
		var m := Image.create(l.nx, l.nd, false, Image.FORMAT_RGBA8); var snow := l.name_ in BattleEnv.WINTERS
		for j in l.nd:
			for i in l.nx:
				var o := j * l.nx + i; var v := l.h[o]; var c := Color(0.20, 0.27, 0.17).lerp(Color(0.62, 0.60, 0.40), clampf(v / 1.25, 0.0, 1.0)) if not snow else Color(0.34, 0.40, 0.46).lerp(Color(0.86, 0.90, 0.94), clampf(v / 1.25, 0.0, 1.0))
				if l.shut[o]: c = Color(0.10, 0.10, 0.09) if l.tall[o] < 0.05 else Color(0.10, 0.20, 0.10)
				elif v < -0.30: c = Color(0.22, 0.42, 0.56)
				m.set_pixel(i, l.nd - 1 - j, c)
		charts[l.name_] = ImageTexture.create_from_image(m); return charts[l.name_]
	func _plan(t: Tale) -> void: ## the whole field in small: who holds what, where the men are, and what the eye sees of it
		var q := h.map_(); var u := h.k; var us := Color("6fb4ff"); var them := Color("ff6a4a")
		var on := func(x: float, d: float) -> Vector2: return Vector2(q.position.x + q.size.x * (x - t.lie.x0) / (t.lie.inch * (t.lie.nx - 1)), q.end.y - q.size.y * (d - t.lie.d0) / (t.lie.inch * (t.lie.nd - 1)))
		draw_rect(q, Color(0.05, 0.08, 0.07, 0.72)); draw_rect(q, Color(Ui.GOLD, 0.55), false, 3.0 * u)
		if t.lie: draw_texture_rect(_chart(t.lie), q, false)
		for z: Dictionary in t.sites: var c: Vector2 = on.call(z.x, z.d); draw_arc(c, 11.0 * u, 0, TAU, 20, us if z.own == 0 else (them if z.own == 1 else Color(0.9, 0.85, 0.7, 0.8)), 5.0 * u)
		for s in 2: # the two keeps, and how much of them stands
			var c: Vector2 = on.call(t.keep_at(s).x, t.keep_at(s).y); var w := 46.0 * u; draw_rect(Rect2(c - Vector2(w * 0.5, 9.0 * u), Vector2(w, 18.0 * u)), Color(0.04, 0.05, 0.07)); draw_rect(Rect2(c - Vector2(w * 0.5, 9.0 * u), Vector2(w * float(t.side[s].hp) / float(t.side[s].full), 18.0 * u)), us if s == 0 else them)
		for c: Dictionary in t.dens: if not c.ids.is_empty(): var o: Vector2 = on.call(c.x, c.d); draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 7) * u, o + Vector2(0, -10) * u, o + Vector2(9, 7) * u]), Color("e0a040"))
		for id in t.squads.size():
			var g: Dictionary = t.squads[id]; if g.dead or id == t.band or g.has("den") or (g.m as Array).is_empty() or g.side == 1 and g.get("hid", false): continue
			var c := t.centre(id); if c != Vector2.ZERO: draw_circle(on.call(c.x, c.y), (5.0 if g.kind != Sim.Kind.GENERAL else 9.0) * u, us if g.side == 0 else them)
		if t.alive_me(): var c: Vector2 = on.call(t.x[t.me], t.d[t.me]); draw_circle(c, 11.0 * u, Color(0, 0, 0, 0.7)); draw_circle(c, 8.0 * u, Color("ffe08a"))
	func _talk(l: Array) -> void:
		var q := h._book(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.42)); Ui.frame(self, "fr_panel", q, Color.WHITE, 46.0); var s := 330.0 * h.k; h_pic(TaleHud.FACES[l[0]], Rect2(q.position + Vector2(24, 50) * h.k, Vector2(s, s)))
		var x := q.position.x + 380.0 * h.k; draw_string(Ui.serif, Vector2(x, q.position.y + 90.0 * h.k), Menus.speaker(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(56 * h.k), Ui.GOLD); var rows := Ui.even(l[1], 14).split("\n")
		for i in rows.size(): draw_string(Ui.sans, Vector2(x, q.position.y + (170.0 + 68.0 * i) * h.k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(48 * h.k), Ui.PAPER)
		var c := h.skip_at().get_center(); Ui.text(self, Ui.sans, Tx.t("t_skip"), c, int(38 * h.k), Ui.MUTED); Ui.text(self, Ui.sans, Tx.t("t_tap"), Vector2(x + 150.0 * h.k, c.y), int(38 * h.k), Color(Ui.GOLD, 0.6 + 0.4 * sin(h.t * 4.0)))
	func h_pic(n: String, at: Rect2) -> void: var a := Ui.art(n); if a: draw_texture_rect(a, at, false)
