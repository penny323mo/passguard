class_name RealmHud extends Control
## What the strategy mode shows over the field: the store, the walls, the training cards, the age and the horn. Redrawn only when something in it has changed.
var w: Arena; var r: Realm; var btn: Ui.Btn; var quick: Ui.Btn; var line: Label; var line_t := 0.0; var down := ""; var choosing := false; var reading := false; var key := []; var k := 1.0; var turned := false; var t := 0.0; var aim: Aim; var gains: Gains; var wise := ""; var wise_t := 0.0; var top := 34.0; var low := 30.0
const KINDS: Array[String] = ["peasant", "light", "archer", "lancer", "guard", "catapult", "giant", "general"]
const PICS := {"peasant": "card_peasant", "light": "card_light", "archer": "card_archer", "lancer": "card_cavalry", "guard": "card_guard", "catapult": "card_catapult", "giant": "card_giant", "general": "card_general", "food": "res_food", "wood": "res_wood", "gold": "res_gold", "tower": "mark_tower", "market": "mark_market", "foundry": "mark_foundry", "drill": "mark_drill", "blade": "g_blade", "plate": "g_mail", "march": "g_boots", "levy": "g_flag", "ram": "card_catapult", "bastion": "way_wall"}
func _init(a: Arena) -> void:
	w = a; r = a.r; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; btn = Ui.Btn.new("", a.pause, "pause", Vector2(112, 112)); quick = Ui.Btn.new("×1", a.faster, "small", Vector2(112, 84), 44); add_child(btn); add_child(quick)
	line = Ui.label("", 50, Ui.PAPER, true); add_child(line); add_child(Badges.new(self)); add_child(streak); gains = Gains.new(self); add_child(gains); if r.lie and not r is Tale: afar = Afar.new(self); add_child(afar); add_child(Chart.new(self))
	aim = Aim.new(self); add_child(aim); resized.connect(_lay)
func _ready() -> void: _lay()
func _lay() -> void: # on a foldable the page is nearly square: everything grows until it fills the width
	var s := Platform.safe(); turned = BattleEnv.turned(size); k = 1.75 if turned else clampf(size.x / 1206.0, 1.0, 1.42); top = 30.0 + s.x * size.y; low = 26.0 + s.y * size.y * 0.7; btn.scale = Vector2.ONE * k; quick.scale = btn.scale; streak.corner = Vector2(24.0 + Platform.sides().x * size.x, top + _under() * k)
	var edge := Platform.sides() * size.x; btn.position = Vector2(size.x - 24.0 - edge.y - 112.0 * k, top); quick.position = btn.position + (Vector2(0, 124.0 * k) if not turned else Vector2(-126.0 * k, 0)); key = []
	var nook := Platform.nook() # the store stands beside the clock; the pause button under the clock, or before it on a screen turned on its side
	if nook.x > 0.0:
		top = nook.y * size.y; end = nook.x * size.x; streak.corner.y = top + _under() * k
		if turned: btn.position = Vector2(end - 112.0 * k, top); quick.position = btn.position - Vector2(126.0 * k, 0)
	elif Platform.hung(size) > 0.0: btn.position = Vector2(size.x - 24.0 - 112.0 * k, top); quick.position = btn.position - Vector2(126.0 * k, 0); end = quick.position.x - 14.0 # both over the clock
	else: end = btn.position.x - 14.0
	queue_redraw()
func _under() -> float: return (285.0 if turned else 262.0) + (285.0 if r.lie and not r is Tale else 0.0)
var mend_told := false
var end := 0.0 ## how far to the right the bar may go
var firm := false ## a word on which the battle turns is not talked over (PG-REQ-337)
func duty_line() -> String: return Tx.t("r_duty_" + r.duty.k, ([int(r.duty.got), int(r.duty.need)] if r.duty.k == "raid" else []) + [Tx.clock(ceili(r.duty.t))])
func say(s: String, secs: float, bad := false, weighty := false) -> void:
	if firm and line_t > 0.2 and not weighty: return
	firm = weighty; line.text = s; line_t = secs; line.add_theme_font_size_override("font_size", int(50 * minf(k, 1.5))); line.add_theme_color_override("font_color", Color("ffb09a") if bad else Ui.PAPER); key = []
func skip(_id: int) -> bool: return false ## a squad that carries no badge
func aim_of() -> Variant: ## what the aim of this war is written with
	match String(r.goal.type):
		"hold": return int(r.goal.secs)
		"carts", "race", "scorch", "plunder", "raid", "crown": return int(r.goal.n)
		"boats": return [int(r.goal.n), int(r.goal["let"])]
		"last": return Tx.clock(int(r.goal.secs))
	return null
func _aim_line() -> String: ## the aim, and how far it has come
	match String(r.goal.type):
		"carts": return Tx.t("w_now_carts", [r.hauled[0], int(r.goal.n)])
		"boats": return Tx.t("w_now_boats", [r.hauled[0], int(r.goal.n), r.hauled[1], int(r.goal["let"])])
		"raid": return Tx.t("w_now_raid", [r.raids, int(r.goal.n)])
		"scorch": return Tx.t("w_now_scorch", [r.scorched, int(r.goal.n)])
		"raze": return Tx.t("w_now_raze", [int(r.tally[0]), r.posts().size()])
		"guard": return Tx.t("w_now_guard", [r.posts().filter(func(z: Dictionary) -> bool: return z.own == 0).size(), r.posts().size(), Tx.clock(maxi(0, ceili(float(r.goal.secs) - r.clock())))])
		"plunder": return Tx.t("w_now_plunder", [int(r.looted[0]), int(r.goal.n), int(r.looted[1])])
		"crown": return Tx.t("w_now_crown", [int(r.tally[0]), int(r.goal.n), int(r.tally[1])])
		"race": return Tx.t("w_now_race", [int(r.tally[0]), int(r.goal.n), int(r.tally[1])])
		"last": return Tx.t("w_now_last", Tx.clock(maxi(0, ceili(float(r.goal.secs) - r.clock()))))
	return Wars.aim(r.goal)
func map_() -> Rect2: return Rect2(Vector2(24.0 + Platform.sides().x * size.x, top + 190.0 * k), Vector2(270, 270) * k) ## the whole country in small, where the country is larger than the screen
func place(p: Vector2) -> Vector2: var q := map_(); var l := r.lie; return Vector2(l.x0 + (p.x - q.position.x) / q.size.x * l.inch * (l.nx - 1), l.d0 + (q.end.y - p.y) / q.size.y * l.inch * (l.nd - 1))
func on_map(p: Vector2) -> Vector2: var q := map_(); var l := r.lie; return Vector2(q.position.x + q.size.x * (p.x - l.x0) / (l.inch * (l.nx - 1)), q.end.y - q.size.y * (p.y - l.d0) / (l.inch * (l.nd - 1)))
func _said() -> float: return (76.0 * k if not turned and r.lie and not r.duty.is_empty() else 0.0) + _said_()
func _said_() -> float: return map_().position.y + 14.0 * k if turned and r.lie else size.y * 0.63 if turned else (map_().end.y + 24.0 * k if r.lie else top + (212.0 if r.told() else 150.0) * k + (size.y * 0.13 if k > 1.2 else 0.0)) ## below the enemy's walls
# ---- the first war is taught by doing: train hands, take a ring, build a landmark. Each line stays until it has been done
var taught := 9 ## which lesson is on; 9 = none
func _teach() -> void:
	if taught > 2: return
	var S: Dictionary = r.side[0]; var done: bool = [r.waiting(0, "peasant") > 0 or r.count(0, Sim.Kind.PEASANT) > 2, r.sites.any(func(z: Dictionary) -> bool: return z.own == 0), not S.rise.is_empty() or S.age > 1][taught]
	if done: taught += 1; w.app.sfx.play("merge"); if taught > 2: w.app.save.body.realm_seen = true; return
	if line_t <= 0.0 and w.held < 0 and not w.horn: line.text = Tx.t("r_learn_%d" % taught); line.add_theme_color_override("font_color", Ui.PAPER); line_t = 0.3
