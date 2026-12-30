class_name RunUi
## Pieces of the expedition pages: the map of ten steps, school and relic cards.
const PIC := {"fight": "ic_war", "elite": "ic_elite", "chest": "ic_chest", "rest": "ic_rest", "event": "ic_event", "boss": "ic_boss"}
static func relic_pic(k: String, lead: String) -> Texture2D: var n: String = Expedition.RELICS[k][1]; return Ui.art(n if n != "lead" else "lead_" + lead)

class Road extends Control: ## the way from the gate at the bottom to the warlord at the top
	var e: Expedition; const W := 1080.0; const FLAT := Vector2(2130, 980); var flat := false ## on a screen turned on its side the road runs from left to right (PG-REQ-277)
	func _init(x: Expedition, h: float, lying := false) -> void: e = x; flat = lying; custom_minimum_size = FLAT if flat else Vector2(W, h); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func spot(y: int, c: int) -> Vector2:
		if flat: return Vector2(120.0 + y * (FLAT.x - 250.0) / (Expedition.ROWS - 1), FLAT.y * 0.5 - 10.0 + ((c - 1) * 300.0 + (18.0 if y % 2 else -18.0) if y < Expedition.ROWS - 1 else 0.0))
		var h := custom_minimum_size.y; return Vector2(W * 0.5 + (c - 1) * 330.0 + (18.0 if y % 2 else -18.0) if y < Expedition.ROWS - 1 else W * 0.5, h - 100.0 - y * (h - 210.0) / (Expedition.ROWS - 1))
	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, custom_minimum_size); var way: Array = e.s.path; draw_rect(all.grow(10.0), Color("120c06")); draw_rect(all.grow(7.0), Color("9a7434")); draw_rect(all.grow(3.0), Color("1c1309"))
		var m := Ui.art("war_map"); var ms := Vector2(m.get_size()); var cut := minf(ms.x, ms.y * all.size.x / all.size.y);
		if flat: draw_texture_rect_region(m, all, Rect2(0.0, ms.y * 0.36, -ms.x, ms.x * all.size.y / all.size.x), Color(0.66, 0.60, 0.58))
		else: draw_texture_rect_region(m, all, Rect2((ms.x - cut) * 0.5, 0.0, -cut, cut * all.size.y / all.size.x), Color(0.66, 0.60, 0.58)) # the campaign country from its far side, at dusk
		if flat: var x0 := all.size.x - 520.0; draw_polygon(PackedVector2Array([Vector2(all.size.x, 0), all.size, Vector2(x0, all.size.y), Vector2(x0, 0)]), PackedColorArray([Color(0.10, 0.03, 0.02, 0.62), Color(0.10, 0.03, 0.02, 0.62), Color(0.10, 0.03, 0.02, 0.0), Color(0.10, 0.03, 0.02, 0.0)]))
		else: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(all.size.x, 0), Vector2(all.size.x, 420), Vector2(0, 420)]), PackedColorArray([Color(0.10, 0.03, 0.02, 0.62), Color(0.10, 0.03, 0.02, 0.62), Color(0.10, 0.03, 0.02, 0.0), Color(0.10, 0.03, 0.02, 0.0)]))
		for part in 3: for y in Expedition.ROWS - 1: for c in 3: for t: Variant in e.s.map[y][c].to:
			var a := spot(y, c); var b := spot(y + 1, int(t)); var been := way.size() > y + 1 and int(way[y]) == c and int(way[y + 1]) == int(t); var lead := int(e.s.row) == y and int(e.s.col) == c; var line := PackedVector2Array(); var side := (b - a).orthogonal().normalized() * (16.0 if (y + c + int(t)) % 2 else -16.0)
			for k in 13: var u := k / 12.0; line.append(a.lerp(b, u) + side * sin(u * TAU))
			if part == 0: draw_polyline(line, Color(0.09, 0.055, 0.03, 0.62), 27.0, true)
			elif part == 1: draw_polyline(line, Color("d79a3c") if been else (Color("d9bd86") if lead else Color("8d7350")), 16.0 if been or lead else 13.0, true)
			elif been or lead: draw_polyline(line, Color("ffe3a0") if been else Color("fff0cc", 0.75), 4.0, true)
