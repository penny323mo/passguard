class_name Menus extends Control
## All screens outside battle. App owns the state; a screen only builds itself and calls back.
var app: Node; var box: VBoxContainer; var back: Callable
func _init(a: Node) -> void: app = a; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func close() -> void:
	back = Callable(); again = Callable()
	for c in get_children(): remove_child(c); c.queue_free()
func _new(shade: float, sep := 34, align := BoxContainer.ALIGNMENT_CENTER) -> VBoxContainer:
	uneven = false; close(); var s := ColorRect.new(); s.color = Color(0.03, 0.04, 0.06, shade); s.set_anchors_preset(Control.PRESET_FULL_RECT); s.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(s)
	page = MarginContainer.new(); page.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(page)
	box = VBoxContainer.new(); box.alignment = align; box.add_theme_constant_override("separation", sep); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; cols = HBoxContainer.new(); cols.alignment = BoxContainer.ALIGNMENT_CENTER; cols.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(cols); cols.add_child(box)
	side = VBoxContainer.new(); side.alignment = BoxContainer.ALIGNMENT_CENTER; side.add_theme_constant_override("separation", sep); side.mouse_filter = Control.MOUSE_FILTER_IGNORE; side.visible = false; cols.add_child(side); one = align; between = 60; split = 0; for c: VBoxContainer in [box, side]: c.minimum_size_changed.connect(_later)
	_later(); return box
var page: MarginContainer; var due := false; var cols: HBoxContainer; var side: VBoxContainer; var one := BoxContainer.ALIGNMENT_CENTER; var between := 60; var split := 0 ## where a page must part when it stands in two columns
var air: Control ## the open middle of the title page
var again: Callable # a page that places things by hand is laid out anew when the screen changes shape
func _ready() -> void: resized.connect(func() -> void: _later(); if again.is_valid(): again.call_deferred())
func _later() -> void: if not due: due = true; _fit.call_deferred()
## Everything on a page is always on the screen: a page taller or wider than the room between the notch and the home bar is drawn smaller.
func _fit() -> void:
	due = false; var between := self.between if self.between < 900 else int(clampf(get_viewport_rect().size.x * 0.94 / 1.5 - 2160.0, 90.0, 900.0)) # the title page leaves its middle to the picture only where there is room to spare
	if page == null or not is_instance_valid(page) or page.is_queued_for_deletion(): return
	var vs := get_viewport_rect().size; var safe := Platform.safe() * vs.y; var low := safe.y + 40.0; var edge := Platform.sides() * vs.x; var rim := vs.x * 0.03 if vs.x > vs.y else 20.0; edge = Vector2(maxf(edge.x, rim), maxf(edge.y, rim))
	if is_instance_valid(air): air.custom_minimum_size.y = clampf(remap(vs.x / vs.y, 0.5, 0.72, 720.0, 430.0), 430.0, 720.0) if vs.x < vs.y else 840.0 # a broad screen spends less of its height on the picture, so the buttons grow
	if is_instance_valid(air): for c: Control in box.get_children() + side.get_children():
		for q in c.get_children(): if q is Way: q.custom_minimum_size.y = 170.0 if vs.x < vs.y else 290.0
	if is_instance_valid(air): _stretch(vs, low, rim)
	var kids := box.get_children() + side.get_children(); var sep := float(box.get_theme_constant("separation")); var hs: Array[float] = []; var ws: Array[float] = []; var wide := 1.0; var sum := -sep
	for c: Control in kids: var m := c.get_combined_minimum_size() if c.visible else Vector2.ZERO; hs.append(m.y); ws.append(m.x if not c is Title else 680.0); wide = maxf(wide, m.x); sum += m.y + sep
	var most := 1.7 if vs.x > 1400.0 and (not again.is_valid() or BattleEnv.turned(vs)) else 1.0; var top := safe.x + 40.0
	var got := _size_up(vs, top, low, edge, kids, hs, wide, sum, sep, most); var k: float = got[0]; var cut: int = got[1]; var nook := Platform.nook()
	if nook.x > 0.0: # the clock stands in the corner alone: a page may begin beside it, where nothing of the page reaches into that corner
		var hi := nook.y * vs.y; var e2 := edge if vs.x < vs.y else Vector2(edge.x, maxf(edge.y, (1.0 - nook.x) * vs.x)); var g2 := _size_up(vs, hi, low, e2, kids, hs, wide, sum, sep, most); var k2: float = g2[0]
		if vs.x < vs.y: var y := hi; for i in kids.size(): if y < safe.x and ws[i] > 0.0: k2 = minf(k2, (2.0 * nook.x - 1.0) * vs.x / ws[i]); y += (hs[i] + sep) * k2
		if k2 >= k * 0.95: k = k2; cut = g2[1]; top = hi; edge = e2
	elif vs.x < vs.y and edge.y > rim * 2.0: # the cover of the foldable, upright: the clock is a small thing at the right, a little under the top; only what stands beside it has to make room
		var e3 := Vector2(rim, rim); var free := func(z: float, r: float) -> bool: ## whether a page drawn this large, with this much kept free at the right, leaves the clock alone
			var y := top + (maxf(0.0, vs.y - top - low - sum * z) * 0.5 if one == BoxContainer.ALIGNMENT_CENTER else 0.0); var mid := (rim + vs.x - r) * 0.5
			for i in kids.size():
				if kids[i] != air and mid + ws[i] * z * 0.5 > CLOCK_X * vs.x and y < CLOCK.y * vs.y and y + hs[i] * z > CLOCK.x * vs.y: return false
				y += (hs[i] + sep) * z
			return wide * z <= vs.x - rim - r + 1.0
		var k3: float = _size_up(vs, top, low, e3, kids, hs, wide, sum, sep, most)[0]; for go in 30: if not free.call(k3, rim): k3 *= 0.985
		var k4: float = _size_up(vs, CLOCK.y * vs.y, low, e3, kids, hs, wide, sum, sep, most)[0] # or all of it under the clock
		if k3 >= k * 0.97 and k3 >= k4 and free.call(k3, rim): k = k3; edge = e3
		elif k4 >= k * 0.97: k = k4; edge = e3; top = CLOCK.y * vs.y
		else: # as large as it was, and aside no further than it must
			var most_ := edge.y; for go in 21: var r := lerpf(rim, most_, go / 20.0); if free.call(k, r): edge.y = r; break
	if box.get_child_count() != cut:
		for c: Control in kids: c.get_parent().remove_child(c)
		for i in kids.size(): (box if i < cut else side).add_child(kids[i])
	side.visible = cut < kids.size(); cols.size_flags_vertical = Control.SIZE_SHRINK_CENTER if side.visible and split > 0 else Control.SIZE_FILL; box.alignment = BoxContainer.ALIGNMENT_CENTER if side.visible else one; cols.add_theme_constant_override("separation", between); page.add_theme_constant_override("margin_left", int(edge.x / k)); page.add_theme_constant_override("margin_right", int(edge.y / k))
	page.add_theme_constant_override("margin_top", int(top / k)); page.add_theme_constant_override("margin_bottom", int(low / k)); page.scale = Vector2.ONE * k; page.position = Vector2.ZERO; page.size = vs / k
const CLOCK := Vector2(Platform.HUNG.x, Platform.HUNG.y); const CLOCK_X := 0.825 ## how far down the clock of the upright cover begins and ends, of the height; and how far to the right it begins
func _stretch(vs: Vector2, low: float, rim: float) -> void: ## the ways of the title page reach from side to side, also where the height decides how large everything is
	var row := 1076.0
	if vs.x < vs.y:
		var sum := -16.0; for c: Control in box.get_children() + side.get_children(): sum += c.get_combined_minimum_size().y + 16.0
		var t := (Platform.nook().y if Platform.nook().x > 0.0 else Platform.safe().x) * vs.y + (0.0 if Platform.nook().x > 0.0 else 40.0); row = clampf((vs.x - 2.0 * rim) * sum / maxf(vs.y - t - low, 1.0), 1076.0, 1400.0)
	for c: Control in box.get_children() + side.get_children():
		if c is Ui.Tile: c.custom_minimum_size.x = row
		var l := c.get_children().filter(func(q: Node) -> bool: return q is Way or q is Link); for q: Control in l: q.custom_minimum_size.x = (row - float(c.get_theme_constant("separation")) * (l.size() - 1)) / l.size()
var uneven := false ## a page whose first column is a picture much broader than what stands beside it
func _broad(l: Array) -> float: return l.reduce(func(a: float, c: Control) -> float: return maxf(a, c.get_combined_minimum_size().x if c.visible else 0.0), 1.0)
## How large a page can be drawn in the given room, and after which piece it parts. On a screen turned on its side a page may stand in two columns: it does when that lets everything be drawn larger.
func _size_up(vs: Vector2, top: float, low: float, edge: Vector2, kids: Array, hs: Array[float], wide: float, sum: float, sep: float, most: float) -> Array:
	var room := Vector2(vs.x - edge.x - edge.y, vs.y - top - low); var k := minf(most, minf(room.y / maxf(sum, 1.0), room.x / wide)); var cut := kids.size(); var gap_ := float(self.between if self.between < 900 else int(clampf(vs.x * 0.94 / 1.5 - 2160.0, 90.0, 900.0)))
	if vs.x <= vs.y or again.is_valid(): return [k, cut]
	var best := k * 1.1 if split == 0 else 0.0; var first := -sep; var real := k
	for n in range(1, kids.size()):
		first += hs[n - 1] + sep; var k1 := minf(most, minf(room.y / maxf(maxf(first, sum - first - sep), 1.0), room.x / ((wide * 2.0 if not uneven else _broad(kids.slice(0, n)) + _broad(kids.slice(n))) + gap_))); var k2 := k1; if kids[n - 1] is Label or kids[n - 1] is Ui.Rule: k2 *= 0.85 # a heading stays with what it heads
		if k2 > best and (split == 0 or n == split): best = k2; cut = n; real = k1
	return [real, cut]
func gap(h: float, grow := false) -> void:
	var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c)
	if grow: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
func _head(t: String) -> void: box.add_child(Ui.label(t, 92, Ui.PAPER, true)); box.add_child(Ui.Rule.new())
func _btn(t: String, fn: Callable, kind := "plain", sz := Vector2(700, 150), fs := 60) -> Ui.Btn: var b := Ui.Btn.new(t, func() -> void: app.sfx.play("tap"); fn.call(), kind, sz, fs); return b
func _pic(n: String, r: Rect2, p: Control, a := 1.0) -> void:
	var t := TextureRect.new(); t.texture = Ui.art(n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.position = r.position; t.size = r.size; t.modulate.a = a; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(t)
func _trim(n: String, r: Rect2, p: Control, a := 1.0) -> void: ## the same without the empty border of the picture, and in a better light
	_pic(n, r, p, a); var t: TextureRect = p.get_child(-1); var im := t.texture.get_image(); if im.is_compressed(): im.decompress()
	var q := AtlasTexture.new(); q.atlas = t.texture; q.region = im.get_used_rect(); t.texture = q; t.modulate = Color(1.7, 1.7, 1.7, a)
func _put(l: Control, at: Vector2, p: Control) -> void: l.position = at; p.add_child(l)

func _backdrop(shade := 0.0) -> void: # the key picture fills the screen whatever its shape, and breathes a little
	var f := Backdrop.new(shade); f.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(f); move_child(f, 0); (get_child(1) as ColorRect).color.a = 0.0
func _vista(st: Dictionary, id: String, shade: float, fog := false, sky := "") -> void: # the field of this very stage, at its own hour
	var f := Vista.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/vista.gdshader"); f.material = m; f.at = "%s_%s_" % [st.get("scene", "forest"), "att" if st.mode == "C" else "def"]; m.set_shader_parameter("shade", shade)
	var h: Dictionary = BattleEnv.MOODS["mist" if fog else BattleEnv.fit(String(st.scene), sky) if sky != "" else BattleEnv.fit(String(st.get("scene", "forest")), BattleEnv.hour(id, int(st.get("seed", 0))))]; var s: Color = h.get("sun", Color.WHITE); var k: Color = h.get("sky", Color.WHITE); var z: Color = h.get("haze", Color(0, 0, 0, 0))
	m.set_shader_parameter("sunny", Vector3(s.r, s.g, s.b)); m.set_shader_parameter("heaven", Vector3(k.r, k.g, k.b)); m.set_shader_parameter("haze", Vector4(z.r, z.g, z.b, z.a)); m.set_shader_parameter("soak", float(h.get("wet", 0.0)))
	f.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(f); move_child(f, 0); (get_child(1) as ColorRect).color.a = 0.0
class Vista extends Control:
	var at := ""; var shown := ""; var pic: Texture2D; var low: Texture2D
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)
	func _draw() -> void:
		var n := at + ("wide" if size.x / size.y > BattleEnv.PHONE_ASPECT and not at.get_slice("_", 0) in BattleEnv.WILDS else "tall")
		if n != shown: shown = n; pic = BattleEnv._pic(n); low = BattleEnv._pic(n + "_s"); material.set_shader_parameter("plate", pic); material.set_shader_parameter("dusk", low)
		var r := pic.get_size(); var k := maxf(size.x / r.x, size.y / r.y); var p := size / (r * k); material.set_shader_parameter("part", Vector4((1.0 - p.x) * 0.5, (1.0 - p.y) * 0.5, p.x, p.y)); draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
class Backdrop extends Control:
	const DARK := Color(0.062, 0.045, 0.055)
	static var melt: GradientTexture2D
	static func _melt() -> GradientTexture2D:
		if melt == null: var g := Gradient.new(); g.colors = [Color(DARK, 0.0), DARK]; melt = GradientTexture2D.new(); melt.gradient = g; melt.fill_from = Vector2.ZERO; melt.fill_to = Vector2(0, 1); melt.width = 4; melt.height = 256
		return melt
	static var fade: GradientTexture2D
	static func _fade() -> GradientTexture2D: # the lower half darkens under the buttons
		if fade == null: var g := Gradient.new(); g.colors = [Color(0.03, 0.04, 0.07, 0.0), Color(0.03, 0.04, 0.07, 0.82)]; fade = GradientTexture2D.new(); fade.gradient = g; fade.fill_from = Vector2.ZERO; fade.fill_to = Vector2(0, 1); fade.width = 4
		return fade
	var over: Control; var calm := false; var shade: float; var t := 0.0; var sparks: Array = []
	static func centre(v: Vector2) -> float: return v.x * (0.225 if v.x > v.y else 0.5)
	func _init(s: float) -> void: shade = s; mouse_filter = Control.MOUSE_FILTER_IGNORE; clip_contents = true; for i in (12 if s == 0.0 else 34): sparks.append(Vector3(randf(), randf(), randf()))
	func _process(d: float) -> void: t += d; queue_redraw()
	func _draw() -> void:
		var a := Ui.art("home"); var land := size.x > size.y; var k := maxf(size.x * ((1.56 if calm else 1.34) if land else 1.0) / a.get_width(), size.y * (1.0 if land else 0.72) / a.get_height()) * 1.06; var z := a.get_size() * k; var c: float = (over.get_global_transform() * (over.size * 0.5)).x if is_instance_valid(over) else centre(size) # the gate stands under the name
		var o := Vector2(clampf(c - z.x * 0.5 + sin(t * 0.17) * 10.0 * k, size.x - z.x, 0.0), minf(0.0, size.y * (0.62 if land else 0.60) - z.y * 0.60)); if not land: o.y = -z.y * 0.02
		elif calm: o.y = size.y * 0.47 - z.y * 0.35 # held sideways, the roof begins under the name
		draw_rect(Rect2(Vector2.ZERO, size), Color("120a0a")); var flick := 1.0 + 0.05 * sin(t * 7.3) * sin(t * 3.1); draw_texture_rect(a, Rect2(o, z), false, Color(flick, flick * 0.99, flick * 0.97).darkened(shade))
		if not land: # the foot of the picture melts into the dark before it ends
			var foot := minf(size.y, o.y + z.y); draw_texture_rect(_melt(), Rect2(0, size.y * 0.42, size.x, foot - size.y * 0.42), false); draw_rect(Rect2(0, foot - 1.0, size.x, size.y - foot + 1.0), DARK)
		elif calm and land: draw_texture_rect(_fade(), Rect2(0, size.y * 0.78, size.x, size.y * 0.22), false)
		else: draw_texture_rect(_fade(), Rect2(0, size.y * 0.42, size.x, size.y * 0.58), false)
		for p in sparks: var y := fposmod(p.y - t * (0.02 + 0.05 * p.z), 1.0); Ui.disc(self, Vector2(fposmod(p.x + 0.03 * sin(t * 0.7 + p.z * 9.0), 1.0) * size.x, y * size.y), 3.0 + 4.0 * p.z, Color(1.0, 0.62, 0.25, 0.55 * sin(y * PI) * (0.6 + 0.4 * sin(t * 5.0 + p.x * 30.0)) * (1.0 - shade)))
