class_name Herald extends Control
## The enemy commander is announced: the edges of the picture close, his name is written across it in one stroke. It takes no touches.
const LONG := 2.5
var age := LONG; var title := ""; var line := ""
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT)
func announce(at: String) -> void: var id := HardStage.city(at); title = Tx.t("boss_name_" + id); line = Tx.t("boss_" + id); age = 0.0; queue_redraw()
func live() -> bool: return age < LONG
func shown() -> float: return smoothstep(0.0, 0.30, age) * (1.0 - smoothstep(LONG - 0.45, LONG, age))
func stop() -> void: age = LONG; queue_redraw()
func _process(dt: float) -> void:
	if live() and is_visible_in_tree(): age += dt; queue_redraw()
func _draw() -> void:
	if not live(): return
	var k := shown(); var u := minf(1.0, minf(size.x / 1206.0, size.y / 1500.0)); var bar := size.y * 0.085 * k; var ink := Color(0.03, 0.02, 0.03, 0.94)
	draw_rect(Rect2(0, 0, size.x, bar), ink); draw_rect(Rect2(0, size.y - bar, size.x, bar), ink)
	var mid := Vector2(size.x * 0.5, size.y * 0.66); var run := smoothstep(0.12, 0.42, age); var fade := Color(ink, 0.0)
	for side: float in [-1.0, 1.0]: # a dark band behind the name, gone at both ends
		var far := mid.x + side * minf(size.x * 0.5, 620.0 * u); var c := Color(ink, 0.78 * k); draw_polygon(PackedVector2Array([Vector2(mid.x, mid.y - 170 * u), Vector2(far, mid.y - 170 * u), Vector2(far, mid.y + 170 * u), Vector2(mid.x, mid.y + 170 * u)]), PackedColorArray([c, fade, fade, c]))
	var w := 430.0 * u * run; var red := Color(0.72, 0.10, 0.06, 0.95 * k); var stroke := PackedVector2Array(); var y := mid.y + 66 * u # a brush stroke: heavy where it lands, thin where it leaves
	for i in 13: var a := i / 12.0; stroke.append(Vector2(mid.x - w + 2.0 * w * a, y - (13.0 * (1.0 - a) + 2.0 + 2.5 * sin(a * 21.0)) * u))
	for i in 13: var a := 1.0 - i / 12.0; stroke.append(Vector2(mid.x - w + 2.0 * w * a, y + (10.0 * (1.0 - a) + 1.0 + 2.0 * sin(a * 17.0 + 2.0)) * u))
	if run > 0.05: draw_colored_polygon(stroke, red)
	var land := 1.0 + 0.55 * pow(1.0 - smoothstep(0.05, 0.34, age), 2.0); Ui.text(self, Ui.serif, title, mid - Vector2(0, 40 * u), int(168 * u * land), Color(1.0, 0.90, 0.74, k), int(14 * u)); Ui.text(self, Ui.sans, line, mid + Vector2(0, 118 * u), int(46 * u), Color(0.95, 0.84, 0.68, k * run), int(6 * u))
