class_name CampHud extends Control
## What a free camp shows over the land (PG-REQ-360): the store, the small map, what is chosen and everything it can do.
const PICS := {"hands": "card_peasant", "cart": "spoil_grain", "spear": "card_light", "shield": "card_guard", "bow": "card_archer", "horse": "card_cavalry", "engine": "card_catapult", "ironwall": "card_guard", "wolfrider": "card_cavalry", "repeater": "card_archer", "oiler": "el_fire", "store": "hall_market", "shop": "hall_foundry", "barracks": "hall_drill", "war": "g_blade", "folk": "spoil_grain", "own": "g_flag"}
static func pic_of(u: String) -> String: return PICS.get(u, "off_" + u.substr(2)) ## a captain has his own face
var w: CampWar; var r: Camp; var k := 1.0; var turned := false; var top := 30.0; var low := 26.0; var edge := Vector2.ZERO; var end := 0.0; var btn: Ui.Btn; var quick: Ui.Btn; var line: Label; var line_t := 0.0; var keys: Array = []; var shown := ""; var building := false; var drilling := false; var rising := false; var tick := 0.0; var small: Small; var pings: Array = []; var arms: Dictionary = {}; var hint := ""; var purse: Array[Button] = []; var away: Act ## lets go of what is chosen
func _init(a: CampWar) -> void:
	w = a; r = a.r; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; btn = Ui.Btn.new("", a.pause, "pause", Vector2(112, 112)); quick = Ui.Btn.new("×1", a.faster, "small", Vector2(112, 84), 44); add_child(Over.new(self)); small = Small.new(self); add_child(small); add_child(btn); add_child(quick); line = Ui.label("", 50, Ui.PAPER, true); add_child(line); resized.connect(_lay)
	for i in 3:
		var q := Button.new(); q.flat = true; q.focus_mode = Control.FOCUS_NONE; q.pressed.connect(a.assign.bind(i)); for st: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]: q.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		purse.append(q); add_child(q)
func _ready() -> void: _lay()
func _lay() -> void:
	var s := Platform.safe(); turned = BattleEnv.turned(size); k = 1.75 if turned else clampf(size.x / 1206.0, 1.0, 1.42); top = 30.0 + s.x * size.y; low = 26.0 + s.y * size.y * 0.7; edge = Platform.sides() * size.x; btn.scale = Vector2.ONE * k; quick.scale = btn.scale
	btn.position = Vector2(size.x - 24.0 - edge.y - 112.0 * k, top); quick.position = btn.position + (Vector2(0, 124.0 * k) if not turned else Vector2(-126.0 * k, 0)); var nook := Platform.nook()
	if nook.x > 0.0:
		top = nook.y * size.y; end = nook.x * size.x
		if turned: btn.position = Vector2(end - 112.0 * k, top); quick.position = btn.position - Vector2(126.0 * k, 0); end = quick.position.x - 14.0
	elif Platform.hung(size) > 0.0: btn.position = Vector2(size.x - 24.0 - 112.0 * k, top); quick.position = btn.position - Vector2(126.0 * k, 0); end = quick.position.x - 14.0 # both over the clock
	else: end = (quick if turned else btn).position.x - 14.0
	for i in 3: var wide := minf(end - 24.0 - edge.x, 1010.0 * k); purse[i].position = Vector2(24.0 + edge.x + wide / 5.2 * i, top); purse[i].size = Vector2(wide / 5.2, 112.0 * k)
	shown = ""; small.size = Vector2(1.0, float(r.map.deep) / r.map.size) * (330.0 if not turned else 430.0) * k; small.position = Vector2(24.0 + edge.x, top + 130.0 * k) if not turned else Vector2(24.0 + edge.x, size.y - low - small.size.y); queue_redraw()
func cols() -> int: return 6 if keys.size() > 10 else 5
func cell() -> Vector2: return Vector2(190, 202) * k if turned else Vector2((size.x - 48.0 - (cols() - 1) * 12.0) / cols(), minf(232.0 * k, (size.x - 48.0) / 5.0 * 1.05))
func rows() -> int: return ceili(keys.size() / float(cols()))
func shade() -> float: ## how much of the height the keys take from the picture
	return 0.05 if turned else 0.0 if size.y <= 0.0 else clampf((rows() * (cell().y + 12.0) + low) / size.y, 0.0, 0.3)
func panel() -> Rect2: ## the room of the keys
	var c := cell(); var n := maxi(1, rows()); if turned: var wide := cols() * (c.x + 10.0); return Rect2(size.x - wide - 14.0 - edge.y, size.y - low - n * (c.y + 10.0), wide, n * (c.y + 10.0))
	return Rect2(24, size.y - low - n * (c.y + 12.0), size.x - 48.0, n * (c.y + 12.0))
func who(p: int) -> String: return Tx.t("fc_" + String(r.players[p].faction))
func say(s: String, secs: float, bad := false) -> void: line.text = s; line_t = secs; line.add_theme_font_size_override("font_size", int(48 * minf(k, 1.5))); line.add_theme_color_override("font_color", Color("ffb09a") if bad else Ui.PAPER)
func ping(p: Vector2) -> void: pings.append([p, 3.0])
func _process(dt: float) -> void:
	line_t -= dt; line.visible = line_t > 0.0; line.modulate.a = clampf(line_t * 3.0, 0.0, 1.0); line.size = Vector2(size.x - 80.0, 70.0 * k); line.position = Vector2(40.0, panel().position.y - 190.0 * k if not turned else top + 140.0 * k); quick.t = "×%d" % w.speed; if quick.get_meta("s", 0) != w.speed: quick.set_meta("s", w.speed); quick.queue_redraw()
	for g: Array in pings: g[1] -= dt
	pings = pings.filter(func(g: Array) -> bool: return g[1] > 0.0); tick -= dt; if tick <= 0.0: tick = 0.12; _keys(); hint = _hint(); queue_redraw(); small.queue_redraw(); _arms(); for q in keys: q.fresh()
