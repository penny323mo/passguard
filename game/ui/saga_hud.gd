class_name SagaHud extends CampHud
## What a chapter shows besides (PG-REQ-373, 374): who speaks, what is to be done, the wine that grows cold, and the two who fight it out.
var s: Saga; var said: Array = []; var said_t := 0.0; var talk: Talk; var hit := -1; var hit_t := 0.0; var bare := false; var knell := 0.0
func _init(a: SagaWar) -> void: super(a); s = a.s; bare = s.S.chapters[s.chap].get("bare", false); talk = Talk.new(self); add_child(talk)
func hear(who_: String, t: String) -> void: said.append([who_, Tx.t(t)]); if said.size() == 1: said_t = _long()
func _long() -> float: return 1.8 + String(said[0][1]).length() * 0.085 if not said.is_empty() else 0.0
func hush(p: Vector2) -> bool: ## a touch on what is said goes on to the next
	if said.is_empty() or not s.duel.is_empty() or not talk.book().has_point(p): return false
	_next(); w.app.sfx.play("tap"); return true
func _next() -> void: said.pop_front(); said_t = _long()
func struck(k: int) -> void: hit = k; hit_t = 1.1
func _process(dt: float) -> void:
	super(dt); hit_t -= dt; if w.at == CampWar.At.PLAY and not said.is_empty() and s.duel.is_empty(): said_t -= dt * (0.5 + 0.5 * w.speed); if said_t <= 0.0: _next()
	if turned and (not said.is_empty() or not s.duel.is_empty()): line.position.y = talk.book().end.y + 14.0 * k
	knell -= dt; if knell <= 0.0 and s.goal_at != Vector2.INF: knell = 9.0; ping(s.goal_at if not (s.goal == "s1_g1" and s.here("xiong")) else s.at_of("xiong"))
	small.visible = turned or s.duel.is_empty(); talk.queue_redraw()
func _arms() -> void: ## on the river only the boats are ours to order
	if (w as SagaWar).boats().is_empty(): super(); return
	for u: String in arms: arms[u].queue_free()
	arms.clear()
