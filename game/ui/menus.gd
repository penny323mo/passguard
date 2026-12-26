class_name Menus extends Control
## All screens outside battle. App owns the state; a screen only builds itself and calls back.
var app: Node; var box: VBoxContainer; var back: Callable
func _init(a: Node) -> void: app = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func close() -> void:
	back = Callable(); again = Callable()
	for c in get_children(): remove_child(c); c.queue_free()
func _new(shade: float, sep := 34, align := BoxContainer.ALIGNMENT_CENTER) -> VBoxContainer:
	close(); var s := ColorRect.new(); s.color = Color(0.03, 0.04, 0.06, shade); s.set_anchors_preset(Control.PRESET_FULL_RECT); s.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(s)
	page = MarginContainer.new(); page.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(page)
	box = VBoxContainer.new(); box.alignment = align; box.add_theme_constant_override("separation", sep); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(box); box.minimum_size_changed.connect(_later); _later(); return box
var page: MarginContainer; var due := false
var again: Callable # a page that places things by hand is laid out anew when the screen changes shape
func _ready() -> void: resized.connect(func() -> void: _later(); if again.is_valid(): again.call_deferred())
func _later() -> void: if not due: due = true; _fit.call_deferred()
## Everything on a page is always on the screen: a page taller or wider than the room between the notch and the home bar is drawn smaller.
func _fit() -> void:
	due = false
	if page == null or not is_instance_valid(page) or page.is_queued_for_deletion(): return
	var vs := get_viewport_rect().size; var safe := Platform.safe() * vs.y; var top := safe.x + 40.0; var low := safe.y + 40.0; var need := box.get_combined_minimum_size(); var k := minf(1.0, minf((vs.y - top - low) / maxf(need.y, 1.0), (vs.x - 40.0) / maxf(need.x, 1.0)))
	page.add_theme_constant_override("margin_top", int(top / k)); page.add_theme_constant_override("margin_bottom", int(low / k)); page.scale = Vector2.ONE * k; page.position = Vector2.ZERO; page.size = vs / k
func gap(h: float, grow := false) -> void:
	var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c)
	if grow: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
func _head(t: String) -> void: box.add_child(Ui.label(t, 92, Ui.PAPER, true)); box.add_child(Ui.Rule.new())
func _btn(t: String, fn: Callable, kind := "plain", sz := Vector2(700, 150), fs := 60) -> Ui.Btn: var b := Ui.Btn.new(t, func() -> void: app.sfx.play("tap"); fn.call(), kind, sz, fs); return b
func _pic(n: String, r: Rect2, p: Control, a := 1.0) -> void:
	var t := TextureRect.new(); t.texture = Ui.art(n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.position = r.position; t.size = r.size; t.modulate.a = a; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(t)
func _put(l: Control, at: Vector2, p: Control) -> void: l.position = at; p.add_child(l)

func title(can_resume: bool) -> void:
	_new(0.0, 28, BoxContainer.ALIGNMENT_BEGIN); var s: ColorRect = get_child(0); s.color = Color.WHITE; var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = "shader_type canvas_item; void fragment() { float a = smoothstep(0.42, 0.0, UV.y) * 0.72 + smoothstep(0.50, 0.95, UV.y) * 0.86; COLOR = vec4(0.025, 0.03, 0.045, a); }"; s.material = sm
	gap(170); var l := Ui.label(Tx.t("title"), 330, Color("f4e2b8"), true); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); l.add_theme_constant_override("outline_size", 34); l.add_theme_constant_override("line_spacing", 0); box.add_child(l); box.add_child(Ui.Rule.new(680)); var tg := Ui.label(Tx.t("tagline"), 60, Color("fbeecb"), true); tg.add_theme_color_override("font_outline_color", Color("1c0d08")); tg.add_theme_constant_override("outline_size", 20); box.add_child(tg); gap(0, true)
	if can_resume: box.add_child(_btn(Tx.t("resume_battle"), app.resume_saved, "main", Vector2(760, 176), 74))
	box.add_child(_btn(Tx.t("play"), app.go_map, "plain" if can_resume else "main", Vector2(760, 176), 78)); box.add_child(_btn(Tx.t("settings"), app.go_settings, "plain", Vector2(760, 132), 54))
	if not app.save.body.get("replays", []).is_empty(): box.add_child(_btn(Tx.t("records"), app.go_replays, "plain", Vector2(760, 132), 54))
	gap(6); box.add_child(Ui.label(Tx.t("version", ProjectSettings.get_setting("application/config/version")), 30, Color(Ui.MUTED, 0.75)))
