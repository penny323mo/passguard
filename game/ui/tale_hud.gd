class_name TaleHud extends RealmHud
## What the hero story shows over the field: the aim, the two keeps, the commander's strength, his four skills, and the choice of a talent.
const SIGNS := {"fire": ["el_fire", Color("a8330c")], "frost": ["el_ice", Color("2c7f9c")], "thunder": ["el_thunder", Color("5b2fa0")]}
const SKILL_PICS := {"lunge": "way_blade", "rally": "card_drum", "bulwark": "way_wall", "reserve": "card_guard", "volley": "card_archer", "frost": "el_ice", "spring": "way_swift", "rain": "el_fire", "quake": "card_rocks", "awe": "el_arcane", "charge": "card_cavalry", "storm": "el_thunder", "hook": "sk_hook", "axes": "sk_axes", "toss": "sk_toss", "whirl": "sk_whirl"}
const PERK_PICS := {"hp": "res_food", "dmg": "way_blade", "cool": "way_swift", "foot": "card_cavalry", "leech": "el_tornado", "art": "el_arcane", "men": "card_guard", "tough": "way_wall"}
const FACES := {"huo": "lead_huo", "su": "lead_su", "yue": "lead_yue", "cang": "lead_cang", "fire": "foe_fire", "frost": "foe_frost", "thunder": "foe_thunder", "elder": "card_peasant", "scout": "card_light"}
const GEAR := ["blade", "mail", "boots", "jade", "cup", "flag"]
var shop := false; var coin := -1.0; var more := 0.0; var more_t := 0.0 ## the armoury page; the silver last seen, and what has just come in
var f: TaleField; var t_: Tale; var live: Live
static func pic_of(k: String) -> String: return SKILL_PICS[k.substr(2)] if k.begins_with("x_") else PERK_PICS[k]
func _init(a: TaleField) -> void: super(a); f = a; t_ = a.t; live = Live.new(self); add_child(live); aim.visible = false
func skip(id: int) -> bool: return id == t_.band or r.squads[id].kind in [Sim.Kind.GENERAL, Sim.Kind.HERO]
func others() -> Array: return range(t_.team.size()).filter(func(j: int) -> bool: return j != t_.lead)
func mate(n_: int) -> Vector2: return face() + (Vector2(232.0 + 172.0 * n_, 34.0) if turned else Vector2(-30.0, -238.0 - 186.0 * n_ - (34.0 if n_ == t_.team.size() - 1 else 0.0))) * k ## the others, and after them the button that calls them to his side
func aim_of() -> Variant: return [Tx.clock(int(t_.goal.secs)), int(t_.goal.n)] if t_.goal.type == "burn" else int(t_.goal.n) if t_.goal.type in ["escort", "bring", "flags"] else int(t_.goal.n) if t_.goal.type == "duel" else [int(t_.goal.n), int(t_.goal.secs)] if t_.goal.type == "hold" else super()
func _hour(at: Vector2) -> void: ## how long it has gone on; on the road of beacons, how long until day
	if not t_.tale.has("dawn"): Ui.text(self, Ui.sans, Tx.clock(int(r.clock())), at - Vector2(90.0 * k, 0), int(44 * k), Ui.GOLD); return
	var left := maxi(0, ceili(float(t_.tale.dawn) - r.clock())); Ui.text(self, Ui.serif, Tx.t("t_dawn", Tx.clock(left)), at - Vector2(128.0 * k, 0), int(42 * k), Color("ff8a6a") if left <= 30 else Ui.GOLD)
func _aim_line() -> String:
	match String(t_.goal.type):
		"escort", "bring": return Tx.t("t_now_" + t_.goal.type, [mini(t_.brought, int(t_.goal.n)), int(t_.goal.n)])
		"boats": return super()
		"flags": return Tx.t("t_now_flags", [t_.brought, int(t_.goal.n), t_.stolen, int(t_.goal.let)])
		"burn": return Tx.t("t_now_burn", [t_.burnt, int(t_.goal.n), Tx.clock(maxi(0, ceili(float(t_.goal.secs) - t_.clock())))])
	if t_.oath == 2: return Tx.t("t_now_oath")
	return Tx.t("t_now_duel", [t_.felled, int(t_.goal.n)]) if t_.goal.type == "duel" else Tx.t("w_goal_rings", aim_of()) if t_.goal.type == "hold" else super()
func _mid() -> float: return size.x * 0.5 if turned else (map_().end.x + quick.position.x) * 0.5 ## words are said between the small map and the speed button
func _said() -> float: return top + 150.0 * k
func _air_at(wide: float) -> Vector2: return Vector2(size.x - 24.0 - wide, Platform.hung(size) + 10.0 * k) if Platform.hung(size) > 0.0 else Vector2(btn.position.x + 112.0 * k - wide, (btn if turned else quick).position.y + 124.0 * k) ## under the buttons, clear of the words in the middle
# ---- where things are
func disc(i: int) -> Vector2: ## the middle of a skill
	if turned: return Vector2(size.x - Platform.sides().y * size.x - (130.0 + 230.0 * (1 - i % 2)) * k, size.y - low - (445.0 - 295.0 * (i / 2)) * k)
	return Vector2(size.x - (808.0 - 218.0 * i) * k, size.y - low - 150.0 * k) ## under the right thumb