func _meant(u: String) -> bool: return w.sel.any(func(id: int) -> bool: return r.squads[id].u == u)
func _arms() -> void: ## every arm we have or are training stands beside the small map: touched, all of it is chosen
	var n := {}; var due := {}; var part := {}; for id: int in r.squads_of(0): var u: String = r.squads[id].u; n[u] = int(n.get(u, 0)) + 1
	for h: Dictionary in r.halls_of(0):
		for i in h.line.size(): var e: Dictionary = h.line[i]; if e.has("u") and e.u != "hands": due[e.u] = int(due.get(e.u, 0)) + 1; if i == 0: part[e.u] = maxf(part.get(e.u, 0.0), 1.0 - float(e.t) * (1.0 + r.gift(0, "drill")) / float(r.C.units[e.u].secs))
	var i := 0; var c := Vector2(176, 150) * k if turned else Vector2(132, 104) * k; var x0 := small.position.x + small.size.x + 20.0; var y0 := small.position.y + small.size.y + 20.0
	var fit := maxi(2, int((panel().position.x - x0 + 8.0) / (c.x + 8.0))) if turned else maxi(2, int((panel().position.y - 200.0 * k - y0) / (c.y + 8.0))) # what does not go beside the others stands in a second row, never under the keys
	for u: String in r.C.units:
		if not n.has(u) and not due.has(u):
			if arms.has(u): arms[u].queue_free(); arms.erase(u)
			continue
		if not arms.has(u): arms[u] = Arm.new(self, u); add_child(arms[u])
		var a: Arm = arms[u]; a.size = c; a.position = Vector2(x0 + (i % fit) * (c.x + 8.0), size.y - low - c.y - (i / fit) * (c.y + 8.0)) if turned else Vector2(small.position.x + (i / fit) * (c.x + 8.0), y0 + (i % fit) * (c.y + 8.0)); i += 1
		a.n = n.get(u, 0); a.due = due.get(u, 0); a.part = part.get(u, 0.0); a.on = _meant(u); a.queue_redraw()
# ---------------------------------------------------------------- the keys at the foot
func _keys() -> void:
	var l: Array = []; var now := ""; var me: Dictionary = r.players[0]; var hands: bool = not w.sel.is_empty() and r.squads[w.sel[0]].u == "hands"
	if w.sel.is_empty() and w.laying == "": building = false
	if w.laying != "" or not w.sel.is_empty() or not w.pick.is_empty(): drilling = false
	if w.laying != "" or not w.sel.is_empty() or w.pick.is_empty() or w.pick.k != "keep" or me.up > 0.0: rising = false
	if w.laying != "": now = "lay" + w.laying; l = [["lay_ok", "ok", "", []], ["lay_no", "no", "", []]]
	elif rising: now = "rising%d" % me.age; l = range(2).map(func(q: int) -> Array: return ["m_%d" % q, "hall_pride_%s_%s" % [me.faction, r.marks(0)[q].look], "fm_" + r.marks(0)[q].id, []])
	elif hands or building: now = "hands%d" % me.age; for b: String in r.builds(): l.append(["b_" + b, pic(b), "fb_" + w.name_of(b, 0), r.price(0, r.C.buildings[b].cost, b) if b != "wall" else []])
	elif not w.sel.is_empty(): now = "men"; l = [["halt", "way_wall", "fc_halt", []], ["home", "g_boots", "fc_home", []]] if r.gift(0, "torch") <= 0.0 else [["burn", "way_fire", "fc_burn", []], ["halt", "way_wall", "fc_halt", []], ["home", "g_boots", "fc_home", []]]
	elif not w.pick.is_empty():
		var h: Dictionary = w.pick; now = "%s%s%d%d" % [h.k, h.id, me.age, me.tech.size()]
		for u: String in r.C.units: if r.C.units[u].at == h.k and r.offers(0, u): l.append(["u_" + u, pic_of(u), "fu_" + u, r.price(0, r.C.units[u].cost, h.k)])
		now += str(l.size())
		if h.k == "keep" and me.age < 4 and not r.tented: l.append(["rise", "card_general", "fc_rise", r.price(0, r.C.ages[me.age].cost)])
		if h.k == "keep" and not r.lost_marks(0).is_empty(): var m: Array = r.lost_marks(0)[-1]; now += "l" + String(m[0]); l.append(["mend", "hall_pride_%s_%s" % [me.faction, m[1]], "fm_" + String(m[0]), r.price(0, r.C.buildings.pride.cost, "pride")])
		if r.may_pack(0, h): now += "p"; l.append(["pack", "way_swift", "fc_pack", []])
		if h.k in Camp.WALLS: l.append(["pull", "no", "fc_pull", []])
		if h.k == "college": for road: String in ["war", "folk", "own"]: var T := r.tech(0, road); if not T.is_empty(): l.append(["t_" + road, PICS[road], "ft_" + T.id, T.cost])
	elif drilling:
		now = "drill%d" % me.age; for u: String in r.C.units: if u != "hands" and r.offers(0, u) and not hall_for(u).is_empty(): now += u; l.append(["u_" + u, pic_of(u), "fu_" + u, r.price(0, r.C.units[u].cost, r.C.units[u].at)])
	else: now = "all"; l = [["idle", "card_peasant", "fc_idle", []], ["army", "way_swift", "fc_army", []], ["build", "ic_camp", "fc_build", []], ["train", "g_blade", "fc_train", []], ["keep", pic("keep"), "fb_" + w.name_of("keep", 0), []]]
	now = _more(l, now); if now == shown: return
	shown = now; for q in keys: q.queue_free()
	if away: away.queue_free(); away = null
	keys.clear(); for o: Array in l: var q := Act.new(self, o[0], o[1], o[2], o[3]); keys.append(q); add_child(q)
	var c := cell(); var p := panel(); var many := keys.size(); for i in many: var row := i / cols(); var n := mini(cols(), many - row * cols()); var x := (p.position.x + (p.size.x - n * (c.x + 12.0) + 12.0) * 0.5 if not turned else p.position.x + (cols() - n) * (c.x + 10.0)) + (i % cols()) * (c.x + (12.0 if not turned else 10.0)); keys[i].position = Vector2(x, p.position.y + row * (c.y + (12.0 if not turned else 10.0))); keys[i].size = c
	if rising: # two broad cards, each with what it brings
		for i in many: if turned: keys[i].size = Vector2((p.size.x - 20.0) * 0.5, c.y * 1.12); keys[i].position = Vector2(p.position.x + i * (keys[i].size.x + 10.0), size.y - low - keys[i].size.y)
		if not turned: for i in many: keys[i].size = Vector2((size.x - 60.0) * 0.5, c.y * 1.15); keys[i].position = Vector2(24.0 + i * (keys[i].size.x + 12.0), size.y - low - keys[i].size.y)
	if w.laying == "" and (drilling or not (w.sel.is_empty() and w.pick.is_empty())): away = Act.new(self, "none", "no", "", []); add_child(away); away.size = Vector2(118, 104) * k; away.position = Vector2(size.x - 24.0 - edge.y - away.size.x, p.position.y - away.size.y - (92.0 if not turned else 10.0) * k)
