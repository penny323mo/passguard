class_name Card extends Control
const SIZE := Vector2(268, 376)
const GROUP := {"hero": 0, "archer": 0, "guard": 0, "catapult": 0, "ice": 1, "thunder": 1, "fire": 1, "arcane": 1, "tornado": 2, "cavalry": 2, "light": 0, "axe": 0, "giant": 0, "general": 0, "drum": 0, "rocks": 0}
const TINT := {"ice": Color("2b78b8"), "thunder": Color("a9781a"), "fire": Color("a93a1a"), "arcane": Color("6a37ac"), "tornado": Color("23786c"), "cavalry": Color("2a5698"), "drum": Color("8a5a24"), "rocks": Color("5a5f6b")}
var id := ""; var uid := -1; var dim := false; var cost := 0; var poor := false
static var glow_tex: GradientTexture2D
func _init(card: String, uid_ := -1) -> void:
	id = card; uid = uid_; custom_minimum_size = SIZE; size = SIZE; pivot_offset = SIZE * 0.5; mouse_filter = Control.MOUSE_FILTER_IGNORE; clip_contents = false
	if glow_tex == null: var g := Gradient.new(); g.colors = [Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.0)]; glow_tex = GradientTexture2D.new(); glow_tex.gradient = g; glow_tex.fill = GradientTexture2D.FILL_RADIAL; glow_tex.fill_from = Vector2(0.5, 0.5); glow_tex.fill_to = Vector2(1.0, 0.5)
func _draw() -> void:
	var c: Color = TINT.get(id, Color("33568c")); var r := Rect2(Vector2.ZERO, size); var k := size.x / SIZE.x
	Ui.plate(self, r, c.lightened(0.12), c.darkened(0.66), Ui.GOLD if not dim else Color(0.5, 0.5, 0.5), 24.0 * k, 5.0 * k)
	draw_texture_rect(glow_tex, Rect2(size.x * 0.02, size.y * 0.02, size.x * 0.96, size.y * 0.74), false, Color(c.lightened(0.45), 0.55))
	var a := Ui.art(("card_" if GROUP[id] == 0 or id == "cavalry" else "el_") + id)
	if a: var s := size.x * (0.96 if GROUP[id] == 0 or id == "cavalry" else 0.80); draw_texture_rect(a, Rect2(Vector2((size.x - s) * 0.5, size.y * 0.385 - s * 0.5), Vector2(s, s)), false)
	Ui.plate(self, Rect2(size.x * 0.06, size.y * 0.775, size.x * 0.88, size.y * 0.175), Color("2b2419"), Color("14110c"), Color(Ui.GOLD, 0.8), 10.0 * k, 2.5 * k, false)
	Ui.text(self, Ui.serif, Tx.t(id if id != "general" else "own_general"), Vector2(size.x * 0.5, size.y * 0.862), int(46 * k), Ui.PAPER)
	if cost > 0:
		if poor: draw_colored_polygon(Ui.cut(r, 24.0 * k), Color(0.02, 0.03, 0.05, 0.58))
		var at := Vector2(40, 40) * k; Ui.disc(self, at, 38 * k, Ui.GOLD if not poor else Color(0.45, 0.42, 0.36)); Ui.disc(self, at, 33 * k, Color("1d2c48")); Ui.text(self, Ui.sans, str(cost), at, int(48 * k), Color.WHITE if not poor else Color(0.75, 0.72, 0.68))
	if dim: draw_colored_polygon(Ui.cut(r, 24.0 * k), Color(0, 0, 0, 0.45))
