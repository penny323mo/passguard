class_name Ui
## Look of the interface: dark iron plates with cut corners, thin gold lines, serif titles.
const INK := Color("12161f"); const IRON := Color("28303e"); const PAPER := Color("efe3c8"); const MUTED := Color("b3a88f"); const GOLD := Color("d9ac52"); const RED := Color("a62a26"); const BLUE := Color("2f63ad"); const TEAL := Color("1f7a70")
static var serif: Font = load("res://assets/fonts/title.ttf"); static var sans: Font = load("res://assets/fonts/ui.otf")
static func even(t: String, per: int) -> String: ## breaks a short text so that no line is left with one or two signs
	if per < 3 or t.length() <= per or t.contains("\n"): return t
	for i in range(mini(per, t.length() - 1), 2, -1): if t[i - 1] in "，。；：" and t.length() - i <= per: return t.left(i) + "\n" + t.substr(i)
	var lines := ceili(float(t.length()) / per); var out := ""; var at := 0
	for k in lines:
		var end := ceili(t.length() * (k + 1.0) / lines); if k < lines - 1 and end < t.length() and t[end] in "，。；：、": end -= 1
		out += t.substr(at, end - at) + ("\n" if k < lines - 1 else ""); at = end
	return out
static func label(t: String, size: int, c := PAPER, title := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.horizontal_alignment = align; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if title: l.add_theme_font_override("font", serif)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55)); l.add_theme_constant_override("shadow_offset_y", maxi(2, size / 22)); l.add_theme_constant_override("shadow_offset_x", 0); return l
static func cut(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position; var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])
static var boxes := {}
## Panels: smooth dark glass with a hairline of light along the top edge, one warm colour for the way forward. Drawn once into a small picture, then stretched.
const SKIN := {"fr_main": ["c4472f", "8a2418", "ffb48f", 1.0], "fr_gold": ["e9b551", "b9772a", "fff0c4", 1.0], "fr_plain": ["2b3950", "141c2b", "a9c0e6", 0.90], "fr_small": ["243046", "121926", "a9c0e6", 0.86], "fr_panel": ["1c2536", "0e141f", "93a9cc", 0.88], "fr_foe": ["5a2329", "2a1015", "ff9c8c", 0.92]}
static func _skin(n: String, m: int) -> ImageTexture:
	var d: Array = SKIN[n]; var w := m * 2 + 8; var h := m * 2 + 24; var im := Image.create(w, h, false, Image.FORMAT_RGBA8); var a := Color(d[0]); var b := Color(d[1]); var l := Color(d[2]); var rad := m * 0.62; var half := Vector2(w, h) * 0.5 - Vector2.ONE * 5.0
	for y in h: for x in w:
		var q := (Vector2(x + 0.5, y + 0.5) - Vector2(w, h) * 0.5).abs() - half + Vector2.ONE * rad; var s := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - rad; var v := clampf((y - 5.0) / (h - 10.0), 0.0, 1.0)
		var c := a.lerp(b, v); c.a = d[3]; var line := clampf(1.0 - absf(s + 1.6) / 1.5, 0.0, 1.0) * lerpf(0.62, 0.16, minf(1.0, v * 1.7)); c = c.lerp(Color(l, 1.0), line)
		var cover := clampf(0.5 - s, 0.0, 1.0); var shade := 0.34 * pow(clampf(1.0 - s / 5.0, 0.0, 1.0), 2.0); im.set_pixel(x, y, Color(c.r * cover, c.g * cover, c.b * cover, 1.0) if cover >= 1.0 and c.a >= 1.0 else Color(c.r, c.g, c.b, c.a) if cover >= 1.0 else Color(c.r * cover, c.g * cover, c.b * cover, lerpf(shade, c.a, cover)))
	return ImageTexture.create_from_image(im)