class Title extends Control: ## the name of the game in beaten gold
	func _init() -> void: custom_minimum_size = Vector2(720, 400); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE; var g := Face.new(); g.size = custom_minimum_size; add_child(g)
	static func each(f: Callable) -> void: for i in 2: var s := "守隘"[i]; var w := Ui.serif.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 300).x; f.call(s, Vector2(360.0 + (i - 0.5) * 330.0 - w * 0.5, 285))
	func _draw() -> void:
		each(func(s: String, at: Vector2) -> void: draw_string_outline(Ui.serif, at + Vector2(0, 10), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 300, 44, Color(0.05, 0.01, 0.0, 0.35)); draw_string_outline(Ui.serif, at + Vector2(0, 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 300, 20, Color("2a0d06")))
		var t := "PASSGUARD"; for i in 9: Ui.text(self, Ui.sans, t[i], Vector2(360.0 + (i - 4) * 58.0, 355), 42, Color("ffe9bd"), 10)
	class Face extends Control:
		func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/gilt.gdshader"); material = m
		func _draw() -> void: Title.each(func(s: String, at: Vector2) -> void: draw_string(Ui.serif, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 300, Color.WHITE))
class Way extends Ui.Btn: ## a way into a mode: its name and what it is, nothing else
	var sub: String; var mark := false
	func _init(t_: String, sub_: String, fn: Callable, sz: Vector2) -> void: super(t_, fn, "plain", sz, 60); sub = sub_
	func _draw() -> void:
		var d := is_pressed(); var y := size.y * 0.5; draw_style_box(_box(d), Rect2(Vector2.ZERO, size))
		Ui.text(self, Ui.serif, t, Vector2(size.x * 0.5, y - 20), 60, Ui.PAPER, 0); Ui.text(self, Ui.sans, sub, Vector2(size.x * 0.5, y + 44), 32, Color(Ui.PAPER, 0.62), 0); if mark: Ui.disc(self, Vector2(size.x - 28, 28), 9, Ui.GOLD)
	static func _box(d: bool) -> StyleBoxFlat: var b := StyleBoxFlat.new(); b.bg_color = Color(0.115, 0.085, 0.10, 0.78 if not d else 0.95); b.set_corner_radius_all(18); b.set_border_width_all(2); b.border_color = Color(Ui.GOLD, 0.26); return b
class Link extends Ui.Btn: ## a small page one seldom needs: words only
	var mark := false
	func _init(t_: String, fn: Callable, sz: Vector2) -> void: super(t_, fn, "small", sz, 40)
	func _draw() -> void: Ui.text(self, Ui.sans, t, size * 0.5, 40, Color(Ui.PAPER, 0.55 if is_pressed() else 0.86), 8); if mark: Ui.disc(self, Vector2(size.x - 24, 26), 9, Ui.GOLD)
func _tile(t: String, sub: String, pic: String, fn: Callable, kind := "plain", sz := Vector2(1080, 200)) -> Ui.Tile: return Ui.Tile.new(t, sub, pic, func() -> void: app.sfx.play("page"); fn.call(), kind, sz)
func title(can_resume: bool) -> void:
	map_at = NAN; var B: Dictionary = app.save.body
	_new(0.0, 16, BoxContainer.ALIGNMENT_BEGIN); var f := Backdrop.new(0.0); f.calm = true; f.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(f); move_child(f, 0); (get_child(1) as ColorRect).color.a = 0.0; between = 900; split = 2; uneven = true
	box.add_child(Title.new()); f.over = box.get_child(-1); gap(640, true); air = box.get_child(-1)
	var mg: Dictionary = B.get("march", {}); var sub := Tx.t("mr_sub") if mg.is_empty() else Tx.t("mr_step", [mini(int(mg.row) + 1, mg.road.size()), mg.road.size()])
	box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_run", app.resume_saved, "main", Vector2(1076, 190)) if can_resume else _tile(Tx.t("mr_title"), sub, "ic_run", app.go_march, "main", Vector2(1076, 190)))
	var on := func(k: String, t: String) -> String: return Tx.t(t) if B.get(k, "") == "" else Tx.t("po_on")
	var rows := [[["saga", on.call("saga_on", "po_saga"), app.go_saga, B.get("saga", {}).is_empty()], ["free", on.call("free", "po_free"), app.go_free, B.get("free_won", {}).is_empty()], ["grand", Tx.t("po_grand") if not B.has("grand") else Tx.t("gm_season", int(B.grand.season)), app.go_grand, not B.has("grand") and not B.has("grand_won")]],
		[["realm", on.call("realm", "po_realm"), app.go_realms, not B.get("realm_seen", false)], ["tale", Tx.t("po_tale"), app.go_tales, B.get("tales", {}).is_empty()]]]
	if can_resume: rows[1].append(["mr_title", sub, app.go_march, false])
	for l: Array in rows:
		var r := _line(16); for q: Array in l: var fn: Callable = q[2]; var w := Way.new(Tx.t(q[0]), q[1], func() -> void: app.sfx.play("page"); fn.call(), Vector2((1076.0 - 16.0 * (l.size() - 1)) / l.size(), 170)); w.mark = q[3]; r.add_child(w)
	var foot := _line(0); for q: Array in [["merits", app.go_merits], ["book", book.bind(false)], ["records", app.go_replays], ["settings", app.go_settings]]: var fn: Callable = q[1]; var w := Link.new(Tx.t(q[0]), func() -> void: app.sfx.play("tap"); fn.call(), Vector2(269, 112)); w.mark = q[0] == "merits" and Merits.waiting(B) > 0; foot.add_child(w)
	box.add_child(Ui.label(Tx.t("gold_have", int(app.war.s.gold)) + "      " + Tx.t("version", ProjectSettings.get_setting("application/config/version")), 28, Color(Ui.MUTED, 0.75)))
func _line(sep: int) -> HBoxContainer: var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", sep); box.add_child(r); return r

# ---------------------------------------------------------------- the two old modes under one roof (PG-REQ-406, docs/specs/MARCH.md)
func road() -> void:
	_new(0.0, 24); _backdrop(0.5); back = app.go_march; var w: Campaign = app.war; var R: Dictionary = app.save.body.runs; _head(Tx.t("road")); split = 2
	box.add_child(_tile(Tx.t("play"), Tx.t("play_sub", [w.s.held.size(), Campaign.MAP.size()]) if w.s.raid == "" else Tx.t("map_raid", Tx.t("at_" + w.s.raid)), "ic_war", app.go_map, "main"))
	box.add_child(_tile(Tx.t("road_run"), Tx.t("run_sub", int(R.tier)) if app.run == null else Tx.t("run_on", [int(app.run.s.row) + 1, Expedition.ROWS]), "ic_run", app.go_run))
	var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 18); box.add_child(r); var sz := Vector2(258, 300); var d := _tile(Tx.t("daily"), Tx.t("daily_done" if R.daily == app.today() else "daily_sub"), "ic_event", app.daily_run, "plain", sz); d.disabled = R.daily == app.today() or app.run != null and app.run.s.daily == ""; r.add_child(d)
	var st := _tile(Tx.t("stand"), Tx.t("stand_best_s", app.save.best_kills("E01")) if app.may_enter("E01") else Tx.t("stand_need"), "ic_stand", app.go_preview.bind("E01"), "plain", sz); st.disabled = not app.may_enter("E01"); r.add_child(st); r.add_child(_tile(Tx.t("camp"), Tx.t("camp_sub"), "ic_camp", app.go_camp, "plain", sz));
	box.add_child(_btn(Tx.t("back"), app.go_march, "plain", Vector2(420, 126), 54))
# ---------------------------------------------------------------- the march (PG-REQ-410 to 412)
var guide_by := "yun"; var march_tier := 0; var march_gear := []
func march_page(D: Dictionary, st: Dictionary, kept: String, pick: int) -> void:
	if st.is_empty(): _march_lords(D); return
	if st.phase == "win" or st.phase == "lose": _march_end(D, st); return
	var wide := get_viewport_rect().size.x > get_viewport_rect().size.y; var tops: Callable = app.march_tops(); _new(0.0, 16); _backdrop(0.78); back = app.go_title
	if st.phase == "spoils":
		_head(Tx.t("mr_won")); _march_news(st); box.add_child(RouteUi.Army.new(D, st.army, tops)); split = box.get_child_count(); box.add_child(Ui.label(Tx.t("mr_choose"), 50, Ui.GOLD, true))
		for k in st.offers.size(): box.add_child(RouteUi.Offer.new(k, st.offers[k], D, func() -> void: app.sfx.play("merge"); app.march_take(k)))
		return
	var col := clampi(pick, 0, st.road[int(st.row)].size() - 1); var node: Dictionary = st.road[int(st.row)][col]
	box.add_child(RouteUi.Road.new(D, st, col, func(c: int) -> void: app.sfx.play("tap"); march_page(D, st, kept, c), Vector2(1240, 900) if wide else Vector2(1060, 760))); box.add_child(RouteUi.Army.new(D, st.army, tops)); _march_relics(D, st); split = box.get_child_count(); uneven = true
	box.add_child(Ui.label(Tx.t("mr_step", [int(st.row) + 1, st.road.size()]) + ("　" + Tx.t("tier_n", int(st.tier)) if int(st.tier) > 1 else ""), 42, Ui.GOLD, true))
	if kept != "": box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_boss", app.go_march_war.bind(0, kept), "main", Vector2(900, 180)))
	else:
		box.add_child(Ui.label(Tx.t("mt_" + String(D.stops[node.id].task)) + "　" + Tx.t("ml_" + String(node.id)), 74, Color("f7dc94"), true)); var r := _row(34); r.add_child(RouteUi.Ground.new(D, node.id, 600.0 if wide else 440.0)); var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); r.add_child(v)
		for l: Array in [[Tx.t("mt_%s_d" % D.stops[node.id].task), Ui.PAPER], [Tx.t("ml_%s_d" % node.id), Ui.PAPER], [Tx.t("mp_" + String(node.pay)), Ui.GOLD]] + ([[Tx.t("mr_elite"), Color("f0886a")]] if node.elite else []): var q := Ui.label(l[0], 40, l[1], false, HORIZONTAL_ALIGNMENT_LEFT); q.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; q.custom_minimum_size.x = 540; v.add_child(q)
		box.add_child(_btn(Tx.t("mr_go"), app.go_march_war.bind(col), "main", Vector2(700, 160), 70))
	var f := _row(16); f.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(300, 116), 50)); f.add_child(_btn(Tx.t("mr_drop"), _march_sure, "plain", Vector2(300, 116), 46)); f.add_child(_btn(Tx.t("road"), app.go_road, "plain", Vector2(300, 116), 46))
func _march_news(st: Dictionary) -> void:
	var w: Dictionary = st.news; var l := [Tx.t("mr_lost", int(w.get("lost", 0)))]; if not w.get("gone", []).is_empty(): l.append(Tx.t("mr_gone", "、".join(w.gone.map(RouteUi.name_of))))
	if w.has("saved"): l.append(Tx.t("mr_saved", RouteUi.name_of(w.saved)))
	if not w.get("new", []).is_empty(): l.append(Tx.t("mr_new", "、".join(w.new.map(RouteUi.name_of))))
	if not w.get("up", []).is_empty(): l.append(Tx.t("mr_up", "、".join(w.up.map(RouteUi.name_of))))
	for t: String in l: _said(t)
func _march_relics(D: Dictionary, st: Dictionary) -> void:
	if st.relics.is_empty(): return
	var r := _row(14); for k: String in st.relics: var c := Control.new(); c.custom_minimum_size = Vector2(92, 92); _pic(D.relics[k].pic, Rect2(0, 0, 92, 92), c); r.add_child(c)
func _march_sure() -> void: _new(0.0, 30); _backdrop(0.72); back = app.go_march; _head(Tx.t("mr_drop")); _said(Tx.t("mr_sure")); box.add_child(_btn(Tx.t("mr_drop"), app.march_drop, "plain", Vector2(700, 140), 56)); box.add_child(_btn(Tx.t("back"), app.go_march, "main", Vector2(700, 150), 60))
func _march_lords(D: Dictionary) -> void: ## who leads
	var best: Dictionary = app.save.body.get("march_best", {}); var most := int(best.get("tier", 1)); march_tier = clampi(most if march_tier == 0 else march_tier, 1, most); if not Route.open(D, guide_by, best): guide_by = "yun"
	_new(0.0, 18); _backdrop(0.66); back = app.go_title; _head(Tx.t("mr_title")); _said(Tx.t("mr_intro")); var wide := get_viewport_rect().size.x > get_viewport_rect().size.y; split = box.get_child_count(); var r := _row(18); var i := 0
	for w: String in D.lords:
		if i == 4: r = _row(18)
		i += 1; var shut := not Route.open(D, w, best); r.add_child(RouteUi.Lord.new(w, w == guide_by, shut, func() -> void: app.sfx.play("deny" if shut else "place"); guide_by = guide_by if shut else w; _march_lords(D), int(D.route.need[w])))
	box.add_child(Ui.label(Tx.t("feat_%s_d" % guide_by), 38, Ui.PAPER)); var tops: Callable = app.march_tops(); box.add_child(RouteUi.Army.new(D, ([{"u": "o_" + guide_by, "n": 99, "xp": 0}] + (D.route.men[guide_by] as Array).map(func(u: String) -> Dictionary: return {"u": u, "n": 99, "xp": 0})), tops))
	var gold := int(app.war.s.gold); var g := _row(16); var bill: int = march_gear.reduce(func(a: int, k: String) -> int: return a + int(D.route.gear[k].cost), 0); if bill > gold: march_gear = []; bill = 0
	for k: String in D.route.gear: g.add_child(RouteUi.Gear.new(k, D.route.gear[k], k in march_gear, not k in march_gear and bill + int(D.route.gear[k].cost) > gold, func() -> void: app.sfx.play("coin"); (march_gear.erase(k) if k in march_gear else march_gear.append(k)); _march_lords(D)))
	box.add_child(Ui.label(Tx.t("mg_purse", [gold, bill]), 36, Ui.GOLD if bill > 0 else Ui.MUTED))
	if most > 1: var h := _row(20); var dn := _btn("－", func() -> void: march_tier -= 1; _march_lords(D), "small", Vector2(130, 110), 60); dn.disabled = march_tier <= 1; h.add_child(dn); var tl := Ui.label(Tx.t("tier_n", march_tier), 46, Ui.GOLD, true); tl.custom_minimum_size.x = 360; h.add_child(tl); var up := _btn("＋", func() -> void: march_tier += 1; _march_lords(D), "small", Vector2(130, 110), 60); up.disabled = march_tier >= most; h.add_child(up)
	var q := _row(20); q.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(300, 150), 56)); q.add_child(_btn(Tx.t("mr_begin"), func() -> void: app.march_begin(guide_by, march_tier, march_gear); march_gear = [], "main", Vector2(560, 150), 68)); q.add_child(_btn(Tx.t("road"), app.go_road, "plain", Vector2(300, 150), 50))
func _march_end(D: Dictionary, st: Dictionary) -> void:
	var win: bool = st.phase == "win"; _new(0.0, 26); _backdrop(0.72); back = app.march_drop; var l := Ui.label(Tx.t("mr_end_" + ("win" if win else "lose")), 150, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l)
	if win: l.add_child(Glory.new())
	box.add_child(Ui.Rule.new(700)); _said(Tx.t("mr_end_%s_d" % ("win" if win else "lose"))); box.add_child(Ui.label(Tx.t("mr_far", [int(st.row), st.road.size()]) + "　　" + Tx.t("kills") + "　" + str(int(st.kills)), 48, Ui.PAPER)); if win: box.add_child(RouteUi.Army.new(D, st.army, app.march_tops()))
	_march_relics(D, st); gap(14); box.add_child(_btn(Tx.t("mr_again"), app.march_drop, "main", Vector2(760, 160), 64))
# ---------------------------------------------------------------- the expedition
var school := "B"; var tier := 0
func run_start() -> void:
	_new(0.0, 28); _backdrop(0.62); back = app.go_road; var most := int(app.save.body.runs.tier); tier = most if tier <= 0 or tier > most else tier; _head(Tx.t("run")); box.add_child(Ui.label(Tx.t("run_what"), 40, Ui.PAPER)); box.add_child(Ui.label(Tx.t("run_school"), 54, Ui.GOLD, true)); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 20); box.add_child(r)
	for k: String in Expedition.SCHOOLS: r.add_child(RunUi.School.new(k, k == school, func() -> void: app.sfx.play("place"); school = k; run_start()))
	var first: String = Expedition.SCHOOLS[school][1]; box.add_child(Ui.label(Tx.t("run_first"), 44, Ui.GOLD, true)); var rl := RunUi.Relic.new(first, 9, app.war.s.lead, func() -> void: pass); rl.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(rl)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 26); box.add_child(h); var dn := _btn("－", func() -> void: tier = maxi(1, tier - 1); run_start(), "small", Vector2(140, 120), 64); dn.disabled = tier <= 1; h.add_child(dn); var pl := Ui.Plate.new(Vector2(620, 120)); h.add_child(pl); var tl := Ui.label(Tx.t("tier_full", [tier, 100 + 24 * (tier - 1)]), 44, Ui.PAPER, true); tl.size = Vector2(620, 120); tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; pl.add_child(tl); var up := _btn("＋", func() -> void: tier = mini(most, tier + 1); run_start(), "small", Vector2(140, 120), 64); up.disabled = tier >= most; h.add_child(up)
	box.add_child(Ui.label(Tx.t("tier_note"), 34, Ui.MUTED)); var q := HBoxContainer.new(); q.alignment = BoxContainer.ALIGNMENT_CENTER; q.add_theme_constant_override("separation", 24); box.add_child(q); q.add_child(_btn(Tx.t("back"), app.go_road, "plain", Vector2(330, 160), 60)); q.add_child(_btn(Tx.t("run_go"), func() -> void: app.new_run(school, tier), "main", Vector2(700, 160), 76))
func run_map(e: Expedition) -> void:
	_new(0.0, 18); _backdrop(0.66); back = app.go_road; again = run_map.bind(e); var lying := BattleEnv.turned(get_viewport_rect().size); box.add_child(RunUi.Gate.new(e)); var road := RunUi.Road.new(e, 1900.0, lying); box.add_child(road); var can := e.open().map(func(v: Variant) -> int: return int(v))
	for y in Expedition.ROWS: for c in 3:
		if y == Expedition.ROWS - 1 and c != 1: continue
		var n := RunUi.Node_.new(e, y, c, y == int(e.s.row) + 1 and c in can, func() -> void: app.sfx.play("place"); app.run_do(e.enter.bind(c))); road.add_child(n); n.position = road.spot(y, c) - Vector2(95, 62)
	var held := RunUi.Strip.new(e, func() -> void: app.sfx.play("tap"); run_relics(e)); var q := HBoxContainer.new(); q.alignment = BoxContainer.ALIGNMENT_CENTER; q.add_theme_constant_override("separation", 24); (q if lying else box).add_child(held); box.add_child(q); q.add_child(_btn(Tx.t("back"), app.go_road, "plain", Vector2(420, 126), 54)); q.add_child(_btn(Tx.t("run_drop"), run_sure.bind(e), "plain", Vector2(420, 126), 54))
func run_sure(e: Expedition) -> void: _new(0.0, 40); _backdrop(0.7); back = run_map.bind(e); _head(Tx.t("run_drop")); box.add_child(Ui.label(Tx.t("run_drop_d", e.reward()), 46, Ui.PAPER)); box.add_child(_btn(Tx.t("run_stay"), run_map.bind(e), "main", Vector2(760, 160))); box.add_child(_btn(Tx.t("run_drop"), func() -> void: app.run_do(e.give_up), "plain", Vector2(760, 150)))
func run_relics(e: Expedition) -> void:
	_new(0.0, 16); _backdrop(0.7); back = run_map.bind(e); _head(Tx.t("relics")); for i in e.s.relics.size(): var l := RunUi.Relic.new(e.s.relics[i], i, e.s.lead, func() -> void: pass); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(l)
	if int(e.s.drill) > 0: box.add_child(Ui.label(Tx.t("drilled", 9 * int(e.s.drill)), 42, Ui.GOLD))
	box.add_child(_btn(Tx.t("back"), run_map.bind(e), "plain", Vector2(420, 126), 54))
func run_choice(e: Expedition) -> void:
	_new(0.0, 28); _backdrop(0.62); back = app.go_road; box.add_child(RunUi.Gate.new(e)); _head(Tx.t("relic_pick")); for i in e.s.choice.size(): box.add_child(RunUi.Relic.new(e.s.choice[i], i, e.s.lead, func() -> void: app.sfx.play("enchant"); app.run_do(e.take.bind(i))))
	gap(6); box.add_child(RunUi.Strip.new(e, func() -> void: pass)); var q := HBoxContainer.new(); q.alignment = BoxContainer.ALIGNMENT_CENTER; q.add_theme_constant_override("separation", 24); box.add_child(q); q.add_child(_btn(Tx.t("back"), app.go_road, "plain", Vector2(280, 130), 50)); q.add_child(_btn(Tx.t("relic_skip"), func() -> void: app.run_do(e.skip), "plain", Vector2(736, 130), 48))