func _more(_l: Array, now: String) -> String: return now ## the campaign has keys of its own
func pic(b: String) -> String: return PICS.get(b, "hall_%s_%s" % [b, r.C.factions[r.players[0].faction].get("look", r.players[0].faction)] if b in ["house", "keep", "castle"] else "hall_" + b)
func hall_for(u: String) -> Dictionary: ## where it can be trained soonest: the hall that is chosen, else the one with the shortest line
	if not w.pick.is_empty(): return w.pick
	var best := {}; for h: Dictionary in r.halls_of(0, r.C.units[u].at): if h.built >= 1.0 and (best.is_empty() or h.line.size() < best.line.size()): best = h
	return best
func can(id: String) -> bool:
	if id.begins_with("b_"): var b := id.substr(2); return int(r.C.buildings[b].age) <= r.players[0].age and r.can_pay(0, r.price(0, r.C.buildings[b].cost, b))
	if id.begins_with("u_"): var at_ := hall_for(id.substr(2)); return not at_.is_empty() and r.why_not(0, at_, id.substr(2)) == ""
	if id.begins_with("t_"): var T := r.tech(0, id.substr(2)); return not T.is_empty() and T.age <= r.players[0].age and r.can_pay(0, T.cost) and not w.pick.line.any(func(e: Dictionary) -> bool: return e.get("tech", "") == T.id)
	if id == "rise" or id.begins_with("m_"): return r.can_rise(0)
	if id == "mend": return r.can_pay(0, r.price(0, r.C.buildings.pride.cost, "pride"))
	if id == "idle": return not w.idle().is_empty()
	if id == "burn": return w.sel.any(func(q: int) -> bool: return not r.squads[q].dead and r.tinder(r.centre(r.squads[q]), float(r.C.grass.reach)) != Vector2.INF)
	if id == "army": return not r.squads_of(0).is_empty()
	if id == "lay_ok": return w.lay_ok()
	return true
func brings(m: Dictionary) -> Array: ## in words, one line for each thing
	var l := []; for g: String in m.gift: l.append(Tx.t("fg_" + g, roundi(float(m.gift[g]) * (100.0 if g != "loot" else 50.0))))
	if m.has("men"): l.append(Tx.t("fg_men", [Tx.t("fu_" + String(m.men[0])), int(m.men[1])]))
	if m.has("stock"): l.append(Tx.t("fg_gold", int(m.stock[2])))
	return l