static func frame(ci: CanvasItem, n: String, r: Rect2, tone := Color.WHITE, m := 46.0) -> void:
	m = minf(m, minf(r.size.x, r.size.y) * 0.45); var k := "%s%d" % [n, int(m)]
	if not boxes.has(k): var b := StyleBoxTexture.new(); b.texture = _skin(n, maxi(6, int(m))); b.set_texture_margin_all(maxi(6, int(m))); boxes[k] = b
	boxes[k].modulate_color = tone; ci.draw_style_box(boxes[k], r.grow(4.0))
## Older pages ask for a plate by its colours: the frame that comes nearest is drawn.
static func plate(ci: CanvasItem, r: Rect2, top: Color, _low: Color, edge := GOLD, _c := 22.0, _w := 4.0, inner := true) -> void:
	var big := inner and r.size.y > 130.0; var red := top.r > top.b * 1.25 and top.r > 0.25; var lit := clampf(0.75 + top.get_luminance() * 1.6, 0.8, 1.45); var dim := lerpf(0.62, 1.0, clampf(edge.a * 1.4, 0.0, 1.0))
	frame(ci, "fr_gold" if red and top.r > 0.4 and top.g > top.r * 0.62 else ("fr_foe" if not big else "fr_main") if red else ("fr_plain" if big else "fr_small"), r, Color(lit * dim, lit * dim, lit * dim, minf(1.0, top.a + 0.15)), 46.0 if big else 34.0)
static func diamond(ci: CanvasItem, at: Vector2, s: float, c: Color) -> void: # a turned rectangle, which needs no buffer of its own
	ci.draw_set_transform(at, PI * 0.25); ci.draw_rect(Rect2(-s * 0.7071, -s * 0.7071, s * 1.4142, s * 1.4142), c); ci.draw_set_transform(Vector2.ZERO)
static var shades := []
static func _shade(top: float, mid: float, low: float) -> ImageTexture: # light falling on a rounded bar
	var im := Image.create(4, 64, false, Image.FORMAT_RGBA8)
	for y in 64: var v := y / 63.0; var g := lerpf(top, mid, v * 2.0) if v < 0.5 else lerpf(mid, low, v * 2.0 - 1.0); g += 0.22 * exp(-pow((v - 0.24) / 0.09, 2.0)) * top; for x in 4: im.set_pixel(x, y, Color(g, g, g))
	return ImageTexture.create_from_image(im)
## A metal rail with a rounded, lit filling. Pictures only: no buffers, so it may be drawn in every frame.
static func gauge(ci: CanvasItem, r: Rect2, f: float, c: Color, rim := 4.0) -> void:
	if shades.is_empty(): shades = [_shade(0.80, 0.62, 0.40), _shade(0.30, 0.55, 0.95)]
	ci.draw_rect(r.grow(rim + 2.0), Color(0, 0, 0, 0.6)); ci.draw_texture_rect(shades[0], r.grow(rim), false, Color(0.80, 0.60, 0.30)); ci.draw_rect(r.grow(1.0), Color(0.02, 0.02, 0.03)); ci.draw_texture_rect(shades[1], r, false, Color(0.13, 0.15, 0.20))
	var w := roundf(r.size.x * clampf(f, 0.0, 1.0)); if w < 1.0: return
	ci.draw_texture_rect(shades[0], Rect2(r.position, Vector2(w, r.size.y)), false, c * 1.35)
	if f < 1.0 and w > 6.0: ci.draw_rect(Rect2(r.position.x + w - 3.0, r.position.y, 3.0, r.size.y), Color(1.0, 0.92, 0.75, 0.55))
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
	if not pics.has(n):
		var p := "res://assets/ui/%s.png" % n; if not ResourceLoader.exists(p): p = "res://assets/ui/%s.jpg" % n
		pics[n] = load(p) if ResourceLoader.exists(p) else null
	return pics[n]