func _off(c: Vector2) -> bool: return r.lie != null and not Rect2(Vector2.ZERO, size).grow(-120.0 * k).has_point(c)
func _or_small(c: Vector2, p: Vector2) -> Vector2: return on_map(p) if _off(c) else c ## what lies beyond the screen is pointed out on the small map
func _show_lesson() -> void: ## a ring of light round what the lesson is about
	if taught > 2 or choosing or reading: return
	var c := card(0).get_center(); var rr := card(0).size.x * 0.62
	if taught == 1: var z: Dictionary = r.sites[-1]; c = spot(z.x, z.d); rr = 150.0 * k; c = _or_small(c, Vector2(z.x, z.d)); rr = rr if not _off(spot(z.x, z.d)) else 34.0 * k
	elif taught == 2: c = medal(false).get_center(); rr = 100.0 * k; if r.lacks(0, r.toll(0)) != "": return
	draw_arc(c, rr * (1.0 + 0.07 * sin(t * 5.0)), 0, TAU, 48, Color(1.0, 0.86, 0.45, 0.9), 9.0 * k, true)
var tips := 0; var tip_t := 20.0 ## how often it was said that gold can be traded
func plan(i: int) -> Vector2: var z: Dictionary = r.sites[i]; return spot(z.x, z.d) + Vector2(118.0 if z.x < 1.0 else -118.0, 62.0) * minf(k, 1.4) ## where the watchtower of a ring is ordered
func _plans() -> void:
	for b: Dictionary in r.boats: # what is left aboard, and whether anybody is at it
		var c := spot(b.x, b.d, 2.7); var bw := 170.0 * minf(k, 1.4); if not Rect2(Vector2.ZERO, size).grow(-30.0).has_point(c) or c.y < top + 130.0 * k: continue
		Ui.gauge(self, Rect2(c.x - bw * 0.5, c.y, bw, 18.0 * k), float(b.hp) / float(b.full), Color("7fd0ff") if b.held > 0 else Color("e8bd62"), 3.0)
	for i in r.sites.size():
		var z: Dictionary = r.sites[i]; var c := plan(i); var q := minf(k, 1.4)
		if z.own == 0 and z.fort > 0.0 and z.fort < 1.0: Ui.gauge(self, Rect2(spot(z.x, z.d) + Vector2(-60, 70) * q, Vector2(120, 14) * q), z.fort, Ui.GOLD, 3.0)
		if z.own != 0 or z.fort > 0.0: continue
		var can := r.why_not_fort(0, i) == ""; var on := down == "fort_%d" % i; var a := 1.0 if can else 0.5
		draw_circle(c, 56.0 * q, Color(0.03, 0.05, 0.09, 0.86 * a)); draw_arc(c, 56.0 * q, 0, TAU, 40, Color(Ui.GOLD if can else Ui.PAPER, a), (6.0 if on else 4.0) * q, true)
		_pic("mark_tower", Rect2(c - Vector2(40, 48) * q, Vector2(80, 80) * q), Color(1, 1, 1, a)); Ui.text(self, Ui.sans, str(int(r.R.site.fort.wood)), c + Vector2(0, 44) * q, int(32 * q), Color(Ui.GOLD if can else Color("ffb09a"), a + 0.2), 9)
func pressed(s: String) -> void: down = s
# ---- where things are
func card(i: int) -> Rect2:
	if turned: var cw := 176.0 * k; var ch := 262.0 * k; var x := size.x - 30.0 - Platform.sides().y * size.x - cw * 2.0 - 14.0; return Rect2(x + (i % 2) * (cw + 14.0), size.y - low - (4 - i / 2) * (ch + 12.0), cw, ch)
	var span := 1206.0 * k; var cw := (span - 36.0 - 7 * 7.0) / 8.0; return Rect2((size.x - span) * 0.5 + 18.0 + i * (cw + 7.0), size.y - low - 236.0 * k, cw, 236.0 * k)
func bar_() -> Rect2: var x0 := 24.0 + Platform.sides().x * size.x; return Rect2(x0, top, end - x0 if not turned else 900.0 * k, 112.0 * k)
func cell_(i: int) -> Rect2: var q := bar_(); return Rect2(q.position.x + 8.0 + i * q.size.x * 0.225, q.position.y + 6.0, q.size.x * 0.225 - 8.0, q.size.y - 12.0) ## food and wood can be bought by touching them
func cheap(i: int) -> bool: var K: Array = r.side[0].stock; return K[2] >= float(r.R.trade.gold) and K[i] < 90.0 ## gold lies idle while this runs short
func medal(right: bool) -> Rect2:
	var d := 158.0 * k; var x0 := (size.x - 1206.0 * k) * 0.5 + 24.0
	if turned: x0 = 30.0 + Platform.sides().x * size.x; return Rect2(x0, size.y - low - (d + 60.0 * k) * (1.0 if right else 2.0), d, d)
	return Rect2(size.x - x0 - d if right else x0, card(0).position.y - d - 66.0 * k, d, d)
func art(i: int) -> Rect2: var q := medal(i == 1); var s := q.size.x * 0.86; return Rect2(q.position + (Vector2((q.size.x - s) * 0.5, -s - 62.0 * k) if not turned else Vector2(q.size.x + 26.0 * k, (q.size.y - s) * 0.5)), Vector2(s, s)) ## the art each landmark brought
func choice(i: int) -> Rect2: var cw := 520.0 * minf(k, 1.5); var mid := size.x * 0.5 if not turned else minf(size.x * 0.5, card(0).position.x - cw - 50.0); return Rect2(mid + (i - 1) * (cw + 20.0) + 10.0, size.y * 0.40, cw, 400.0 * minf(k, 1.5))
func post() -> Rect2: ## where the messenger waits: under the pause and the pace, or before them on a wide screen
	var d := 124.0 * k; if Platform.hung(size) > 0.0: return Rect2(size.x - 24.0 - d, Platform.hung(size) + 10.0 * k, d, d)
	return Rect2(Vector2(quick.position.x + 112.0 * k - d, quick.position.y + 100.0 * k) if not turned else Vector2(quick.position.x - d - 18.0 * k, quick.position.y), Vector2(d, d))
func called() -> bool: return r.news != "" and r.news_took[0] < 0
func over(p: Vector2) -> String:
	if reading: for i in 2: if choice(i).has_point(p): return "news_%d" % i
	if called() and not choosing and w.held < 0 and not w.horn and w.skill == "" and post().grow(10).has_point(p): return "post"
	if choosing: for i in 2: if choice(i).has_point(p): return "mark_" + String(r.ladder(0).marks[i])
	for i in KINDS.size(): if card(i).grow(4).has_point(p): return KINDS[i]
	if r.lie and map_().has_point(p): return "map"
	if medal(false).grow(14).has_point(p): return "rise"
	for i in 2: if cell_(i).grow(6).has_point(p): return "buy_%d" % i
	if medal(true).grow(14).has_point(p): return "all"
	var A: Array = r.side[0].arts.keys(); for i in A.size(): if art(i).grow(10).has_point(p): return "art_" + String(A[i])
	if afar and w.held < 0 and not w.horn and w.skill == "": for id: int in afar.at: if (afar.at[id] as Vector2).distance_to(p) < 56.0 * k: return "far_%d" % id
	if w.held < 0 and not w.horn and w.skill == "": for nd: int in woe: if bell(nd).distance_to(p) < 78.0 * minf(k, 1.4): return "safe_%d" % nd
	if w.held < 0 and not w.horn and w.skill == "": for i in r.sites.size(): if r.sites[i].own == 0 and r.sites[i].fort <= 0.0 and plan(i).distance_to(p) < 72.0 * minf(k, 1.4): return "fort_%d" % i
	return ""