func act(id: String) -> void:
	var ok := true; var me: Dictionary = r.players[0]
	if id.begins_with("b_"):
		var b := id.substr(2); if can(id): w.lay(b); w.app.sfx.play("pick")
		else: w.app.sfx.play("deny"); say(Tx.t("fc_need_age", Tx.t("fc_age%d" % int(r.C.buildings[b].age))) if int(r.C.buildings[b].age) > me.age else Tx.t("fc_no_stock"), 1.8, true)
		return
	if id.begins_with("u_"):
		var u := id.substr(2); var at_ := hall_for(u); var no := r.why_not(0, at_, u) if not at_.is_empty() else "place"; if no == "": r.train(0, at_, u); w.app.sfx.play("card"); say(Tx.t("fu_" + u) + "：" + Tx.t("fu_%s_d" % u), 2.4)
		else: w.app.sfx.play("deny"); say(Tx.t("fc_need_age", Tx.t("fc_age%d" % int(r.C.units[u].age))) if no == "age" else Tx.t("fc_full") if no == "room" and r.cap(0) >= mini(int(r.C.pop.most), int(r.C.pop.all) / r.players.size()) else Tx.t("fc_no_" + no), 2.0, true)
		return
	if id.begins_with("t_"):
		var T := r.tech(0, id.substr(2)); if r.learn(0, w.pick, id.substr(2)): w.app.sfx.play("merge"); say(Tx.t("ft_" + T.id) + "：" + Tx.t("ft_%s_d" % T.id), 3.0)
		else: w.app.sfx.play("deny"); say(Tx.t("ft_" + T.id) + "：" + Tx.t("ft_%s_d" % T.id) if can(id) or T.age <= me.age else Tx.t("fc_need_age", Tx.t("fc_age%d" % T.age)), 2.4, true)
		return
	match id:
		"m_0", "m_1": ok = r.rise(0, int(id.right(1))); rising = false; if not ok: say(Tx.t("fc_rising" if me.up > 0.0 else "fc_no_stock"), 1.8, true)
		"rise": ok = r.can_rise(0); rising = ok; if not ok: say(Tx.t("fc_rising" if me.up > 0.0 else "fc_no_stock"), 1.8, true)
		"idle":
			var l: Array = w.idle(); ok = not l.is_empty(); if ok: w.choose([l[0]]); w.go(r.centre(r.squads[l[0]]))
		"army":
			var l := r.squads_of(0); ok = not l.is_empty(); if ok: w.choose(l); w.go(r.centre(r.squads[l[0]]))
		"train":
			drilling = ["barracks", "range", "stable", "shop", "castle"].any(func(b: String) -> bool: return r.halls_of(0, b).any(func(h: Dictionary) -> bool: return h.built >= 1.0)); ok = drilling; if not ok: say(Tx.t("fc_h_barracks"), 2.0, true)
		"build":
			var l: Array = w.idle(); if l.is_empty(): l = r.squads_of(0, false)
			ok = not l.is_empty(); if ok: w.choose([l[0]])
		"keep": for h: Dictionary in r.halls_of(0, "keep"): w.sel = []; w.pick = h; w.go(Vector2(h.x, h.d)); break
		"mend":
			var at_ := Vector2(w.pick.x, w.pick.d); var who_: Array = w.idle(); if who_.is_empty(): who_ = r.squads_of(0, false); who_.sort_custom(func(a: int, b: int) -> bool: return r.centre(r.squads[a]).distance_to(at_) < r.centre(r.squads[b]).distance_to(at_))
			var h := r.restore(0, who_.slice(0, 2)); ok = not h.is_empty(); if ok: w.pick = {}; w.go(Vector2(h.x, h.d)); say(Tx.t("fc_mend", w.called(h)), 2.4)
			else: say(Tx.t("fc_no_stock" if not can(id) else "fc_no_place"), 1.8, true)
		"burn": ok = w.sel.any(func(q: int) -> bool: return r.torch_grass(q))
		"halt": for q: int in w.sel: if not r.squads[q].get("on", false): r.send(q, r.centre(r.squads[q]))
		"home": for q: int in w.sel: r.order(q, r.map.near_open(r.map.starts[0] + (r.map.mid - r.map.starts[0]).normalized() * 3.5))
		"none":
			if rising: rising = false
			else: w.drop()
		"lay_ok": w.lay_here(); return
		"pack": var h: Dictionary = w.pick; w.lay(h.k); w.moving = h
		"pull": r._fell(w.pick, -1); w.pick = {}
		"lay_no": w.lay("")
	w.app.sfx.play("tap" if ok else "deny")
func _hint() -> String: ## the next good thing to do, as long as there is an obvious one
	if w.at != CampWar.At.PLAY: return ""
	if not w.moving.is_empty(): return Tx.t("fc_h_pack")
	if w.laying != "": return Tx.t("fc_h_lay") if w.laying != "wall" else Tx.t("fc_h_wall", int(r.line_price(0, w.run)[1]))
	if rising: return Tx.t("fc_h_mark")
	if w.pick.has("mark"): return Tx.t("fc_h_pride", [w.called(w.pick), "、".join(brings({"gift": r.mark_of(0, w.pick.mark).gift}))]) if not r.mark_of(0, w.pick.mark).gift.is_empty() else w.called(w.pick)
	if not w.pick.is_empty(): return Tx.t("fb_%s_d" % w.pick.k)
	if not w.sel.is_empty(): return Tx.t("fc_h_hands" if r.squads[w.sel[0]].u == "hands" else "fc_h_men" if int(r.clock() / 6.0) % 2 == 0 else "fc_h_post" if not r.posts.is_empty() and int(r.clock() / 6.0) % 4 == 1 else "fc_h_reign" if r.setup.get("reign", false) and int(r.clock() / 6.0) % 8 == 3 else "fc_h_reed")
	if drilling: return Tx.t("fc_h_train")
	var me: Dictionary = r.players[0]; if r.heads(0) + 3 > r.cap(0) and r.cap(0) < int(r.C.pop.most) and not r.halls_of(0, "house").any(func(h: Dictionary) -> bool: return h.built < 1.0): return Tx.t("fc_h_house")
	if not w.idle().is_empty(): return Tx.t("fc_h_idle")
	if r.squads_of(0, false).size() < 6: return Tx.t("fc_h_more")
	if r.halls_of(0, "barracks").is_empty(): return Tx.t("fc_h_barracks")
	if r.squads_of(0).size() < 3: return Tx.t("fc_h_drill")
	if me.age == 1 and me.up <= 0.0 and r.squads_of(0, false).size() >= 8: return Tx.t("fc_h_rise")
	if r.halls_of(0, "college").is_empty(): return Tx.t("fc_h_college")
	return ""