func run_event(e: Expedition) -> void:
	_new(0.0, 34); _backdrop(0.62); back = app.go_road; box.add_child(RunUi.Gate.new(e)); var k: String = e.s.event; box.add_child(Scene.new("ev_" + k)); _head(Tx.t("event_" + k)); var d := Ui.label(Tx.t("event_%s_d" % k), 46, Ui.PAPER); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size.x = 960; d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(d); gap(10)
	for o: String in e.options(): var b := _btn(Tx.t("do_" + o), func() -> void: app.run_do(e.answer.bind(o)), "plain", Vector2(1000, 170), 52); b.name = "do_" + o; b.disabled = not e.can(o); box.add_child(b)
	box.add_child(_btn(Tx.t("back"), app.go_road, "plain", Vector2(420, 126), 54))
func run_fight(e: Expedition) -> void:
	var n := e.here(); var st: Dictionary = app.stages[Expedition.ID]; _new(0.0, 26); _vista(st, Expedition.ID, 0.30, n["trait"] == "fog"); back = app.go_road; box.add_child(RunUi.Gate.new(e)); box.add_child(Scene.new("ev_" + (n.t if n.t in ["elite", "boss"] else "fight"))); _head(Tx.t("node_" + n.t)); box.add_child(Ui.label(Tx.t("trait_%s_d" % n["trait"]) if n["trait"] != "" else Tx.t("node_%s_d%s" % [n.t, "" if n.t != "boss" else ("_c" if e.s.school == "C" else "_" + e.lord())]), 44, Color("ffb79a") if n["trait"] != "" else Ui.PAPER))
	if int(e.s.get("spy", 0)) > 0: box.add_child(Ui.label(Tx.t("spied", Expedition.SPIED), 42, Ui.GOLD))
	if int(e.s.get("worn", 0)) > 0: box.add_child(Ui.label(Tx.t("worn", int(e.s.worn)), 42, Ui.GOLD))
	var cnt := {}; for w: Dictionary in st.waves: for f: Array in w.get("foes", []): cnt[f[0]] = int(cnt.get(f[0], 0)) + int(f[2]) * int(f[3])
	if st.mode == "C": for u: Array in st.start: cnt[u[0]] = int(cnt.get(u[0], 0)) + (1 if u[0] in ["hero", "catapult"] else (9 if u.size() > 2 and not u[2] is String else 3))
	var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 16); box.add_child(r)
	for k: String in cnt: var p := Ui.Plate.new(Vector2(258, 330), Color("c0563f", 0.8)); p.top = Color("4a2320", 0.95); r.add_child(p); _pic(("red_" if st.mode == "C" and k != "catapult" else ("foe_" if k != "catapult" else "card_")) + k, Rect2(19, 16, 220, 220), p); var l := Ui.label("%s × %d" % [Tx.t(k), cnt[k]], 36, Ui.PAPER, true); l.size = Vector2(258, 60); _put(l, Vector2(0, 246), p)
	box.add_child(RunUi.Strip.new(e, func() -> void: app.sfx.play("tap"); run_relics(e))); gap(8); box.add_child(_btn(Tx.t("fight"), app.run_battle, "main", Vector2(800, 180), 80)); box.add_child(_btn(Tx.t("back"), app.go_road, "plain", Vector2(420, 126), 54)); box.add_child(Ui.label(Tx.t("fallback_note"), 32, Ui.MUTED))
func run_end(e: Expedition) -> void:
	var won: bool = e.s.end == "won"; _new(0.0, 32); _backdrop(0.55 if won else 0.75); back = app.close_run; var l := Ui.label(Tx.t("run_won" if won else "run_lost"), 170, Color("f7dc94") if won else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); if won: l.add_child(Glory.new())
	box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("run_tally", [int(e.s.row) + 1, int(e.s.wins), int(e.s.kills)]), 50, Ui.PAPER)); box.add_child(Ui.label(Tx.t("relics"), 50, Ui.GOLD, true)); box.add_child(RunUi.Strip.new(e, func() -> void: pass))
	if won and e.s.daily == "" and int(e.s.tier) == int(app.save.body.runs.tier) and int(e.s.tier) < Expedition.TIERS: box.add_child(Ui.label(Tx.t("tier_new", int(e.s.tier) + 1), 54, Ui.GOLD, true))
	var gp := Ui.Plate.new(Vector2(760, 130), Ui.GOLD); box.add_child(gp); var pu := Purse.new(e.reward()); pu.position = Vector2(220, 8); pu.size = Vector2(400, 112); gp.add_child(pu); pu.pay(); gap(10); box.add_child(_btn(Tx.t("run_close"), app.close_run, "main", Vector2(760, 170), 70))
func _bar(left: String, fn: Callable) -> void: # top strip of the campaign screens: a way back, cities held, gold
	var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 20); box.add_child(r); r.add_child(_btn(left, fn, "plain", Vector2(230, 112), 48))
	var w: Campaign = app.war; var p := Ui.Plate.new(Vector2(860, 112), Color(Ui.GOLD, 0.5)); r.add_child(p); _put(Ui.label(Tx.t("cities_held", [w.s.held.size(), Campaign.MAP.size()]), 46, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(44, 26), p)
	var g := Purse.new(int(w.s.gold)); g.position = Vector2(540, 0); g.size = Vector2(300, 112); p.add_child(g)
class Purse extends Control:
	var n: int; var t := 9.0
	func _init(k: int) -> void: n = k; mouse_filter = Control.MOUSE_FILTER_IGNORE; set_process(false)
	func pay() -> void: t = 0.0; set_process(true)
	func _process(dt: float) -> void: t += dt; set_process(t < 2.0); queue_redraw()
	func _draw() -> void: WarUi.coin(self, Vector2(60, 56), 30); draw_string(Ui.sans, Vector2(106, 74), str(int(n * smoothstep(0.7, 1.9, t))), HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Ui.PAPER)
class Roll extends Control: ## the map on a screen turned on its side: larger than the glass, and pulled up and down by the finger
	var room := 0.0; var gone := 0.0; var moved := Callable()
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed: gone = 0.0
		if room < 0.0 and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: gone += absf(e.relative.y); position.y = clampf(position.y + e.relative.y, room, 0.0); moved.call(position.y)
var map_at := NAN ## how far the map was pulled, in heights of the screen; forgotten on the title page
func _enter_city(roll: Roll, id: String) -> void: if roll.gone < 40.0: app.sfx.play("tap"); app.go_preview(id)
func map() -> void:
	_new(0.0, 16, BoxContainer.ALIGNMENT_BEGIN); back = app.go_road; again = map; var w: Campaign = app.war; var vs := get_viewport_rect().size; var f := Control.new(); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.clip_contents = true; add_child(f); move_child(f, 1)
	var bg := ColorRect.new(); bg.color = Color("16180f"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.add_child(bg); var far := TextureRect.new(); far.texture = load("res://assets/ui/war_map.jpg"); far.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; far.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; far.size = vs; far.modulate = Color(0.26, 0.25, 0.24); far.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.add_child(far); var big := maxf(1.0, vs.x / (vs.y * WarUi.MAP_SIZE.x / WarUi.MAP_SIZE.y)); var grown := minf(big, 1.75); var sz := Vector2(vs.y * WarUi.MAP_SIZE.x / WarUi.MAP_SIZE.y, vs.y) * big; var o := Vector2((vs.x - sz.x) * 0.5, 0); var roll := Roll.new(); roll.size = Vector2(vs.x, sz.y); roll.room = vs.y - sz.y; f.add_child(roll)
	var t := TextureRect.new(); t.texture = load("res://assets/ui/war_map.jpg"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = o; t.size = sz; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; roll.add_child(t); var aim := 1.0
	for id: String in Campaign.MAP: var c := WarUi.City.new(id, w, app.may_enter(id), int(w.s.held.get(id, 0)), _enter_city.bind(roll, id)); c.crown = HardStage.done(app.save.body, id); roll.add_child(c); c.scale = Vector2.ONE * grown; c.position = o + WarUi.spot(id) * sz - Vector2(123, 110) * grown; if app.may_enter(id) and not w.held(id): aim = minf(aim, WarUi.spot(id).y)
	roll.position.y = clampf(vs.y * (0.5 - aim * big) if is_nan(map_at) else map_at * vs.y, roll.room, 0.0); roll.moved = func(y: float) -> void: map_at = y / vs.y
	_bar(Tx.t("back"), app.go_road); gap(0, true); var note := Tx.t("map_raid", Tx.t("at_" + w.s.raid)) if w.s.raid != "" else (Tx.t("all_clear") if w.s.held.size() == Campaign.MAP.size() else "")
	if note != "": var p := Ui.Plate.new(Vector2(1000, 96), Color("ff7a4a", 0.8) if w.s.raid != "" else Ui.GOLD); box.add_child(p); var l := Ui.label(note, 42, Color("ffd9a0")); l.size = Vector2(1000, 96); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; p.add_child(l)
	var can: bool = Campaign.TROOPS.any(func(k: String) -> bool: return w.price(k) > 0 and int(w.s.gold) >= w.price(k)); var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 24); box.add_child(hb); hb.add_child(_btn(Tx.t("camp"), app.go_camp, "main" if can else "plain", Vector2(520, 148), 68)); var st := _btn(Tx.t("stand"), app.go_preview.bind("E01"), "plain", Vector2(420, 148), 60); st.disabled = not app.may_enter("E01"); hb.add_child(st)
func camp(from := "") -> void:
	_new(0.80, 20, BoxContainer.ALIGNMENT_BEGIN); _backdrop(0.62); var out: Callable = app.go_map if from == "" else app.go_preview.bind(from); back = out; var w: Campaign = app.war; _bar(Tx.t("back"), out); box.add_child(Ui.label(Tx.t("leads"), 56, Ui.GOLD, true)); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 22); box.add_child(r)
	for l: String in Campaign.LEADS: r.add_child(WarUi.Lead.new(l, w.s.lead == l, w.has_lead(l), Campaign.LEADS[l], Vector2(350, 500), func() -> void: app.sfx.play("place"); w.choose(l); app.keep_war(); camp(from)))
	var d := Ui.label(Tx.t("lead_%s_d" % w.s.lead), 38, Ui.PAPER); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size.x = 1080; d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(d); box.add_child(Ui.label(Tx.t("troops"), 56, Ui.GOLD, true)); box.add_child(Ui.label(Tx.t("troops_sub"), 34, Ui.MUTED))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 20); g.add_theme_constant_override("v_separation", 16); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(g)
	for k: String in Campaign.TROOPS: g.add_child(WarUi.Troop.new(k, w, func() -> void: _train(k, from)))
func _train(k: String, from: String) -> void:
	if app.war.train(k): app.sfx.play("merge"); app.keep_war(); camp(from)
	else: app.sfx.play("deny")
func offer(b: Battle) -> void: # the battle waits; the field stays in sight behind the cards
	_new(0.52, 30); back = app.pause_battle; box.add_child(Ui.label(Tx.t("choose_boon"), 84, Ui.PAPER, true)); box.add_child(Ui.Rule.new()); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 22); box.add_child(r)
	for i in b.offer.size():
		var c := WarUi.Boon.new(b.offer[i], i, b.army.lead, b.attack(), func() -> void: app.take_boon(i)); c.disabled = true; c.modulate = Color(0.55, 0.55, 0.6); r.add_child(c); c.create_tween().tween_callback(func() -> void: c.disabled = false; c.modulate = Color.WHITE).set_delay(TaleHud.CALM) # PG-REQ-274
## Struck gold: every point has a lit and a shaded half. On the result page they land one after another.
class Stars extends Control:
	var n: int; var r: float; var t := 9.0; var land := Callable()
	func _init(k: int, r_: float) -> void: n = k; r = r_; custom_minimum_size = Vector2(r * 9.0, r * 2.6); mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER; set_process(false)
	func arrive(fn: Callable) -> void: t = 0.0; land = fn; set_process(true)
	func _process(dt: float) -> void:
		var was := t; t += minf(dt, 0.05)
		for i in n: if was < 0.45 + i * 0.32 and t >= 0.45 + i * 0.32: land.call()
		if t > 2.0: t = 9.0; set_process(false)
		queue_redraw()
	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x * 0.5 + (i - 1) * r * 2.7, size.y * 0.5 - (r * 0.22 if i == 1 else 0.0)); _star(c, r * 1.12, Color(0.10, 0.11, 0.14, 0.9), Color(0.06, 0.07, 0.09, 0.9), Color(Ui.GOLD, 0.4))
			if i >= n: continue
			var a := t - 0.25 - i * 0.32; if a <= 0.0: continue
			var k := clampf(a / 0.2, 0.0, 1.0); var big := lerpf(2.6, 1.0, k * k) + 0.14 * sin(clampf((a - 0.2) / 0.22, 0.0, 1.0) * PI); var ring := clampf((a - 0.2) / 0.45, 0.0, 1.0)
			if ring > 0.0 and ring < 1.0: draw_arc(c, r * (1.0 + ring * 1.5), 0.0, TAU, 40, Color(1.0, 0.85, 0.45, 0.7 * (1.0 - ring)), r * 0.22 * (1.0 - ring) + 1.0, true)
			_star(c + Vector2(0, r * 0.12), r * 1.16 * big, Color(0, 0, 0, 0.45 * k), Color(0, 0, 0, 0.45 * k), Color(0, 0, 0, 0)); _star(c, r * 1.12 * big, Color(1.0, 0.86, 0.46, k), Color(0.74, 0.44, 0.10, k), Color(1.0, 0.93, 0.66, k))
	func _star(c: Vector2, q: float, hi: Color, lo: Color, edge: Color) -> void:
		var p := PackedVector2Array()
		for k in 11: var a := -PI * 0.5 + k * PI / 5.0; p.append(c + Vector2(cos(a), sin(a)) * (q if k % 2 == 0 else q * 0.45))
		for k in 10: var m := (p[k] + p[k + 1]) * 0.5 - c; var nrm := (p[k + 1] - p[k]).orthogonal().normalized(); nrm *= signf(nrm.dot(m)); draw_colored_polygon(PackedVector2Array([c, p[k], p[k + 1]]), lo.lerp(hi, clampf(0.5 + 0.55 * nrm.dot(Vector2(-0.5, -0.87)), 0.0, 1.0)))
		if edge.a > 0.0: draw_polyline(p, edge, 3.0, true)
class Scene extends Control: ## what is met on the road, in a gilt frame
	var pic: Texture2D
	func _init(n: String) -> void: pic = load("res://assets/ui/%s.jpg" % n); custom_minimum_size = Vector2(1060, 608); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void: var r := Rect2(Vector2.ZERO, custom_minimum_size); draw_rect(r.grow(10), Color("120c06")); draw_rect(r.grow(7), Color("9a7434")); draw_rect(r.grow(3), Color("1c1309")); draw_texture_rect(pic, r, false)
## Light behind the word on a won field: slow rays and a warm glow, no flashing.
class Glory extends Control:
	var t := 0.0
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; show_behind_parent = true; set_anchors_preset(Control.PRESET_FULL_RECT)
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		var c := size * 0.5; var a := clampf(t / 0.7, 0.0, 1.0); var none := Color(1.0, 0.6, 0.2, 0.0)
		for i in 32: var u := Vector2.from_angle(i * TAU / 32.0); var v := Vector2.from_angle((i + 1) * TAU / 32.0); draw_polygon(PackedVector2Array([c, c + u * Vector2(720, 430), c + v * Vector2(720, 430)]), PackedColorArray([Color(1.0, 0.66, 0.26, 0.42 * a), none, none]))
		for i in 22: # uneven, overlapping and faint: light through dust, not a printed sunburst
			var g := i * TAU / 22.0 + 0.16 * sin(i * 5.3) + t * (0.05 if i % 2 == 0 else -0.035); var w := 0.10 + 0.07 * sin(i * 2.4); var far := (820.0 + 170.0 * sin(i * 1.7 + t * 0.5)) * a
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(g - w) * far, c + Vector2.from_angle(g + w) * far]), PackedColorArray([Color(1.0, 0.80, 0.42, (0.10 + 0.06 * sin(i * 3.1 + t * 0.6)) * a), none, none]))
func preview(id: String) -> void:
	var st: Dictionary = app.stages[id]; _new(0.70, 22); _vista(st, id, 0.30); back = app.go_map; var cw: Campaign = app.war; box.add_child(Ui.label(Tx.t("preview_raid" if cw.s.raid == id else (("preview_boss_c" if st.mode == "C" else "preview_boss") if st.has("boss") else "preview")), 46, Ui.GOLD, true)); _head(Tx.t("at_" + id)); box.add_child(Ui.label(Tx.t(id) + "  " + Tx.t(id + "_sub"), 40, Ui.PAPER)); box.add_child(Ui.label(Tx.t("goal" if not st.has("endless") else "goal_stand") if st.mode != "C" else Tx.t("goal_c", [int(st.time) / 60, int(st.time) % 60, int(st.time * 0.6)]), 40, Ui.MUTED)); box.add_child(Ui.label(Tx.t("hour_" + BattleEnv.hour(id, int(st.get("seed", 0)))), 38, Ui.GOLD)); var cnt := {}; var order := []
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
		var d := Ui.label(Ui.even(Tx.t(("red_" if st.mode == "C" else "") + k + "_d"), 7), 33, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size.x = 250; _put(d, Vector2(254, 164), p)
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
	if cw.held(id) and cw.s.raid != id and HardStage.RULES.has(id): _hard(id)
	gap(4); var r := HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 28); box.add_child(r); r.add_child(_btn(Tx.t("back"), app.go_map, "plain", Vector2(330, 168), 56)); r.add_child(_btn(Tx.t("march"), app.start_stage.bind(id), "main", Vector2(724, 168), 80))