var woe: Array = []; var woe_t := 0.0 ## places of work with the enemy upon them
func bell(nd: int) -> Vector2: var z: Dictionary = r.nodes[nd]; var c := spot(z.x, z.d, 1.0); var m := 90.0 * k; return Vector2(clampf(c.x, m, size.x - m), c.y - 40.0 * k)
var streak := Streak.new(); var afar: Afar; var pings: Array = [] ## [place, seconds since something was struck there]
func ping(p: Vector2) -> void: if r.lie: pings = pings.filter(func(v: Array) -> bool: return (v[0] as Vector2).distance_to(p) > 1.0); pings.append([p, 0.0])
func spot(x: float, d: float, h := 0.0) -> Vector2: return w.app.cam.unproject_position(Vector3(x, h + Land.up(x, -d), -d))
# ---- drawing
func _process(dt: float) -> void:
	wise_t -= dt; tip_t -= dt; woe_t -= dt
	if woe_t <= 0.0: woe_t = 0.25; woe = range(r.nodes.size()).filter(func(i: int) -> bool: return r.nodes[i].side == 0 and r.crew(i) > 0 and r.danger(i) and Rect2(Vector2.ZERO, size).has_point(spot(r.nodes[i].x, r.nodes[i].d)))
	if not mend_told and not r is Tale and taught > 2 and line_t <= 0.0 and r.side[0].hp < r.side[0].full * 0.75 and r.menders(0) == 0 and r.side[0].stock[1] >= 30.0 and r.clock() - float(r.side[0].struck) > 5.0: mend_told = true; say(Tx.t("r_mend_tip"), 4.5)
	if tip_t <= 0.0 and tips < 3 and taught > 2 and line_t <= 0.0 and r.side[0].stock[2] >= 200.0 and (cheap(0) or cheap(1)): tips += 1; tip_t = 60.0; say(Tx.t("r_trade", r.fair(0)), 4.0)
	if wise_t <= 0.0: wise_t = 1.0; wise = r.answer(0) if taught > 2 else ""
	if reading and not called(): reading = false
	t += dt; line_t -= dt; _teach(); line.visible = line_t > 0.0 and not choosing and not reading; line.modulate.a = clampf(line_t * 4.0, 0.0, 1.0); line.size = Vector2.ZERO; line.position = Vector2((size.x - line.get_minimum_size().x) * 0.5, _said()); quick.t = "×%d" % w.speed
	var S: Dictionary = r.side[0]; var now := [_aim_line() if r.told() else "", _air_word(), "" if r.duty.is_empty() or r is Tale else duty_line(), size, choosing, reading, ceili(r.news_t) if called() else -1, down, w.speed, int(S.stock[0]), int(S.stock[1]), int(S.stock[2]), S.age, r.count(0), r.waiting(0), int(S.hp / 13.0), int(r.side[1].hp / 13.0), r.side[1].age, int(r.hold[0]), int(r.hold[1]), r.side[0].shut, r.side[1].shut, snappedf(_part(S.line.peasant), 0.02), snappedf(_part(S.line.army), 0.02), snappedf(float(S.rise.get("t", 0.0)), 0.4), line_t > 0.2, line.get_minimum_size(), int(t * 20.0) if taught < 3 else 0, wise, S.arts.values().map(func(v: float) -> int: return ceili(v)), r.sites.map(func(z: Dictionary) -> Array: return [z.own, snappedf(z.fort, 0.03)]), _idle() >= 0 and fmod(t, 1.0) < 0.5, woe, int(t * 8.0) if not woe.is_empty() else 0, w.app.cam.position if not woe.is_empty() else Vector3.ZERO]
	if now != key: key = now; queue_redraw(); quick.queue_redraw()
	aim.visible = w.held >= 0 or w.horn or w.skill != ""; if aim.visible: aim.queue_redraw()
func _part(l: Array) -> float: return float(l[0].t) / float(r.R.train[l[0].what].time) if not l.is_empty() else 0.0
func _idle() -> int:
	for i in r.squads.size(): if not r.squads[i].dead and r.squads[i].side == 0 and r.squads[i].kind == Sim.Kind.PEASANT and r.squads[i].node < 0: return i
	return -1
func _pic(n: String, at: Rect2, c := Color.WHITE) -> void: var a := Ui.art(PICS.get(n, n)); if a: draw_texture_rect(a, at, false, c)
func _air_word() -> String: return Tx.t("r_near_night") + " %d" % ceili(w.fall - r.clock()) if w.fall > 0.0 and r.clock() < w.fall and r.clock() > w.fall - 45.0 and r.air == "" and r.air_next == "" else ("" if r.worn() <= 1.0 else Tx.t("r_worn_now", "%.1f" % r.worn())) if r.air == "" and r.air_next == "" else Tx.t("r_is_" + r.air if r.air != "" else "r_near_" + r.air_next) + " %d" % maxi(0, ceili(r.air_t)) ## the sky that has come, or is coming, and for how long
func _air_at(wide: float) -> Vector2: ## beside the aim, under the store
	var x0 := 32.0 + Platform.sides().x * size.x; if r.told(): x0 += Ui.serif.get_string_size(_aim_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(38 * k)).x + 56.0 * k
	return Vector2(x0, top + 122.0 * k)
func _tents() -> void: ## who waits in the tents, and how near he is to joining
	if r is Tale: return
	for z: Dictionary in r.tents:
		if not r.hiring(z): continue
		var c := spot(z.x, z.d, 2.6); var g := 56.0 * minf(k, 1.4); if not Rect2(Vector2.ZERO, size).grow(-g).has_point(c): continue
		Ui.disc(self, c, g + 5.0, Color(0, 0, 0, 0.55)); Ui.disc(self, c, g, Ui.GOLD); Ui.disc(self, c, g * 0.9, Color("2b3a2c")); _pic(r.hireling(z), Rect2(c - Vector2.ONE * g * 1.05, Vector2.ONE * g * 2.1))
		if absf(z.take) > 0.01: draw_arc(c, g + 9.0, -PI * 0.5, -PI * 0.5 + TAU * absf(z.take), 32, Color("6fa8ff") if z.take > 0.0 else Color("ff5a45"), 9.0, true)
const AIR_INK := {"rain": Color("7fb4e6"), "fog": Color("c4ccd2"), "gale": Color("e0b878"), "calm": Color("f2d68a")}
func _air_sign() -> void:
	var s := _air_word(); if s == "": return
	var c: Color = AIR_INK.get(r.air if r.air != "" else r.air_next, Color("ff9a6a")); var gs := int(38 * k); var wide := Ui.serif.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x + 44.0 * k; var p := _air_at(wide)
	draw_rect(Rect2(p, Vector2(wide, 58.0 * k)), Color(0.04, 0.05, 0.07, 0.72)); draw_rect(Rect2(p, Vector2(6.0 * k, 58.0 * k)), c); draw_string(Ui.serif, p + Vector2(24, 42) * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, c)