func _store(x: float, wide: float) -> void: ## what there is, and how many live here
	var me: Dictionary = r.players[0]; var part := wide / 5.2
	for i in 3: var c := Vector2(x + part * i + 14.0 * k, top + 56.0 * k); draw_texture_rect(Ui.art(["res_food", "res_wood", "res_gold"][i]), Rect2(c - Vector2(0, 38.0 * k), Vector2(76, 76) * k), false); _num(str(int(me.stock[i])), c + Vector2(80.0 * k, 6.0 * k), 42, Ui.PAPER); _num(Tx.t("fc_squads", w.workers(i)), c + Vector2(82.0 * k, 42.0 * k), 26, Ui.GOLD if w.workers(i) > 0 else Ui.MUTED)
	var full := r.heads(0) + 3 > r.cap(0); var c3 := Vector2(x + part * 3 + 10.0 * k, top + 56.0 * k); draw_texture_rect(Ui.art("card_peasant"), Rect2(c3 - Vector2(4.0 * k, 36.0 * k), Vector2(70, 70) * k), false); _num("%d/%d" % [r.heads(0), r.cap(0)], c3 + Vector2(66.0 * k, 16.0 * k), 42, Color("ffb09a") if full else Ui.PAPER)
	Ui.text(self, Ui.serif, Tx.t("fc_age%d" % me.age), Vector2(x + wide - part * 0.48, top + (42.0 if me.up > 0.0 else 56.0) * k), int(44 * k), Ui.GOLD, 6)
	if me.up > 0.0: var b := Rect2(x + wide - part * 0.88, top + 72.0 * k, part * 0.8, 16.0 * k); draw_rect(b, Color(0, 0, 0, 0.6)); draw_rect(Rect2(b.position, Vector2(b.size.x * (1.0 - float(me.up) / float(r.C.ages[me.age].secs)), b.size.y)), Ui.GOLD)
func _draw() -> void:
	var me: Dictionary = r.players[0]; var x := 24.0 + edge.x; var wide := minf(end - x, 1010.0 * k); Ui.frame(self, "fr_panel", Rect2(x, top, wide, 112.0 * k));
	_store(x, wide)
	if r.reign_by >= 0 and not (r is Saga and not (r as Saga).duel.is_empty()): # the time that is left to those who hold every place
		var we := r.ally(r.reign_by, 0); var s_ := Tx.t("fc_reign", [Tx.t("fc_side_us") if we else who(r.reign_by), Tx.clock(ceili(float(r.C.posts.reign) - r.reign_t))]); var z := int(44 * minf(k, 1.5)); var wd := Ui.serif.get_string_size(s_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 70.0 * k; var y0 := panel().position.y - 276.0 * k if not turned else top + 216.0 * k; var b0 := Rect2(size.x * 0.5 - wd * 0.5, y0, wd, 76.0 * k)
		draw_rect(b0, Color(0.05, 0.12, 0.24, 0.86) if we else Color(0.34, 0.06, 0.05, 0.86)); draw_rect(Rect2(b0.position + Vector2(0, b0.size.y - 7.0 * k), Vector2(b0.size.x * r.reign_t / float(r.C.posts.reign), 7.0 * k)), Color(Ink[r.reign_by])); Ui.text(self, Ui.serif, s_, b0.get_center() - Vector2(0, 3.0 * k), z, Color("f7dc94") if we else Color("ffd0c0"), 6)
	if hint != "" and line_t <= 0.0: # what may be done next, just above the keys
		var fs := int(36 * minf(k, 1.5)); var l := Ui.sans.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 60.0 * k; var m := size.x * 0.5; var y := panel().position.y - 84.0 * k if not turned else top + 140.0 * k; l = minf(l, size.x - 30.0); draw_style_box(_soft(), Rect2(m - l * 0.5, y, l, 62.0 * k)); Ui.text(self, Ui.sans, hint, Vector2(m, y + 31.0 * k), fs, Ui.PAPER)
	if r.players.size() > 2: # who is still standing
		var at_ := Vector2(size.x - 24.0 - edge.y - 30.0 * k, maxf(btn.position.y + 150.0 * k, quick.position.y + 124.0 * k)); if Platform.hung(size) > 0.0: at_ = Vector2(size.x - 54.0 * k, Platform.hung(size) + 30.0 * k)
		for p in r.players.size():
			var P: Dictionary = r.players[p]; var c := Color(Ink[p]) if not P.out else Color(0.3, 0.3, 0.33); Ui.diamond(self, at_, 24.0 * k, Color(0, 0, 0, 0.65)); Ui.diamond(self, at_, 17.0 * k, c)
			var t := Tx.t("fc_me") if p == 0 else Tx.t("fc_friend") if r.ally(p, 0) else ""; if t != "": draw_string_outline(Ui.sans, at_ + Vector2(-64.0, 11.0) * k, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * k), int(8 * k), Color(0, 0, 0, 0.7)); draw_string(Ui.sans, at_ + Vector2(-64.0, 11.0) * k, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * k), Ui.PAPER if not P.out else Ui.MUTED)
			at_.y += 54.0 * k
	_about()