class Node_ extends Ui.Btn:
	var e: Expedition; var y: int; var c: int; var on: bool
	func _init(x: Expedition, y_: int, c_: int, can: bool, fn: Callable) -> void: e = x; y = y_; c = c_; on = can; super("", fn, "node", Vector2(190, 150), 30); name = "node_%d_%d" % [y, c]; disabled = not can; size = custom_minimum_size
	func _process(_d: float) -> void: if on: queue_redraw()
	func _draw() -> void:
		var n: Dictionary = e.s.map[y][c]; var way: Array = e.s.path; var been := way.size() > y and int(way[y]) == c; var past := y <= int(e.s.row); var mid := Vector2(size.x * 0.5, 62); var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005); var r := (62.0 if n.t != "boss" else 76.0) * (0.94 if is_pressed() else 1.0)
		if on: for k in 3: Ui.disc(self, mid, r + 26.0 - k * 7.0 + beat * 8.0, Color(1.0, 0.75, 0.32, 0.13 + 0.07 * beat))
		Ui.disc(self, mid + Vector2(0, 7), r + 5.0, Color(0, 0, 0, 0.5)); draw_texture_rect(Ui.art(PIC[n.t]), Rect2(mid - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color.WHITE if on or been else (Color(0.36, 0.35, 0.35) if past else Color(0.86, 0.84, 0.82)))
		if been: Ui.disc(self, mid + Vector2(44, 40), 17, Color("2a1608")); Ui.diamond(self, mid + Vector2(44, 40), 11, Ui.GOLD)
		if n.t == "boss" and e.lord() != "": Ui.text(self, Ui.sans, Tx.t("lord_way_" + e.lord()), Vector2(size.x * 0.5, 152), 32, Color("ffb79a"), 10)
		if n["trait"] != "": Ui.text(self, Ui.sans, Tx.t("trait_" + n["trait"]), Vector2(size.x * 0.5, 138), 30, Color("ff9f7a") if not past or been else Ui.MUTED, 10)

class School extends Ui.Btn:
	var id: String; var on: bool
	func _init(i: String, chosen: bool, fn: Callable) -> void: super("", fn, "school", Vector2(350, 560), 50); name = "school_" + i; id = i; on = chosen; var d := Ui.label(Ui.even(Tx.t("school_%s_d" % i), 9), 32, Ui.PAPER if on else Ui.MUTED); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.position = Vector2(30, 412); d.custom_minimum_size = Vector2(290, 120); add_child(d)
	func _draw() -> void:
		if on: Ui.frame(self, "fr_gold", Rect2(Vector2.ZERO, size)) # a gold rim marks the choice; the words stay on dark ground
		Ui.frame(self, "fr_plain", Rect2(Vector2.ZERO, size).grow(-11.0 if on else 0.0), Color(1.25, 1.25, 1.3) if on else Color(0.7, 0.72, 0.78)); draw_texture_rect(Card.glow_tex, Rect2(25, 20, 300, 300), false, Color(1, 0.85, 0.6, 0.4 if on else 0.12)); draw_texture_rect(Ui.art("card_" + Expedition.SCHOOLS[id][0]), Rect2(30, 26, 290, 290), false, Color.WHITE if on else Color(0.7, 0.7, 0.72)); Ui.text(self, Ui.serif, Tx.t("school_" + id), Vector2(175, 358), 52, Ui.PAPER, 10)

class Relic extends Ui.Btn: ## one of three, or a line in the list
	var id: String; var lead: String
	func _init(i: String, n: int, lead_: String, fn: Callable) -> void:
		super("", fn, "relic", Vector2(1040, 250), 60); name = "relic_%d" % n; id = i; lead = lead_
		var d := Ui.label(Tx.t("relic_%s_d" % i), 40, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.position = Vector2(280, 122); d.custom_minimum_size = Vector2(710, 100); add_child(d)
	func _draw() -> void:
		var o := Vector2(0, 5 if is_pressed() else 0); Ui.frame(self, "fr_plain", Rect2(o, size), Color(1.1, 1.1, 1.15)); Ui.disc(self, o + Vector2(148, 125), 104, Color("6b4a16")); Ui.disc(self, o + Vector2(148, 125), 98, Color("241a10")); var h := 184.0; draw_texture_rect(RunUi.relic_pic(id, lead), Rect2(o + Vector2(148 - h * 0.5, 125 - h * 0.5), Vector2(h, h)), false); draw_string(Ui.serif, o + Vector2(280, 96), Tx.t("relic_" + id), HORIZONTAL_ALIGNMENT_LEFT, -1, 66, Color("f6e4ba"))
class Strip extends Ui.Btn: ## the relics carried; a touch opens the list
	var e: Expedition
	func _init(x: Expedition, fn: Callable) -> void: e = x; super("", fn, "strip", Vector2(1080, 128), 30); name = "relics"
	func _draw() -> void:
		Ui.frame(self, "fr_small", Rect2(Vector2.ZERO, size), Color.WHITE, 34.0); var n: int = e.s.relics.size(); var step := minf(108.0, 1000.0 / maxi(1, n))
		for i in n: var at := Vector2(80 + i * step, 64); Ui.disc(self, at, 48, Color("8a642a")); Ui.disc(self, at, 44, Color("1c1610")); draw_texture_rect(RunUi.relic_pic(e.s.relics[i], e.s.lead), Rect2(at - Vector2(40, 40), Vector2(80, 80)), false)
class Gate extends Control: ## what is left of the gate, carried from battle to battle
	var e: Expedition
	func _init(x: Expedition) -> void: e = x; custom_minimum_size = Vector2(1080, 116); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Ui.frame(self, "fr_small", Rect2(Vector2.ZERO, size), Color.WHITE, 34.0); draw_texture_rect(Ui.art("ic_stand"), Rect2(18, 8, 100, 100), false); var w := 560.0; var f := float(e.s.hp) / float(e.s.top); Ui.gauge(self, Rect2(142, 42, w - 4, 32), f, Color("a02418").lerp(Color("d8a040"), f)); Ui.text(self, Ui.sans, "%d / %d" % [int(e.s.hp), int(e.s.top)], Vector2(140 + w * 0.5, 58), 34, Ui.PAPER, 10)
		Ui.text(self, Ui.serif, Tx.t("tier_n", int(e.s.tier)) if e.s.daily == "" else Tx.t("daily"), Vector2(890, 58), 46, Ui.GOLD, 8)