func _draw() -> void:
	var S: Dictionary = r.side[0]; var x0 := 24.0 + Platform.sides().x * size.x; var h := 112.0 * k; var wide := end - x0 if not turned else 900.0 * k
	Ui.frame(self, "fr_panel", Rect2(x0, top, wide, h), Color.WHITE, 34.0); var cell := wide * 0.225
	for i in 2: if cheap(i) or down == "buy_%d" % i: Ui.frame(self, "fr_plain", cell_(i), Color(1.0, 0.86, 0.5) if down != "buy_%d" % i else Color(0.7, 0.7, 0.74), 20.0)
	for i in 3: _pic(Realm.STOCK[i], Rect2(x0 + 14.0 + i * cell, top + 12.0 * k, 88.0 * k, 88.0 * k)); draw_string(Ui.sans, Vector2(x0 + 104.0 * k + i * cell, top + 72.0 * k), str(int(S.stock[i])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(50 * k), Ui.PAPER)
	for i in 2: if cheap(i): Ui.text(self, Ui.sans, "+%d" % r.fair(0), Vector2(cell_(i).end.x - 34.0 * k, top + 34.0 * k), int(32 * k), Ui.GOLD, 8)
	var full := r.count(0) + r.waiting(0) >= int(r.R.most); Ui.text(self, Ui.sans, "%d/%d" % [r.count(0), int(r.R.most)], Vector2(x0 + wide * 0.765, top + h * 0.5), int(44 * k), Color("ffb09a") if full else Ui.PAPER); Ui.text(self, Ui.serif, Tx.t("r_age_%d" % S.age), Vector2(x0 + wide * 0.91, top + h * 0.5), int(44 * k), Ui.GOLD)
	if not r is Tale and not r.duty.is_empty() and r.lie:
		var ds := int(38 * k); var dl := duty_line(); var dp := Vector2(map_().position.x, map_().end.y + 12.0 * k); var dw := Ui.serif.get_string_size(dl, HORIZONTAL_ALIGNMENT_LEFT, -1, ds).x + 44.0 * k
		draw_rect(Rect2(dp, Vector2(dw, 58.0 * k)), Color(0.04, 0.05, 0.07, 0.78)); draw_rect(Rect2(dp, Vector2(6.0 * k, 58.0 * k)), Ui.GOLD); draw_string(Ui.serif, dp + Vector2(24.0 * k, 42.0 * k), dl, HORIZONTAL_ALIGNMENT_LEFT, -1, ds, Ui.GOLD if r.duty.t > 15.0 else Color("ffb09a"))
	if r.told(): var gl := _aim_line(); var gs := int(38 * k); var gw := Ui.serif.get_string_size(gl, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x + 44.0 * k; draw_rect(Rect2(x0 + 8.0, top + h + 10.0 * k, gw, 58.0 * k), Color(0.04, 0.05, 0.07, 0.72)); draw_rect(Rect2(x0 + 8.0, top + h + 10.0 * k, 6.0 * k, 58.0 * k), Ui.GOLD); draw_string(Ui.serif, Vector2(x0 + 8.0 + 24.0 * k, top + h + 52.0 * k), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Ui.PAPER)
	_air_sign()
	for s in 2: # the walls, over each keep
		var bar := life(s); var bw := bar.size.x; var p := bar.position + Vector2(bw * 0.5, 0); Ui.gauge(self, bar, float(r.side[s].hp) / float(r.side[s].full), Color("3f78c4") if s == 0 else Color("b8362a"), 3.0)
		if r.side[s].shut: Ui.text(self, Ui.serif, Tx.t("r_shut"), p + Vector2(0, -30.0 * k), int(38 * k), Color("ff8a5c") if s == 0 else Ui.GOLD, 10)
		if s: Ui.text(self, Ui.serif, Tx.t("r_age_%d" % r.side[1].age), p + Vector2(0, 40.0 * k), int(32 * k), Color("ffc9b8"), 8)
	for s in 2:
		if r.hold[s] <= 0.0: continue
		var c := Vector2(size.x * 0.5, spot(0, r.LONG * 0.6).y if not r.lie else size.y * 0.36 + s * 90.0 * k); var bw := 420.0 * minf(k, 1.4); Ui.gauge(self, Rect2(c.x - bw * 0.5, c.y, bw, 24.0 * k), r.hold[s] / r.hold_need(s), Ui.GOLD if s == 0 else Color("d8442e")); Ui.text(self, Ui.sans, str(ceili(r.hold_need(s) - r.hold[s])), c + Vector2(0, -30.0 * k), int(52 * k), Ui.PAPER if s == 0 else Color("ffb09a"), 12)
	_plans(); _tents()
	for nd: int in woe: var c := bell(nd); var rr := 58.0 * minf(k, 1.4) * (1.0 + 0.05 * sin(t * 9.0)); Ui.disc(self, c, rr + 5.0, Color(0, 0, 0, 0.6)); Ui.disc(self, c, rr, Color("ffb35c") if down != "safe_%d" % nd else Ui.PAPER); Ui.disc(self, c, rr * 0.9, Color("8e2a1c")); Ui.text(self, Ui.serif, Tx.t("r_safe"), c, int(44 * minf(k, 1.4)), Ui.PAPER, 6)
	for i in KINDS.size(): _card(i, S)
	_medal(medal(false), "way_blade" if S.rise.is_empty() else String(S.rise.mark), Tx.t(("r_rise" if S.age < 3 else "r_forge") if S.rise.is_empty() else "r_rising" if S.age < 3 else "r_forging"), not r.ladder(0).is_empty() and r.lacks(0, r.toll(0)) == "" and S.rise.is_empty(), float(S.rise.t) / float(r.ladder(0).time) if not S.rise.is_empty() else 0.0, r.ladder(0).is_empty())
	for i in r.crafts(0).size(): var c := medal(false); Ui.diamond(self, Vector2(c.get_center().x + (i - 1) * 30.0 * k, c.position.y - 4.0 * k), 11.0 * k, Ui.GOLD)
	var A: Dictionary = S.arts
	for i in A.size(): var m: String = A.keys()[i]; var wait := float(A[m]); _medal(art(i), ART_PICS[m], Tx.t("r_art_" + m), wait <= 0.0, 1.0 - wait / float(r.R.arts.wait) if wait > 0.0 else 0.0, wait > 0.0); if wait > 0.0: Ui.text(self, Ui.sans, str(ceili(wait)), art(i).get_center(), int(54 * k), Ui.PAPER, 12)
	_medal(medal(true), "rally", Tx.t("r_all"), false, 0.0, false); var idle := _idle()
	if idle >= 0 and not key.is_empty() and key[-1]: var c := r.centre(idle); Ui.text(self, Ui.serif, Tx.t("r_idle"), spot(c.x, c.y, 1.0), int(36 * k), Color("ffe0a0"), 9)
	if line_t > 0.2 and not choosing and not reading: var m := line.get_minimum_size(); Ui.frame(self, "fr_panel", Rect2(size.x * 0.5 - m.x * 0.5 - 34.0, _said() - 12.0, m.x + 68.0, m.y + 24.0), Color.WHITE, 30.0)
	_show_lesson()
	if called():
		var q := post(); var c := q.get_center(); var rr := q.size.x * 0.46; var part := r.news_t / float(r.R.news.stay)
		Ui.disc(self, c, rr + 6.0 * k, Color(0, 0, 0, 0.55)); Ui.disc(self, c, rr, Color("3a2a12") if down != "post" else Color("6b5020")); _pic("ic_event", Rect2(c - Vector2.ONE * rr * 0.72, Vector2.ONE * rr * 1.44)); draw_arc(c, rr, -PI * 0.5, -PI * 0.5 + TAU * part, 48, Ui.GOLD, 8.0 * k, true)
		Ui.text(self, Ui.serif, Tx.t("r_news") + " %d" % ceili(r.news_t), Vector2(c.x, q.end.y + 26.0 * k), int(36 * k), Ui.GOLD, 10)
	if choosing: _choose(S)
	elif reading: _read(S)
func _medal(q: Rect2, pic: String, name_: String, glow: bool, part: float, gone: bool) -> void:
	var c := q.get_center(); var rr := q.size.x * 0.5; Ui.disc(self, c, rr + 5.0, Color(0, 0, 0, 0.55)); Ui.disc(self, c, rr, Ui.GOLD if glow else Color(0.42, 0.34, 0.2)); Ui.disc(self, c, rr * 0.90, Color("1b2740") if not glow else Color("2b4470")); var s := rr * 1.42; _pic(pic, Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(1, 1, 1, 0.35 if gone else 1.0))
	if part > 0.0: draw_arc(c, rr * 0.95, -PI * 0.5, -PI * 0.5 + TAU * part, 40, Color("ffe39a"), 10.0 * k, true)
	Ui.text(self, Ui.serif, name_, c + Vector2(0, rr + 28.0 * k), int(40 * k), Ui.GOLD if glow else Ui.PAPER, 10)
func _card(i: int, S: Dictionary) -> void:
	var what := KINDS[i]; var q := card(i); var P: Dictionary = r.R.train[what]; var shut: bool = S.age < r.age_of(0, what); var cost := r.price(0, what); var poor := r.lacks(0, cost) != ""; var f := q.size.x / 155.0; var tone := Color(0.42, 0.43, 0.48) if shut else (Color(0.70, 0.70, 0.74) if poor or down == what else Color.WHITE)
	Ui.frame(self, "fr_plain", q, tone, 26.0 * f); var s := q.size.x * 0.98; _pic(what, Rect2(q.position.x + (q.size.x - s) * 0.5, q.position.y + 2.0 * f, s, s), Color(tone, 0.55 if shut else 1.0)); Ui.text(self, Ui.serif, Tx.t("r_" + what), q.position + Vector2(q.size.x * 0.5, 164.0 * f), int(36 * f), Ui.PAPER if not shut else Ui.MUTED, 8)
	if shut: Ui.text(self, Ui.sans, Tx.t("r_age_%d" % r.age_of(0, what)), q.position + Vector2(q.size.x * 0.5, 206.0 * f), int(28 * f), Ui.MUTED); return
	if what == "general" and r.chiefs[0] >= 0: Ui.text(self, Ui.sans, Tx.t("r_here"), q.position + Vector2(q.size.x * 0.5, 206.0 * f), int(30 * f), Ui.GOLD); return
	var l := []; for j in 3: if cost[j] > 0: l.append(j)
	for j in l.size(): var x := q.position.x + q.size.x * (0.27 + 0.48 * j if l.size() > 1 else 0.5); var no: bool = S.stock[l[j]] < cost[l[j]]; _pic(Realm.STOCK[l[j]], Rect2(x - 38.0 * f, q.position.y + 187.0 * f, 36.0 * f, 36.0 * f)); Ui.text(self, Ui.sans, str(int(cost[l[j]])), Vector2(x + 16.0 * f, q.position.y + 206.0 * f), int((28 if cost[l[j]] < 100 else 24) * f), Color("ff9c86") if no else Ui.PAPER)
	if what == wise: # it beats what the enemy has now
		var g := Rect2(q.position.x + 8.0 * f, q.position.y + 8.0 * f, 74.0 * f, 38.0 * f); draw_rect(g.grow(2.0 * f), Color(0.05, 0.04, 0.02, 0.8)); draw_rect(g, Color("e2b64c")); Ui.text(self, Ui.serif, Tx.t("r_wise"), g.get_center(), int(30 * f), Color("2a1a06"))
	var n := r.waiting(0, what); var row: Array = S.line["peasant" if what == "peasant" else "army"]
	if n > 0: Ui.disc(self, q.position + Vector2(q.size.x - 20.0 * f, 22.0 * f), 25.0 * f, Ui.RED); Ui.text(self, Ui.sans, str(n), q.position + Vector2(q.size.x - 20.0 * f, 22.0 * f), int(34 * f), Color.WHITE)
	if not row.is_empty() and row[0].what == what: Ui.gauge(self, Rect2(q.position.x + 12.0 * f, q.position.y + 134.0 * f, q.size.x - 24.0 * f, 9.0 * f), _part(row), Ui.GOLD, 2.0)
const ART_PICS := {"tower": "el_ice", "foundry": "el_fire", "drill": "el_thunder", "market": "card_stores"}
func _read(S: Dictionary) -> void: ## the news and the two answers, each with what it costs and what it brings
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.45)); var f := minf(k, 1.5); var top_ := choice(0).position.y
	Ui.text(self, Ui.serif, Tx.t("r_nw_" + r.news), Vector2(choice(1).position.x - 10.0, top_ - 130.0 * f), int(60 * f), Ui.PAPER, 14); Ui.text(self, Ui.sans, Tx.t("r_nw_%s_d" % r.news) + "　%d" % ceili(r.news_t), Vector2(choice(1).position.x - 10.0, top_ - 56.0 * f), int(38 * f), Ui.GOLD, 10)
	for i in 2:
		var o: Dictionary = r.R.news.kinds[r.news][i]; var q := choice(i); var can := r.why_not_news(0, i) == ""; var mid := q.get_center().x
		Ui.frame(self, "fr_plain", q, Color(0.7, 0.7, 0.74) if down == "news_%d" % i else Color.WHITE); _pic(String(o.pic), Rect2(mid - 90.0 * f, q.position.y + 18.0 * f, 180.0 * f, 180.0 * f), Color(1, 1, 1, 1.0 if can else 0.5))
		Ui.text(self, Ui.serif, Tx.t("r_nw_%s_%d" % [r.news, i]), Vector2(mid, q.position.y + 232.0 * f), int(54 * f), Ui.GOLD); Ui.text(self, Ui.sans, Tx.t("r_nw_%s_%d_d" % [r.news, i]), Vector2(mid, q.position.y + 288.0 * f), int(34 * f), Ui.PAPER)
		var l := []; for j in 3: if o.has("pay") and o.pay[j] > 0: l.append([j, "−%d" % int(o.pay[j]), Color("ff9c86") if S.stock[j] < o.pay[j] else Ui.PAPER])
		for j in 3: if o.has("get") and o.get[j] > 0: l.append([j, "+%d" % int(o.get[j]), Color("a6e08a")])
		var x0 := mid - (l.size() - 1) * 84.0 * f
		if l.is_empty(): Ui.text(self, Ui.sans, Tx.t("r_nw_free"), Vector2(mid, q.position.y + 350.0 * f), int(34 * f), Color("a6e08a"))
		for e: Array in l: _pic(Realm.STOCK[e[0]], Rect2(x0 - 76.0 * f, q.position.y + 322.0 * f, 56.0 * f, 56.0 * f)); Ui.text(self, Ui.sans, e[1], Vector2(x0 + 28.0 * f, q.position.y + 350.0 * f), int(40 * f), e[2]); x0 += 168.0 * f