func _about() -> void: ## who or what is chosen, and the line of those in training
	if w.laying != "": return
	var y := panel().position.y - 190.0 * k if not turned else small.position.y - 112.0 * k; var x := 24.0 + edge.x
	if not w.pick.is_empty() and not w.pick.line.is_empty():
		for i in w.pick.line.size():
			var e: Dictionary = w.pick.line[i]; var q := Rect2(x + i * 100.0 * k, y, 92.0 * k, 92.0 * k); Ui.frame(self, "fr_small", q, Color.WHITE, 24.0); var a := Ui.art(pic_of(e.u) if e.has("u") else "g_cup"); if a: draw_texture_rect(a, q.grow(-10.0 * k), false)
			if i == 0: var full: float = float(r.C.units[e.u].secs) / (1.0 + r.gift(0, "drill")) if e.has("u") else float(r.C.tech.secs[int(String(e.tech).right(1)) - 1]); draw_rect(Rect2(q.position + Vector2(8, q.size.y - 16.0 * k), Vector2((q.size.x - 16.0) * clampf(1.0 - float(e.t) / full, 0.0, 1.0), 9.0 * k)), Ui.GOLD)
	elif not w.sel.is_empty() and r.squads[w.sel[0]].u == "hands":
		var cnt := {}; for id: int in w.sel: cnt[r.squads[id].u] = int(cnt.get(r.squads[id].u, 0)) + 1
		var i := 0; for u: String in cnt: var q := Rect2(x + i * 128.0 * k, y, 118.0 * k, 92.0 * k); Ui.frame(self, "fr_small", q, Color.WHITE, 24.0); draw_texture_rect(Ui.art(pic_of(u)), Rect2(q.position + Vector2(4, 8) * k, Vector2(76, 76) * k), false); _num("×%d" % cnt[u], q.position + Vector2(68, 62) * k, 34, Ui.PAPER); i += 1
func _num(s: String, p: Vector2, fs: int, c: Color) -> void: draw_string_outline(Ui.sans, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * k), int(8 * k), Color(0, 0, 0, 0.65)); draw_string(Ui.sans, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * k), c)
static var soft_: StyleBoxFlat
static func _soft() -> StyleBoxFlat:
	if soft_ == null: soft_ = StyleBoxFlat.new(); soft_.bg_color = Color(0.04, 0.06, 0.09, 0.66); soft_.set_corner_radius_all(26)
	return soft_
class Act extends BaseButton: ## one thing that can be done: its picture, its name, its price
	var h: CampHud; var id: String; var pic: String; var t: String; var cost: Array; var ok := true; var more := ""
	func _init(a: CampHud, i: String, p: String, t_: String, c: Array) -> void: h = a; id = i; pic = p; t = t_; cost = c; focus_mode = Control.FOCUS_NONE; pressed.connect(func() -> void: h.act(id)); button_down.connect(queue_redraw); button_up.connect(queue_redraw); ok = h.can(id)
	func fresh() -> void: var o := h.can(id); var m := str(h.w.idle().size()) if id == "idle" else str(h.r.squads_of(0).size()) if id == "army" else ""; if o != ok or m != more: ok = o; more = m; queue_redraw()
	func _draw() -> void:
		var k := size.x / 222.0; var o := Vector2(0, 5 if is_pressed() else 0); var tone := Color(0.46, 0.47, 0.52) if not ok else Color(0.74, 0.74, 0.74) if is_pressed() else Color.WHITE; Ui.frame(self, "fr_gold" if id in ["lay_ok", "rise"] and ok else "fr_small", Rect2(o, size), tone, 34.0)
		if id.begins_with("m_"):
			k = size.y / 226.0; var b: Array = h.brings(h.r.marks(0)[int(id.right(1))]); var s := size.y * 0.74; var cx := (size.x + s) * 0.5; var a := Ui.art(pic); if a: draw_texture_rect(a, Rect2(o + Vector2(8.0, size.y * 0.13), Vector2(s, s)), false, tone)
			Ui.text(self, Ui.serif, Tx.t(t), o + Vector2(cx, size.y * 0.25), int(50 * k), Ui.GOLD if ok else Ui.MUTED, 6)
			for i in b.size():
				var f := int(36 * k); while f > 18 and Ui.sans.get_string_size(b[i], HORIZONTAL_ALIGNMENT_LEFT, -1, f).x > size.x - s - 26.0: f -= 2
				Ui.text(self, Ui.sans, b[i], o + Vector2(cx, size.y * (0.64 if b.size() == 1 else 0.54 + i * 0.24)), f, Ui.PAPER if ok else Ui.MUTED, 5)
			return
		if pic == "ok" or pic == "no":
			var c := o + size * Vector2(0.5, 0.42 if id != "none" else 0.5); var s := size.y * 0.2; if id == "none": k *= 1.3
			var l := PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.25, s * 0.75), c + Vector2(s * 1.1, -s * 0.8)]); if pic == "ok": draw_polyline(l, Color("23420f") if ok else Ui.MUTED, 18.0 * k, true)
			else: for q: float in [-1.0, 1.0]: draw_line(c + Vector2(-s, -s * q) * 0.8, c + Vector2(s, s * q) * 0.8, Color("ffb09a"), 15.0 * k, true)
			if t == "" and id == "none": return
			Ui.text(self, Ui.sans, Tx.t({"lay_ok": "fc_here", "lay_no": "fc_cancel"}.get(id, t)), o + size * Vector2(0.5, 0.84), int(34 * k), Color("2a1608") if id == "lay_ok" and ok else Ui.PAPER, 0); return
		var has := cost.any(func(v: float) -> bool: return v > 0.0); var s := size.y * (0.56 if has else 0.66); var a := Ui.art(pic); if a: draw_texture_rect(a, Rect2(o + Vector2((size.x - s) * 0.5, size.y * 0.04), Vector2(s, s)), false, tone)
		var fs := int((36 if h.turned else 30) * k); var name_ := Tx.t(t); while fs > 16 and Ui.sans.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 12.0: fs -= 2
		Ui.text(self, Ui.sans, name_, o + Vector2(size.x * 0.5, size.y * (0.68 if has else 0.83)), fs, Ui.PAPER if ok else Ui.MUTED, 6); if more != "": Ui.text(self, Ui.sans, more, o + Vector2(size.x * 0.83, size.y * 0.16), int(36 * k), Ui.GOLD, 8)
		if has:
			var l := []; for i in 3: if cost[i] > 0.0: l.append(i)
			var part := size.x / l.size(); var f2 := int((28 if l.size() < 3 else 23) * k); for q in l.size(): var i: int = l[q]; var c := o + Vector2(part * q + part * 0.5, size.y * 0.87); var d := 34.0 * k; draw_texture_rect(Ui.art(["res_food", "res_wood", "res_gold"][i]), Rect2(c + Vector2(-d - 6.0 * k, -d * 0.5), Vector2(d, d)), false, tone); Ui.text(self, Ui.sans, str(int(cost[i])), c + Vector2(20.0 * k, 0), f2, Color("ffb09a") if h.r.players[0].stock[i] < cost[i] else Ui.PAPER, 6)