func rad() -> float: return 98.0 * k
func face() -> Vector2: return Vector2(30.0 * k + Platform.sides().x * size.x + 110.0 * k, size.y - low - 150.0 * k) if turned else Vector2(146.0 * k, size.y - low - 150.0 * k)
func _mid_x() -> float: var e := Platform.sides(); return size.x * (0.5 + (e.x - e.y) * 0.5) ## the middle of what is free of the clock
func _big() -> float: return 2.1 if turned else minf(1.6, (_mid_x() * 2.0 if Platform.sides().y > 0.0 else size.x) * 0.84 / 1000.0) ## how large the three talents are drawn
func perk(i: int) -> Rect2: var s := _big(); var sz := Vector2(1000, 230) * s; return Rect2(Vector2(_mid_x() - sz.x * 0.5, maxf(size.y * (0.5 if turned else 0.42), 0.0 if turned else btn.position.y + 126.0 * k + 497.0 * s) + (i - 1) * (sz.y + 22.0 * s) - sz.y * 0.5 + (50.0 * s if turned else 0.0)), sz)
func map_() -> Rect2: var s := Vector2(290, 290) * k; return Rect2(Vector2(24.0 + Platform.sides().x * size.x, top + 126.0 * k), s)
func purse() -> Rect2: var q := map_(); return Rect2(Vector2(q.end.x + 14.0, q.position.y) if turned else Vector2(q.position.x, q.end.y + 14.0 * k), Vector2(290, 104) * k)
func _shop() -> Dictionary: ## the page of six: two across on an upright phone, three on its side
	var cols := 3 if turned else 2; var rows := 6 / cols; var s := minf(2.2 if turned else 1.6, minf((size.x - 48.0 - (Platform.sides().x + Platform.sides().y) * size.x) / (cols * 562.0), (size.y - btn.position.y - low - 126.0 * k) / (rows * (404.0 if turned else 450.0) + 310.0))); var cell := Vector2(540, 384 if turned else 430) * s; var all := Vector2(cols * cell.x + (cols - 1) * 22.0 * s, rows * cell.y + (rows - 1) * 20.0 * s + 300.0 * s)
	return {"s": s, "cols": cols, "cell": cell, "at": Vector2(_mid_x() - all.x * 0.5, btn.position.y + 126.0 * k + (size.y - btn.position.y - low - 126.0 * k - all.y) * 0.5), "all": all}
func ware(i: int) -> Rect2: var g := _shop(); return Rect2(g.at + Vector2((i % int(g.cols)) * (g.cell.x + 22.0 * g.s), 160.0 * g.s + (i / int(g.cols)) * (g.cell.y + 20.0 * g.s)), g.cell)
func shut_at() -> Rect2: var g := _shop(); return Rect2(Vector2(_mid_x() - 240.0 * g.s, g.at.y + g.all.y - 120.0 * g.s), Vector2(480, 120) * g.s)
func skip_at() -> Rect2: var q := _book(); return Rect2(q.end - Vector2(240, 100) * k, Vector2(240, 100) * k)
func _book() -> Rect2: var wide := minf(size.x - 40.0, 1160.0 * k); return Rect2((size.x - wide) * 0.5, size.y - low - 460.0 * k, wide, 440.0 * k)
const CALM := 0.7; var settle := 0.0 ## the talents come up under a finger that is busy with the field: for this long a touch does not choose (PG-REQ-274)
func over(p: Vector2) -> String:
	if not f.talk.is_empty(): return "talk"
	if shop:
		for i in GEAR.size(): if ware(i).has_point(p): return "ware_" + GEAR[i]
		return "shut" if shut_at().has_point(p) else "none"
	if choosing:
		if settle < CALM: return "none"
		for i in t_.offer.size(): if perk(i).has_point(p): return "perk_%d" % i
		return "none"
	for i in 4: if disc(i).distance_to(p) < rad() + 10.0: return "skill_%d" % i
	if face().distance_to(p) < 122.0 * k: return "home"
	if not t_.team.is_empty(): for n_ in t_.team.size(): if mate(n_).distance_to(p) < 84.0 * k: return "mate_%d" % n_ if n_ < t_.team.size() - 1 else "gather"
	if map_().has_point(p): return "map"
	if purse().has_point(p): return "purse"
	return ""
# ---- drawing
func _process(dt: float) -> void:
	quick.visible = not shop and not choosing; t += dt; line_t -= dt; line.visible = line_t > 0.0 and f.talk.is_empty() and not choosing and not shop; line.modulate.a = clampf(line_t * 4.0, 0.0, 1.0); line.size = Vector2.ZERO; line.position = Vector2(_mid() - line.get_minimum_size().x * 0.5, _said()); quick.t = "×%d" % w.speed; aim.visible = false; choosing = not t_.offer.is_empty(); settle = settle + dt if choosing else 0.0
	if coin >= 0.0 and t_.silver - coin >= 20.0: more = (more if more_t > 0.0 else 0.0) + t_.silver - coin; more_t = 1.6
	coin = t_.silver; more_t = maxf(0.0, more_t - dt)
	var now := [others().map(func(j: int) -> Array: var b := t_.body(j); return [int(t_.hp[b]) if b >= 0 else ceili(t_.his(j, "back")) - 9999, t_.his(j, "level")]), t_.lead, t_.close, ceili(t_.fury), ceili(t_.gift_t[0]), t_.gift_k[0], shop, int(t_.silver), _ripe(), int(more_t * 10.0), str(t_.gear), size, down, choosing, settle < CALM, w.speed, f.talk.size(), _aim_line(), int(r.clock()), int(r.side[0].hp / 13.0), int(r.side[1].hp / 13.0), int(r.hold[0] * 4.0), int(r.hold[1] * 4.0), int(t_.hp[t_.me]) if t_.alive_me() else ceili(t_.back) - 9999, t_.level, int(t_.xp), t_.cool.map(func(v: float) -> int: return ceili(v * 8.0)), line.visible, line.get_minimum_size(), f.pick]
	if now != key: key = now; queue_redraw(); quick.queue_redraw()
	live.queue_redraw()