func _choose(S: Dictionary) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.45)); var a: Dictionary = r.ladder(0); var age: bool = S.age < 3; var due := r.toll(0); var f := minf(k, 1.5); Ui.text(self, Ui.serif, Tx.t("r_rise_head", Tx.t("r_age_%d" % (S.age + 1))) if age else Tx.t("r_forge_head", r.crafts(0).size() + 1), Vector2(choice(1).position.x - 10.0, choice(0).position.y - 130.0 * f), int(60 * f), Ui.PAPER, 14)
	var c := Vector2(choice(1).position.x - 10.0 - 170.0 * f, choice(0).position.y - 56.0 * f)
	for j in 3: if due[j] > 0: _pic(Realm.STOCK[j], Rect2(c.x, c.y - 32.0 * f, 64.0 * f, 64.0 * f)); Ui.text(self, Ui.sans, str(int(due[j])), c + Vector2(115.0, 0) * f, int(46 * f), Color("ff9c86") if S.stock[j] < due[j] else Ui.PAPER, 8); c.x += 200.0 * f
	for i in 2: var m: String = a.marks[i]; var q := choice(i); Ui.frame(self, "fr_gold" if false else "fr_plain", q, Color(0.7, 0.7, 0.74) if down == "mark_" + m else Color.WHITE); _pic(m, Rect2(q.get_center().x - 105.0 * f, q.position.y + 16.0 * f, 210.0 * f, 210.0 * f)); Ui.text(self, Ui.serif, Tx.t("r_" + m), q.position + Vector2(q.size.x * 0.5, 258.0 * f), int(56 * f), Ui.GOLD); var parts := Ui.even(Tx.t("r_" + m + "_d"), 12).split("\n"); for j in parts.size(): Ui.text(self, Ui.sans, parts[j], q.position + Vector2(q.size.x * 0.5, (306.0 + j * 38.0) * f), int(33 * f), Ui.PAPER)
	for i in 2 if age else 0: var q := choice(i); Ui.text(self, Ui.serif, Tx.t("r_art_of", Tx.t("r_art_" + String(a.marks[i]))), q.position + Vector2(q.size.x * 0.5, 368.0 * f), int(36 * f), Ui.GOLD)