class Arm extends BaseButton: ## one arm of our army: how many squads, how many are coming
	var h: CampHud; var u: String; var n := 0; var due := 0; var part := 0.0; var on := false
	func _init(a: CampHud, arm: String) -> void: h = a; u = arm; focus_mode = Control.FOCUS_NONE; pressed.connect(_go)
	func _go() -> void:
		var l: Array = h.r.squads_of(0).filter(func(id: int) -> bool: return h.r.squads[id].u == u); if l.is_empty(): return
		var again: bool = h.w.sel == l; h.w.choose(l); if again: h.w.go(h.r.centre(h.r.squads[l[0]]))
	func _draw() -> void:
		var k := size.y / 104.0; Ui.frame(self, "fr_gold" if on else "fr_small", Rect2(Vector2.ZERO, size), Color.WHITE if n > 0 else Color(0.6, 0.6, 0.65), 24.0); draw_texture_rect(Ui.art(h.pic_of(u)), Rect2(Vector2(2, 8) * k, Vector2(80, 80) * k), false)
		Ui.text(self, Ui.sans, str(n), Vector2(size.x - 30.0 * k, 36.0 * k), int(40 * k), Ui.PAPER, 8); if due > 0: Ui.text(self, Ui.sans, "+%d" % due, Vector2(size.x - 30.0 * k, 72.0 * k), int(28 * k), Ui.GOLD if not on else Color("2a1608"), 8 if not on else 0)
		if due > 0: draw_rect(Rect2(10.0 * k, size.y - 14.0 * k, (size.x - 20.0 * k) * clampf(part, 0.0, 1.0), 7.0 * k), Ui.GOLD if not on else Color("2a1608"))
class Small extends Control: ## the whole land in small: touched, the eye goes there
	var h: CampHud; var pic: ImageTexture; var shade: TextureRect ## what is not in sight is darker, under the marks of men and houses
	func _init(a: CampHud) -> void:
		h = a; mouse_filter = Control.MOUSE_FILTER_STOP; pic = ImageTexture.create_from_image(picture(a.r.map)); if a.w.mist == null: return
		for k in 2:
			var t := TextureRect.new(); t.show_behind_parent = true; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE; t.set_anchors_preset(Control.PRESET_FULL_RECT); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.texture = pic; add_child(t)
			if k == 1: t.flip_v = true; t.texture = a.w.sheets[1]; var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL; t.material = m; shade = t
	static func picture(m: CampMap) -> Image:
		var im := Image.create_empty(m.size, m.deep, false, Image.FORMAT_RGB8); for c in m.size * m.deep: im.set_pixel(c % m.size, m.deep - 1 - c / m.size, ([Color("59663a"), Color("2c5a6e"), Color("8a7f6c"), Color("2f3f24")][m.ground[c]] as Color).lerp(Color("c9b878"), 0.13 * m.up(c % m.size + 0.5 - m.half, c / m.size + 0.5)))
		for c in m.size * m.deep: if m.reeds[c]: im.set_pixel(c % m.size, m.deep - 1 - c / m.size, Color("93a04c"))
		for c: Vector2i in m.spans: im.set_pixel(c.x, m.deep - 1 - c.y, Color("d9a566"))
		for z: Dictionary in m.nodes: if z.left > 0.0: im.set_pixelv(Vector2i(m.cell(Vector2(z.x, z.d)).x, m.deep - 1 - m.cell(Vector2(z.x, z.d)).y), [Color("e0b64c"), Color("7a5230"), Color("ffe27a")][z.what])
		return im
	func at(p: Vector2) -> Vector2: var m: CampMap = h.r.map; return Vector2((p.x + m.half) / m.size, 1.0 - p.y / m.deep) * size
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventScreenDrag: var m: CampMap = h.r.map; var q: Vector2 = e.position / size; h.w.go(Vector2(q.x * m.size - m.half, (1.0 - q.y) * m.deep)); accept_event()
	func _draw() -> void:
		if shade: draw_rect(Rect2(Vector2.ZERO, size).grow(3.0), Color(0.05, 0.06, 0.08, 0.9), false, 5.0); shade.texture = h.w.sheets[1]; shade.visible = h.w.mist != null
		else: draw_rect(Rect2(Vector2.ZERO, size).grow(5.0), Color(0.05, 0.06, 0.08, 0.9)); draw_texture_rect(pic, Rect2(Vector2.ZERO, size), false)
		var u := size.x / h.r.map.size
		for o: Dictionary in h.r.halls: if h.w.seen_hall(o): var c := Color(Ink[o.own]); var s := u * 1.1 if o.k in Camp.WALLS else maxf(7.0 * h.k, u * 2.4) * (1.5 if o.k in ["keep", "castle"] else 0.9); draw_rect(Rect2(at(Vector2(o.x, o.d)) - Vector2(s, s) * 0.5, Vector2(s, s)), c)
		for o: Dictionary in h.r.posts: var w: int = h.w.land.post_own(o); Ui.diamond(self, at(Vector2(o.x, o.d)), 11.0 * h.k, Color(0.05, 0.06, 0.08, 0.9)); Ui.diamond(self, at(Vector2(o.x, o.d)), 8.0 * h.k, Color(Ink[w]) if w >= 0 else Color("e8e0cc"))
		for id in h.r.squads.size(): var q: Dictionary = h.r.squads[id]; if not q.dead and not h.w.murk.has(id) and (not q.get("hid", false) or h.r.ally(q.own, 0)): var c: Vector2 = h.r.centre(q); if c != Vector2.INF: draw_circle(at(c), 4.0 * h.k, Color(Ink[q.own]).lightened(0.25))
		if h.r is Saga: for b: Dictionary in h.r.fleet: if not b.gone: draw_rect(Rect2(at(Vector2(b.x, b.d)) - Vector2(5, 3) * h.k, Vector2(10, 6) * h.k), Color(Ink[b.own]).lightened(0.25) if b.lit < 0.0 else Color("ffb040"))
		for g: Array in h.pings: draw_arc(at(g[0]), (4.0 - fmod(g[1] * 1.5, 1.0) * 2.0) * 9.0 * h.k, 0, TAU, 20, Color("ff6a4a"), 4.0)
		var l := PackedVector2Array(); var vs: Vector2 = h.size; for p: Vector2 in [Vector2(0, 0), Vector2(vs.x, 0), vs, Vector2(0, vs.y), Vector2(0, 0)]: l.append(at(h.w.ground(p)).clamp(Vector2.ZERO, size))
		draw_polyline(l, Color(1, 1, 1, 0.85), 3.0 * h.k)