func _bar(left: String, fn: Callable) -> void: # top strip of the campaign screens: a way back, cities held, gold
	var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 20); box.add_child(r); r.add_child(_btn(left, fn, "plain", Vector2(230, 112), 48))
	var w: Campaign = app.war; var p := Ui.Plate.new(Vector2(860, 112), Color(Ui.GOLD, 0.5)); r.add_child(p); _put(Ui.label(Tx.t("cities_held", [w.s.held.size(), Campaign.MAP.size()]), 46, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(44, 26), p)
	var g := Purse.new(int(w.s.gold)); g.position = Vector2(540, 0); g.size = Vector2(300, 112); p.add_child(g)
class Purse extends Control:
	var n: int
	func _init(k: int) -> void: n = k; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void: WarUi.coin(self, Vector2(60, 56), 30); draw_string(Ui.sans, Vector2(106, 74), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Ui.PAPER)
func map() -> void:
	_new(0.0, 16, BoxContainer.ALIGNMENT_BEGIN); back = app.go_title; again = map; var w: Campaign = app.war; var vs := get_viewport_rect().size; var f := Control.new(); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.clip_contents = true; add_child(f); move_child(f, 1)
	var bg := ColorRect.new(); bg.color = Color("16180f"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.add_child(bg); var sz := Vector2(vs.y * Portraits.MAP_SIZE.x / Portraits.MAP_SIZE.y, vs.y); var o := Vector2((vs.x - sz.x) * 0.5, 0)
	var t := TextureRect.new(); t.texture = load("res://assets/ui/war_map.png"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = o; t.size = sz; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.add_child(t)
	for id: String in Campaign.MAP: var c := WarUi.City.new(id, w, app.may_enter(id), int(w.s.held.get(id, 0)), func() -> void: app.sfx.play("tap"); app.go_preview(id)); f.add_child(c); c.position = o + Portraits.spot(id) * sz - Vector2(123, 110)
	_bar(Tx.t("back"), app.go_title); gap(0, true); var note := Tx.t("map_raid", Tx.t("at_" + w.s.raid)) if w.s.raid != "" else (Tx.t("all_clear") if w.s.held.size() == Campaign.MAP.size() else "")
	if note != "": var p := Ui.Plate.new(Vector2(1000, 96), Color("ff7a4a", 0.8) if w.s.raid != "" else Ui.GOLD); box.add_child(p); var l := Ui.label(note, 42, Color("ffd9a0")); l.size = Vector2(1000, 96); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; p.add_child(l)
	var can: bool = Campaign.TROOPS.any(func(k: String) -> bool: return w.price(k) > 0 and int(w.s.gold) >= w.price(k)); var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 24); box.add_child(hb); hb.add_child(_btn(Tx.t("camp"), app.go_camp, "main" if can else "plain", Vector2(520, 148), 68)); var st := _btn(Tx.t("stand"), app.go_preview.bind("E01"), "plain", Vector2(420, 148), 60); st.disabled = not app.may_enter("E01"); hb.add_child(st)
func camp(from := "") -> void:
	_new(0.80, 20, BoxContainer.ALIGNMENT_BEGIN); var out: Callable = app.go_map if from == "" else app.go_preview.bind(from); back = out; var w: Campaign = app.war; _bar(Tx.t("back"), out); box.add_child(Ui.label(Tx.t("leads"), 56, Ui.GOLD, true)); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 22); box.add_child(r)
	for l: String in Campaign.LEADS: r.add_child(WarUi.Lead.new(l, w.s.lead == l, w.has_lead(l), Campaign.LEADS[l], Vector2(350, 500), func() -> void: app.sfx.play("place"); w.choose(l); app.keep_war(); camp(from)))
	var d := Ui.label(Tx.t("lead_%s_d" % w.s.lead), 38, Ui.PAPER); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size.x = 1080; d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(d); box.add_child(Ui.label(Tx.t("troops"), 56, Ui.GOLD, true)); box.add_child(Ui.label(Tx.t("troops_sub"), 34, Ui.MUTED))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 20); g.add_theme_constant_override("v_separation", 16); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(g)
	for k: String in Campaign.TROOPS: g.add_child(WarUi.Troop.new(k, w, func() -> void: _train(k, from)))
func _train(k: String, from: String) -> void:
	if app.war.train(k): app.sfx.play("merge"); app.keep_war(); camp(from)
	else: app.sfx.play("deny")