func _draw() -> void:
	var x0 := 24.0 + Platform.sides().x * size.x; var h := 112.0 * k; var wide := end - x0 if not turned else 900.0 * k
	Ui.frame(self, "fr_panel", Rect2(x0, top, wide, h), Color.WHITE, 34.0); draw_string(Ui.serif, Vector2(x0 + 34.0 * k, top + 72.0 * k), _aim_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * k), Ui.PAPER); _hour(Vector2(x0 + wide, top + h * 0.5)); _air_sign(); _push_sign()
	for s in 2:
		if r.hold[s] <= 0.0: continue
		var c := Vector2(size.x * 0.5, size.y * 0.30); var bw := 420.0 * minf(k, 1.4); Ui.gauge(self, Rect2(c.x - bw * 0.5, c.y, bw, 24.0 * k), r.hold[s] / r.hold_need(s), Ui.GOLD if s == 0 else Color("d8442e")); Ui.text(self, Ui.sans, str(ceili(r.hold_need(s) - r.hold[s])), c + Vector2(0, -30.0 * k), int(52 * k), Ui.PAPER if s == 0 else Color("ffb09a"), 12)
	if not f.talk.is_empty(): return
	_person(); for i in 4: _skill(i)
	if not t_.team.is_empty(): _mates()
	if not shop: _purse()
	if line.visible: var m := line.get_minimum_size(); Ui.frame(self, "fr_panel", Rect2(_mid() - m.x * 0.5 - 34.0, _said() - 12.0, m.x + 68.0, m.y + 24.0), Color.WHITE, 30.0)
	if choosing: _talents()
	elif shop: _armoury()
func _push_sign() -> void: ## the assault: how long till it comes, then how many of its squads still stand (PG-REQ-315)
	var left := t_.pushing(); var s := Tx.t("t_push_in", ceili(t_.push_t)) if t_.push_told else (Tx.t("t_push_left", left) if left > 0 else ""); if s == "": return
	var gs := int(38 * k); var wide := Ui.serif.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x + 44.0 * k; var p := _air_at(wide) + Vector2(0, 70.0 * k if _air_word() != "" else 0.0)
	draw_rect(Rect2(p, Vector2(wide, 58.0 * k)), Color(0.42, 0.07, 0.05, 0.72 + 0.2 * sin(t * 6.0))); draw_rect(Rect2(p, Vector2(6.0 * k, 58.0 * k)), Color("ff8a6a")); draw_string(Ui.serif, p + Vector2(24, 42) * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color("ffe0d4"))
func _under_his_sky(c: Vector2, rr: float) -> void: ## a slow shimmer in the colour of the sky round him whom it favours
	var a: Color = AIR_INK[t_.felt()]; Ui.disc(self, c, rr + 34.0 * k, Color(a, 0.20)); Ui.disc(self, c, rr + 26.0 * k, Color(a.lightened(0.25), 0.78 + 0.22 * sin(t * 3.0)))
func _person() -> void: ## his face, his level, his strength and how far to the next level
	if t_.suits(t_.who): _under_his_sky(face(), 112.0 * k)
	var c := face(); var rr := 112.0 * k; var up := t_.alive_me(); Ui.disc(self, c, rr + 8.0 * k, Color(0, 0, 0, 0.6)); Ui.disc(self, c, rr, Color("1b2740")); var s := rr * 1.62; _pic(FACES[t_.who], Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), Color.WHITE if up else Color(0.34, 0.35, 0.40))
	draw_arc(c, rr, 0, TAU, 56, Color(0.10, 0.12, 0.16), 14.0 * k, true); var full := t_.max_hp(0, t_.hero_kind()); var part := clampf(t_.hp[t_.me] / full, 0.0, 1.0) if up else 0.0
	if part > 0.0: draw_arc(c, rr, -PI * 0.5, -PI * 0.5 + TAU * part, 56, Color("6fd06a") if part > 0.35 else Color("e2553a"), 12.0 * k, true)
	if t_.level <= t_.T.xp.need.size(): draw_arc(c, rr + 13.0 * k, -PI * 0.5, -PI * 0.5 + TAU * clampf(t_.xp / t_.need(), 0.0, 1.0), 56, Ui.GOLD, 6.0 * k, true)
	var b := c + Vector2(80, 78) * k; Ui.disc(self, b, 37.0 * k, Ui.GOLD); Ui.disc(self, b, 32.0 * k, Color("2a1a06")); Ui.text(self, Ui.sans, str(t_.level), b, int(44 * k), Ui.GOLD)
	if not up: Ui.text(self, Ui.sans, str(ceili(t_.back)), c, int(92 * k), Ui.PAPER, 16)
	Ui.text(self, Ui.serif, Tx.t("t_go_home" if up else "t_waiting"), c + Vector2(0, rr + 34.0 * k), int(36 * k), Ui.PAPER, 10)