func paused() -> void:
	_new(0.66); back = app.unpause; _head(Tx.t("paused")); gap(20)
	for b: Array in [["resume", app.unpause, "main"], ["restart", app.restart, "plain"], ["book", book.bind(true), "plain"], ["settings", app.go_settings.bind(true), "plain"], ["quit", app.quit_battle, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
## What a realm is good at (PG-REQ-241)
const CREED_PICS := {"farm": "res_food", "horse": "card_cavalry", "bow": "card_archer", "shield": "card_guard", "trade": "mark_market", "siege": "card_catapult"}
func creeds(then: Callable) -> void:
	_new(0.0, 22); _backdrop(0.68); back = then; _head(Tx.t("creed")); box.add_child(Ui.label(Tx.t("creed_how"), 42, Ui.PAPER)); split = 3; var now: String = app.realm_creed()
	for k: String in CREED_PICS:
		var can := Wars.creed_open(app._realm_conf(), app.save.body, k); var q := _tile(Tx.t("c_" + k), Tx.t("c_%s_d" % k) if can else Tx.t("w_creed_shut", Tx.t("w_" + app._realm_conf().wars.creeds[k])), CREED_PICS[k], app.choose_creed.bind(k, then), "main" if k == now else "plain", Vector2(1080, 220)); q.disabled = not can; box.add_child(q)
	gap(10); box.add_child(_btn(Tx.t("back"), then, "plain", Vector2(420, 140), 56))
func _creed_tile(then: Callable) -> void: var k: String = app.realm_creed(); box.add_child(_tile(Tx.t("creed_is", Tx.t("c_" + k)), Tx.t("c_%s_d" % k), CREED_PICS[k], creeds.bind(then), "plain", Vector2(1080, 200)))
func _creed_line(ours: String, theirs: String) -> void:
	if ours != "" and theirs == "": box.add_child(Ui.label(Tx.t("creed_is", Tx.t("c_" + ours)), 44, Ui.GOLD, true)) # an enemy without a policy
	elif ours != "": box.add_child(Ui.label(Tx.t("creed_both", [Tx.t("c_" + ours), Tx.t("c_" + theirs)]), 44, Ui.GOLD, true)); box.add_child(Ui.label(Tx.t("creed_foe_d", Tx.t("c_%s_d" % theirs)), 38, Ui.MUTED))
## Merits and the orders of the day (PG-REQ-242)
class Merit extends Control: ## one thing to strive for: its name, how far it has come, what it pays
	var t: String; var have: int; var need: int; var gold: int; var taken: bool
	func _init(t_: String, h: int, n: int, g: int, d: bool) -> void: t = t_; have = mini(h, n); need = n; gold = g; taken = d; custom_minimum_size = Vector2(1080, 156); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var ripe := have >= need and not taken; Ui.frame(self, "fr_panel", Rect2(Vector2.ZERO, size), Color(1.15, 1.08, 0.9) if ripe else (Color(0.6, 0.62, 0.66) if taken else Color(0.85, 0.87, 0.92)), 40.0)
		draw_string(Ui.serif, Vector2(44, 68), t, HORIZONTAL_ALIGNMENT_LEFT, 700, 48, Ui.PAPER if not taken else Ui.MUTED); Ui.gauge(self, Rect2(44, 98, 520, 24), float(have) / need, Color("d9ac52") if not taken else Color("6f7480")); draw_string(Ui.sans, Vector2(588, 122), "%d / %d" % [have, need], HORIZONTAL_ALIGNMENT_LEFT, 220, 34, Ui.MUTED)
		if taken: Ui.text(self, Ui.sans, Tx.t("m_taken"), Vector2(930, 78), 42, Ui.MUTED)
		elif not ripe: WarUi.coin(self, Vector2(868, 78), 24); draw_string(Ui.sans, Vector2(906, 94), str(gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("f0cf7a"))
const RANK_PICS: Array[String] = ["card_light", "card_archer", "card_guard", "card_cavalry", "card_hero", "card_general", "lead_su"]
func _merit(t: String, h: int, n: int, g: int, d: bool, fn: Callable) -> void:
	var m := Merit.new(t, h, n, g, d); m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(m)
	if h >= n and not d: var q := _btn(Tx.t("m_take", g), fn, "main", Vector2(270, 112), 42); q.position = Vector2(790, 22); q.size = Vector2(270, 112); m.add_child(q)
func merits(tab: String) -> void:
	_new(0.0, 20); _backdrop(0.70); back = app.go_title; var B: Dictionary = app.save.body; var r := Merits.rank(B); var h: int = B.get("merits", {}).size(); _head(Tx.t("merits"))
	var p := Ui.Plate.new(Vector2(1080, 220), Color(Ui.GOLD, 0.7)); box.add_child(p); _pic(RANK_PICS[r], Rect2(30, 14, 192, 192), p); _put(Ui.label(Tx.t("rank_%d" % r), 72, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(256, 26), p)
	_put(Ui.label(Tx.t("rank_next", [int(Merits.RANKS[r + 1]) - h, Tx.t("rank_%d" % (r + 1))]) if r + 1 < Merits.RANKS.size() else Tx.t("rank_top"), 40, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(258, 132), p); var pu := Purse.new(int(app.war.s.gold)); pu.position = Vector2(770, 10); pu.size = Vector2(300, 112); p.add_child(pu)
	var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 12); box.add_child(hb)
	for k: String in ["day"] + Merits.LIST.keys(): hb.add_child(_btn(Tx.t("m_tab_" + k), merits.bind(k), "main" if k == tab else "plain", Vector2(128, 112), 40))
	split = box.get_child_count()
	if tab == "day":
		for i in 3: var o: Array = Merits.ORDERS[int(B.orders.pick[i])]; _merit(Tx.t("o_" + o[0], int(o[1])), Merits.done(B, i), int(o[1]), Merits.PAY, Merits.ended(B, i), app.obey.bind(i))
		box.add_child(Ui.label(Tx.t("m_day_how"), 40, Ui.MUTED))
	else:
		for m: Array in Merits.LIST[tab]: _merit(Tx.t("m_" + m[1], int(m[2])), Merits.count(B, m[1]), int(m[2]), int(m[3]), Merits.got(B, m[0]), app.claim.bind(m[0], tab))
	gap(16, true); box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 140), 56))
## The strategy mode: its pause and its last page
## The wars, land by land (PG-REQ-243): a road over the field itself, a mark for each war on it.
const GOAL_PICS := {"crown": "spoil_flag", "raid": "card_cavalry", "race": "rally", "raze": "el_fire", "scorch": "way_fire", "plunder": "spoil_grain", "guard": "spoil_flag", "keep": "city_red_keep", "carts": "card_stores", "boats": "card_stores", "last": "mark_tower", "hold": "spoil_flag", "lord": "foe_general"}
func _tight(n: String) -> Texture2D: ## a picture cut to a square about what is drawn on it
	if not n in ["spoil_flag", "foe_general"]: return Ui.art(n)
	var a := Ui.art(n); var im := a.get_image(); if im.is_compressed(): im.decompress()
	var u := Rect2(im.get_used_rect()); var m := maxf(u.size.x, u.size.y) * 1.04; var q := AtlasTexture.new(); q.atlas = a; q.region = Rect2(u.get_center() - Vector2.ONE * m * 0.5, Vector2.ONE * m); return q
class WarMark extends Ui.Btn:
	var w: Dictionary; var stars: int; var now: bool; var pic: Texture2D; var crown := false ## the trial is won as well
	func _init(war: Dictionary, got: int, open: bool, next: bool, picture: Texture2D, fn: Callable) -> void: super("", fn, "city", Vector2(300, 300), 38); w = war; stars = got; now = next; pic = picture; name = w.id; t = Tx.t("w_" + w.id); disabled = not open
	func _process(_d: float) -> void: if now: queue_redraw()
	func _draw() -> void:
		var c := Vector2(150, 108); var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004); var rr := 92.0 if not is_pressed() else 86.0; var great: bool = w.goal.type == "lord" or w.id in ["K5", "R5", "L5"]
		if now: for k in 3: Ui.disc(self, c, rr + 34.0 - k * 9.0 + beat * 9.0, Color(Ui.GOLD, 0.13 + 0.05 * beat))
		Ui.disc(self, c + Vector2(0, 7), rr + 6.0, Color(0, 0, 0, 0.5)); Ui.disc(self, c, rr, Color("4a4d55") if disabled else (Color("d6a548") if stars > 0 or now else Color("9a7434"))); Ui.disc(self, c, rr - 8.0, Color("20232b") if disabled else (Color("24457c") if stars > 0 else Color("6a231c")))
		var s := (rr - 14.0) * 2.0; draw_texture_rect(pic, Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(0.30, 0.31, 0.35) if disabled else Color.WHITE)
		if crown: draw_arc(c, rr + 9.0, 0.0, TAU, 48, Color("ff7a3a"), 7.0, true); Ui.disc(self, c + Vector2(70, -66), 32.0, Color("2a0f0c")); Ui.diamond(self, c + Vector2(70, -66), 22, Color("ff7a3a"))
		if great and not disabled: draw_arc(c, rr + 9.0, 0.0, TAU, 48, Color("f7dc94"), 5.0, true)
		var fs := 42; var tw := Ui.serif.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 40.0; draw_rect(Rect2(150 - tw * 0.5, 206, tw, 56), Color(0.04, 0.05, 0.07, 0.84)); draw_rect(Rect2(150 - tw * 0.5, 206, tw, 3), Color("6fa8ea") if stars > 0 else (Color("d2553f") if not disabled else Color("555861"))); Ui.text(self, Ui.serif, t, Vector2(150, 234), fs, Ui.PAPER if not disabled else Ui.MUTED)
		if stars > 0: for i in 3: Ui.diamond(self, Vector2(150 + (i - 1) * 34, 282), 12, Ui.GOLD if i < stars else Color(0, 0, 0, 0.65))
class WarRoad extends Control:
	const AT := [Vector2(170, 960), Vector2(610, 850), Vector2(930, 600), Vector2(470, 430), Vector2(800, 160)]
	var far: int ## how many of the five are won
	var many: int
	func _init(done: int, n := 5) -> void: far = done; many = n; custom_minimum_size = Vector2(1100, 1160); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var cv := Curve2D.new()
		for i in many: var into: Vector2 = (AT[mini(i + 1, many - 1)] - AT[maxi(i - 1, 0)]) * 0.17; cv.add_point(AT[i], -into, into)
		for i in many - 1:
			var gone := i < far
			for q in 9: var u := cv.sample(i, (q + 0.5) / 9.0); var v := (cv.sample(i, (q + 0.9) / 9.0) - u).normalized() * 15.0; draw_line(u - v + Vector2(0, 5), u + v + Vector2(0, 5), Color(0, 0, 0, 0.5), 15.0); draw_line(u - v, u + v, Color("e8bd62") if gone else Color(0.80, 0.80, 0.78, 0.55), 11.0)
func realms(R: Dictionary, land: String, kept: String) -> void:
	var B: Dictionary = app.save.body; _new(0.0, 22); _vista({"scene": land, "mode": "B"}, "", 0.34); back = app.go_title; _head(Tx.t("w_land_" + land)); var ch := Wars.LANDS.find(land)
	var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 11); box.add_child(hb)
	for i in Wars.LANDS.size(): var l: String = Wars.LANDS[i]; var q := _btn(Tx.t("w_chapter_%d" % i), app.go_realms.bind(l), "main" if l == land else "plain", Vector2(128, 116), 36); q.disabled = not Wars.open(R, B, R.wars.land[l][0].id); hb.add_child(q)
	box.add_child(Ui.label(Tx.t("w_land_%s_d" % land), 42, Ui.PAPER))
	if kept != "": box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_boss", app.go_realm.bind("", kept), "main", Vector2(1080, 170)))
	split = box.get_child_count(); var list: Array = R.wars.land[land]; var front := Wars.front(R, B); var road := WarRoad.new(list.filter(func(w: Dictionary) -> bool: return Wars.won(B, w.id)).size()); box.add_child(road)
	for i in 5: var w: Dictionary = list[i]; var m := WarMark.new(w, Wars.stars(B, w.id), Wars.open(R, B, w.id), w.id == front, _tight("city_blue_keep" if w.goal.type == "keep" and Wars.won(B, w.id) else GOAL_PICS[w.goal.type]), func() -> void: app.sfx.play("tap"); app.go_war_page(w.id)); m.crown = Wars.steeled(B, w.id) > 0; m.size = m.custom_minimum_size; m.position = WarRoad.AT[i] - Vector2(150, 108); road.add_child(m)
	var can := Wars.reign_open(B); var t := _tile(Tx.t("empire" if Reign.can_great(B) else "reign"), Tx.t(("empire_sub" if Reign.can_great(B) else "reign_sub") if can else "w_reign_shut"), "ic_realm", app.go_reign, "plain", Vector2(1080, 170)); t.disabled = not can; box.add_child(t)
	var hq := HBoxContainer.new(); hq.alignment = BoxContainer.ALIGNMENT_CENTER; hq.add_theme_constant_override("separation", 20); box.add_child(hq)
	hq.add_child(_btn(Tx.t("creed"), creeds.bind(app.go_realms.bind(land)), "plain", Vector2(346, 130), 52)); hq.add_child(_btn(Tx.t("rb"), realm_book.bind(app.go_realms.bind(land)), "plain", Vector2(346, 130), 52)); hq.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(346, 130), 52))
class Hard extends Control: ## how hard a war is, one to five swords' worth
	var n: int
	func _init(k: int) -> void: n = k; custom_minimum_size = Vector2(260, 44); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void: for i in 5: Ui.diamond(self, Vector2(22 + i * 46, 24), 17, (Color("e8bd62") if n < 4 else Color("ee6a48")) if i < n else Color(1, 1, 1, 0.14))
func _shield_line(w: Dictionary, i: int) -> String:
	if w.has("hero"): return _tale_line(w, i)
	if i == 0: return Wars.aim(w.goal)
	if i == 1: return Tx.t("w_star_kills", int(w.par)) if w.goal.type in ["last", "guard"] else Tx.t("w_star_time", Tx.clock(int(w.par)))
	return Tx.t("w_star_keep", int(float(app._realm_conf().wars.par_keep) * 100.0))
func _shields(w: Dictionary, bits: int) -> void: ## the three things a war can be won for, and which of them are done
	var p := Ui.Plate.new(Vector2(1080, 250), Color(Ui.GOLD, 0.6)); box.add_child(p)
	for i in 3: var on := bits >> i & 1; var d := Pip.new(on == 1); d.position = Vector2(36, 24 + i * 70); d.size = Vector2(60, 60); p.add_child(d); _put(Ui.label(_shield_line(w, i), 46, Ui.PAPER if on or bits == 0 else Ui.MUTED, i == 0, HORIZONTAL_ALIGNMENT_LEFT), Vector2(112, 24 + i * 70), p)
class Pip extends Control:
	var on: bool
	func _init(o: bool) -> void: on = o; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void: Ui.diamond(self, Vector2(30, 32), 21, Ui.GOLD if on else Color(1, 1, 1, 0.16))