class Btn extends BaseButton:
	var t: String; var kind: String; var fs: int
	func _init(text_: String, fn: Callable, kind_ := "plain", size_ := Vector2(700, 150), fs_ := 60) -> void:
		t = text_; kind = kind_; fs = fs_; custom_minimum_size = size_; focus_mode = Control.FOCUS_NONE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER; pressed.connect(fn); button_down.connect(queue_redraw); button_up.connect(queue_redraw)
	func _draw() -> void:
		var d := is_pressed(); var r := Rect2(Vector2(0, 5 if d else 0), size); var c := PAPER if not disabled else Color(MUTED, 0.6); var tone := Color(0.45, 0.46, 0.5) if disabled else (Color(0.72, 0.72, 0.72) if d else Color.WHITE)
		Ui.frame(self, {"main": "fr_main", "main_s": "fr_gold", "small": "fr_small", "pause": "fr_small"}.get(kind, "fr_plain"), r, tone * (1.0 if kind != "main" else 1.12), 46.0 if size.y > 125.0 else 32.0)
		if kind == "pause": for sx in [-1.0, 1.0]: draw_rect(Rect2(size.x * 0.5 + sx * 15.0 - 8.0, r.position.y + size.y * 0.5 - 25.0, 16, 50), PAPER)
		else: Ui.text(self, Ui.serif if not kind in ["small", "main_s"] else Ui.sans, t, Vector2(size.x * 0.5, r.position.y + size.y * 0.5), fs, c)
class Tile extends Btn: ## a way into a part of the game: picture, name, and what waits there
	var pic: String; var sub: String; var mark := ""
	func _init(text_: String, sub_: String, pic_: String, fn: Callable, kind_ := "plain", size_ := Vector2(1080, 200)) -> void: super(text_, fn, kind_, size_, 64); sub = sub_; pic = pic_
	func _draw() -> void:
		var d := is_pressed(); var o := Vector2(0, 5 if d else 0); var tall := size.x < size.y * 2.2; var c := PAPER if not disabled else Color(MUTED, 0.7); var tone := Color(0.42, 0.43, 0.47) if disabled else (Color(0.72, 0.72, 0.72) if d else Color.WHITE)
		Ui.frame(self, "fr_main" if kind == "main" else "fr_plain", Rect2(o, size), tone * (1.12 if kind == "main" else 1.0)); var h := size.y * (0.86 if not tall else 0.53); var p := o + (Vector2(size.x * 0.5 - h * 0.5, 14) if tall else Vector2(34, size.y * 0.5 - h * 0.5)); draw_texture_rect(Ui.art(pic), Rect2(p, Vector2(h, h)), false, tone)
		if tall: Ui.text(self, Ui.serif, t, o + Vector2(size.x * 0.5, size.y * 0.70), 50, c, 8); Ui.text(self, Ui.sans, sub, o + Vector2(size.x * 0.5, size.y * 0.845), 30, GOLD if not disabled else MUTED, 6)
		else: var x := 34.0 + h + 34.0; draw_string_outline(Ui.serif, o + Vector2(x, size.y * 0.5 + 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 74, 12, Color(0, 0, 0, 0.6)); draw_string(Ui.serif, o + Vector2(x, size.y * 0.5 + 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 74, c); draw_string(Ui.sans, o + Vector2(x + 4, size.y * 0.5 + 58), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(PAPER, 0.72) if not disabled else MUTED)
		if mark != "": var w := Ui.sans.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 40.0; draw_rect(Rect2(size.x - w - 26, 22, w, 50), Color("d9ac52")); Ui.text(self, Ui.sans, mark, Vector2(size.x - w * 0.5 - 26, 47), 32, Color("2a1608"))
class Plate extends Control:
	var top := Color(IRON, 0.94); var low := Color(INK, 0.96); var edge := Color(GOLD, 0.7); var corner := 28.0
	func _init(size_ := Vector2.ZERO, edge_ := Color(GOLD, 0.7)) -> void: custom_minimum_size = size_; edge = edge_; mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void: var red := top.r > top.b * 1.25; Ui.frame(self, "fr_foe" if red else "fr_panel", Rect2(Vector2.ZERO, size), Color(1, 1, 1, top.a) * lerpf(0.75, 1.1, edge.a), 46.0 if size.y > 130.0 else 34.0)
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