func _mates() -> void: ## those who fight for themselves: a tap on one, and the finger leads him
	var l := others(); var rr := 74.0 * k
	for n_ in l.size():
		if t_.suits(t_.his(l[n_], "who")): _under_his_sky(mate(n_), rr - 8.0 * k)
		var j: int = l[n_]; var c := mate(n_); var b := t_.body(j); var up: bool = b >= 0 and t_.alive[b] == 1; Ui.disc(self, c, rr + 6.0 * k, Color(0, 0, 0, 0.6)); Ui.disc(self, c, rr, Color("35568c") if down == "mate_%d" % n_ else Color("1b2740")); var s := rr * 1.62
		_pic(FACES[t_.his(j, "who")], Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), Color.WHITE if up else Color(0.34, 0.35, 0.40)); draw_arc(c, rr, 0, TAU, 44, Color(0.10, 0.12, 0.16), 10.0 * k, true)
		if up: var part := clampf(t_.hp[b] / t_.full_of(b), 0.0, 1.0); draw_arc(c, rr, -PI * 0.5, -PI * 0.5 + TAU * part, 44, Color("6fd06a") if part > 0.35 else Color("e2553a"), 9.0 * k, true)
		else: Ui.text(self, Ui.sans, str(ceili(t_.his(j, "back"))), c, int(62 * k), Ui.PAPER, 14)
		var m := c + Vector2(54, 52) * k; Ui.disc(self, m, 26.0 * k, Ui.GOLD); Ui.disc(self, m, 22.0 * k, Color("2a1a06")); Ui.text(self, Ui.sans, str(t_.his(j, "level")), m, int(32 * k), Ui.GOLD)
	var g := mate(l.size()); var z := 62.0 * k; Ui.disc(self, g, z + 5.0 * k, Color(0, 0, 0, 0.6)); Ui.disc(self, g, z, Ui.GOLD if t_.close else Color(0.42, 0.40, 0.36)); Ui.disc(self, g, z * 0.90, Color("35568c") if down == "gather" else (Color("24406e") if t_.close else Color("1a2130"))); _pic("rally" if t_.close else "g_flag", Rect2(g - Vector2.ONE * z * 0.66, Vector2.ONE * z * 1.32)); Ui.text(self, Ui.serif, Tx.t("t_close" if t_.close else "t_apart"), g + Vector2(0, z + 24.0 * k), int(34 * k), Ui.GOLD if t_.close else Ui.PAPER, 10)
func _skill(i: int) -> void:
	var S: Dictionary = t_.H.skills[i]; if t_.combo.has(t_.cur) and i == 0: draw_arc(disc(0), rad() + 14.0 * k, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(t_.combo[t_.cur]) / float(S.get("twice", 3.0)), 0.0, 1.0), 40, Color("ffb45a"), 9.0 * k) # time left for the second charge
	var own: bool = "x_" + String(S.id) in t_.perks; var c := disc(i); var rr := rad(); var no := t_.why_not(i); var shut := no == "level"; var hot := no == ""; var on := down == "skill_%d" % i
	Ui.disc(self, c, rr + 6.0 * k, Color(0, 0, 0, 0.6)); Ui.disc(self, c, rr, Ui.GOLD if hot else Color(0.36, 0.32, 0.26)); Ui.disc(self, c, rr * 0.91, Color("35568c") if on else (Color("24406e") if hot else Color("1a2130"))); var s := rr * 1.42; _pic(SKILL_PICS[S.id], Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(1, 1, 1, 1.0) if hot else Color(0.55, 0.58, 0.66, 0.35 if shut else 0.8))
	var cd := t_.wait_of(S); var left: float = t_.cool[i]
	if left > 0.0:
		var pts := PackedVector2Array([c]); var a := TAU * clampf(left / cd, 0.0, 1.0); for q in 25: var u := -PI * 0.5 - a * q / 24.0; pts.append(c + Vector2(cos(u), sin(u)) * rr * 0.91)
		if a > 0.05: draw_colored_polygon(pts, Color(0.02, 0.03, 0.06, 0.66))
		Ui.text(self, Ui.sans, str(ceili(left)), c, int(68 * k), Ui.PAPER, 14)
	if shut: Ui.text(self, Ui.sans, Tx.t("t_at", int(S.at)), c, int(40 * k), Ui.PAPER, 12)
	Ui.text(self, Ui.serif, Tx.t("t_" + S.id), c + Vector2(0, rr + 34.0 * k), int(42 * k), Ui.GOLD if hot else Ui.MUTED, 10)
	if own: var o := c + Vector2(0, -rr - 2.0 * k); var z := 19.0 * k; for g: Array in [[z + 6.0 * k, Color("2a1c08")], [z, Ui.GOLD]]: draw_colored_polygon(PackedVector2Array([o + Vector2(0, -g[0]), o + Vector2(g[0], 0), o + Vector2(0, g[0]), o + Vector2(-g[0], 0)]), g[1]) # a mastered skill wears a gold stud