func war_page(R: Dictionary, id: String) -> void:
	var w := Wars.war(R, id); var land := Wars.land_of(id); var B: Dictionary = app.save.body; _new(0.0, 22); _vista({"scene": land, "mode": "B"}, "", 0.46, false, w.sky); var home_: Callable = app.go_realms.bind(land); back = home_
	box.add_child(Ui.label(Tx.t("w_nth", [Tx.t("w_land_" + land), int(id.substr(1))]), 46, Ui.GOLD, true)); _head(Tx.t("w_" + id)); box.add_child(Ui.label(Tx.t("w_%s_d" % id), 44, Ui.PAPER)); gap(8); _shields(w, int(B.get("wars", {}).get(id, 0)))
	var p := Ui.Plate.new(Vector2(1080, 380), Color("c0563f", 0.8)); p.top = Color("4a2320", 0.95); box.add_child(p); _pic("foe_general", Rect2(14, 20, 300, 340), p); var x := 330.0
	_put(Ui.label(Tx.t("r_foe_" + w.foe), 68, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(x, 26), p); var hd := Hard.new(int(w.hard)); hd.position = Vector2(x + 210, 52); hd.size = hd.custom_minimum_size; p.add_child(hd)
	var rows := [Tx.t("r_foe_%s_d" % w.foe), Tx.t("creed_is", Tx.t("c_" + w.creed)) if w.creed != "" else Tx.t("w_no_creed"), Tx.t("w_field", [Tx.t("r_land_" + land), Tx.t("hour_" + w.sky) + (Tx.t("w_turning") if Realm.turning(app._realm_conf(), String(w.id)) else "")])]
	if w.creed != "": rows.insert(2, Tx.t("c_%s_d" % w.creed))
	if w.has("gifts"): rows.append(Tx.t("w_gifts", "、".join((w.gifts as Array).map(func(g: String) -> String: return Tx.t("g_" + g)))))
	elif w.has("troops"): rows.append(Tx.t("w_troops"))
	for i in rows.size(): _put(Ui.label(rows[i], 36, Ui.PAPER if i == 0 else Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(x, 122 + i * 48), p)
	split = box.get_child_count(); _creed_tile(app.go_war_page.bind(id)); var fresh := not Wars.won(B, id); var un: Array = R.wars.creeds.keys().filter(func(k: String) -> bool: return R.wars.creeds[k] == id)
	var pay := Tx.t("w_pay", int(w.pay) if fresh else int(float(w.pay) * float(R.wars.again))); if fresh and not un.is_empty(): pay += "　" + Tx.t("w_opens", Tx.t("c_" + un[0]))
	if fresh and id == "V5": pay += "　" + Tx.t("w_opens_reign")
	if not fresh: var done := Wars.steeled(B, id) > 0; _again(Tx.t("w_steel_done" if done else "w_steel_new", int(float(w.pay) * float(R.wars.steel.again if done else R.wars.steel.pay))), Tx.t("w_steel_" + land), Tx.t("w_steel"), app.go_war.bind(id, true))
	box.add_child(Ui.label(pay, 46, Ui.GOLD, true)); gap(10); box.add_child(_btn(Tx.t("fight"), app.go_war.bind(id), "main", Vector2(760, 180), 76)); box.add_child(_btn(Tx.t("back"), home_, "plain", Vector2(420, 140), 56))
const GIFT_PICS := {"till": "res_food", "mail": "card_guard", "edge": "way_blade", "stone": "way_wall", "store": "spoil_chest", "arrows": "mark_tower", "drill": "mark_drill", "tax": "res_gold", "road": "mark_market", "van": "spoil_flag"}
func _gift_row(l: Array, head: String, c: Color) -> void: ## small pictures with their names, five to a row
	if l.is_empty(): return
	box.add_child(Ui.label(Tx.t(head), 44, c, true)); var row: HBoxContainer
	for i in l.size():
		if i % 5 == 0: row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 16); box.add_child(row)
		var p := Ui.Plate.new(Vector2(200, 190), Color(c, 0.5)); row.add_child(p); _trim(GIFT_PICS[l[i]], Rect2(45, 14, 110, 104), p) if GIFT_PICS[l[i]].begins_with("spoil") else _pic(GIFT_PICS[l[i]], Rect2(45, 10, 110, 110), p); var t := Ui.label(Tx.t("g_" + l[i]), 40, Ui.PAPER, true); t.size = Vector2(200, 50); _put(t, Vector2(0, 126), p)
class Road extends Control: ## the six wars of a reign: won, next, still to come
	var at: int; var many: int
	func _init(a: int, m: int) -> void: at = a; many = m; custom_minimum_size = Vector2(1080, 150); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var gap_ := size.x / many; var y := 66.0
		draw_line(Vector2(gap_ * 0.5, y), Vector2(size.x - gap_ * 0.5, y), Color(Ui.PAPER, 0.25), 8.0); if at > 0: draw_line(Vector2(gap_ * 0.5, y), Vector2(gap_ * (minf(at, many - 1) + 0.5), y), Ui.GOLD, 8.0)
		for i in many:
			var c := Vector2(gap_ * (i + 0.5), y); var r := 46.0 if i == at else 36.0
			draw_circle(c, r, Color(0.08, 0.11, 0.19)); draw_arc(c, r, 0, TAU, 40, Ui.GOLD if i <= at else Color(Ui.PAPER, 0.35), 6.0, true)
			if i < at: draw_polyline(PackedVector2Array([c + Vector2(-16, 0), c + Vector2(-4, 13), c + Vector2(18, -13)]), Ui.GOLD, 8.0, true)
			else: Ui.text(self, Ui.serif, str(i + 1), c, 44, Ui.PAPER if i == at else Color(Ui.PAPER, 0.45))
func reign(S: Dictionary, kept: String) -> void:
	_new(0.0, 24); _backdrop(0.68); back = app.go_realms; var great: bool = S.get("great", Reign.can_great(app.save.body) if S.is_empty() else false); _head(Tx.t("empire" if great else "reign")); var R: Dictionary = app._realm_conf()
	if S.is_empty():
		for k: String in ["empire_how" if great else "reign_how_1", "reign_how_2", "reign_how_3"]: box.add_child(Ui.label(Tx.t(k), 46, Ui.PAPER))
		if int(app.save.body.get("reigns", 0)) > 0: box.add_child(Ui.label(Tx.t("reign_done", int(app.save.body.reigns)), 46, Ui.GOLD, true))
		gap(20); _creed_tile(app.go_reign); box.add_child(_btn(Tx.t("empire_begin" if great else "reign_begin"), app.reign_begin, "main", Vector2(760, 170), 68)); box.add_child(_btn(Tx.t("back"), app.go_realms, "plain", Vector2(420, 140), 56)); return
	var many: int = Reign.plan(R, S).road.size(); box.add_child(Road.new(int(S.step), many)); var secs := int(S.time)
	if S.end != "":
		box.add_child(Ui.label(Tx.t("reign_" + S.end), 110, Color("f7dc94") if S.end == "won" else Color("e08a78"), true)); box.add_child(Ui.label(Tx.t("reign_tally", [int(S.step), secs / 60, secs % 60]), 48, Ui.PAPER)); _gift_row(S.gifts, "reign_ours", Ui.GOLD)
		gap(20); box.add_child(_btn(Tx.t("reign_leave"), app.reign_close, "main", Vector2(760, 170), 64)); return
	if not S.offer.is_empty():
		box.add_child(Ui.label(Tx.t("reign_pick"), 56, Ui.GOLD, true)); split = box.get_child_count()
		for i in S.offer.size(): box.add_child(_tile(Tx.t("g_" + S.offer[i]), Tx.t("g_%s_d" % S.offer[i]), GIFT_PICS[S.offer[i]], func() -> void: app.sfx.play("enchant"); app.reign_take(i), "plain", Vector2(1080, 230)))
		_gift_row(S.gifts, "reign_ours", Ui.GOLD); return
	var w := Reign.war(R, S); var fl := HBoxContainer.new(); fl.alignment = BoxContainer.ALIGNMENT_CENTER; fl.add_theme_constant_override("separation", 10); box.add_child(fl)
	for i in int(R.reign.flags): var p := Control.new(); p.custom_minimum_size = Vector2(120, 130); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(p); _trim("spoil_flag", Rect2(0, 0, 120, 130), p, 1.0 if i < int(S.flags) else 0.18)
	box.add_child(Ui.label(Tx.t("reign_flags", int(S.flags)), 42, Ui.MUTED)); _gift_row(S.gifts, "reign_ours", Ui.GOLD); split = box.get_child_count()
	box.add_child(Ui.label(Tx.t("reign_next", [int(S.step) + 1, Tx.t("r_land_" + w[1]), Tx.t("r_foe_" + w[0])]), 66, Ui.PAPER, true)); box.add_child(Ui.label(Tx.t("r_foe_%s_d" % w[0]) + "　" + Tx.t("r_level_%d" % int(w[2])), 44, Ui.MUTED)); if w.size() > 3: box.add_child(Ui.label(Wars.aim(w[3]), 52, Ui.GOLD, true))
	_gift_row(Reign.theirs(R, S), "reign_theirs", Color("f0937e")); _creed_line(S.get("creed", ""), Reign.rival(R, S))
	gap(20); var on: Realm = Realm.thaw(kept, R) if kept != "" else null; var mine := on != null and on.reign == int(S.step)
	box.add_child(_btn(Tx.t("resume_battle" if mine else "fight"), app.go_realm.bind("", kept) if mine else app.reign_fight, "main", Vector2(760, 180), 76)); box.add_child(_btn(Tx.t("back"), app.go_realms, "plain", Vector2(420, 140), 56))
# ---------------------------------------------------------------- the hero story
static func speaker(who: String) -> String: return Tx.t(("lead_" if who in ["huo", "su", "yue", "cang"] else ("t_lord_" if who in ["fire", "frost", "thunder"] else "t_")) + who)
const TALE_PICS := {"keep": "city_red_keep", "last": "mark_tower", "hold": "spoil_flag", "duel": "foe_general", "escort": "card_stores", "bring": "card_peasant", "burn": "way_fire", "boats": "card_stores", "flags": "spoil_flag"}
func _tale_line(w: Dictionary, i: int) -> String:
	if i == 0: return Tx.t("w_goal_rings" if w.goal.type == "hold" else "w_goal_" + w.goal.type, {"boats": [int(w.goal.get("n", 0)), int(w.goal.get("let", 0))], "hold": [int(w.goal.get("n", 0)), int(w.goal.get("secs", 0))], "duel": int(w.goal.get("n", 0)), "escort": int(w.goal.get("n", 0)), "bring": int(w.goal.get("n", 0)), "flags": int(w.goal.get("n", 0)), "burn": [Tx.clock(int(w.goal.get("secs", 0))), int(w.goal.get("n", 0))], "last": Tx.clock(int(w.goal.get("secs", 0)))}.get(w.goal.type))
	if i == 2 and w.has("team"): return Tx.t("t_star_fall3")
	if i == 1: return Tx.t("t_star_level", int(w.par)) if w.goal.type == "last" else Tx.t("w_star_time", Tx.clock(int(w.par)))
	return Tx.t("t_star_fall")
func tales(T: Dictionary, hero: String) -> void: ## a chapter to each commander, one for the three together, and the road home
	var B: Dictionary = app.save.body; var list: Array = T.wars.filter(func(w: Dictionary) -> bool: return w.hero == hero); var front := Tale.front(T, B); _new(0.0, 22); _vista({"scene": list[0].land, "mode": "B"}, "", 0.40, false, list[0].sky); back = app.go_title; _head(Tx.t("tale"))
	var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 20); box.add_child(hb)
	var tabs: Array = T.heroes.keys() + ["all", "road", "flag"]; hb.add_theme_constant_override("separation", 14); for h: String in tabs: var first: String = T.wars.filter(func(w: Dictionary) -> bool: return w.hero == h)[0].id; var q := _btn(Tx.t("t_ch_" + h), app.go_tales.bind(h), "main" if h == hero else "plain", Vector2(142, 116), 40); q.disabled = not Tale.open(T, B, first); hb.add_child(q)
	box.add_child(Ui.label(Tx.t("t_ch_%s_d" % hero), 42, Ui.PAPER))
	if B.get("tale_war", "") != "": box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_boss", app.wake_tale, "main", Vector2(1080, 170)))
	split = box.get_child_count(); var road := WarRoad.new(list.filter(func(w: Dictionary) -> bool: return Tale.won(B, w.id)).size(), 4); box.add_child(road); _faces(hero, Rect2(640, -10, 460, 460), road)
	for i in 4: var w: Dictionary = list[i]; var m := WarMark.new(w, Tale.stars(B, w.id), Tale.open(T, B, w.id), w.id == front, _tight("city_blue_keep" if w.goal.type == "keep" and Tale.won(B, w.id) else TALE_PICS[w.goal.type]), func() -> void: app.sfx.play("tap"); app.go_tale_page(w.id)); m.crown = Tale.tried(B, w.id); m.size = m.custom_minimum_size; m.position = WarRoad.AT[i] - Vector2(150, 108); road.add_child(m)
	if Trek.can(B): box.add_child(_tile(Tx.t("trek"), Tx.t("trek_sub"), "way_fire", app.go_trek, "plain", Vector2(1080, 170)))
	elif front == "": box.add_child(Ui.label(Tx.t("t_all"), 48, Ui.GOLD, true))
	box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 130), 52))
func _boons(l: Array) -> void:
	if l.is_empty(): return
	box.add_child(Ui.label(Tx.t("trek_ours"), 44, Ui.GOLD, true)); var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 14); box.add_child(row)
	for k: String in l: var p := Ui.Plate.new(Vector2(200, 190), Color(Ui.GOLD, 0.5)); row.add_child(p); _pic(_boon_pic(k), Rect2(45, 10, 110, 110), p); var q := Ui.label(Tx.t("t_p_" + k), 40, Ui.PAPER, true); q.size = Vector2(200, 50); _put(q, Vector2(0, 126), p)