class Gains extends Control: ## what the hands and the rings have just brought in, rising from the place and fading
	var h: RealmHud; var up: Array = [] # [place, kind of store, amount, age]
	func _init(a: RealmHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func add(at_: Vector2, what: int, much: int) -> void: up.append([at_, what, much, 0.0])
	func _process(dt: float) -> void:
		if up.is_empty() or h.w.at != Arena.At.PLAY: return
		for e: Array in up: e[3] += dt
		up = up.filter(func(e: Array) -> bool: return e[3] < 1.5); queue_redraw()
	func _draw() -> void:
		if h.choosing or h.reading: return # never over the choice of a landmark
		for e: Array in up:
			var u: float = e[3] / 1.5; var a := minf(1.0, minf(u * 8.0, (1.0 - u) * 2.5)); var p := h.spot(e[0].x, e[0].y, 0.7) - Vector2(0, (20.0 + 70.0 * sqrt(u)) * h.k); var s := 60.0 * h.k
			draw_texture_rect(Ui.art(RealmHud.PICS[Realm.STOCK[e[1]]]), Rect2(p.x - s * 1.05, p.y - s * 0.72, s, s), false, Color(1, 1, 1, a)); draw_string_outline(Ui.sans, p, "+%d" % e[2], HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * h.k), int(12 * h.k), Color(0.05, 0.05, 0.07, a * 0.8)); draw_string(Ui.sans, p, "+%d" % e[2], HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * h.k), Color(1.0, 0.95, 0.80, a))
func life(s: int) -> Rect2: ## where the strength of a keep is shown
	var p := spot(r.keep_at(s).x, r.keep_at(s).y - (0.0 if s == 0 else 0.75), 0.0) + Vector2(0, 0.0 if s else 74.0) * k; var bw := 250.0 * minf(k, 1.4); return Rect2(p.x - bw * 0.5, p.y, bw, 15.0 * k)