func _ripe() -> bool: return GEAR.any(func(g: String) -> bool: return t_.why_not_buy(g) == "") ## something can be bought here and now
func _purse() -> void: ## his silver and what he carries; it shines when there is something to be bought
	var q := purse(); var hot := _ripe(); var s := 74.0 * k; Ui.frame(self, "fr_plain", q, Color(0.7, 0.7, 0.75) if down == "purse" else Color.WHITE, 30.0)
	if hot: draw_rect(q.grow(4.0 * k), Color(Ui.GOLD, 0.9), false, 5.0 * k)
	_pic("res_gold", Rect2(q.position + Vector2(18, 15) * k, Vector2(s, s))); draw_string(Ui.sans, q.position + Vector2(100, 70) * k, str(int(t_.silver)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(50 * k), Ui.GOLD if hot else Ui.PAPER)
	if more_t > 0.0: Ui.text(self, Ui.sans, "+%d" % int(more), q.position + Vector2(232, 52 - 16.0 * (1.6 - more_t)) * k, int(38 * k), Color(1.0, 0.86, 0.45, minf(1.0, more_t * 2.0)), 10)
	var names := t_.gear.keys()
	for i in names.size(): var c := q.position + Vector2(48 + 97 * i, 150) * k; Ui.disc(self, c, 42.0 * k, Ui.GOLD if t_.rank(names[i]) > 1 else Color(0.42, 0.40, 0.36)); Ui.disc(self, c, 37.0 * k, Color("1b2740")); _pic("g_" + names[i], Rect2(c - Vector2.ONE * 32.0 * k, Vector2.ONE * 64.0 * k))
	if t_.fury > 0.0: var c := q.position + Vector2(48, 250 if not t_.gear.is_empty() else 150) * k; Ui.disc(self, c, 42.0 * k, Color("ff8a3a")); Ui.disc(self, c, 37.0 * k, Color("3a1a10")); _pic("el_fire", Rect2(c - Vector2.ONE * 32.0 * k, Vector2.ONE * 64.0 * k)); Ui.text(self, Ui.sans, "%s %d" % [Tx.t("t_fury"), ceili(t_.fury)], c + Vector2(118, 0) * k, int(40 * k), Color("ffc890"), 12)
	if t_.gift_k[0] != "": var c := q.position + Vector2(48, (250 if not t_.gear.is_empty() else 150) + (96 if t_.fury > 0.0 else 0)) * k; var w_: Color = TaleField.FOUNT[t_.gift_k[0]]; Ui.disc(self, c, 42.0 * k, w_); Ui.disc(self, c, 37.0 * k, Color("14202e")); _pic("way_swift" if t_.gift_k[0] == "swift" else "way_blade", Rect2(c - Vector2.ONE * 30.0 * k, Vector2.ONE * 60.0 * k)); Ui.text(self, Ui.sans, "%s %d" % [Tx.t("t_fount_%s_s" % t_.gift_k[0]), ceili(t_.gift_t[0])], c + Vector2(118, 0) * k, int(40 * k), w_, 12)
func _armoury() -> void: ## six things to carry, three at most, each forged twice
	var g := _shop(); var s: float = g.s; var home_ := t_.near_shop(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.78)); var x0: float = g.at.x; var y0: float = g.at.y
	draw_string(Ui.serif, Vector2(x0 + 6.0 * s, y0 + 78.0 * s), Tx.t("t_shop"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(72 * s), Ui.GOLD); draw_string(Ui.sans, Vector2(x0 + 8.0 * s, y0 + 134.0 * s), Tx.t("t_shop_d" if home_ else "t_shop_far"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * s), Ui.PAPER if home_ else Color("ffb09a"))
	var purse_ := str(int(t_.silver)); var wide := Ui.sans.get_string_size(purse_, HORIZONTAL_ALIGNMENT_LEFT, -1, int(66 * s)).x; var x1: float = x0 + g.all.x; draw_string(Ui.sans, Vector2(x1 - wide - 6.0 * s, y0 + 84.0 * s), purse_, HORIZONTAL_ALIGNMENT_LEFT, -1, int(66 * s), Ui.GOLD); _pic("res_gold", Rect2(Vector2(x1 - wide - 104.0 * s, y0 + 16.0 * s), Vector2(88, 88) * s))
	for i in GEAR.size():
		var id: String = GEAR[i]; var q := ware(i); var rk := t_.rank(id); var no := t_.why_not_buy(id); var tone := Color(0.72, 0.72, 0.76) if down == "ware_" + id else (Color.WHITE if no in ["", "top", "far"] else Color(0.62, 0.62, 0.66)); Ui.frame(self, "fr_plain", q, tone, 40.0)
		if rk > 0: draw_rect(q.grow(-12.0 * s), Color(Ui.GOLD, 0.35 * rk), false, 4.0 * s)
		var c := q.position + Vector2(104, 108) * s; Ui.disc(self, c, 78.0 * s, Ui.GOLD if rk > 0 else Color(0.36, 0.34, 0.30)); Ui.disc(self, c, 71.0 * s, Color("1b2740")); _pic("g_" + id, Rect2(c - Vector2.ONE * 62.0 * s, Vector2.ONE * 124.0 * s), Color.WHITE if no != "full" else Color(0.5, 0.5, 0.55))
		draw_string(Ui.serif, q.position + Vector2(202, 96) * s, Tx.t("t_g_" + id), HORIZONTAL_ALIGNMENT_LEFT, -1, int(56 * s), Ui.GOLD)
		for j in 2: var o := q.position + Vector2(218 + 44 * j, 138) * s; var z := 15.0 * s; draw_colored_polygon(PackedVector2Array([o + Vector2(0, -z), o + Vector2(z, 0), o + Vector2(0, z), o + Vector2(-z, 0)]), Ui.GOLD if j < rk else Color(0.30, 0.32, 0.38))
		var y := q.position.y + 236.0 * s
		for j in 2: # both ranks are always told: what it gives, and the power that comes with the second
			for row: String in Ui.even(Tx.t("t_g_%s_%d" % [id, j + 1]), 13).split("\n"): draw_string(Ui.sans, Vector2(q.position.x + 32.0 * s, y), row, HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * s), Ui.PAPER if j < rk else (Color(Ui.PAPER, 0.85) if j == rk else Ui.MUTED)); y += 45.0 * s
			y += 8.0 * s
		var foot_ := q.end.y - (54.0 if not turned else 44.0) * s
		if rk > 1: Ui.text(self, Ui.serif, Tx.t("t_g_top"), Vector2(q.get_center().x, foot_), int(42 * s), Ui.GOLD)
		elif no == "full": Ui.text(self, Ui.serif, Tx.t("t_g_full"), Vector2(q.get_center().x, foot_), int(40 * s), Ui.MUTED)
		else: _pic("res_gold", Rect2(Vector2(q.get_center().x - 86.0 * s, foot_ - 32.0 * s), Vector2(64, 64) * s)); Ui.text(self, Ui.sans, str(t_.cost_of(id)), Vector2(q.get_center().x + 36.0 * s, foot_), int(52 * s), Color("8fe07a") if no == "" else (Ui.PAPER if no == "far" else Color("e07a62")))
	var b := shut_at(); Ui.frame(self, "fr_main", b, Color(0.72, 0.72, 0.72) if down == "shut" else Color.WHITE, 40.0); Ui.text(self, Ui.serif, Tx.t("t_g_shut"), b.get_center(), int(52 * s), Ui.PAPER)
