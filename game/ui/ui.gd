class_name Ui
## Look of the interface: dark iron plates with cut corners, thin gold lines, serif titles.
const INK := Color("12161f"); const IRON := Color("28303e"); const PAPER := Color("efe3c8"); const MUTED := Color("b3a88f"); const GOLD := Color("d9ac52"); const RED := Color("a62a26"); const BLUE := Color("2f63ad"); const TEAL := Color("1f7a70")
static var serif: Font = load("res://assets/fonts/title.ttf"); static var sans: Font = load("res://assets/fonts/ui.otf")
static func label(t: String, size: int, c := PAPER, title := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.horizontal_alignment = align; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if title: l.add_theme_font_override("font", serif)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55)); l.add_theme_constant_override("shadow_offset_y", maxi(2, size / 22)); l.add_theme_constant_override("shadow_offset_x", 0); return l
static func cut(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position; var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])
static func plate(ci: CanvasItem, r: Rect2, top: Color, low: Color, edge := GOLD, c := 22.0, w := 4.0, inner := true) -> void:
	var p := cut(r, c); var col := PackedColorArray()
	for v in p: col.append(top.lerp(low, (v.y - r.position.y) / r.size.y))
	var sh := cut(Rect2(r.position + Vector2(0, 9), r.size), c); ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.38 * minf(1.0, top.a + 0.1))); ci.draw_polygon(p, col); p.append(p[0]); ci.draw_polyline(p, edge, w, true)
	if inner: var q := cut(r.grow(-11), c - 5.0); q.append(q[0]); ci.draw_polyline(q, Color(edge, edge.a * 0.35), 2.0, true)
static func diamond(ci: CanvasItem, at: Vector2, s: float, c: Color) -> void: # a turned rectangle, which needs no buffer of its own
	ci.draw_set_transform(at, PI * 0.25); ci.draw_rect(Rect2(-s * 0.7071, -s * 0.7071, s * 1.4142, s * 1.4142), c); ci.draw_set_transform(Vector2.ZERO)
static var disc_tex: ImageTexture
static func disc(ci: CanvasItem, at: Vector2, r: float, c: Color) -> void:
	if disc_tex == null:
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128: for x in 128: im.set_pixel(x, y, Color(1, 1, 1, clampf(63.0 - Vector2(x - 63.5, y - 63.5).length(), 0.0, 1.0)))
		im.generate_mipmaps(); disc_tex = ImageTexture.create_from_image(im)
	ci.draw_texture_rect(disc_tex, Rect2(at - Vector2.ONE * r * 1.016, Vector2.ONE * r * 2.032), false, c)
static func text(ci: CanvasItem, f: Font, t: String, c: Vector2, size: int, col: Color, outline := 0) -> void: # centred on a point
	var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size); var at := Vector2(c.x - s.x * 0.5, c.y + (f.get_ascent(size) - f.get_descent(size)) * 0.5)
	if outline > 0: ci.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0, 0, 0, 0.85 * col.a))
	ci.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
static var pics := {} # kept, because a texture used only inside _draw would be freed before it is shown
static func art(n: String) -> Texture2D:
	if not pics.has(n): var p := "res://assets/ui/%s.png" % n; pics[n] = load(p) if ResourceLoader.exists(p) else null
	return pics[n]

class Btn extends BaseButton:
	var t: String; var kind: String; var fs: int
	func _init(text_: String, fn: Callable, kind_ := "plain", size_ := Vector2(700, 150), fs_ := 60) -> void:
		t = text_; kind = kind_; fs = fs_; custom_minimum_size = size_; focus_mode = Control.FOCUS_NONE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER; pressed.connect(fn); button_down.connect(queue_redraw); button_up.connect(queue_redraw)
	func _draw() -> void:
		var d := is_pressed(); var r := Rect2(Vector2(0, 5 if d else 0), size); var a := IRON.lightened(0.10); var b := INK; var e := Color(GOLD, 0.75); var c := PAPER
		if kind == "main": a = Color("c9443a"); b = Color("6d1518"); e = GOLD.lightened(0.15)
		if kind == "main_s": a = Color("b98a35"); b = Color("6a4715"); e = GOLD.lightened(0.2)
		if disabled: a = Color(0.2, 0.21, 0.24); b = Color(0.12, 0.13, 0.15); e = Color(0.5, 0.5, 0.5, 0.5); c = Color(MUTED, 0.6)
		if d: a = a.darkened(0.22); b = b.darkened(0.2)
		Ui.plate(self, r, a, b, e, minf(26.0, size.y * 0.2))
		if kind == "main": for sx in [-1.0, 1.0]: Ui.diamond(self, Vector2(size.x * 0.5 + sx * (size.x * 0.5 - 52.0), r.position.y + size.y * 0.5), 11.0, GOLD)
		if kind == "pause": for sx in [-1.0, 1.0]: draw_rect(Rect2(size.x * 0.5 + sx * 15.0 - 8.0, r.position.y + size.y * 0.5 - 25.0, 16, 50), PAPER)
		else: Ui.text(self, Ui.serif if not kind in ["small", "main_s"] else Ui.sans, t, Vector2(size.x * 0.5, r.position.y + size.y * 0.5), fs, c)
class Plate extends Control:
	var top := Color(IRON, 0.94); var low := Color(INK, 0.96); var edge := Color(GOLD, 0.7); var corner := 28.0
	func _init(size_ := Vector2.ZERO, edge_ := Color(GOLD, 0.7)) -> void: custom_minimum_size = size_; edge = edge_; mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void: Ui.plate(self, Rect2(Vector2.ZERO, size), top, low, edge, corner)
class Rule extends Control: ## a thin gold line with a diamond
	func _init(w := 560.0) -> void: custom_minimum_size = Vector2(w, 40); mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		var y := size.y * 0.5; var m := size.x * 0.5; var g := Color(GOLD, 0.0)
		for sx in [-1.0, 1.0]: draw_polyline_colors(PackedVector2Array([Vector2(m + sx * 26, y), Vector2(m + sx * m, y)]), PackedColorArray([GOLD, g]), 3.0, true)
		Ui.diamond(self, Vector2(m, y), 11, GOLD)
static func shield(ci: CanvasItem, c: Vector2, s: float, on: bool, red := false) -> void:
	var p := PackedVector2Array([c + Vector2(-s, -s), c + Vector2(0, -s * 1.25), c + Vector2(s, -s), c + Vector2(s * 0.92, s * 0.25), c + Vector2(0, s * 1.3), c + Vector2(-s * 0.92, s * 0.25)]); var a := Color("7db4ee") if on else Color(0.16, 0.17, 0.2, 0.9); var b := Color("23538f") if on else Color(0.1, 0.1, 0.12, 0.9)
	if red: a = Color("e2664e"); b = Color("7a1c16")
	ci.draw_polygon(p, PackedColorArray([a, a, a, b, b, b])); p.append(p[0]); ci.draw_polyline(p, GOLD if on else Color(0.4, 0.4, 0.4, 0.8), 3.5, true)