class Badges extends Control: ## over every squad of soldiers its arm, and how much of it still stands
	var h: RealmHud; var at := {}; var foot := {}
	func _init(a: RealmHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; show_behind_parent = true
	func _process(dt: float) -> void:
		var r := h.r; var gap := 56.0 * h.k; var ids: Array[int] = []; var to := {}
		for id in r.squads.size():
			var q: Dictionary = r.squads[id]; if q.dead or q.kind == Sim.Kind.PEASANT: continue
			var c := r.centre(id); if c == Vector2.ZERO or h.skip(id): continue
			if q.side == 1 and (q.get("hid", false) or h.w.murk.has(id)): continue # not a sign of them
			ids.append(id); var back := c.y # it flies over the rearmost heads as they are seen from here, never on the men
			for i: int in q.m: if r.alive[i] and absf(r.d[i] - c.y) < 1.4: back = maxf(back, r.d[i])
			to[id] = h.spot(c.x, back, 1.55 if q.kind in [Sim.Kind.GIANT, Sim.Kind.LANCER, Sim.Kind.GENERAL] else 1.10) - Vector2(0, 26.0 * h.k); foot[id] = h.spot(c.x, back, 0.75)
		for turn in 8: # none lies upon another
			for a in ids.size(): for b in range(a + 1, ids.size()):
				var v: Vector2 = to[ids[b]] - to[ids[a]]; var l := v.length(); if l >= gap: continue
				if l < 1.0: v = Vector2(1.0, 0.3)
				var p := v.normalized() * (gap - l) * 0.5; p.y *= 0.8; to[ids[a]] -= p; to[ids[b]] += p
			for id in ids: to[id] = clear(to[id])
		var was := at; at = {}
		for id in ids: at[id] = (was[id] as Vector2).lerp(to[id], minf(1.0, dt * 9.0)) if was.has(id) else to[id]
		queue_redraw()
	func clear(p: Vector2) -> Vector2: ## a badge before a gate goes above the bar, never under it
		for s in 2:
			var b := h.life(s).grow(24.0 * h.k); b.end.y += 34.0 * h.k * s # the name of the age hangs under theirs
			if b.has_point(p): p.y = b.position.y
		return p
	func _draw() -> void:
		if h.choosing or h.reading: return
		var r := h.r; var z := 22.0 * h.k
		for id: int in at:
			var q: Dictionary = r.squads[id]; if q.dead: continue
			var s: int = q.side; var c: Vector2 = at[id]; var full := r.max_hp(s, q.kind) * int(q.size); var left := 0.0
			for i: int in q.m: if r.alive[i]: left += r.hp[i]
			var f := clampf(left / full, 0.0, 1.0); var tail: Vector2 = (foot.get(id, c) - c).limit_length(z * 1.75) # a small point says whose it is
			if tail.length() > z: var n := tail.orthogonal().normalized() * z * 0.42; var col := Color("7fd0ff") if s == 0 else Color("ff8a6a"); draw_colored_polygon(PackedVector2Array([c + tail * 0.45 - n, c + tail * 0.45 + n, c + tail]), Color(col.darkened(0.25), 0.95))
			Ui.disc(self, c + Vector2(0, 2.0), z + 6.0 * h.k, Color(0, 0, 0, 0.45)); Ui.disc(self, c, z + 3.5 * h.k, Color(0.05, 0.06, 0.09))
			draw_arc(c, z + 0.5 * h.k, -PI * 0.5, -PI * 0.5 + TAU * f, 20, Color("7fd0ff") if s == 0 else Color("ff8a6a"), 5.0 * h.k); Ui.disc(self, c, z - 3.5 * h.k, Color("24508c") if s == 0 else Color("8c2a1c")); _sign(q.kind, c, z * 0.56); _bars(r, q, c, z)
			if q.get("hid", false): Ui.text(self, Ui.serif, Tx.t("r_dim" if q.get("dim", false) else "r_hid"), c + Vector2(0, -44.0 * h.k), int(34 * h.k), Color("9fc4ff") if q.get("dim", false) else Color("c9e88a"), 9)
	func _bars(r: Realm, q: Dictionary, c: Vector2, z: float) -> void: ## gold chevrons over the badge of those who have fought and lived
		if not r.proven(): return
		for i in r.grade(q):
			var o := c - Vector2(0, z * (1.42 + i * 0.42)); var l := PackedVector2Array([o + Vector2(-z * 0.62, z * 0.30), o, o + Vector2(z * 0.62, z * 0.30)]); draw_polyline(l, Color(0, 0, 0, 0.7), z * 0.46); draw_polyline(l, Color("ffcf5a"), z * 0.24)
	func _sign(k: int, c: Vector2, u: float) -> void:
		var w := Color(1.0, 0.96, 0.86); var b := u * 0.30; var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * u
		match k:
			Sim.Kind.LIGHT: draw_line(p.call(-0.8, 0.8), p.call(0.45, -0.45), w, b); draw_colored_polygon(PackedVector2Array([p.call(1.0, -1.0), p.call(0.62, 0.0), p.call(0.0, -0.62)]), w)
			Sim.Kind.ARCHER: draw_arc(p.call(-0.35, 0.0), u * 0.95, -1.2, 1.2, 10, w, b); draw_line(p.call(0.0, -0.9), p.call(0.0, 0.9), w, b * 0.5); draw_line(p.call(-0.95, 0.0), p.call(0.6, 0.0), w, b * 0.8)
			Sim.Kind.LANCER: draw_arc(p.call(0.0, -0.1), u * 0.72, PI * 0.80, PI * 2.20, 12, w, b * 1.35); draw_line(p.call(-0.60, 0.30), p.call(-0.42, 0.85), w, b * 1.35); draw_line(p.call(0.60, 0.30), p.call(0.42, 0.85), w, b * 1.35) # a horseshoe
			Sim.Kind.GUARD: draw_colored_polygon(PackedVector2Array([p.call(-0.75, -0.8), p.call(0.75, -0.8), p.call(0.72, 0.15), p.call(0.0, 1.0), p.call(-0.72, 0.15)]), w)
			Sim.Kind.CATAPULT: draw_circle(p.call(0.42, -0.45), u * 0.46, w); draw_line(p.call(-0.85, 0.8), p.call(0.25, -0.2), w, b); draw_line(p.call(-0.9, 0.85), p.call(0.9, 0.85), w, b)
			Sim.Kind.GENERAL: draw_colored_polygon(PackedVector2Array([p.call(-0.95, 0.75), p.call(-1.0, -0.6), p.call(-0.45, 0.0), p.call(0.0, -1.0), p.call(0.45, 0.0), p.call(1.0, -0.6), p.call(0.95, 0.75)]), w) # a crown
			_: draw_line(p.call(0.0, -0.3), p.call(0.0, 1.0), w, b); draw_rect(Rect2(p.call(-0.8, -0.95), Vector2(1.6, 0.8) * u), w) # the great hammer
class Afar extends Badges: ## our squads that are off the screen stand at its edge, on the side where they are: held and dragged they take an order, touched they are gone to (PG-REQ-283)
	func _init(a: RealmHud) -> void: super(a); show_behind_parent = false
	func sees() -> Rect2: ## what of the country is not under the store and the cards
		var c := h.card(0); return Rect2(Vector2(0, h.top + 112.0 * h.k), Vector2(c.position.x if h.turned else h.size.x, (h.size.y if h.turned else c.position.y) - h.top - 112.0 * h.k))
	func edge(side_: int) -> Array: ## where the signs of one side stand, from and to: left, right, above, below
		var u := h.k; var m := h.map_(); var a := h.medal(false); var b := h.medal(true); var q := h.quick.position + Vector2(0, 84.0 * u); var e := Platform.sides() * h.size.x
		if h.turned:
			var x1 := h.card(0).position.x - 62.0 * u; var y1 := h.size.y - h.low - 60.0 * u; var x0 := h.art(1).end.x + 70.0 * u
			return [[Vector2(e.x + 70.0 * u, m.end.y + 70.0 * u), Vector2(e.x + 70.0 * u, a.position.y - 60.0 * u)], [Vector2(x1, q.y + 80.0 * u), Vector2(x1, y1)], [Vector2(m.end.x + 80.0 * u, h.top + 190.0 * u), Vector2(minf(q.x - 60.0 * u, x1), h.top + 190.0 * u)], [Vector2(x0, y1), Vector2(x1, y1)]][side_]
		var low_ := h.art(0).position.y - 60.0 * u; var y := h.card(0).position.y - 62.0 * u; var hung := Platform.hung(h.size); var r_ := h.size.x - (e.y if hung <= 0.0 else 0.0) - 62.0 * u
		return [[Vector2(e.x + 62.0 * u, m.end.y + 180.0 * u), Vector2(e.x + 62.0 * u, low_)], [Vector2(r_, maxf(q.y + 90.0 * u, hung + 70.0 * u)), Vector2(r_, low_)], [Vector2(m.end.x + 80.0 * u, h.top + 250.0 * u), Vector2(q.x - 60.0 * u, h.top + 250.0 * u)], [Vector2(a.end.x + 70.0 * u, y), Vector2(b.position.x - 70.0 * u, y)]][side_]
	func _process(_dt: float) -> void:
		var r := h.r; var v := sees(); var on := [[], [], [], []]; at = {}
		for id in r.squads.size():
			var q: Dictionary = r.squads[id]; if q.dead or q.side == 1 or q.kind == Sim.Kind.PEASANT or id == h.w.held: continue
			var c := r.centre(id); if c == Vector2.ZERO: continue
			var p := h.spot(c.x, c.y, 0.5); if v.has_point(p): continue
			var o := (p - v.get_center()) / (v.size * 0.5); var s := (0 if o.x < 0.0 else 1) if absf(o.x) > absf(o.y) else (2 if o.y < 0.0 else 3); on[s].append([p.y if s < 2 else p.x, id])
		for s in 4:
			var l: Array = on[s]; if l.is_empty(): continue
			l.sort(); var e := edge(s); var a: Vector2 = e[0]; var b: Vector2 = e[1]; var len_ := maxf(1.0, a.distance_to(b)); var from := a.y if s < 2 else a.x; var gap := minf(104.0 * h.k, len_ / maxf(1.0, l.size() - 1.0)); var last := -gap
			var place_ := []
			for i in l.size(): last = maxf(last + gap, clampf(float(l[i][0]) - from, 0.0, len_)); place_.append(last)
			var over_ := maxf(0.0, last - len_)
			for i in range(l.size() - 1, -1, -1): var t_: float = minf(place_[i], len_ - (l.size() - 1 - i) * gap) if over_ > 0.0 else place_[i]; at[l[i][1]] = a.lerp(b, clampf(t_ / len_, 0.0, 1.0))
		queue_redraw()
	func _draw() -> void:
		if h.choosing or h.reading: return
		var r := h.r; var z := 34.0 * h.k; var mid_ := sees().get_center()
		for id: int in at:
			var q: Dictionary = r.squads[id]; if q.dead: continue
			var c: Vector2 = at[id]; var o := r.centre(id); var full := r.max_hp(0, q.kind) * int(q.size); var left := 0.0; var hot := false
			for i: int in q.m: if r.alive[i]: left += r.hp[i]; hot = hot or r.st[i] in [Sim.St.ATTACK, Sim.St.HIT, Sim.St.BLOCK]
			var way := (h.spot(o.x, o.y, 0.5) - c).normalized(); if way == Vector2.ZERO: way = (c - mid_).normalized()
			var n := way.orthogonal() * z * 0.55; var col := Color("ff8a5c") if hot and fposmod(h.t, 0.5) < 0.3 else Color("7fd0ff"); draw_colored_polygon(PackedVector2Array([c + way * z * 0.9 - n, c + way * z * 0.9 + n, c + way * z * 1.75]), col)
			Ui.disc(self, c, z + 6.0 * h.k, Color(0.03, 0.04, 0.07, 0.9)); draw_arc(c, z + 1.0 * h.k, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / full, 0.0, 1.0), 28, col, 6.0 * h.k, true); Ui.disc(self, c, z - 4.0 * h.k, Color("3b6cb4") if h.down == "far_%d" % id else Color("24508c")); _sign(q.kind, c, z * 0.52); _bars(r, q, c, z)