static func _boon_pic(k: String) -> String: return "res_gold" if k == "purse" else TaleHud.PERK_PICS[k]
func trek(T: Dictionary, S: Dictionary) -> void: ## the road of beacons: how it goes, what was won, the next battle
	_new(0.0, 22); _backdrop(0.68); back = app.go_tales; _head(Tx.t("trek")); var B: Dictionary = app.save.body
	if S.is_empty():
		for k: String in ["trek_how_1", "trek_how_2", "reign_how_3"]: box.add_child(Ui.label(Tx.t(k), 46, Ui.PAPER))
		if int(B.get("treks", 0)) > 0: box.add_child(Ui.label(Tx.t("trek_done", int(B.treks)), 46, Ui.GOLD, true))
		gap(20); box.add_child(_btn(Tx.t("trek_begin"), app.trek_begin, "main", Vector2(760, 170), 68)); box.add_child(_btn(Tx.t("back"), app.go_tales, "plain", Vector2(420, 140), 56)); return
	box.add_child(Road.new(int(S.step), T.trek.road.size())); var secs := int(S.time)
	if S.end != "":
		box.add_child(Ui.label(Tx.t("trek_" + S.end), 110, Color("f7dc94") if S.end == "won" else Color("e08a78"), true)); box.add_child(Ui.label(Tx.t("reign_tally", [int(S.step), secs / 60, secs % 60]), 48, Ui.PAPER)); _boons(S.gifts)
		gap(20); box.add_child(_btn(Tx.t("reign_leave"), app.trek_close, "main", Vector2(760, 170), 64)); return
	if not S.offer.is_empty():
		box.add_child(Ui.label(Tx.t("trek_pick"), 56, Ui.GOLD, true)); split = box.get_child_count()
		for i in S.offer.size(): box.add_child(_tile(Tx.t("t_p_" + S.offer[i]), Tx.t("t_p_%s_d" % S.offer[i]), _boon_pic(S.offer[i]), func() -> void: app.sfx.play("enchant"); app.trek_take(i), "plain", Vector2(1080, 230)))
		_boons(S.gifts); return
	var w := Trek.war(T, S); var fl := HBoxContainer.new(); fl.alignment = BoxContainer.ALIGNMENT_CENTER; fl.add_theme_constant_override("separation", 10); box.add_child(fl)
	for i in int(T.trek.flags): var p := Control.new(); p.custom_minimum_size = Vector2(120, 130); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(p); _trim("spoil_flag", Rect2(0, 0, 120, 130), p, 1.0 if i < int(S.flags) else 0.18)
	box.add_child(Ui.label(Tx.t("reign_flags", int(S.flags)), 42, Ui.MUTED)); _boons(S.gifts); split = box.get_child_count()
	var g := Ui.Plate.new(Vector2(1080, 400), Color(Ui.GOLD, 0.6)); box.add_child(g); _faces(String(T.trek.guest.who) if Trek.called(S) and not w.has("team") else String(w.hero), Rect2(20, 40, 320, 320), g)
	for l: Array in [[Tx.t("trek_nth", int(S.step) + 1), 44, Ui.GOLD, 36], [Tx.t("w_" + w.id), 72, Ui.PAPER, 92], [_tale_line(w, 0), 48, Ui.GOLD, 190], ["" if not w.has("dawn") else Tx.t("trek_dawn", Tx.clock(int(w.dawn))), 42, Ui.PAPER, 254], [Tx.t("t_no_lord") if w.lord == "" else Tx.t("trek_foe", "、".join((w.get("lords", [w.lord]) as Array).map(func(k: String) -> String: return Tx.t("t_lord_" + k)))), 42, Color("f0937e"), 316]]: _put(Ui.label(l[0], l[1], l[2], true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(370, l[3]), g)
	gap(20); var on: Tale = Tale.wake(String(B.get("tale_war", "")), app._realm_conf(), T) if B.get("tale_war", "") != "" else null; var mine: bool = on != null and on.war == w.id
	if not mine and Trek.may_call(T, S, B): var c_ := Trek.called(S); var all_: bool = w.has("team"); var gq := _tile(Tx.t("trek_send_back", Tx.t("lead_" + w.hero)) if c_ and not all_ else Tx.t("trek_stay" if c_ else ("trek_join" if all_ else "trek_call")), Tx.t("trek_called_d" if c_ else ("trek_join_d" if all_ else "trek_call_d")), "lead_" + (w.hero if c_ and not all_ else String(T.trek.guest.who)), app.trek_call, "plain", Vector2(1080, 170)); box.add_child(gq); box.move_child(gq, box.get_child_count() - 2)
	box.add_child(_btn(Tx.t("resume_battle" if mine else "fight"), app.wake_tale if mine else app.trek_fight, "main", Vector2(760, 180), 76)); box.add_child(_btn(Tx.t("back"), app.go_tales, "plain", Vector2(420, 140), 56))
func _faces(hero: String, at: Rect2, to: Control) -> void: ## one commander, or the three together
	if hero not in ["all", "road", "flag"]: _pic("lead_" + hero, at, to); return
	var s := at.size * 0.66; for v: Array in [["lead_su", 0.0, 0.0], ["lead_yue", 0.42, 0.02], ["lead_huo", 0.19, 0.30]]: _pic(v[0], Rect2(at.position + at.size * Vector2(v[1], v[2]), s), to)
func _trio(g: Control) -> void: ## what is new in the last chapter, said beside each of the three
	var i := 0
	for h: String in ["huo", "su", "yue"]: var y := 20 + i * 178; _pic("lead_" + h, Rect2(34, y, 166, 166), g); _put(Ui.label(Tx.t("lead_" + h), 54, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(236, y + 22), g); _put(Ui.label(Tx.t("t_trio_%d" % i), 40, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(236, y + 92), g); i += 1
func tale_page(T: Dictionary, id: String) -> void:
	var w := Tale.war_of(T, id); var who_: String = w.get("by", w.hero); var B: Dictionary = app.save.body; _new(0.0, 22); _vista({"scene": w.land, "mode": "B"}, "", 0.48, false, w.sky); var home_: Callable = app.go_tales.bind(w.hero); back = home_
	box.add_child(Ui.label(Tx.t("t_nth", [Tx.t("t_ch_" + w.hero), int(id.substr(1))]), 46, Ui.GOLD, true)); _head(Tx.t("w_" + id)); box.add_child(Ui.label(Ui.even(Tx.t("w_%s_d" % id), 22), 44, Ui.PAPER)); gap(8); _shields(w, int(B.get("tales", {}).get(id, 0)))
	var p := Ui.Plate.new(Vector2(1080, 210), Color("c0563f", 0.8)); p.top = Color("4a2320", 0.95); box.add_child(p); var none: bool = w.lord == ""; _pic(TaleHud.FACES[w.lord] if not none else "foe_light", Rect2(30, 12, 186, 186), p)
	_put(Ui.label(Tx.t("t_no_lord") if none else Tx.t("t_lord_" + w.lord), 60, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(250, 30), p); _put(Ui.label(Tx.t("t_no_lord_d") if none else Tx.t("t_lord_%s_d" % w.lord), 38, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(250, 108), p); if not none: _put(Ui.label(Tx.t("t_mark_" + w.lord), 38, Color("f0b070"), false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(250, 154), p)
	var hd := Hard.new(int(w.hard)); hd.position = Vector2(790, 48); hd.size = hd.custom_minimum_size; p.add_child(hd)
	split = box.get_child_count(); var g := Ui.Plate.new(Vector2(1080, 560), Color(Ui.GOLD, 0.6)); box.add_child(g); if w.has("team"): _trio(g)
	else: _faces(who_, Rect2(10, 90, 300, 300), g); var nm := Ui.label(Tx.t("lead_" + who_), 58, Ui.GOLD, true); nm.size = Vector2(320, 70); _put(nm, Vector2(0, 400), g)
	for i in 0 if w.has("team") else 4: var S: Dictionary = T.heroes[who_].skills[i]; var y := 24 + i * 130; _pic(TaleHud.SKILL_PICS[S.id], Rect2(330, y, 112, 112), g); _put(Ui.label(Tx.t("t_" + S.id) + "　" + Tx.t("t_at", int(S.at)), 46, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(464, y + 2), g); _put(Ui.label(Tx.t("t_%s_d" % S.id), 36, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(464, y + 62), g)
	box.add_child(Ui.label(Tx.t("w_pay", int(w.pay) if not Tale.won(B, id) else int(float(w.pay) * 0.25)), 46, Ui.GOLD, true)); box.add_child(_btn(Tx.t("fight"), app.go_tale.bind(id), "main", Vector2(760, 180), 76)); if Tale.won(B, id): _trial(T, w, B)
	box.add_child(_btn(Tx.t("back"), home_, "plain", Vector2(420, 140), 56))
func _hard(id: String) -> void: ## a held city fought for once more under its harder rule
	var done := HardStage.done(app.save.body, id); _again(Tx.t("t_hard_done" if done else "t_hard_new", HardStage.pay(app.war, app.save.body, id)), Tx.t("hard_" + HardStage.RULES[id]), Tx.t("hard"), app.start_hard.bind(id))
func _again(head: String, what: String, word: String, fn: Callable) -> void:
	var p := Ui.Plate.new(Vector2(1080, 170), Color("e0703a", 0.8)); p.top = Color("3a1c16", 0.95); box.add_child(p); _put(Ui.label(head, 40, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(36, 24), p)
	_put(Ui.label(what, 40, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(36, 92), p); var b := _btn(word, fn, "plain", Vector2(270, 122), 54); b.position = Vector2(786, 24); p.add_child(b)
func _trial(T: Dictionary, w: Dictionary, B: Dictionary) -> void: ## what is asked of whoever fights a won war again
	var done := Tale.tried(B, w.id); _again(Tx.t("t_trial_done" if done else "t_trial_new", int(float(w.pay) * float(T.trial.again if done else T.trial.pay))), Tx.t("t_rule_" + w.rule), Tx.t("t_trial"), app.go_tale.bind(w.id, true))
func tale_paused(t: Tale) -> void:
	_new(0.66); back = app.arena.resume; _head(Tx.t("paused")); box.add_child(Ui.label(Tx.t("w_" + t.war), 64, Ui.PAPER, true)); box.add_child(Ui.label(_tale_line(t.tale, 0), 46, Ui.GOLD))
	if t.rule != "": box.add_child(Ui.label(Tx.t("t_trial") + "　" + Tx.t("t_rule_" + t.rule), 44, Color("f0a070")))
	if not t.perks.is_empty(): box.add_child(Ui.label("、".join(t.perks.map(func(k: String) -> String: return Tx.t("t_p_" + k))), 44, Ui.PAPER))
	gap(20); for b: Array in [["resume", app.arena.resume, "main"], ["restart", app.go_tale.bind(t.war, t.rule != ""), "plain"], ["quit", app.go_trek if Trek.on_road(t.T, t.war) else app.go_tales.bind(t.tale.hero), "plain"]].filter(func(q: Array) -> bool: return q[0] != "restart" or not Trek.on_road(t.T, t.war)): box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
func tale_result(t: Tale, prize: int, fresh: bool, bits: int) -> void:
	var win := t.out == Realm.Out.WIN; var end := "win" if win else "lose"; _new(0.70, 28); back = app.go_tales.bind(t.tale.hero); var l := Ui.label(Tx.t("w_" + t.war) if win else Tx.t("t_lose_" + t.why if t.why in ["late", "dawn", "escort", "flags"] else "r_lose"), 170, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("r_why_%s_%s" % [t.why, end]), 54, Ui.PAPER))
	if win: l.add_child(Glory.new())
	if win: var q := Ui.Plate.new(Vector2(1080, 300), Color(Ui.GOLD, 0.6)); box.add_child(q); var o: Array = t.tale.out; _pic(TaleHud.FACES[o[0]], Rect2(24, 24, 250, 250), q); _put(Ui.label(speaker(o[0]), 52, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(310, 40), q); _put(Ui.label(Ui.even(o[1], 16), 46, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(310, 124), q)
	split = box.get_child_count()
	var secs := int(t.clock()); var p := Ui.Plate.new(Vector2(1000, 190)); box.add_child(p); var i := 0
	var told: Array = [["time", Tx.clock(secs)], ["kills", str(t.kills)], ["t_lv", str(t.level)]] + ([["t_joint", str(t.joined)]] if not t.team.is_empty() else []); var wd := 1000.0 / told.size()
	for v: Array in told: var a := Ui.label(v[1], 74, Ui.PAPER); a.size = Vector2(wd, 90); _put(a, Vector2(i * wd, 24), p); var c := Ui.label(Tx.t(v[0]), 38, Ui.MUTED); c.size = Vector2(wd, 50); _put(c, Vector2(i * wd, 120), p); i += 1
	var rows := t.deeds(); var dp := Ui.Plate.new(Vector2(1000, 24 + 104 * rows.size())); box.add_child(dp)
	for j in rows.size():
		var e: Dictionary = rows[j]; var y := 12.0 + 104.0 * j; _pic(TaleHud.FACES[e.who], Rect2(24, y + 6, 92, 92), dp)
		_put(Ui.label(speaker(e.who), 44, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(140, y + 20), dp); _put(Ui.label(Tx.t("t_deed", [int(e.level), int(e.casts)]), 38, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(290, y + 25), dp)
		_put(Ui.label(Tx.t("t_stood") if e.falls == 0 else Tx.t("t_fell", [int(e.falls), Tx.t("t_by_" + e.worst)]), 38, Color("9fd08a") if e.falls == 0 else Color("f0937e"), false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(640, y + 25), dp)
	var trek_ := Trek.on_road(t.T, t.war); if win and not trek_: _shields(t.tale, bits)
	if not win: box.add_child(Ui.label(Tx.t("r_tip_" + t.advice()), 44, Ui.PAPER))
	if prize > 0: box.add_child(Ui.label(Tx.t("w_pay", prize), 50, Ui.GOLD, true))
	if win and t.rule != "": box.add_child(Ui.label(Tx.t("t_trial_won"), 50, Color("f0a070"), true))
	if trek_:
		var S: Dictionary = app.save.body.get("trek", {}); if not win and not S.is_empty(): box.add_child(Ui.label(Tx.t("reign_flags", int(S.flags)), 48, Color("f0937e")))
		gap(30); back = app.go_trek; box.add_child(_btn(Tx.t("trek_on"), app.go_trek, "main", Vector2(760, 170), 66)); return
	var then := Tale.next(t.T, t.war) if win and t.rule == "" else ""; gap(14); if then != "" and not Tale.open(t.T, app.save.body, then): then = ""
	if then != "": box.add_child(_btn(Tx.t("w_next", Tx.t("w_" + then)), app.go_tale_page.bind(then), "main", Vector2(760, 170), 60))
	elif win and t.rule == "" and Tale.front(t.T, app.save.body) == "": box.add_child(Ui.label(Tx.t("t_all"), 48, Ui.GOLD, true))
	box.add_child(_btn(Tx.t("r_again"), app.go_tale.bind(t.war, t.rule != ""), "plain" if win else "main", Vector2(760, 160), 66)); box.add_child(_btn(Tx.t("t_map"), app.go_tales.bind(t.tale.hero), "plain", Vector2(760, 150), 60))
func realm_paused() -> void:
	_new(0.66); back = app.arena.resume; _head(Tx.t("paused")); _creed_line(app.arena.r.creed[0], app.arena.r.creed[1]); gap(20); var foe: String = app.arena.r.brain.who
	var id: String = app.arena.r.war; var st: bool = app.arena.r.steel
	if id != "":
		if st: box.add_child(Ui.label(Tx.t("w_steel_line", Tx.t("w_steel_" + app.arena.r.land)), 44, Color("ff9a5c")))
		box.add_child(Ui.label(Tx.t("w_" + id), 64, Ui.PAPER, true)); box.add_child(Ui.label(_shield_line(Wars.war(app.arena.r.R, id), 0), 46, Ui.GOLD)); gap(20)
		for b: Array in [["resume", app.arena.resume, "main"], ["restart", app.go_war.bind(id, st), "plain"], ["rb", realm_book.bind(realm_paused), "plain"], ["quit", app.go_realms.bind(app.arena.r.land), "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
		return
	if app.arena.r.reign >= 0:
		for b: Array in [["resume", app.arena.resume, "main"], ["rb", realm_book.bind(realm_paused), "plain"], ["quit", app.go_reign, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
		return
	for b: Array in [["resume", app.arena.resume, "main"], ["restart", app.go_realm.bind(foe, "", app.arena.r.land), "plain"], ["rb", realm_book.bind(realm_paused), "plain"], ["quit", app.go_title, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
const FOES: Array[String] = ["rush", "boom", "wall"]
func realm_result(r: Realm, prize := 0, fresh := false, bits := 0) -> void:
	var win := r.out == Realm.Out.WIN; var end := "win" if win else "lose"; _new(0.70, 30); back = app.go_title; var l := Ui.label(Tx.t("r_" + end), 190, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("r_why_%s_%s" % [r.why, end]), 56, Ui.PAPER))
	if win: l.add_child(Glory.new())
	var secs := int(r.clock()); var p := Ui.Plate.new(Vector2(1000, 190)); box.add_child(p); var i := 0
	for v: Array in [["time", "%d:%02d" % [secs / 60, secs % 60]], ["kills", str(r.kills)], ["r_mined", str(int(r.side[0].mined))]]: var a := Ui.label(v[1], 74, Ui.PAPER); a.size = Vector2(333, 90); _put(a, Vector2(i * 333, 24), p); var c := Ui.label(Tx.t(v[0]), 38, Ui.MUTED); c.size = Vector2(333, 50); _put(c, Vector2(i * 333, 120), p); i += 1
	if r.chron.size() > 5: var ch := VBoxContainer.new(); ch.add_theme_constant_override("separation", 12); ch.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(ch); ch.add_child(Chronicle.new(r)); if chron_line(r) != "": ch.add_child(Ui.label(chron_line(r), 42, Ui.GOLD))
	var hero_ := r.bravest(); if not hero_.is_empty(): box.add_child(Ui.label(Tx.t("r_bravest", [Tx.t("r_" + Realm.kind_name(hero_.kind)), Tx.t("r_grade_%d" % r.grade(hero_)), int(hero_.won)]), 44, Ui.GOLD))
	if r.duty_won > 0: box.add_child(Ui.label(Tx.t("r_duties", [r.duty_won, r.duty_n]), 44, Ui.GOLD))
	split = box.get_child_count()
	if r.war != "" and win: _shields(Wars.war(r.R, r.war), bits)
	if fresh and r.war != "": for c: String in r.R.wars.creeds: if r.R.wars.creeds[c] == r.war: box.add_child(Ui.label(Tx.t("w_opens", Tx.t("c_" + c)), 50, Ui.GOLD, true))
	if fresh and r.war == "V5": box.add_child(Ui.label(Tx.t("w_opens_reign"), 50, Ui.GOLD, true))
	if fresh and r.war == "": box.add_child(Ui.label(Tx.t("r_first", Tx.t("r_foe_" + r.brain.who)), 48, Ui.GOLD, true))
	if prize > 0:
		var gp := Ui.Plate.new(Vector2(1000, 110), Ui.GOLD); box.add_child(gp); var pu := Purse.new(prize); pu.position = Vector2(40, 0); pu.size = Vector2(300, 110); gp.add_child(pu); pu.pay(); _put(Ui.label(Tx.t("purse_now", int(app.war.s.gold)), 40, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(420, 30), gp)
	if not win: box.add_child(Ui.label(Tx.t("r_tip_" + r.advice()), 44, Ui.PAPER))
	if r.reign >= 0:
		var S: Dictionary = app.save.body.get("reign", {}); if not win and not S.is_empty(): box.add_child(Ui.label(Tx.t("reign_flags", int(S.flags)), 48, Color("f0937e")))
		gap(30); back = app.go_reign; box.add_child(_btn(Tx.t("empire_on" if S.get("great", false) else "reign_on"), app.go_reign, "main", Vector2(760, 170), 68)); return
	if r.war != "":
		var then := Wars.next(r.R, r.war) if win and not r.steel else ""; gap(20); back = app.go_realms.bind(r.land)
		if then != "": box.add_child(_btn(Tx.t("w_next", Tx.t("w_" + then)), app.go_war_page.bind(then), "main", Vector2(760, 170), 60))
		elif win and r.steel: box.add_child(Ui.label(Tx.t("w_steel_won"), 54, Color("ff9a5c"), true))
		elif win: box.add_child(Ui.label(Tx.t("w_all"), 54, Ui.GOLD, true))
		box.add_child(_btn(Tx.t("r_again"), app.go_war.bind(r.war, r.steel), "plain" if win else "main", Vector2(760, 160), 66)); box.add_child(_btn(Tx.t("w_map"), app.go_realms.bind(r.land), "plain", Vector2(760, 150), 60)); return
	gap(30); var at_ := FOES.find(r.brain.who); var on := win and at_ >= 0 and at_ < FOES.size() - 1
	if on: box.add_child(_btn(Tx.t("r_next", Tx.t("r_foe_" + FOES[at_ + 1])), app.go_realm.bind(FOES[at_ + 1], "", r.land), "main", Vector2(760, 170), 64))
	box.add_child(_btn(Tx.t("r_again"), app.go_realm.bind(r.brain.who, "", r.land), "plain" if on else "main", Vector2(760, 170), 70)); box.add_child(_btn(Tx.t("quit"), app.go_title, "plain", Vector2(760, 150), 60))
class Chronicle extends Control: ## the war in one picture (PG-REQ-316): both armies over time, what changed when, and the fight that decided it
	const US := Color("6fa4ea"); const HIM := Color("ea6a55"); var r: Realm
	func _init(realm: Realm) -> void: r = realm; custom_minimum_size = Vector2(1000, 330); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.11, 0.80)); var a := Rect2(30, 78, size.x - 60, size.y - 128); var n := r.chron.size(); var top := 1.0
		for v: Array in r.chron: top = maxf(top, maxf(v[0], v[1]))
		var at := func(i: int, v: float) -> Vector2: return Vector2(a.position.x + a.size.x * i / float(n - 1), a.end.y - a.size.y * v / top)
		draw_string(Ui.serif, Vector2(30, 48), Tx.t("r_chron"), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Ui.GOLD); var x := size.x - 30.0
		for s in [1, 0]: var w := Tx.t("r_chron_%d" % s); x -= Ui.sans.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x; draw_string(Ui.sans, Vector2(x, 47), w, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Ui.PAPER); x -= 34.0; draw_rect(Rect2(x, 34, 24, 8), HIM if s else US); x -= 28.0
		for s in [1, 0]:
			var l := PackedVector2Array(); for i in n: l.append(at.call(i, float(r.chron[i][s])))
			for i in n - 1: draw_colored_polygon(PackedVector2Array([l[i], l[i + 1] + Vector2(0.01, 0), Vector2(l[i + 1].x + 0.01, a.end.y + 1), Vector2(l[i].x, a.end.y + 1)]), Color(HIM if s else US, 0.15))
			draw_polyline(l, HIM if s else US, 5.0, true)
		draw_line(Vector2(a.position.x, a.end.y + 1), Vector2(a.end.x, a.end.y + 1), Color(1, 1, 1, 0.25), 2.0); var free := [-99.0, -99.0]
		for m: Array in r.chron_marks:
			var p := Vector2(at.call(mini(m[0], n - 1), 0.0).x, a.end.y + 26); var c: Color = RealmHud.AIR_INK.get(m[1], US if m[2] == 0 else HIM); draw_line(Vector2(p.x, a.end.y - 8), Vector2(p.x, a.end.y + 4), c, 4.0)
			if p.x - free[0] < 66.0: continue
			free[0] = p.x; Ui.text(self, Ui.sans, Tx.t("r_cm_" + m[1]), Vector2(clampf(p.x, 58, size.x - 58), p.y), 28, c)
		var t := r.turning_point(); if t.is_empty(): return
		var q: Vector2 = at.call(t[1], float(r.chron[t[1]][t[0]])); draw_line(Vector2(q.x, a.position.y), Vector2(q.x, a.end.y), Color(Ui.GOLD, 0.6), 3.0); draw_circle(q, 13.0, Color("1a1208")); draw_circle(q, 9.0, Ui.GOLD)
## What the picture says in words
static func chron_line(r: Realm) -> String:
	var t := r.turning_point(); if t.is_empty(): return ""
	return Tx.t("r_turn_%d%s" % [t[0], "_after" if t[2] else ""], Tx.clock(int(t[1]) * Realm.BEAT / 60))
## The art of war (PG-REQ-146): what the road, the ground, the neighbours and nine men can do, to read at leisure
const BOOK := [["sally", "book_go", "book_prize", "book_home", "book_rally"], ["works", "work_stakes_d", "work_oil_d", "work_pit_d"], ["ground", "soil_hill", "soil_well", "soil_rubble", "soil_bridge"], ["bonds", "bond_wall", "bond_cover", "bond_chord"], ["ways", "way_fire_d", "way_swift_d", "way_blade_d", "way_wall_d"]]
const RULES := [["rb_war", "rb_win", "rb_siege", "rb_worn", "rb_home", "rb_trade", "rb_news", "rb_duty"], ["rb_field", "rb_fort", "rb_fence", "rb_loot", "rb_cart", "rb_tent", "rb_bush", "rb_sky", "rb_night", "rb_raid"], ["rb_men", "rb_vets", "rb_light", "rb_archer", "rb_lancer", "rb_guard", "rb_catapult", "rb_giant", "rb_general"], ["rb_marks", "rb_tower", "rb_market", "rb_foundry", "rb_drill", "rb_forge"]]
const RULE_PICS := {"rb_vets": "ic_stand", "rb_news": "ic_event", "rb_fence": "mark_drill", "rb_loot": "card_stores", "rb_duty": "ic_war", "rb_worn": "card_catapult", "rb_tent": "card_light", "rb_win": "ic_war", "rb_siege": "ic_stand", "rb_fort": "mark_tower", "rb_cart": "spoil_chest", "rb_bush": "card_archer", "rb_trade": "res_gold", "rb_home": "rally", "rb_light": "card_light", "rb_archer": "card_archer", "rb_lancer": "card_cavalry", "rb_guard": "card_guard", "rb_catapult": "card_catapult", "rb_giant": "card_giant", "rb_general": "card_general", "rb_tower": "mark_tower", "rb_market": "mark_market", "rb_foundry": "mark_foundry", "rb_drill": "mark_drill", "rb_forge": "g_mail", "rb_sky": "el_tornado", "rb_night": "el_fire", "rb_raid": "card_cavalry"}
func realm_book(done: Callable, leaf := 0) -> void: ## the rules of the strategy mode, a leaf for each part (PG-REQ-341)
	_new(0.84, 16); if not app.arena: _backdrop(0.74)
	back = done; _head(Tx.t("rb")); var tabs := HBoxContainer.new(); tabs.alignment = BoxContainer.ALIGNMENT_CENTER; tabs.add_theme_constant_override("separation", 20); box.add_child(tabs)
	for i in RULES.size(): tabs.add_child(_btn(Tx.t(RULES[i][0]).split("　")[0], realm_book.bind(done, i), "main" if i == leaf else "plain", Vector2(255, 130), 52))
	if leaf == 3: box.add_child(Ui.label(Tx.t("rb_marks").split("　")[-1], 46, Ui.GOLD, true))
	var rows: Array = RULES[leaf].slice(1); split = box.get_child_count() + ceili(rows.size() * 0.5)
	for k: String in rows:
		var t := Tx.t(k).split("："); var p := Ui.Plate.new(Vector2(1080, 184), Color(Ui.GOLD, 0.35)); box.add_child(p); _pic(RULE_PICS[k], Rect2(28, 22, 140, 140), p)
		_put(Ui.label(t[0], 58, Ui.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(196, 18), p); _put(Ui.label(t[-1], 46, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(196, 100), p)
	gap(4); box.add_child(_btn(Tx.t("back"), done, "plain", Vector2(420, 130), 56))
func book(from_pause: bool) -> void:
	_new(0.84, 12)
	if not from_pause: _backdrop(0.74)
	var done: Callable = app.paused_menu if from_pause else app.go_title; back = done; _head(Tx.t("book")); split = 15
	for part: Array in BOOK:
		box.add_child(Ui.label(Tx.t("book_" + part[0]), 46, Ui.GOLD, true))
		for k: String in part.slice(1):
			var t := Tx.t(k).split("："); var p := Ui.Plate.new(Vector2(1080, 128), Color(Ui.GOLD, 0.35)); box.add_child(p); var n: String = k.trim_suffix("_d"); var pics: Array = {"bond_wall": ["card_guard", "card_guard"], "bond_cover": ["card_guard", "card_archer"], "bond_chord": ["el_ice", "el_fire"], "book_go": ["card_guard"], "book_prize": ["spoil_chest"], "book_home": ["way_wall"], "book_rally": ["rally"]}.get(n, [n])
			if n.begins_with("soil_"): _pic("../env/" + n, Rect2(34, 6, 116, 116), p)
			else: for i in pics.size(): _pic(pics[i], Rect2(34, 6, 116, 116) if pics.size() == 1 else Rect2(12 + i * 78, 18, 92, 92), p)
			_put(Ui.label(t[0], 46, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(200, 32), p); _put(Ui.label(t[-1] if t.size() > 1 else "", 36, Color(Ui.PAPER, 0.82), false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(372, 40), p)
	gap(4); box.add_child(_btn(Tx.t("back"), done, "plain", Vector2(420, 120), 54))
func settings(from_pause: bool) -> void:
	_new(0.74, 26)
	if not from_pause: _backdrop(0.66)
	var done: Callable = app.paused_menu if from_pause else app.go_title; back = done; _head(Tx.t("settings")); gap(10); var o: Dictionary = app.opt
	for k: String in ["sound", "music", "flash", "shake", "vibrate", "hand"]:
		if k == "vibrate" and not Platform.can_vibrate(): continue
		var p := Ui.Plate.new(Vector2(1000, 150), Color(Ui.GOLD, 0.4)); box.add_child(p); _put(Ui.label(Tx.t(k), 54, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(56, 36), p); var on: bool = o[k]; var b := _btn(Tx.t(("left" if on else "right") if k == "hand" else ("on" if on else "off")), func() -> void: app.toggle(k); settings(from_pause), "main" if on and k != "hand" else "plain", Vector2(220, 106), 48); _put(b, Vector2(750, 22), p); b.size = b.custom_minimum_size
	gap(20)
	if Platform.web() and not from_pause:
		var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 24); box.add_child(h); h.add_child(_btn(Tx.t("move"), Platform.open_move, "plain", Vector2(488, 116), 46)); h.add_child(_btn(Tx.t("perf"), Platform.open_tests, "plain", Vector2(488, 116), 46))
	if app.save.status == "newer": box.add_child(Ui.label(Tx.t("newer_save"), 36, Color("f0a08a")))
	box.add_child(_btn(Tx.t("back"), done, "plain", Vector2(420, 126), 54))
func replays() -> void:
	_new(0.70, 16); _backdrop(0.66); back = app.go_title; _head(Tx.t("records")); box.add_child(Ui.label(Tx.t("records_sub"), 38, Ui.MUTED))
	for r: Dictionary in app.save.body.get("replays", []):
		var fit: bool = app.can_replay(r); var b := _btn("", app.watch.bind(r), "plain", Vector2(1080, 150)); b.disabled = not fit; box.add_child(b); var s := int(r.secs)
		_put(Ui.label(Tx.t("won" if r.won else "lost"), 54, Ui.GOLD if r.won else Color("e08a78"), true), Vector2(40, 36), b); _put(Ui.label(Tx.t(HardStage.city(r.id)) + ("　" + Tx.t("hard") if HardStage.is_hard(r.id) else ""), 50, Ui.PAPER, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(190, 14), b)
		_put(Ui.label((Tx.t("record_line", [Tx.t("mode_" + String(r.id)[0]), s / 60, s % 60, int(r.kills)]) + (Tx.t("record_pace", roundi(float(r.fps))) if float(r.get("fps", 0.0)) > 0.0 else "")) if fit else Tx.t("record_old"), 34, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(192, 88), b)
		if r.won: var st := Stars.new(int(r.stars), 24.0); _put(st, Vector2(810, 36), b); st.size = Vector2(230, 70)
	box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 116), 50))
func result(b: Battle, fresh: bool, can_replay: bool, gain: Dictionary) -> void:
	var win := b.out == Battle.Out.WIN; var war := "_c" if b is Siege else ""; var end: bool = b.stage.has("endless"); _new(0.70, 26); back = app.go_map; var l := Ui.label(Tx.t(("win" if win else "lose") + war), 210, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("stand_held", b.score()) if end else Tx.t(("win_sub" if win else "lose_sub") + war), 60 if end else 52, Ui.GOLD if end else Ui.PAPER, true))
	if win: l.add_child(Glory.new())
	if win and not end: var st := Stars.new(b.stars(), 78.0); box.add_child(st); st.arrive(func() -> void: app.sfx.play("place"))
	elif war == "": box.add_child(Shields.new(int(b.stage.gate), b.sim.gate_hp))
	if HardStage.is_hard(b.id): box.add_child(Ui.label(Tx.t("hard_won" if fresh else "hard") + "　" + Tx.t("hard_" + b.stage.rule), 46, Color("f0a070"), true))
	elif fresh: box.add_child(Ui.label(Tx.t("new_best"), 48, Ui.GOLD, true))
	var p := Ui.Plate.new(Vector2(1000, 190)); box.add_child(p); var i := 0; var secs := int(b.clock())
	for v: Array in [["time", "%d:%02d" % [secs / 60, secs % 60]], ["kills", str(b.sim.kills)], ["gate_left" + war, "%d / %d" % [maxi(0, b.sim.gate_hp), int(b.stage.gate)]]]: var a := Ui.label(v[1], 74, Ui.PAPER); a.size = Vector2(333, 90); _put(a, Vector2(i * 333, 24), p); var c := Ui.label(Tx.t(v[0]), 38, Ui.MUTED); c.size = Vector2(333, 50); _put(c, Vector2(i * 333, 120), p); i += 1
	var through: bool = b.leaks.max() > 0; box.add_child(Ui.label(Tx.t(("leak_map" if through else "no_leak") + war), 44, Ui.PAPER, true))
	if through: box.add_child(Lanes.new(b.leaks, war != ""))
	if not gain.is_empty():
		var gp := Ui.Plate.new(Vector2(1000, 110), Ui.GOLD); box.add_child(gp); var pu := Purse.new(int(gain.gold)); pu.position = Vector2(40, 0); pu.size = Vector2(300, 110); gp.add_child(pu); pu.pay(); _put(Ui.label(Tx.t("purse_now", int(app.war.s.gold)), 40, Ui.MUTED, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(420, 30), gp)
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
	var v: Array; var ours: bool ## ours: these are the lanes we broke in by, so blue and upwards, not a wound
	func _init(l: Array, ours_ := false) -> void: v = l; ours = ours_; custom_minimum_size = Vector2(760, 190); size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		for i in 5:
			var r := Rect2(i * 152 + 6, 6, 140, 178); var k := clampf(float(v[i]) / 5.0, 0.0, 1.0); Ui.plate(self, r, Color("38404c").lerp(Color("2f6f86") if ours else Color("c23a2a"), k), Color("191d24").lerp(Color("123a4a") if ours else Color("5a1512"), k), Color(Ui.GOLD, 0.45), 16.0, 3.0, false); Ui.text(self, Ui.sans, str(v[i]), r.get_center() + Vector2(0, -22), 66, Ui.PAPER if v[i] > 0 else Color(Ui.MUTED, 0.5))
			if v[i] > 0: var c := r.get_center() + Vector2(0, 50); var up := -1.0 if ours else 1.0; draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -14 * up), c + Vector2(24, -14 * up), c + Vector2(0, 18 * up)]), Color("ffe3a0") if ours else Color("ffb09a"))
# ---------------------------------------------------------------- the free camp (PG-REQ-360): the one mode the player puts together himself
var free_how := {"mine": "iron", "foe": "any", "level": 0, "seed": 0, "many": 2, "size": "small", "pact": false, "lie": "hills", "fog": true}
const LANDS := {2: ["small", "middle"], 4: ["middle", "large"], 6: ["large"]} ## how much land so many players need
class MapPic extends Control: ## the land as it will be, with the places of the players
	var m: CampMap; var pic: ImageTexture; var at_ := []
	func _init(c: CampMap, s: float) -> void:
		m = c; for z: Dictionary in m.nodes: m.block(Vector2(z.x, z.d), 0.9)
		at_ = Posts.places(m, m.starts.size()); custom_minimum_size = Vector2(s, s * c.deep / c.size); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE; pic = ImageTexture.create_from_image(CampHud.Small.picture(m))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size).grow(6.0), Color("d9ac52", 0.7)); draw_texture_rect(pic, Rect2(Vector2.ZERO, size), false)
		for o: Array in at_: var v := Vector2((o[1].x + m.half) / m.size, 1.0 - o[1].y / m.deep) * size; Ui.diamond(self, v, 15, Color(0, 0, 0, 0.7)); Ui.diamond(self, v, 10, Color("ffb040") if o[0] == "fire" else Color("e8e0cc"))
		for p in m.starts.size(): var c := Vector2((m.starts[p].x + m.half) / m.size, 1.0 - m.starts[p].y / m.deep) * size; Ui.diamond(self, c, 22, Color(0, 0, 0, 0.7)); Ui.diamond(self, c, 16, Color(CampHud.Ink[p]))
func free_setup(C: Dictionary, kept: String) -> void:
	_new(0.0, 20); _backdrop(0.66); back = app.go_title; _head(Tx.t("free")); var H := free_how; if int(H.seed) == 0: H.seed = randi() % 999983 + 1
	var again_ := func() -> void: free_setup(C, kept)
	if kept != "": box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_boss", app.go_free_war.bind({}, kept), "main", Vector2(1080, 160)))
	box.add_child(Ui.label(Tx.t("fc_mine"), 46, Ui.GOLD, true)); var r1 := _row(12)
	for f: String in C.factions:
		var tl := _tile(Tx.t("fc_" + f), "", "hall_keep_" + f, func() -> void: H.mine = f; again_.call(), "main" if H.mine == f else "plain", Vector2(258, 262)); r1.add_child(tl); var pips := Pips.new(); pips.won = Merits.beaten(app.save.body.get("free_won", {}), f); pips.position = Vector2(206, 14); pips.mouse_filter = Control.MOUSE_FILTER_IGNORE; tl.add_child(pips)
	box.add_child(Ui.label(Tx.t("fc_%s_d" % H.mine), 38, Ui.PAPER))
	var r0 := _row(18); r0.add_child(Ui.label(Tx.t("fc_lords"), 36, Ui.MUTED))
	for w: String in Saga.data().free.lords[H.mine]: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); var pic := TextureRect.new(); pic.texture = Ui.art("off_" + w); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.custom_minimum_size = Vector2(104, 104); v.add_child(pic); v.add_child(Ui.label(Tx.t("who_" + w), 30, Ui.PAPER)); r0.add_child(v)
	box.add_child(Ui.label(Tx.t("fc_foe"), 46, Ui.GOLD, true)); var r2 := _row(14)
	if not LANDS[int(H.many)].has(H.size): H.size = LANDS[int(H.many)][0]
	for f: String in ["any"] + C.factions.keys(): r2.add_child(_btn(Tx.t("fc_" + f), func() -> void: H.foe = f; again_.call(), "main" if H.foe == f else "plain", Vector2(202, 120), 48))
	var r3 := _row(14); for l in 3: r3.add_child(_btn(Tx.t("fc_l%d" % l), func() -> void: H.level = l; again_.call(), "main" if int(H.level) == l else "plain", Vector2(330, 120), 50))
	split = box.get_child_count(); var best: float = app.save.body.get("free_won", {}).get("%s_%d" % [H.mine, int(H.level)] + ("" if int(H.many) == 2 else "_%d" % int(H.many)), 0.0)
	box.add_child(Ui.label(Tx.t("fc_map"), 46, Ui.GOLD, true)); var r5 := _row(14); var r6 := _row(14)
	for n: int in LANDS: r5.add_child(_btn(Tx.t("fc_n%d" % n), func() -> void: H.many = n; again_.call(), "main" if int(H.many) == n else "plain", Vector2(330, 110), 48))
	for z: String in LANDS[int(H.many)]: r6.add_child(_btn(Tx.t("fc_" + z), func() -> void: H.size = z; again_.call(), "main" if H.size == z else "plain", Vector2(244, 110), 46))
	if int(H.many) > 2: for z: bool in [false, true]: r6.add_child(_btn(Tx.t("fc_pact" if z else "fc_alone"), func() -> void: H.pact = z; again_.call(), "main" if H.pact == z else "plain", Vector2(244, 110), 46))
	var r7 := _row(14); for z: bool in [true, false]: r7.add_child(_btn(Tx.t("fc_fog" if z else "fc_clear"), func() -> void: H.fog = z; again_.call(), "main" if H.fog == z else "plain", Vector2(208, 110), 42))
	for z: String in ["plain", "hills", "river"]: r7.add_child(_btn(Tx.t("fc_lie_" + z), func() -> void: H.lie = z; again_.call(), "main" if H.lie == z else "plain", Vector2(200, 110), 46))
	var m := CampMap.new(C.maps[H.size], int(H.many), int(H.seed), {}, H.lie); box.add_child(MapPic.new(m, 640.0 if m.size > m.deep else 430.0)); box.add_child(Ui.label(Tx.t({"hills": "fc_lie_d", "river": "fc_lie_w"}.get(H.lie, "fc_wide")), 36, Ui.MUTED)); box.add_child(Ui.label(Tx.t("fc_ways"), 36, Ui.GOLD))
	if best > 0.0: box.add_child(Ui.label(Tx.t("fc_best", Tx.clock(int(best))), 40, Ui.GOLD))
	var r4 := _row(18); r4.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(240, 140), 52)); r4.add_child(_btn(Tx.t("fc_other"), func() -> void: H.seed = randi() % 999983 + 1; again_.call(), "plain", Vector2(300, 140), 52)); r4.add_child(_btn(Tx.t("fc_go"), free_go.bind(C), "main", Vector2(460, 140), 64))
func _row(sep: int) -> HBoxContainer: var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", sep); box.add_child(h); return h
class Pips extends Control: ## one for each strength of foe this house has beaten
	var won: Array
	func _draw() -> void:
		for l in 3: var p := Vector2(20, 20 + l * 34); var d := PackedVector2Array([p + Vector2(0, -14), p + Vector2(14, 0), p + Vector2(0, 14), p + Vector2(-14, 0)]); draw_colored_polygon(d, Color("f2cf73") if won[2 - l] else Color(0.03, 0.05, 0.09, 0.6)); d.append(d[0]); draw_polyline(d, Color(0.95, 0.85, 0.6, 0.9 if won[2 - l] else 0.35), 2.5, true)
func free_go(C: Dictionary) -> void:
	var H := free_how; var n := int(H.many); var l := [{"faction": H.mine, "team": 0, "level": -1}]
	for p in range(1, n): var near_ := mini(p, n - p) * 4 < n if n == 6 else p == 1; l.append({"faction": H.foe if H.foe != "any" else C.factions.keys().pick_random(), "team": (0 if near_ else 1) if H.pact and n > 2 else p, "level": int(H.level)}) # friends are neighbours
	app.go_free_war({"size": H.size, "seed": int(H.seed), "lie": H.lie, "fog": H.fog, "posts": true, "reign": true, "players": l})
func saga_page(D: Dictionary, kept: String, id: String) -> void: ## the chapters, each with what may be earned in it
	_new(0.0, 22); var bd := Dusk.new(id); bd.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bd); move_child(bd, 0); (get_child(1) as ColorRect).color.a = 0.0; back = app.go_title; _head(Tx.t("saga")); var done: Dictionary = app.save.body.get("saga", {})
	if kept != "": box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_boss", app.go_saga_war.bind("", kept), "main", Vector2(1080, 160)))
	var n := 0; var r0: HBoxContainer; for c: String in D.chapters:
		if n % 3 == 0: r0 = _row(18) # three to a row: six abreast made the whole page small
		n += 1; r0.add_child(_btn(("★ " if done.has(c) else "") + Tx.t("saga_" + c), app.go_saga.bind(c), "main" if c == id else "plain", Vector2(340, 112), 52))
	box.add_child(Ui.label(Tx.t("saga_%s_h" % id), 46, Ui.GOLD, true)); box.add_child(Ui.label(Tx.t("saga_" + id), 120, Color("f7dc94"), true)); var r := _row(14)
	for w: String in D.chapters[id].cast: r.add_child(Who.new(w, w in D.chapters[id].foes))
	var d := Ui.label(Tx.t("saga_%s_d" % id), 42, Ui.PAPER); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size.x = 1040; d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(d); split = box.get_child_count(); _feats(D.chapters[id].feats, done.get(id, {}).get("feats", []))
	if done.has(id): box.add_child(Ui.label(Tx.t("fc_best", Tx.clock(int(done[id].best))), 40, Ui.GOLD))
	gap(8); box.add_child(_btn(Tx.t("saga_go"), app.go_saga_war.bind(id), "main" if kept == "" else "plain", Vector2(760, 160), 72))
	box.add_child(Ui.label(Tx.t("saga_more"), 34, Ui.MUTED)); box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 126), 54))
class Dusk extends Control: ## where the chapter is fought, at dusk; darker below, where the words stand
	var id: String; var t := 0.0
	func _init(c: String) -> void: id = c; mouse_filter = Control.MOUSE_FILTER_IGNORE; clip_contents = true
	func _process(d: float) -> void: t += d; queue_redraw()
	func _draw() -> void:
		var a := Ui.art("saga_%s_%s" % [id, "wide" if size.x > size.y else "tall"]); var r := a.get_size(); var k := maxf(size.x / r.x, size.y / r.y) * (1.03 + 0.02 * sin(t * 0.2)); var z := r * k; draw_texture_rect(a, Rect2((size - z) * 0.5 + Vector2(sin(t * 0.15) * 8.0, 0), z), false); draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.50)); draw_texture_rect(Backdrop._fade(), Rect2(0, size.y * 0.25, size.x, size.y * 0.75), false)
class Who extends Control: ## a captain's picture with his name on it
	var w: String; var foe: bool
	func _init(a: String, f: bool) -> void: w = a; foe = f; custom_minimum_size = Vector2(212, 283); mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		var b := Rect2(Vector2.ZERO, size); draw_rect(b.grow(5.0), Color(0.05, 0.035, 0.02)); draw_texture_rect(Ui.art("card_" + w), b, false); draw_texture_rect(Backdrop._fade(), Rect2(0, size.y * 0.62, size.x, size.y * 0.38), false); draw_rect(b.grow(1.0), Color("c8583c") if foe else Ui.GOLD, false, 4.0); draw_rect(b.grow(-6.0), Color(1, 0.86, 0.55, 0.30), false, 1.5); Ui.text(self, Ui.serif, Tx.t("who_" + w), Vector2(size.x * 0.5, size.y - 36.0), 46, Color("ffd9c8") if foe else Color("fbe6b0"), 8)
func _feats(l: Array, have: Array) -> void: for f: String in l: box.add_child(Ui.label(("★　" if f in have else "☆　") + Tx.t("saga_f_" + f), 46, Ui.GOLD if f in have else Ui.PAPER))
func saga_result(c: Saga) -> void:
	var win := c.out == Camp.Out.WIN; var end := "win" if win else "lose"; _new(0.70, 26); back = app.go_saga.bind(c.chap); var l := Ui.label(Tx.t("saga_" + end), 180, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("saga_why_%s_%s" % [end, c.chap]), 46, Ui.PAPER))
	if win: l.add_child(Glory.new())
	if win: _feats(c.S.chapters[c.chap].feats, c.feats.keys())
	box.add_child(Ui.label(Tx.t("time") + "　" + Tx.clock(int(c.clock())) + "　　" + Tx.t("kills") + "　" + str(c.kills), 46, Ui.PAPER)); if win: box.add_child(Ui.label(Tx.t("saga_quote_" + c.chap), 34, Ui.MUTED))
	var mark: Dictionary = {} if win else app.saga_mark(c.chap)
	if not mark.is_empty(): gap(8); box.add_child(Ui.label(Tx.t(mark.goal), 46, Ui.GOLD)); box.add_child(_btn(Tx.t("saga_from"), app.go_saga_mark.bind(c.chap), "main", Vector2(760, 150), 64))
	gap(12); for b: Array in [["again" if mark.is_empty() else "saga_anew", app.go_saga_war.bind(c.chap), "plain" if win or not mark.is_empty() else "main"], ["saga_list", app.go_saga.bind(c.chap), "main" if win else "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 150), 64))
func free_paused() -> void:
	if app.field is MarchWar:
		var m: March = app.field.r; _new(0.66); back = app.field.resume; _head(Tx.t("paused")); box.add_child(Ui.label(Tx.t("mt_" + String(m.S.chapters[m.chap].task)) + "　" + Tx.t("ml_" + m.chap), 70, Ui.PAPER, true)); _said(Tx.t("mt_%s_d" % m.S.chapters[m.chap].task)); gap(16)
		for b: Array in [["resume", app.field.resume, "main"], ["mr_leave", app.go_march, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
		return
	if app.field is SagaWar and not app.field is FreeWar: var s: Saga = app.field.s; _new(0.66); back = app.field.resume; _head(Tx.t("paused")); box.add_child(Ui.label(Tx.t("saga_" + s.chap), 70, Ui.PAPER, true)); box.add_child(Ui.label(Tx.t(s.goal) if s.goal != "" else "", 46, Ui.GOLD)); _feats(s.S.chapters[s.chap].feats, s.feats.keys()); gap(16)
	if app.field is SagaWar and not app.field is FreeWar:
		for b: Array in [["resume", app.field.resume, "main"], ["restart", app.go_saga_war.bind(app.field.s.chap), "plain"], ["quit", app.go_saga, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
		return
	if app.field is GrandWar:
		_new(0.66); back = app.field.resume; _head(Tx.t("paused")); box.add_child(Ui.label(Tx.t("gc_" + String(app.field.r.setup.grand)), 70, Ui.PAPER, true)); box.add_child(Ui.label(Tx.t("gm_to_hold" if app.field.r.setup.has("hold") else "gm_to_take"), 46, Ui.GOLD)); gap(20)
		for b: Array in [["resume", app.field.resume, "main"], ["gm_leave", app.go_grand, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
		return
	_new(0.66); back = app.field.resume; _head(Tx.t("paused")); var c: Camp = app.field.r; var n := c.players.size(); box.add_child(Ui.label("%s　對　%s" % [Tx.t("fc_" + c.players[0].faction), Tx.t("fc_" + c.players[1].faction)] if n == 2 else Tx.t("fc_" + c.players[0].faction) + "　" + Tx.t("fc_n%d" % n) + "　" + Tx.t("fc_pact" if c.players[-1].team == 0 or c.players[1].team == 0 else "fc_alone"), 60, Ui.PAPER, true)); box.add_child(Ui.label(Tx.t("fc_l%d" % int(c.setup.players[1].level)) + "　" + Tx.clock(int(c.clock())), 46, Ui.GOLD)); gap(20)
	for b: Array in [["resume", app.field.resume, "main"], ["restart", app.go_free_war.bind(c.setup), "plain"], ["quit", app.go_free, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
# ---------------------------------------------------------------- the grand map (PG-REQ-399 to 401)
const PLANS := {"farm": "res_food", "draft": "ic_camp", "sow": "ic_event", "peace": "g_jade", "wall": "way_wall"}
func grand_page(D: Dictionary, st: Dictionary, kept: String, pick: String) -> void:
	_new(0.0, 18); _backdrop(0.78); back = app.go_title; if st.is_empty(): _grand_lords(D); return
	var over := Grand.end(st); if kept != "": pick = ""
	if pick == "": pick = st.threat.city if not st.threat.is_empty() else ""
	var m := GrandMap.new(D, st, pick, func(c: String) -> void: app.sfx.play("tap"); grand_page(D, st, kept, c), 420.0 if get_viewport_rect().size.x > get_viewport_rect().size.y else 290.0); box.add_child(m); split = 1; uneven = true
	box.add_child(Ui.label(Tx.t("gm_season", int(st.season)) + "　" + Tx.t("gm_have", Grand.held(st, st.me).size()) + ("　" + Tx.t("gm_levy", Grand.levy(st).size()) if not Grand.levy(st).is_empty() else ""), 46, Ui.GOLD, true))
	if over != "":
		box.add_child(Ui.label(Tx.t("gm_" + over), 110, Color("f7dc94") if over == "win" else Color("e08a78"), true)); _said(Tx.t("gm_%s_d" % over)); box.add_child(_btn(Tx.t("gm_anew"), app.grand_drop, "main", Vector2(700, 150), 60)); box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 120), 52)); return
	if kept != "": box.add_child(_tile(Tx.t("resume_battle"), Tx.t("resume_sub"), "ic_boss", app.go_grand_war.bind("", kept), "main", Vector2(900, 160)))
	elif pick == "":
		for e: Array in (st.news as Array).slice(-4): box.add_child(Ui.label(Tx.t("gn_" + String(e[0]), [Tx.t("gp_" + String(e[1])), Tx.t("gc_" + String(e[2]))] if e[0] in ["took", "fell", "dug"] else Tx.t("gp_" + String(e[1])) if e[0] == "did_peace" else Tx.t("gc_" + String(e[2]))) if not e[0] in ["did_farm", "did_draft"] else Tx.t("gn_" + String(e[0])), 38, Ui.PAPER))
		_said(Tx.t("gm_choose")); var has := ["farm", "draft"].filter(func(w: String) -> bool: return Grand.stored(st, w) > 0); if not has.is_empty(): box.add_child(Ui.label("　".join(has.map(func(w: String) -> String: return Tx.t("gs_has_" + w, Grand.stored(st, w)))), 40, Ui.GOLD))
		box.add_child(Ui.label(Tx.t("gs_or"), 38, Ui.MUTED))
		for w: String in ["farm", "draft"]: if Grand.may_plan(D, st, w): box.add_child(_tile(Tx.t("gs_" + w), Tx.t("gs_%s_d" % w), PLANS[w], app.grand_plan.bind(w), "plain", Vector2(840, 150)))
		box.add_child(_btn(Tx.t("gm_rest"), app.grand_rest, "plain", Vector2(440, 110), 46))
	else:
		var his: String = st.own[pick]; var guard: bool = st.threat.get("city", "") == pick; box.add_child(Ui.label(Tx.t("gc_" + pick), 96, Color("f7dc94"), true))
		box.add_child(Ui.label((Tx.t("gp_" + his) if his != "" else Tx.t("gm_free")) + ("　" + Tx.t("gm_seat") if st.seat.get(his, "") == pick else "") + "　" + Tx.t("fc_lie_" + String(D.cities[pick].lie)) + "　" + Tx.t("gg_" + String(D.cities[pick].goods)), 42, Ui.PAPER))
		if guard and Grand.walled(st, pick): box.add_child(Ui.label(Tx.t("gs_walled"), 38, Ui.GOLD))
		if guard: _said(Tx.t("gm_threat", Tx.t("gp_" + String(st.threat.by)))); box.add_child(Ui.label(Tx.t("gm_lit_ours"), 38, Ui.GOLD)); box.add_child(_btn(Tx.t("gm_guard"), app.go_grand_war.bind(pick), "main", Vector2(700, 160), 66))
		elif Grand.may_march(D, st, pick):
			if Grand.last(st, pick): _said(Tx.t("gm_last"))
			if Grand.dug(st, pick): _said(Tx.t("gs_dug"))
			elif Grand.worn(st, pick) > 0: _said(Tx.t("gm_worn"))
			box.add_child(Ui.label(Tx.t("fc_" + Grand.people(D, st, pick)) + "　" + Tx.t("fc_l%d" % Grand.level(D, st, pick)), 42, Ui.MUTED)); box.add_child(Ui.label(Tx.t("gm_lit_free" if his == "" else "gm_lit_his"), 38, Ui.GOLD)); box.add_child(_btn(Tx.t("gm_march"), app.go_grand_war.bind(pick), "main", Vector2(700, 160), 66))
			for w: String in ["sow", "peace"]: if Grand.may_plan(D, st, w, pick): box.add_child(_tile(Tx.t("gs_" + w, Tx.t("gp_" + his)) if w == "peace" else Tx.t("gs_" + w), Tx.t("gs_%s_d" % w), PLANS[w], app.grand_plan.bind(w, pick), "plain", Vector2(840, 156)))
			if Grand.truce(st, his) > 0: box.add_child(Ui.label(Tx.t("gs_kept", Grand.truce(st, his)), 38, Ui.GOLD))
		elif his == st.me and st.threat.is_empty():
			_said(Tx.t("gs_walled" if Grand.walled(st, pick) else "gm_ours"))
			if Grand.may_plan(D, st, "wall", pick): box.add_child(_tile(Tx.t("gs_wall"), Tx.t("gs_wall_d"), PLANS.wall, app.grand_plan.bind("wall", pick), "main", Vector2(840, 166)))
		elif Grand.may_plan(D, st, "peace", pick): _said(Tx.t("gm_far")); box.add_child(_tile(Tx.t("gs_peace", Tx.t("gp_" + his)), Tx.t("gs_peace_d"), PLANS.peace, app.grand_plan.bind("peace", pick), "plain", Vector2(840, 156)))
		else: _said(Tx.t("gm_ours" if his == st.me else "gm_first" if not st.threat.is_empty() else "gm_far"))
	var r := _row(16); r.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(300, 116), 50)); r.add_child(_btn(Tx.t("gm_anew"), _grand_sure, "plain", Vector2(380, 116), 46))
func _said(t: String) -> void: var l := Ui.label(t, 40, Ui.PAPER); l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; l.custom_minimum_size.x = 860; l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; box.add_child(l)
func _grand_sure() -> void: _new(0.0, 30); _backdrop(0.72); back = app.go_grand; _head(Tx.t("gm_anew")); _said(Tx.t("gm_sure")); box.add_child(_btn(Tx.t("gm_anew"), app.grand_drop, "plain", Vector2(700, 140), 56)); box.add_child(_btn(Tx.t("back"), app.go_grand, "main", Vector2(700, 150), 60))
func _grand_lords(D: Dictionary) -> void: ## whose cause it is to be
	_head(Tx.t("grand")); _said(Tx.t("gm_intro")); var st := Grand.begin(D, "", 1); box.add_child(GrandMap.new(D, st, "", Callable(), 300.0 if get_viewport_rect().size.x > get_viewport_rect().size.y else 225.0)); split = box.get_child_count(); box.add_child(Ui.label(Tx.t("gm_whose"), 50, Ui.GOLD, true))
	for p: String in D.powers: box.add_child(_tile(Tx.t("gp_" + p), Tx.t("gp_%s_d" % p), "off_" + String(D.powers[p].lord), app.grand_begin.bind(p), "plain", Vector2(900, 168)))
	if app.save.body.has("grand_won"): box.add_child(Ui.label(Tx.t("gm_best", int(app.save.body.grand_won)), 40, Ui.GOLD))
	box.add_child(_btn(Tx.t("back"), app.go_title, "plain", Vector2(420, 120), 52))
func grand_result(c: Camp) -> void:
	var win := c.out == Camp.Out.WIN; var hold := c.setup.has("hold"); var town: String = Tx.t("gc_" + String(c.setup.grand)); _new(0.70, 30); back = app.go_grand
	var l := Ui.label(Tx.t("gr_%s_%s" % ["hold" if hold else "take", "win" if win else "lose"], town), 150, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700))
	if win: l.add_child(Glory.new())
	box.add_child(Ui.label(Tx.t("time") + "　" + Tx.clock(int(c.clock())) + "　　" + Tx.t("kills") + "　" + str(c.kills), 46, Ui.PAPER)); gap(20); box.add_child(_btn(Tx.t("gm_map"), app.go_grand, "main", Vector2(760, 160), 64))
class GrandMap extends Control: ## the land from above, its roads and its cities, each under the colours of whoever holds it
	const INK := {"iron": Color("3f78c9"), "ember": Color("c0392b"), "jiang": Color("2f8f6b"), "wolf": Color("8a5bb5"), "": Color("77736a")}
	var D: Dictionary; var st: Dictionary; var pick: String; var fn: Callable; var t := 0.0
	func _init(d: Dictionary, s: Dictionary, p: String, f: Callable, broad: float) -> void: D = d; st = s; pick = p; fn = f; custom_minimum_size = Vector2(4, 3) * broad; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func at(c: String) -> Vector2: return Vector2(D.cities[c].x, D.cities[c].y) * size
	func _gui_input(e: InputEvent) -> void:
		if not fn.is_valid() or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
		var best := ""; var bv := 110.0; for c: String in D.cities: var v := at(c).distance_to(e.position); if v < bv: bv = v; best = c
		if best != "": accept_event(); fn.call(best)
	func _draw() -> void:
		var k := size.x / 1240.0; draw_rect(Rect2(Vector2.ZERO, size).grow(8.0), Color(0.05, 0.035, 0.02)); draw_texture_rect(Ui.art("grand_map"), Rect2(Vector2.ZERO, size), false); draw_rect(Rect2(Vector2.ZERO, size).grow(3.0), Color(Ui.GOLD, 0.8), false, 4.0)
		for r: Array in D.roads: var a := at(r[0]); var b := at(r[1]); var hot: bool = not st.threat.is_empty() and st.threat.city in r and st.threat.by in [st.own[r[0]], st.own[r[1]]] or pick != "" and st.threat.is_empty() and pick in r and st.me != "" and (st.own[r[0]] == st.me) != (st.own[r[1]] == st.me); draw_dashed_line(a, b, Color(0.05, 0.03, 0.02, 0.65), 9.0 * k, 20.0 * k); draw_dashed_line(a, b, Color("ffd27a") if hot else Color(0.93, 0.85, 0.66, 0.85), 5.0 * k, 20.0 * k)
		for c: String in D.cities: _town(c, k)
		for c: String in D.cities: var o: String = st.own[c]; Ui.text(self, Ui.serif, Tx.t("gc_" + c), at(c) + Vector2(0, (74.0 if st.seat.get(o, "") == c else 62.0) * k), int(34 * k), Color("fff0c8") if o == st.me and st.me != "" else Ui.PAPER, 10) # the names over every flag
	func _town(c: String, k: float) -> void:
		var p := at(c); var o: String = st.own[c]; var seat: bool = st.seat.get(o, "") == c; var r := (50.0 if seat else 38.0) * k; var ink: Color = INK[o]
		if c == pick or st.threat.get("city", "") == c: draw_arc(p, r + (10.0 + 4.0 * sin(t * 5.0)) * k, 0.0, TAU, 48, Color("ffe08a") if c == pick else Color("ff6a4a"), 6.0 * k, true)
		elif fn.is_valid() and Grand.may_march(D, st, c): draw_arc(p, r + 7.0 * k, 0.0, TAU, 48, Color(1, 0.94, 0.75, 0.35 + 0.25 * sin(t * 2.5)), 4.0 * k, true)
		draw_circle(p + Vector2(0, 4) * k, r + 4.0 * k, Color(0, 0, 0, 0.45)); Ui.disc(self, p, r, ink.darkened(0.45)); var a := Ui.art("hall_keep_" + (o if o != "" else Grand.people(D, st, c))); draw_texture_rect(a, Rect2(p - Vector2(r, r) * 0.95, Vector2(r, r) * 1.9), false, Color.WHITE if o != "" else Color(0.72, 0.70, 0.66))
		if o != "": var f := p + Vector2(r * 0.72, -r * 0.5); var tall := 44.0 * k; draw_line(f + Vector2(0, 14.0 * k), f - Vector2(0, tall), Color(0.10, 0.06, 0.03), 5.0 * k); var w := Rect2(f - Vector2(0, tall), Vector2(50, 46) * k); draw_rect(w.grow(2.0 * k), Ui.GOLD if o == st.me else Color(0.08, 0.05, 0.03)); draw_rect(w, ink.darkened(0.15)); Ui.text(self, Ui.serif, Tx.t("gf_" + o), w.get_center(), int(36 * k), Ui.PAPER, 2)
func free_result(c: Camp) -> void:
	var win := c.out == Camp.Out.WIN; var end := "win" if win else "lose"; _new(0.70, 30); back = app.go_free; var l := Ui.label(Tx.t("fc_" + end), 190, Color("f7dc94") if win else Color("e08a78"), true); l.add_theme_constant_override("outline_size", 24); l.add_theme_color_override("font_outline_color", Color("2a0f0c")); box.add_child(l); box.add_child(Ui.Rule.new(700)); box.add_child(Ui.label(Tx.t("fc_why_" + ("reign_" if c.reign_by >= 0 and c.reign_t >= float(c.C.posts.reign) else "") + end), 56, Ui.PAPER))
	if win: l.add_child(Glory.new())
	if win and not app.free_news.is_empty(): box.add_child(Ui.label(Tx.t("fc_first", [Tx.t("fc_" + String(c.players[0].faction)), Tx.t("fc_l%d" % int(c.setup.players[1].level))]) if app.free_news[0] == "first" else Tx.t("fc_faster", Tx.clock(int(app.free_news[1]))), 52, Ui.GOLD))
	var p := Ui.Plate.new(Vector2(1000, 190)); box.add_child(p); var i := 0
	for v: Array in [["time", Tx.clock(int(c.clock()))], ["kills", str(c.kills)], ["fc_mined", str(int(c.players[0].mined))]]: var a := Ui.label(v[1], 74, Ui.PAPER); a.size = Vector2(333, 90); _put(a, Vector2(i * 333, 24), p); var q := Ui.label(Tx.t(v[0]), 38, Ui.MUTED); q.size = Vector2(333, 50); _put(q, Vector2(i * 333, 120), p); i += 1
	gap(20); for b: Array in [["again", app.go_free_war.bind(c.setup), "main"], ["fc_setup", app.go_free, "plain"]]: box.add_child(_btn(Tx.t(b[0]), b[1], b[2], Vector2(760, 160), 64))