func _talents() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.62)); var s := _big(); Ui.text(self, Ui.serif, Tx.t("t_master") if String(t_.offer[0]).begins_with("x_") else Tx.t("t_choose", t_.level), Vector2(_mid_x(), perk(0).position.y - 70.0 * s), int(64 * s), Ui.GOLD, 14)
	for i in t_.offer.size():
		var q := perk(i); var id: String = t_.offer[i]; var c := q.position + Vector2(130, 115) * s; Ui.frame(self, "fr_plain", q, Color(0.72, 0.72, 0.76) if down == "perk_%d" % i else (Color(0.5, 0.5, 0.54) if settle < CALM else Color.WHITE), 40.0); Ui.disc(self, c, 86.0 * s, Ui.GOLD); Ui.disc(self, c, 79.0 * s, Color("1b2740")); _pic(pic_of(id), Rect2(c - Vector2(58, 58) * s, Vector2(116, 116) * s))
		draw_string(Ui.serif, q.position + Vector2(250, 100) * s, Tx.t("t_p_" + id), HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * s), Ui.GOLD); draw_string(Ui.sans, q.position + Vector2(250, 172) * s, Tx.t("t_p_%s_d" % id), HORIZONTAL_ALIGNMENT_LEFT, -1, int(42 * s), Ui.PAPER)