func offer(b: Battle) -> void: # the battle waits; the field stays in sight behind the cards
	_new(0.52, 30); back = app.pause_battle; box.add_child(Ui.label(Tx.t("choose_boon"), 84, Ui.PAPER, true)); box.add_child(Ui.Rule.new()); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 22); box.add_child(r)
	for i in b.offer.size(): r.add_child(WarUi.Boon.new(b.offer[i], i, b.army.lead, b.attack(), func() -> void: app.take_boon(i)))
class Stars extends Control:
	var n: int; var r: float
	func _init(k: int, r_: float) -> void: n = k; r = r_; custom_minimum_size = Vector2(r * 9.0, r * 2.6); mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x * 0.5 + (i - 1) * r * 2.7, size.y * 0.5); var p := PackedVector2Array()
			for k in 10: var a := -PI * 0.5 + k * PI / 5.0; p.append(c + Vector2(cos(a), sin(a)) * (r * 1.12 if k % 2 == 0 else r * 0.48))
			draw_colored_polygon(p, Color("f2c04a") if i < n else Color(0.10, 0.11, 0.14, 0.9)); p.append(p[0]); draw_polyline(p, Color(Ui.GOLD, 0.95 if i < n else 0.4), 3.0, true)
func preview(id: String) -> void:
	var st: Dictionary = app.stages[id]; _new(0.70, 22); back = app.go_map; var cw: Campaign = app.war; box.add_child(Ui.label(Tx.t("preview_raid" if cw.s.raid == id else (("preview_boss_c" if st.mode == "C" else "preview_boss") if st.has("boss") else "preview")), 46, Ui.GOLD, true)); _head(Tx.t("at_" + id)); box.add_child(Ui.label(Tx.t(id) + "  " + Tx.t(id + "_sub"), 40, Ui.PAPER)); box.add_child(Ui.label(Tx.t("goal" if not st.has("endless") else "goal_stand") if st.mode != "C" else Tx.t("goal_c", [int(st.time) / 60, int(st.time) % 60, int(st.time * 0.6)]), 40, Ui.MUTED)); var cnt := {}; var order := []
	for w: Dictionary in st.waves:
		for f: Array in w.get("foes", []):
			if not cnt.has(f[0]): order.append(f[0]); cnt[f[0]] = 0
			cnt[f[0]] += int(f[2]) * int(f[3])
	if st.mode == "C":
		for u: Array in st.start:
			if not cnt.has(u[0]): order.append(u[0]); cnt[u[0]] = 0
			cnt[u[0]] += 1 if u[0] in ["hero", "catapult"] else (9 if u.size() > 2 and not u[2] is String and int(u[2]) == 2 else 3)
	box.add_child(Ui.label(Tx.t("enemies" if st.mode != "C" else "garrison"), 50, Ui.PAPER, true)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 24); g.add_theme_constant_override("v_separation", 24); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(g)
	for k: String in order:
		var p := Ui.Plate.new(Vector2(530, 290), Color("c0563f", 0.8)); p.top = Color("4a2320", 0.95); g.add_child(p); _pic(("foe_" if st.mode != "C" or k == "catapult" else "red_") + k if k != "catapult" else "card_catapult", Rect2(6, 12, 250, 266), p); _put(Ui.label(Tx.t(k), 50, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(252, 30), p); _put(Ui.label("× %d" % cnt[k] if not st.has("endless") else Tx.t("ever_more"), 46, Color("f0a08a"), false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(254, 96), p)
		var d := Ui.label(Tx.t(("red_" if st.mode == "C" else "") + k + "_d"), 33, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size.x = 250; _put(d, Vector2(254, 164), p)
	var war_: bool = st.mode == "C"; var cs: Array = st.cards; box.add_child(Ui.label(Tx.t("cards"), 50, Ui.PAPER, true)); box.add_child(Ui.label(Tx.t("cards_c" if war_ else "cards_d"), 36, Ui.MUTED)); var q := GridContainer.new(); q.columns = 3 if cs.size() > 4 else 2; q.add_theme_constant_override("h_separation", 20); q.add_theme_constant_override("v_separation", 18); q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(q); var wd := (1084.0 - 20.0 * (q.columns - 1)) / q.columns
	for c: String in cs:
		var state := (2 if c in cw.s.skip else 0) if war_ else int(cw.s.bring.get(st.mode, "") == c)
		q.add_child(WarUi.Pick.new(c, Siege.COST[c] if war_ else 0, Tx.t(("own_" if war_ else "") + c + "_d"), wd, state, func() -> void:
			if war_:
				if not cw.leave(c, st.deck): app.sfx.play("deny"); return
			elif state == 1: cw.s.bring.erase(st.mode)
			else: cw.s.bring[st.mode] = c
			app.sfx.play("pick"); app.keep_war(); preview(id)))
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 24); box.add_child(h); h.add_child(WarUi.Lead.new(cw.s.lead, true, true, 0, Vector2(290, 330), app.go_camp.bind(id))); var lp := Ui.Plate.new(Vector2(770, 330)); h.add_child(lp); _put(Ui.label(Tx.t("lead_" + cw.s.lead) + "  " + Tx.t("skill_" + cw.s.lead), 50, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(36, 26), lp); var ld := Ui.label(Tx.t("lead_%s_d" % cw.s.lead), 36, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT); ld.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; ld.custom_minimum_size.x = 700; _put(ld, Vector2(36, 104), lp); _put(Ui.label((Tx.t("stand_best", app.save.best_kills(id)) if st.has("endless") else Tx.t("spoils", cw.pay(id, 3))), 38, Color("f0cf7a"), false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(36, 262), lp)
	gap(4); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 28); box.add_child(r); r.add_child(_btn(Tx.t("back"), app.go_map, "plain", Vector2(330, 168), 56)); r.add_child(_btn(Tx.t("march"), app.start_stage.bind(id), "main", Vector2(724, 168), 80))
func paused() -> void:
	_new(0.66); back = app.unpause; _head(Tx.t("paused")); gap(20)
	for b: Array in [["resume", app.unpause, "main"], ["restart", app.restart, "plain"], ["settings", app.go_settings.bind(true), "plain"], ["quit", app.quit_battle, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
func settings(from_pause: bool) -> void:
	_new(0.74, 26); var done: Callable = app.paused_menu if from_pause else app.go_title; back = done; _head(Tx.t("settings")); gap(10); var o: Dictionary = app.opt
	for k: String in ["sound", "music", "flash", "shake", "vibrate", "hand"]:
		if k == "vibrate" and not Platform.can_vibrate(): continue
		var p := Ui.Plate.new(Vector2(1000, 150), Color(Ui.GOLD, 0.4)); box.add_child(p); _put(Ui.label(Tx.t(k), 54, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(56, 36), p); var on: bool = o[k]; var b := _btn(Tx.t(("left" if on else "right") if k == "hand" else ("on" if on else "off")), func() -> void: app.toggle(k); settings(from_pause), "main" if on and k != "hand" else "plain", Vector2(220, 106), 48); _put(b, Vector2(750, 22), p); b.size = b.custom_minimum_size
	gap(20)
	if Platform.web() and not from_pause: box.add_child(_btn(Tx.t("perf"), Platform.open_tests, "plain", Vector2(520, 116), 46))
	if app.save.status == "newer": box.add_child(Ui.label(Tx.t("newer_save"), 36, Color("f0a08a")))
	box.add_child(_btn(Tx.t("back"), done, "plain", Vector2(420, 126), 54))
func replays() -> void:
	_new(0.70, 16); back = app.go_title; _head(Tx.t("records")); box.add_child(Ui.label(Tx.t("records_sub"), 38, Ui.MUTED))
	for r: Dictionary in app.save.body.get("replays", []):
		var fit: bool = app.can_replay(r); var b := _btn("", app.watch.bind(r), "plain", Vector2(1080, 150)); b.disabled = not fit; box.add_child(b); var s := int(r.secs)
		_put(Ui.label(Tx.t("won" if r.won else "lost"), 54, Ui.GOLD if r.won else Color("e08a78"), true), Vector2(40, 36), b); _put(Ui.label(Tx.t(r.id), 50, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(190, 14), b)
		_put(Ui.label((Tx.t("record_line", [Tx.t("mode_" + String(r.id)[0]), s / 60, s % 60, int(r.kills)])) if fit else Tx.t("record_old"), 34, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(192, 88), b)
		if r.won: var st := Stars.new(int(r.stars), 24.0); _put(st, Vector2(810, 36), b); st.size = Vector2(230, 70)
	box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 116), 50))
func result(b: Battle, fresh: bool, can_replay: bool, gain: Dictionary) -> void:
	var win := b.out == Battle.Out.WIN; var war := "_c" if b is Siege else ""; var end: bool = b.stage.has("endless"); _new(0.70, 26); back = app.go_map; var l := Ui.label(Tx.t(("win" if win else "lose") + war), 210, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("stand_held", b.score()) if end else Tx.t(("win_sub" if win else "lose_sub") + war), 60 if end else 52, Ui.GOLD if end else Ui.PAPER, true))
	if win and not end: box.add_child(Stars.new(b.stars(), 62.0))
	elif war == "": box.add_child(Shields.new(int(b.stage.gate), b.sim.gate_hp))
	if fresh: box.add_child(Ui.label(Tx.t("new_best"), 48, Ui.GOLD, true))
	var p := Ui.Plate.new(Vector2(1000, 190)); box.add_child(p); var i := 0; var secs := int(b.clock())
	for v: Array in [["time", "%d:%02d" % [secs / 60, secs % 60]], ["kills", str(b.sim.kills)], ["gate_left" + war, "%d / %d" % [maxi(0, b.sim.gate_hp), int(b.stage.gate)]]]: var a := Ui.label(v[1], 74, Ui.PAPER); a.size = Vector2(333, 90); _put(a, Vector2(i * 333, 24), p); var c := Ui.label(Tx.t(v[0]), 38, Ui.MUTED); c.size = Vector2(333, 50); _put(c, Vector2(i * 333, 120), p); i += 1
	var through: bool = b.leaks.max() > 0; box.add_child(Ui.label(Tx.t(("leak_map" if through else "no_leak") + war), 44, Ui.PAPER, true))
	if through: box.add_child(Lanes.new(b.leaks))
	if not gain.is_empty():
		var gp := Ui.Plate.new(Vector2(1000, 110), Ui.GOLD); box.add_child(gp); var pu := Purse.new(int(gain.gold)); pu.position = Vector2(40, 0); pu.size = Vector2(300, 110); gp.add_child(pu); _put(Ui.label(Tx.t("purse_now", int(app.war.s.gold)), 40, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(420, 30), gp)
		for n: Array in [["taken", gain.taken, b.id], ["raid_lost", gain.lost, b.id], ["city_fell", gain.fell != "", gain.fell], ["raid_new", gain.raid != "", gain.raid]]: if n[1]: box.add_child(Ui.label(Tx.t("news_" + n[0], Tx.t("at_" + n[2])), 46, Ui.GOLD if n[0] == "taken" else Color("ffb08a"), true))
		if gain.lead != "": box.add_child(Ui.label(Tx.t("news_lead", Tx.t("lead_" + gain.lead)), 46, Ui.GOLD, true))
		if app.war.s.held.size() == Campaign.MAP.size() and gain.taken: box.add_child(Ui.label(Tx.t("all_clear"), 56, Ui.GOLD, true))
	gap(10); box.add_child(_btn(Tx.t("to_map"), app.go_map, "main" if win else "plain", Vector2(760, 160), 70)); box.add_child(_btn(Tx.t("again"), app.restart, "plain" if win else "main", Vector2(760, 150), 66)); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 24); box.add_child(r)
	if can_replay: r.add_child(_btn(Tx.t("replay"), app.start_replay, "plain", Vector2(368, 128), 48))
	r.add_child(_btn(Tx.t("camp"), app.go_camp, "plain", Vector2(368, 128), 48))
class Shields extends Control:
	var n: int; var on: int
	func _init(a: int, b: int) -> void: n = a; on = b; custom_minimum_size = Vector2(620, 130); size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void: for i in n: Ui.shield(self, Vector2(size.x * 0.5 + (i - (n - 1) * 0.5) * 112.0, 62), 40, i < on)
class Lanes extends Control: ## the five columns seen from above, brighter where more got through
	var v: Array
	func _init(l: Array) -> void: v = l; custom_minimum_size = Vector2(760, 190); size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		for i in 5:
			var r := Rect2(i * 152 + 6, 6, 140, 178); var k := clampf(float(v[i]) / 5.0, 0.0, 1.0); Ui.plate(self, r, Color("38404c").lerp(Color("c23a2a"), k), Color("191d24").lerp(Color("5a1512"), k), Color(Ui.GOLD, 0.45), 16.0, 3.0, false); Ui.text(self, Ui.sans, str(v[i]), r.get_center() + Vector2(0, -22), 66, Ui.PAPER if v[i] > 0 else Color(Ui.MUTED, 0.5))
			if v[i] > 0: var c := r.get_center() + Vector2(0, 50); draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -14), c + Vector2(24, -14), c + Vector2(0, 18)]), Color("ffb09a"))