class Chart extends Control: ## the open country in small: heights and cliffs, who holds what, every squad that can be seen, and the part now on the screen
	var h: RealmHud; var t := 0.0
	static var charts := {}
	static func of(l: Land) -> Texture2D: ## heights pale, cliffs dark, water blue
		if charts.has(l.name_): return charts[l.name_]
		var m := Image.create(l.nx, l.nd, false, Image.FORMAT_RGBA8); var snow := l.name_ in BattleEnv.WINTERS
		for j in l.nd:
			for i in l.nx:
				var o := j * l.nx + i; var v := l.h[o]; var c := Color(0.20, 0.27, 0.17).lerp(Color(0.62, 0.60, 0.40), clampf(v / 1.25, 0.0, 1.0)) if not snow else Color(0.34, 0.40, 0.46).lerp(Color(0.86, 0.90, 0.94), clampf(v / 1.25, 0.0, 1.0))
				if l.shut[o]: c = Color(0.10, 0.10, 0.09) if l.tall[o] < 0.05 else Color(0.10, 0.20, 0.10)
				elif v < -0.30: c = Color(0.22, 0.42, 0.56)
				m.set_pixel(i, l.nd - 1 - j, c)
		charts[l.name_] = ImageTexture.create_from_image(m); return charts[l.name_]
	func _init(a: RealmHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		t += dt
		for v: Array in h.pings: v[1] += dt
		h.pings = h.pings.filter(func(v: Array) -> bool: return v[1] < 5.0)
		if t > 0.1: t = 0.0; queue_redraw()
	func _draw() -> void:
		var r := h.r; var q := h.map_(); var u := h.k; var us := Color("6fb4ff"); var them := Color("ff6a4a")
		draw_rect(q, Color(0.05, 0.08, 0.07, 0.80)); draw_texture_rect(of(r.lie), q, false); draw_rect(q, Color(Ui.GOLD, 0.55), false, 3.0 * u)
		for z: Dictionary in r.sites: # a camp the war is about has a square round it; what is burnt is black
			var at_ := h.on_map(Vector2(z.x, z.d)); if z.has("ash"): draw_circle(at_, 11.0 * u, Color(0.05, 0.04, 0.04)); draw_circle(at_, 5.0 * u, Color("ff5a1a")); continue
			if z.has("post"): draw_rect(Rect2(at_ - Vector2.ONE * 17.0 * u, Vector2.ONE * 34.0 * u), Ui.GOLD, false, 4.0 * u)
			draw_arc(at_, 11.0 * u, 0, TAU, 20, us if z.own == 0 else (them if z.own == 1 else Color(0.9, 0.85, 0.7, 0.8)), 5.0 * u)
		var top_ := r.crown_at(); if top_ != Vector2.INF: Ui.diamond(self, h.on_map(top_), 13.0 * u, Ui.GOLD)
		var du := r.duty_at() if not r is Tale else Vector2.INF; if du != Vector2.INF: draw_arc(h.on_map(du), (19.0 + 5.0 * sin(h.t * 5.0)) * u, 0, TAU, 24, Ui.GOLD, 5.0 * u)
		for z: Dictionary in r.tents: if r.hiring(z): Ui.diamond(self, h.on_map(Vector2(z.x, z.d)), 9.0 * u, Ui.GOLD)
		for s in 2:
			var c := h.on_map(r.keep_at(s)); var wd := 46.0 * u; var b := Rect2(c - Vector2(wd * 0.5, 9.0 * u), Vector2(wd, 18.0 * u)); draw_rect(b, Color(0.04, 0.05, 0.07)); b.size.x *= clampf(float(r.side[s].hp) / float(r.side[s].full), 0.0, 1.0); draw_rect(b, us if s == 0 else them)
		for id in r.squads.size():
			var g: Dictionary = r.squads[id]; if g.dead or (g.m as Array).is_empty() or g.side == 1 and (g.get("hid", false) or h.w.murk.has(id)): continue
			var c := r.centre(id); if c == Vector2.ZERO: continue
			if g.kind == Sim.Kind.PEASANT: draw_circle(h.on_map(c), 3.0 * u, Color(us if g.side == 0 else them, 0.7))
			else: draw_circle(h.on_map(c), (6.0 if g.kind != Sim.Kind.GENERAL else 9.0) * u, us if g.side == 0 else them)
		for b: Dictionary in r.boats: var o := h.on_map(Vector2(b.x, b.d)); var z := (13.0 + 2.0 * sin(h.t * 6.0)) * u; draw_colored_polygon(PackedVector2Array([o + Vector2(-z, -z * 0.4), o + Vector2(z, -z * 0.4), o + Vector2(z * 0.5, z * 0.6), o + Vector2(-z * 0.5, z * 0.6)]), Ui.GOLD); draw_colored_polygon(PackedVector2Array([o + Vector2(-z * 0.1, -z * 0.5), o + Vector2(-z * 0.1, -z * 1.5), o + Vector2(z * 0.7, -z * 0.6)]), them)
		if not r.cart.is_empty(): var o := h.on_map(Vector2(r.cart.x, r.cart.d)); var z := (9.0 + 1.5 * sin(h.t * 6.0)) * u; draw_rect(Rect2(o - Vector2(z, z * 0.8), Vector2(z * 2.0, z * 1.6)), Color(0.04, 0.05, 0.07)); draw_rect(Rect2(o - Vector2(z, z * 0.8) * 0.75, Vector2(z * 1.5, z * 1.2)), Ui.GOLD if r.cart.own < 0 else us if r.cart.own == 0 else them)
		for v: Array in h.pings: var f := fposmod(v[1], 1.0); draw_arc(h.on_map(v[0]), (8.0 + 34.0 * f) * u, 0, TAU, 28, Color(1.0, 0.30, 0.16, 1.0 - f), 6.0 * u, true)
		var l := PackedVector2Array() # what of it is on the screen
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)]: l.append(h.on_map(h.w.app.ground(v * h.size)).clamp(q.position, q.end))
		draw_polyline(l, Color(1, 1, 1, 0.85), 3.0 * u)
class Aim extends Control: ## the order being given: a string of lights from the men to the place, and what will be done there
	var h: RealmHud
	func _init(a: RealmHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := h.w; if not h.over(w.finger) in ["", "map"] and (w.horn or w.skill != ""): return
		var g := w.goal(w.finger); var to := h.spot(g.x, g.y) if h.over(w.finger) != "map" else w.finger; var from := h.medal(true).get_center() if w.horn else h.art(w.r.side[0].arts.keys().find(w.skill)).get_center() if w.skill != "" else h.spot(w.r.centre(w.held).x, w.r.centre(w.held).y, 0.3); if to.distance_to(from) < 60.0: return
		for i in 16: var u := fposmod(i / 16.0 + h.t * 0.35, 1.0); var a := minf(minf(u, 1.0 - u) * 7.0, 1.0); var p := from.lerp(to, u) + Vector2(0, -90.0 * sin(u * PI)); Ui.disc(self, p, 12.0 * h.k, Color(0.03, 0.05, 0.08, 0.5 * a)); Ui.disc(self, p, 8.0 * h.k, Color(0.55, 0.85, 1.0, a))
		Ui.text(self, Ui.serif, Tx.t(w.aim(g)), to + Vector2(0, -78.0 * h.k), int(54 * h.k), Ui.GOLD, 14)