class Live extends Control: ## what moves with the men: the bars over the two commanders, the line of a skill, and the talk before a chapter
	var h: TaleHud
	func _init(a: TaleHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func bar(i: int, name_: String, lv: int, part: float, c: Color) -> void:
		var r := h.r; var p := h.spot(r.x[i], r.d[i], {Sim.Kind.GIANT: 2.05, Sim.Kind.AXE: 1.95}.get(int(h.f.app.crowd.an.skin.get(i, {"kind": -1}).kind), 1.45)) - Vector2(0, 20.0 * h.k); var bw := 168.0 * h.k; Ui.gauge(self, Rect2(p.x - bw * 0.5, p.y, bw, 20.0 * h.k), part, c, 3.0); Ui.text(self, Ui.serif, "%s %d" % [name_, lv] if lv > 0 else name_, p - Vector2(0, 24.0 * h.k), int(34 * h.k), Ui.PAPER, 10)
	func _badge(t: Tale) -> void: ## his element at the end of the gauge: which of the three he is, from afar (PG-REQ-318)
		var l := String(t.tale.lord); if not SIGNS.has(l): return
		var i := t.rival; var p := h.spot(t.x[i], t.d[i], {Sim.Kind.GIANT: 2.05, Sim.Kind.AXE: 1.95}.get(int(h.f.app.crowd.an.skin.get(i, {"kind": -1}).kind), 1.45)) + Vector2(-108.0, -16.0) * h.k; var a := 34.0 * h.k
		Ui.disc(self, p, a, Color("2a0d0a")); Ui.disc(self, p, a * 0.88, SIGNS[l][1]); draw_texture_rect(Ui.art(SIGNS[l][0]), Rect2(p - Vector2(a, a) * 0.80, Vector2(a, a) * 1.6), false)
	func over(x: float, d: float, up: float, name_: String, part: float, c: Color) -> void: ## a gauge over a thing on the ground
		var p := h.spot(x, d, up); var bw := 190.0 * h.k; if not Rect2(Vector2.ZERO, size).grow(-40.0).has_point(p) or p.y < h.top + 130.0 * h.k: return
		Ui.gauge(self, Rect2(p.x - bw * 0.5, p.y, bw, 20.0 * h.k), part, c, 3.0); Ui.text(self, Ui.serif, name_, p - Vector2(0, 24.0 * h.k), int(34 * h.k), Ui.PAPER, 10)
	func _draw() -> void:
		var t: Tale = h.t_
		if not h.f.talk.is_empty(): _talk(h.f.talk[0]); return
		if h.choosing or h.shop: return
		_plan(t); for s in 2: if h.life(s).position.y > h.top + 120.0 * h.k and h.life(s).end.y < h.disc(0).y - h.rad() - 20.0 * h.k: Ui.gauge(self, h.life(s), float(t.side[s].hp) / float(t.side[s].full), Color("3f78c4") if s == 0 else Color("b8362a"), 3.0)
		if t.rival >= 0 and t.alive[t.rival] and not t.veil[t.rival]: bar(t.rival, Tx.t("t_lord_" + t.tale.lord), t.lord_level, t.hp[t.rival] / t.max_hp(1, Sim.Kind.GENERAL), Color("d8442e")); _badge(t)
		if t.chief_id >= 0 and t.alive[t.chief_id]: bar(t.chief_id, Tx.t("t_chief"), 0, t.hp[t.chief_id] / t.chief_full(), Color("e0a040"))
		if t.goal.type == "escort" and not t.cart.is_empty(): over(t.cart.x, t.cart.d, 2.3, Tx.t("t_cart_stop" if t.cart.halt else "t_cart_go"), t.cart.hp / t.cart.full, Color("e8bd62") if t.cart.hp > t.cart.full * 0.35 else Color("e2553a"))
		for b: Dictionary in t.boats: over(b.x, b.d, 2.7, Tx.t("t_boat"), float(b.hp) / float(b.full), Color("7fd0ff") if b.held > 0 or float(b.get("snag", 0.0)) > 0.0 else Color("e8bd62"))
		for s in t.staves.size():
			var z: Dictionary = t.staves[s]; if z.t > 0.0: over(z.x, z.d, 2.6, Tx.t("t_taking_%d" % s), float(z.t), Color("6fb4ff") if s == 1 else Color("ff6a4a"))
			elif z.b > 0.0 and s == 1: over(z.x, z.d, 2.6, Tx.t("t_returning"), float(z.b), Color("ff6a4a"))
		if t.goal.type == "burn":
			for c: Dictionary in t.dens:
				if c.has("ash") or not c.ids.is_empty() and float(c.get("fire", 0.0)) <= 0.0: continue
				over(c.x, c.d, 2.3, Tx.t("t_light"), float(c.get("fire", 0.0)), Color("ff8a2a"))
		for j: int in h.others(): var b := t.body(j); if b >= 0 and t.alive[b]: bar(b, Tx.t("lead_" + t.his(j, "who")), t.his(j, "level"), t.hp[b] / t.full_of(b), Color("5f9ad0"))
		if not t.alive_me(): return
		bar(t.me, Tx.t("lead_" + t.who), t.level, t.hp[t.me] / t.max_hp(0, t.hero_kind()), Color("5fc45a"))
		if h.f.pick >= 0 and h.over(h.f.finger) == "":
			var g := h.f._target(h.f.finger); var a := h.spot(t.x[t.me], t.d[t.me], 0.2); var b := h.spot(g.x, g.y); if a.distance_to(b) < 30.0: return
			for i in 10: var u := fposmod(i / 10.0 + h.t * 0.5, 1.0); Ui.disc(self, a.lerp(b, u), 8.0 * h.k, Color(1.0, 0.80, 0.40, minf(1.0, minf(u, 1.0 - u) * 6.0)))
	func _plan(t: Tale) -> void: ## the whole field in small: who holds what, where the men are, and what the eye sees of it
		var q := h.map_(); var u := h.k; var us := Color("6fb4ff"); var them := Color("ff6a4a")
		var on := func(x: float, d: float) -> Vector2: return Vector2(q.position.x + q.size.x * (x - t.lie.x0) / (t.lie.inch * (t.lie.nx - 1)), q.end.y - q.size.y * (d - t.lie.d0) / (t.lie.inch * (t.lie.nd - 1)))
		draw_rect(q, Color(0.05, 0.08, 0.07, 0.72)); draw_rect(q, Color(Ui.GOLD, 0.55), false, 3.0 * u)
		if t.lie: draw_texture_rect(RealmHud.Chart.of(t.lie), q, false)
		for z: Dictionary in t.sites: var c: Vector2 = on.call(z.x, z.d); draw_arc(c, 11.0 * u, 0, TAU, 20, us if z.own == 0 else (them if z.own == 1 else Color(0.9, 0.85, 0.7, 0.8)), 5.0 * u)
		for s in 2: # the two keeps, and how much of them stands
			var c: Vector2 = on.call(t.keep_at(s).x, t.keep_at(s).y); var w := 46.0 * u; draw_rect(Rect2(c - Vector2(w * 0.5, 9.0 * u), Vector2(w, 18.0 * u)), Color(0.04, 0.05, 0.07)); draw_rect(Rect2(c - Vector2(w * 0.5, 9.0 * u), Vector2(w * float(t.side[s].hp) / float(t.side[s].full), 18.0 * u)), us if s == 0 else them)
		for c: Dictionary in t.dens: if not c.ids.is_empty(): var o: Vector2 = on.call(c.x, c.d); draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 7) * u, o + Vector2(0, -10) * u, o + Vector2(9, 7) * u]), Color("e0a040"))
		if t.goal.type == "burn":
			for c: Dictionary in t.dens: var o: Vector2 = on.call(c.x, c.d); draw_circle(o + Vector2(0, 2) * u, (13.0 if c.has("ash") else 5.0) * u, Color(0.05, 0.04, 0.04) if c.has("ash") else Color("ffb03a")); if c.has("ash"): draw_circle(o + Vector2(0, 2) * u, 6.0 * u, Color("ff5a1a"))
		for b: Dictionary in t.boats: var o: Vector2 = on.call(b.x, b.d); draw_circle(o, 10.0 * u, Color(0, 0, 0, 0.7)); draw_colored_polygon(PackedVector2Array([o + Vector2(-11, -2) * u, o + Vector2(11, -2) * u, o + Vector2(5, 7) * u, o + Vector2(-5, 7) * u]), Ui.GOLD); draw_colored_polygon(PackedVector2Array([o + Vector2(-1, -4) * u, o + Vector2(-1, -14) * u, o + Vector2(8, -4) * u]), them)
		for s in t.staves.size(): # the two banners, wherever they are; one that is away from home beats
			var o: Vector2 = on.call(t.staves[s].x, t.staves[s].d); var z := (1.0 if t.stave_home(s) else 1.35 + 0.25 * sin(h.t * 7.0)) * u; draw_circle(o + Vector2(3, -8) * z, 15.0 * z, Color(0, 0, 0, 0.6))
			draw_line(o + Vector2(-4, 2) * z, o + Vector2(-4, -20) * z, Ui.PAPER, 3.0 * z); draw_colored_polygon(PackedVector2Array([o + Vector2(-3, -20) * z, o + Vector2(13, -14) * z, o + Vector2(-3, -7) * z]), us if s == 0 else them)
		if t.goal.type == "bring": for i: int in t.walkers(): draw_circle(on.call(t.x[i], t.d[i]), 4.5 * u, Color("a6f07a"))
		if t.goal.type == "escort":
			draw_arc(on.call(float(t.goal.to[0]), float(t.goal.to[1])), (12.0 + 2.0 * sin(h.t * 4.0)) * u, 0, TAU, 20, Color("a6f07a"), 5.0 * u)
			if not t.cart.is_empty(): var o: Vector2 = on.call(t.cart.x, t.cart.d); draw_rect(Rect2(o - Vector2(11, 9) * u, Vector2(22, 18) * u), Color(0, 0, 0, 0.75)); draw_rect(Rect2(o - Vector2(8, 6) * u, Vector2(16, 12) * u), Color("ff6a3a") if h.f.hit_t > 0.0 and fposmod(h.t, 0.4) < 0.2 else Color("ffd060"))
		if not t.fount.is_empty(): var o: Vector2 = on.call(t.fount.x, t.fount.d); draw_circle(o, (13.0 + 3.0 * sin(h.t * 5.0)) * u, Color(0, 0, 0, 0.6)); draw_circle(o, (10.0 + 3.0 * sin(h.t * 5.0)) * u, TaleField.FOUNT[t.fount.k])
		if t.chief_at >= 0: var o: Vector2 = on.call(t.dens[t.chief_at].x, t.dens[t.chief_at].d); var z := 15.0 + 3.0 * sin(h.t * 5.0); draw_colored_polygon(PackedVector2Array([o + Vector2(-z, z * 0.8) * u, o + Vector2(0, -z) * u, o + Vector2(z, z * 0.8) * u]), Color("ff7a2a"))
		for id in t.squads.size():
			var g: Dictionary = t.squads[id]; if g.dead or id == t.band or g.has("den") or (g.m as Array).is_empty() or g.side == 1 and g.get("hid", false): continue
			var c := t.centre(id); if c != Vector2.ZERO: draw_circle(on.call(c.x, c.y), (5.0 if g.kind != Sim.Kind.GENERAL else 9.0) * u, us if g.side == 0 else them)
		for j: int in h.others(): var b := t.body(j); if b >= 0 and t.alive[b]: var c: Vector2 = on.call(t.x[b], t.d[b]); draw_circle(c, 9.0 * u, Color(0, 0, 0, 0.7)); draw_circle(c, 6.5 * u, Color("a8e0ff"))
		if t.alive_me(): var c: Vector2 = on.call(t.x[t.me], t.d[t.me]); draw_circle(c, 11.0 * u, Color(0, 0, 0, 0.7)); draw_circle(c, 8.0 * u, Color("ffe08a"))
	func _talk(l: Array) -> void:
		var q := h._book(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.42)); Ui.frame(self, "fr_panel", q, Color.WHITE, 46.0); var s := 330.0 * h.k; h_pic(TaleHud.FACES[l[0]], Rect2(q.position + Vector2(24, 50) * h.k, Vector2(s, s)))
		var x := q.position.x + 380.0 * h.k; draw_string(Ui.serif, Vector2(x, q.position.y + 90.0 * h.k), Menus.speaker(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(56 * h.k), Ui.GOLD); var rows := Ui.even(l[1], 14).split("\n")
		for i in rows.size(): draw_string(Ui.sans, Vector2(x, q.position.y + (170.0 + 68.0 * i) * h.k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(48 * h.k), Ui.PAPER)
		var c := h.skip_at().get_center(); Ui.text(self, Ui.sans, Tx.t("t_skip"), c, int(38 * h.k), Ui.MUTED); Ui.text(self, Ui.sans, Tx.t("t_tap"), Vector2(x + 150.0 * h.k, c.y), int(38 * h.k), Color(Ui.GOLD, 0.6 + 0.4 * sin(h.t * 4.0)))
	func h_pic(n: String, at: Rect2) -> void: var a := Ui.art(n); if a: draw_texture_rect(a, at, false)