func _tally(x: float, wide: float) -> void: ## the boats, and what they have gathered
	var l: Array = (w as SagaWar).boats(); var straw: bool = l[0].k == "straw"; var c := Vector2(x + 56.0 * k, top + 56.0 * k); draw_texture_rect(Ui.art("card_archer" if straw else "el_fire"), Rect2(c - Vector2(42, 42) * k, Vector2(84, 84) * k), false); var b := Rect2(x + 116.0 * k, top + 66.0 * k, minf(wide - 140.0 * k, 620.0 * k), 18.0 * k); var f := minf(1.0, Fleet.arrows(s) / 100000.0) if straw else l.size() / 6.0
	draw_string(Ui.serif, Vector2(b.position.x, top + 50.0 * k), Tx.t("bo_arrows", str(Fleet.arrows(s) / 1000 * 1000)) if straw else Tx.t("s4_boats", l.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, int(38 * k), Ui.PAPER); for c_: String in ["mist", "blaze"]: if s.clock_left(c_) > 0.0: draw_string(Ui.serif, Vector2(b.end.x - 200.0 * k, top + 50.0 * k), Tx.clock(ceili(s.clock_left(c_))), HORIZONTAL_ALIGNMENT_RIGHT, 200.0 * k, int(38 * k), Color("ff9a80") if s.clock_left(c_) < 20.0 else Ui.GOLD)
	draw_rect(b.grow(3.0), Color(0, 0, 0, 0.6)); draw_rect(Rect2(b.position, Vector2(b.size.x * f, b.size.y)), Ui.GOLD if f >= 1.0 and straw else Color("5d9fe0"))
func _store(x: float, wide: float) -> void:
	if not bare: super(x, wide); return # where there is a camp, its store is shown
	if not (w as SagaWar).boats().is_empty(): _tally(x, wide); return
	_who(x, wide)
func _who(x: float, wide: float) -> void: ## a chapter without a camp: who is out there, and how they fare
	var l := []; for v: String in s.S.chapters[s.chap].watch: if s.officers.has(v) and s.officers[v].own == 0 and s.officers[v].state != "gone": l.append(v)
	var part := wide / maxf(3.0, l.size()); for i in l.size():
		var c := Vector2(x + part * i + 56.0 * k, top + 56.0 * k); talk.face_on(self, c, 42.0 * k, l[i]); var b := Rect2(c.x + 54.0 * k, top + 66.0 * k, part - 130.0 * k, 16.0 * k); draw_string(Ui.serif, Vector2(b.position.x, top + 50.0 * k), Tx.t("who_" + l[i]) + ("・" + Tx.t("who_dou") if l[i] == "yun" and s.feats.has("_dou") else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * k), Ui.PAPER); draw_rect(b.grow(3.0), Color(0, 0, 0, 0.6)); var f := s.part(l[i]); draw_rect(Rect2(b.position, Vector2(b.size.x * f, b.size.y)), Color("5d9fe0") if f > 0.35 else Color("ff8a70"))
func _hint() -> String:
	if w.at != CampWar.At.PLAY or not s.duel.is_empty() or turned and not said.is_empty(): return ""
	if w.laying == "" and w.sel.is_empty() and w.pick.is_empty() and s.setup.has("hold"): return Tx.t("gm_hold", Tx.clock(maxi(0, int(s.setup.hold) - int(s.clock()))))
	if w.laying != "" or s.chap == Saga.FREE: return super()
	for c: String in ["mist", "wind", "blaze", "noon", "red"]: if s.clock_left(c) > 0.0: return Tx.t("bo_" + c, Tx.clock(ceili(s.clock_left(c)))) + "　" + Tx.t(s.goal)
	var left := s.clock_left("wine"); var corn := s.clock_left("grain"); return (Tx.t("sa_wine", Tx.clock(ceili(left))) + "　" if left > 0.0 else Tx.t("sa_grain", Tx.clock(ceili(corn))) + "　" if corn > 0.0 else "") + (Tx.t(s.goal) if s.goal != "" else "")
func captains() -> Array: return w.sel.map(func(id: int) -> String: return s.led(id)).filter(func(v: String) -> bool: return v != "" and s.here(v) and not s.calm(v))
func _more(l: Array, now: String) -> String:
	if not s.duel.is_empty():
		l.assign([["du_0", "g_blade", "du_0", []], ["du_1", "card_guard", "du_1", []], ["du_2", "way_swift", "du_2", []]]); var out_ := "duel"
		for v: String in s.officers: if s.may_join(v): l.append(["join_" + v, "off_" + v, "du_join", []]); out_ += v
		l.append(["leave", "g_boots", "du_leave", []]); return out_
	if not (w as SagaWar).boats().is_empty():
		var straw: bool = (w as SagaWar).boats()[0].k == "straw"; l.assign([["b!all", "way_swift", "bo_all", []], ["b!turn", "g_boots", "bo_turn", []] if straw else ["b!light", "way_fire", "bo_light", []], ["see", "g_flag", "sa_see", []]]); return "boats%s" % straw
	if now == "all" and bare: l.assign([["army", "way_swift", "fc_army", []], ["see", "g_flag", "sa_see", []]])
	if bare and not w.sel.is_empty() and w.laying == "": # nothing to go home to: where they are wanted instead
		for i in l.size(): if l[i][0] == "home": l[i] = ["see", "g_flag", "sa_see", []]
	if not w.sel.is_empty() and w.laying == "" and not captains().is_empty():
		var c := captains(); now = "men" + "".join(c); var m := []; for v: String in c: m.append(["feat_" + v, "off_" + v, "feat_" + v, []])
		m.append(["call", "g_blade", "du_call", []]); l.assign(m + l)
	if not w.sel.is_empty() and w.laying == "" and s.plans.has("guise") and s.squads[w.sel[0]].u != "hands": now += "g"; l.append(["guise", "g_flag", "pl_guise", []])
	return now
func can(id: String) -> bool:
	if id == "b!light": return (w as SagaWar).meant().any(func(b: Dictionary) -> bool: return b.d > 36.0)
	if id.begins_with("b!"): return true
	if id == "see": return s.goal_at != Vector2.INF
	if id.begins_with("du_"): return not s.duel.is_empty() and s.duel.t >= 0 and s.duel.t < Saga.CHOOSE
	if id.begins_with("feat_"): return s.may_feat(id.substr(5))
	if id.begins_with("join_"): return s.may_join(id.substr(5))
	if id == "guise": return s.ready("guise")
	if id == "call": return captains().any(func(v: String) -> bool: return s.rival_of(v) != "")
	return super(id)
func act(id: String) -> void:
	var sfx: Node = w.app.sfx
	if id == "b!all": (w as SagaWar).all_boats(); sfx.play("pick")
	elif id == "b!turn": Fleet.turn(s); sfx.play("place"); Platform.vibrate(15); say(Tx.t("bo_turn_d"), 2.0)
	elif id == "b!light":
		if not can(id) or not Fleet.kindle(s, (w as SagaWar).meant().map(func(b: Dictionary) -> int: return b.id)): sfx.play("deny"); say(Tx.t("bo_light_d"), 2.2, true)
	elif id.begins_with("du_"):
		if can(id): s.choose(int(id.right(1))); sfx.play("pick"); Platform.vibrate(12)
	elif id.begins_with("feat_"):
		var v := id.substr(5); if s.feat(v): return
		sfx.play("deny"); say(Tx.t("feat_%s_d" % v) + "　" + Tx.t("sa_cool", ceili(maxf(0.0, (int(s.officers[v].cool) - s.tick) / 60.0))), 2.2, true)
	elif id.begins_with("join_"): s.join(id.substr(5))
	elif id == "guise":
		if s.guise(w.sel): return
		sfx.play("deny"); say(Tx.t("pl_guise_d") + ("　" + Tx.t("sa_cool", ceili((int(s.plans.guise) - s.tick) / 60.0)) if not s.ready("guise") else ""), 2.6, true)
	elif id == "see": w.go(s.goal_at); ping(s.goal_at)
	elif id == "leave": s.leave()
	elif id == "call":
		for v: String in captains(): if s.call_out(v): return
		sfx.play("deny"); say(Tx.t("du_far"), 2.0, true)
	else: super(id)
class Talk extends Control: ## the words of the story and the duel, over everything but the keys
	static func _lines(t: String, wide: float, fs: int) -> PackedStringArray: ## Chinese may be broken after any sign, but no line begins with a stop
		var out := PackedStringArray(); var now := ""
		for c in t:
			if Ui.sans.get_string_size(now + c, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide and now.length() > 1:
				if c in "，。！？、：；」』）": out.append(now.left(-1)); now = now.right(1)
				else: out.append(now); now = ""
			now += c
		out.append(now); return out
	var h: SagaHud
	func _init(a: SagaHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func book() -> Rect2:
		var k := h.k; var dl := not h.s.duel.is_empty(); var tall := (268.0 if dl else 168.0) * k
		if h.turned: var wide := minf(size.x - h.edge.x - h.edge.y - 80.0, (1120.0 if dl else 1060.0) * k); return Rect2((size.x + h.edge.x - h.edge.y - wide) * 0.5, h.top + 128.0 * k, wide, tall)
		var hung := Platform.hung(size); if hung > 0.0: var x1 := h.small.position.x + h.small.size.x + 16.0; return Rect2(20.0, hung, size.x - 40.0, tall) if dl else Rect2(x1, h.top + 130.0 * k, size.x * Platform.HUNG.z - x1, 290.0 * k)
		if dl: return Rect2(20.0, h.top + 236.0 * k, size.x - 40.0, tall)
		var x := h.small.position.x + h.small.size.x + 16.0; return Rect2(x, h.top + 236.0 * k, size.x - x - 20.0, 250.0 * k)
	func face(c: Vector2, r: float, w: String, red: bool) -> void: face_on(self, c, r, w, red)
	func face_on(o: Control, c: Vector2, r: float, w: String, red := false) -> void:
		Ui.disc(o, c, r, Color(0.33, 0.09, 0.07) if red else Color(0.10, 0.17, 0.27)); var a := Ui.art("off_" + w)
		if a: o.draw_texture_rect(a, Rect2(c - Vector2(r, r) * 0.94, Vector2(r, r) * 1.88), false)
		else: Ui.text(o, Ui.serif, Tx.t("who_" + w).left(1), c, int(r * 1.15), Ui.GOLD, 6)
	func _draw() -> void:
		var s := h.s; var k := h.k; if h.w.at == CampWar.At.PAUSE: return
		for b: Dictionary in s.fleet: # how full each side of a straw boat is; how whole the others are
			if b.gone or b.k in ["war", "raft"] or b.own != 0 and b.hp >= 79.0: continue
			var c := h.w.spot(Vector2(b.x, b.d), 1.5); if not Rect2(Vector2.ZERO, size).has_point(c): continue
			var u := 104.0 * k
			if b.k == "straw": for q in 2: var v: float = [b.s0, b.s1][q if b.face > 0 else 1 - q]; var r := Rect2(c + Vector2(-u * 0.5, q * 15.0 * k), Vector2(u, 10.0 * k)); draw_rect(r.grow(2.5), Color(0, 0, 0, 0.62)); draw_rect(Rect2(r.position, Vector2(u * v / Fleet.FULL, r.size.y)), Color("ff8a5a") if v - float(b.s0 + b.s1 - v) > Fleet.LEAN - 12.0 and v < Fleet.FULL or v - float(b.s0 + b.s1 - v) > Fleet.LEAN else Ui.GOLD if v >= Fleet.FULL else Color("e8d6a8"))
			if b.hp < float(Fleet.HULL[b.k]) * 0.98: var r := Rect2(c + Vector2(-u * 0.5, 30.0 * k), Vector2(u, 10.0 * k)); draw_rect(r.grow(2.5), Color(0, 0, 0, 0.62)); draw_rect(Rect2(r.position, Vector2(u * clampf(b.hp / float(Fleet.HULL[b.k]), 0.0, 1.0), r.size.y)), Color("5d9fe0"))
		for w: String in s.officers: # whose squad it is
			if not s.here(w) or h.w.murk.has(s.officers[w].id): continue
			if not Rect2(Vector2.ZERO, size).grow(40.0).has_point(h.w.spot(s.at_of(w), 0.0)): continue
			_flag(w, s.officers[w].own != 0, s.masked(s.squads[s.officers[w].id]), h.w.spot(s.at_of(w), 0.0), h.w.spot(s.at_of(w), 1.9))
		if not s.duel.is_empty(): _fight(); return
		if h.said.is_empty(): return
		var b := book(); var e: Array = h.said[0]; Ui.frame(self, "fr_panel", b); var r := minf(66.0 * k, b.size.y * 0.40); var c := b.position + Vector2(r + 20.0 * k, b.size.y * 0.5); face(c, r, e[0], e[0] in ["xiong", "bu", "qiong", "dao", "en"] or e[0] in ["jiao", "nan", "yu_"] or e[0] == "chu" and s.chap == "S4" or e[0] == "cao" and s.chap in ["S3", "S4"] or e[0] == "he" and s.officers.get("he", {}).get("own", 1) != 0)
		var x := c.x + r + 18.0 * k; var wide := b.end.x - x - 22.0 * k; var fs := int(38 * k); var l := _lines(e[1], wide, fs)
		while fs > 20 and l.size() * Ui.sans.get_height(fs) > b.size.y - 74.0 * k: fs -= 2; l = _lines(e[1], wide, fs)
		draw_string(Ui.serif, Vector2(x, b.position.y + 46.0 * k), Tx.t("who_" + e[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * k), Ui.GOLD); for j in l.size(): draw_string(Ui.sans, Vector2(x, b.position.y + 56.0 * k + Ui.sans.get_ascent(fs) + j * Ui.sans.get_height(fs)), l[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.PAPER)
	func _flag(w: String, foe: bool, sly: bool, foot: Vector2, top: Vector2) -> void: ## his colours over him, with his name, so that he is found in any press
		var k := h.k; var tall := maxf(96.0 * k, foot.y - top.y); var a := foot + Vector2(34.0 * k, -tall * 0.25); var b := foot + Vector2(34.0 * k, -tall - 34.0 * k); var wide := 46.0 * k; var high := 62.0 * k; draw_line(a, b, Color(0.10, 0.06, 0.03), 6.0 * k); draw_line(a, b, Color(0.42, 0.27, 0.13), 3.0 * k); draw_circle(b, 5.0 * k, Ui.GOLD)
		var red := foe or sly; var name_ := "蔣" if sly else Tx.t("who_" + w).left(1) # under false colours it is Jiang Qi's flag they carry
		var up := PackedVector2Array(); var low_ := PackedVector2Array(); var t := Time.get_ticks_msec() * 0.004 + foot.x * 0.01
		for i in 7: var u := i / 6.0; var y := sin(t - u * 3.5) * 4.0 * k * u; up.append(b + Vector2(u * wide, 6.0 * k + y)); low_.append(b + Vector2(u * wide, 6.0 * k + high + y - 5.0 * k * u))
		low_.reverse(); var cloth := up + low_; draw_colored_polygon(cloth, Color(0.46, 0.085, 0.06) if red else Color(0.09, 0.20, 0.42)); cloth.append(cloth[0]); draw_polyline(cloth, Ui.GOLD, 2.5 * k, true); Ui.text(self, Ui.serif, name_, b + Vector2(wide * 0.5, 6.0 * k + high * 0.48 + sin(t - 1.75) * 2.0 * k), int(38 * k), Color("fff0c8"), 6)
	func _pic(w: String, b: Rect2, red: bool) -> void:
		var a := Ui.art("card_" + w); if a: draw_texture_rect(a, b, false)
		else: draw_rect(b, Color(0.20, 0.07, 0.055) if red else Color(0.07, 0.12, 0.20)); Ui.text(self, Ui.serif, Tx.t("who_" + w).left(1), b.get_center(), int(b.size.x * 0.66), Ui.GOLD, 8)
	func card(w: String, b: Rect2, red: bool) -> void: draw_rect(b.grow(5.0 * h.k), Color(0.05, 0.035, 0.02)); _pic(w, b, red); draw_rect(b.grow(1.0), Color("c8583c") if red else Ui.GOLD, false, 4.0 * h.k)
	func _fight() -> void:
		var s := h.s; var k := h.k; var D: Dictionary = s.duel; var b := book(); Ui.frame(self, "fr_panel", b); var r := 78.0 * k; var mid := b.position.x + b.size.x * 0.5; var y := b.position.y
		for q in 2:
			var w: String = D.m if q == 0 else D.h; var g := -1.0 if q == 0 else 1.0; var edge_ := b.position.x + 20.0 * k if q == 0 else b.end.x - 20.0 * k; var c := Vector2(edge_ - g * r, y + 118.0 * k); card(w, Rect2(c - Vector2(r, 104.0 * k), Vector2(r * 2.0, 208.0 * k)), q == 1)
			var wide := mid - b.position.x - r * 2.0 - 110.0 * k; var x := c.x + r + 14.0 * k if q == 0 else c.x - r - 14.0 * k - wide; draw_string(Ui.serif, Vector2(x, y + 64.0 * k), Tx.t("who_" + w), HORIZONTAL_ALIGNMENT_LEFT if q == 0 else HORIZONTAL_ALIGNMENT_RIGHT, wide, int(44 * k), Ui.PAPER); var bar := Rect2(x, y + 82.0 * k, wide, 24.0 * k); draw_rect(bar.grow(4.0), Color(0, 0, 0, 0.6)); var f := s.part(w); draw_rect(Rect2(x if q == 0 else x + wide * (1.0 - f), bar.position.y, wide * f, bar.size.y), Color("5d9fe0") if q == 0 else Color("d2533c"))
			if q == 0: for j in D.help.size(): face(Vector2(x + (30.0 + j * 62.0) * k, y + 138.0 * k), 26.0 * k, D.help[j], false)
		Ui.text(self, Ui.serif, Tx.t("du_n", maxi(1, int(D.n) * 5)), Vector2(mid, y + 40.0 * k), int(32 * k), Ui.GOLD, 6); var t: int = D.t; var line := Vector2(mid, y + 176.0 * k)
		if h.hit_t > 0.0: Ui.text(self, Ui.serif, Tx.t("du_k%d" % h.hit) if not D.get("slow", false) or h.hit == 1 else Tx.t("du_slow"), line, int(50 * k), [Ui.PAPER, Color("ffe08a"), Color("ff9a80")][h.hit], 8)
		elif t >= 0 and t < Saga.CHOOSE:
			Ui.text(self, Ui.serif, Tx.t("du_t%d" % int(D.tell), Tx.t("who_" + D.h)), line, int(42 * k), Ui.PAPER, 6); var wide := b.size.x * 0.5; draw_rect(Rect2(mid - wide * 0.5, line.y + 32.0 * k, wide, 8.0 * k), Color(0, 0, 0, 0.6)); draw_rect(Rect2(mid - wide * 0.5, line.y + 32.0 * k, wide * (1.0 - t / float(Saga.CHOOSE)), 8.0 * k), Ui.GOLD)
		if int(D.pick) >= 0 and t < Saga.CHOOSE + Saga.LAND: Ui.text(self, Ui.serif, Tx.t("du_%d" % int(D.pick)), Vector2(mid, y + 100.0 * k), int(54 * k), Ui.GOLD, 8)
		Ui.text(self, Ui.sans, Tx.t("du_rule"), Vector2(mid, b.end.y - 30.0 * k), int(30 * k), Ui.MUTED, 4)