const Ink := ["5aa0f0", "ec5a44", "f0c04a", "58c070", "b070e0", "4cc8c8"]
class Over extends Control: ## over the land itself: how the walls stand, who each squad is, and the frame that is being drawn
	var h: CampHud
	func _init(a: CampHud) -> void: h = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void: queue_redraw()
	func bar(c: Vector2, wide: float, f: float, col: Color) -> void: draw_rect(Rect2(c - Vector2(wide * 0.5 + 3, 8), Vector2(wide + 6, 16)), Color(0, 0, 0, 0.62)); draw_rect(Rect2(c - Vector2(wide * 0.5, 5), Vector2(wide * clampf(f, 0.0, 1.0), 10)), col)
	func _draw() -> void:
		var r: Camp = h.r; var w: CampWar = h.w; var see := Rect2(Vector2.ZERO, size).grow(60.0); var u: float = size.y / w.tall
		for o: Dictionary in r.halls:
			if not w.seen_hall(o): continue
			var c: Vector2 = w.spot(Vector2(o.x, o.d), w.land.tall(o) + 0.25); if not see.has_point(c): continue
			if o.built < 1.0: bar(c, 110.0 * h.k, o.built, Color("f0d080"))
			elif o.hp < o.full * 0.995 or is_same(o, w.pick): bar(c, 120.0 * h.k, o.hp / o.full, Color(Ink[o.own]))
		for o: Dictionary in r.posts:
			var c: Vector2 = w.spot(Vector2(o.x, o.d), 2.15); if not see.has_point(c) or not w.sees(Vector2(o.x, o.d)): continue
			var z := 30.0 * h.k; var p: int = o.own if o.own >= 0 else o.by; if o.t > 0.0 and o.t < 1.0: bar(c, 120.0 * h.k, o.t, Color(Ink[p]) if p >= 0 else Color.WHITE)
			if o.held: Ui.disc(self, c - Vector2(0, z * 1.3), z * 0.8, Color("7a2418")); draw_texture_rect(Ui.art("ic_war"), Rect2(c - Vector2(z * 0.6, z * 1.9), Vector2(z * 1.2, z * 1.2)), false)
		for id in r.squads.size():
			var q: Dictionary = r.squads[id]; if q.dead or w.murk.has(id) or q.u == "cart" and q.own == 0 or q.u == "hands" and not w.sel.has(id) or q.get("hid", false) and not r.ally(q.own, 0): continue
			var p: Vector2 = r.centre(q); if p == Vector2.INF: continue
			var c: Vector2 = w.spot(p, 1.55 + 0.9 * r.high[q.m[0]]); if not see.has_point(c): continue
			var s := clampf(u * 0.62, 20.0 * h.k, 44.0 * h.k); var full := 0.0; var now := 0.0; for i: int in q.m: now += r.hp[i]
			full = r.whole(q); Ui.disc(self, c, s * 0.62, Color(Ink[q.own]).darkened(0.45) if not q.get("hid", false) else Color("3c5a24")); var face := Ui.art(h.pic_of(q.u))
			if face: draw_texture_rect(face, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
			else: Ui.text(self, Ui.serif, Tx.t("who_" + String(q.u).substr(2)).left(1), c + Vector2(0, s * 0.27), int(s * 0.8), Ui.GOLD, 4)
			bar(c + Vector2(0, s * 0.78), s * 1.3, now / full, Color(Ink[q.own])); for j in int(q.get("rank", 0)): Ui.diamond(self, c + Vector2((j - (int(q.rank) - 1) * 0.5) * s * 0.36, -s * 0.78), s * 0.15, Ui.GOLD) # how good they have become on the march
		if w.boxing: draw_rect(w.box, Color(0.45, 0.75, 1.0, 0.16)); draw_rect(w.box, Color(0.75, 0.92, 1.0, 0.95), false, 4.0)
