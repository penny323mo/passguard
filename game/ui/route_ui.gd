class_name RouteUi
## Pieces of the march's pages (PG-REQ-410 to 412): the road, the army, a captain, the land of a stop.
const PAY := {"men": "card_light", "squad": "g_flag", "relic": "ic_chest", "glory": "ic_boss"}
const TASK := {"hold": "ic_stand", "storm": "hall_drill", "loot": "spoil_grain", "rescue": "g_cup", "break": "g_boots", "slay": "g_blade", "last": "ic_boss"}
static func pic_of(u: String) -> Texture2D: return Ui.art(CampHud.PICS[u]) if CampHud.PICS.has(u) else Ui.art("off_" + u.substr(2))
static func name_of(u: String) -> String: return Tx.t("who_" + u.substr(2)) if u.begins_with("o_") else Tx.t("fu_" + u)
class Army extends Control: ## every squad: who they are, how many are left, how good they have become
	var D: Dictionary; var l: Array; var tops: Callable; const W := 168.0
	func _init(d: Dictionary, army: Array, t: Callable) -> void: D = d; l = army; tops = t; custom_minimum_size = Vector2(minf(1060.0, maxf(1, l.size()) * W), 226); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var step := size.x / maxi(1, l.size())
		for i in l.size():
			var a: Dictionary = l[i]; var top: int = tops.call(a.u); var n := mini(int(a.n), top); var c := Vector2((i + 0.5) * step, 62); var r := minf(58.0, step * 0.46); Ui.disc(self, c, r + 4.0, Ui.GOLD if i == 0 else Color("8a642a")); Ui.disc(self, c, r, Color(0.10, 0.17, 0.27)); draw_texture_rect(RouteUi.pic_of(a.u), Rect2(c - Vector2(r, r) * 0.94, Vector2(r, r) * 1.88), false)
			Ui.text(self, Ui.sans, "%d/%d" % [n, top], Vector2(c.x, 148), 34, Ui.PAPER if n == top else Color("f0b05a") if n * 2 >= top else Color("f07a5a"), 8)
			var f := float(a.get("hp", float(n) / top)); var b := Rect2(c.x - step * 0.36, 170, step * 0.72, 12); draw_rect(b.grow(3), Color(0, 0, 0, 0.6)); draw_rect(Rect2(b.position, Vector2(b.size.x * f, b.size.y)), Color("a02418").lerp(Color("7cc060"), f))
			var k := March.rank_of(D, int(a.xp)); for j in k: Ui.diamond(self, Vector2(c.x + (j - (k - 1) * 0.5) * 28.0, 206), 11, Ui.GOLD)
class Ground extends Control: ## the ground of a stop from above, as it will be found
	static var seen := {}
	var id: String; var T: Dictionary
	func _init(D: Dictionary, k: String, tall := 420.0) -> void:
		id = k; T = D.stops[k]; custom_minimum_size = Vector2(tall * float(T.land.shape[0]) / float(T.land.shape[1]), tall); size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not seen.has(k): seen[k] = ImageTexture.create_from_image(CampHud.Small.picture(CampMap.new(T.land.shape, 2, 1, T.land)))
	func at(x: float, d: float) -> Vector2: return Vector2(x / float(T.land.shape[0]) + 0.5, 1.0 - d / float(T.land.shape[1])) * size
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size).grow(7), Color("120c06")); draw_rect(Rect2(Vector2.ZERO, size).grow(4), Color("9a7434")); draw_texture_rect(seen[id], Rect2(Vector2.ZERO, size), false)
		for o: Array in T.get("walls", []): draw_line(at(float(o[1]) - float(o[2]), float(o[3]) + 1), at(float(o[1]) + float(o[2]), float(o[3]) + 1), Color("e6d6b0"), 7.0)
		for o: Array in T.men: if int(o[0]) == 1: draw_circle(at(o[2], o[3]), 9.0, Color(0, 0, 0, 0.6)); draw_circle(at(o[2], o[3]), 7.0, Color("ec5a44"))
		for b: Dictionary in T.beats: for a: Array in b.do:
			if a[0] == "goal" and a.size() > 3 and b.id == "open": Ui.diamond(self, at(a[2], a[3]), 15, Color(0, 0, 0, 0.7)); Ui.diamond(self, at(a[2], a[3]), 11, Ui.GOLD)
			if a[0] == "pin": draw_circle(at(a[2], a[3]), 7.0, Color("7cc8f0"))
		var s := at(T.land.starts[0][0], T.land.starts[0][1]); draw_circle(s, 14.0, Color(0, 0, 0, 0.6)); draw_circle(s, 11.0, Color("5aa0f0"))
class Road extends Control: ## the stops in their order; those of the next step may be touched
	var D: Dictionary; var st: Dictionary; var pick: int; var fn: Callable; var t := 0.0
	func _init(d: Dictionary, s: Dictionary, p: int, f: Callable, sz: Vector2) -> void: D = d; st = s; pick = p; fn = f; custom_minimum_size = sz; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func at(row: int, col: int) -> Vector2:
		var n: int = st.road[row].size(); var rows: int = st.road.size(); var flat := size.x > size.y; var a := (row + 0.5) / rows; var b := (col + 0.5) / n if n > 1 else 0.5; b = lerpf(0.5, b, 0.82) + (0.03 if row % 2 else -0.03); return Vector2(a, b) * size if flat else Vector2(b, 1.0 - a) * size
	func _gui_input(e: InputEvent) -> void:
		if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or int(st.row) >= st.road.size(): return
		var best := -1; var bv := 120.0; for c in st.road[int(st.row)].size(): var v := at(int(st.row), c).distance_to(e.position); if v < bv: bv = v; best = c
		if best >= 0: accept_event(); fn.call(best)
	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size); draw_rect(all.grow(9), Color("120c06")); draw_rect(all.grow(6), Color("9a7434")); var m := Ui.art("war_map"); var ms := m.get_size(); var k := maxf(size.x / ms.x, size.y / ms.y); var z := size / k; draw_texture_rect_region(m, all, Rect2((ms - z) * 0.5, z), Color(0.62, 0.57, 0.55))
		for row in st.road.size() - 1:
			for a in st.road[row].size(): for b in st.road[row + 1].size():
				var been: bool = st.way.size() > row and int(st.way[row]) == a and (st.way.size() > row + 1 and int(st.way[row + 1]) == b or st.way.size() == row + 1); draw_line(at(row, a), at(row + 1, b), Color(0.05, 0.03, 0.02, 0.55), 15.0, true); draw_line(at(row, a), at(row + 1, b), Color("f0c070") if been else Color("8d7350", 0.75), 8.0 if been else 5.0, true)
		for row in st.road.size(): for c in st.road[row].size():
			var o: Dictionary = st.road[row][c]; var p := at(row, c); var now: bool = row == int(st.row); var been: bool = st.way.size() > row and int(st.way[row]) == c; var r := 50.0 if o.pay != "glory" else 62.0; var tone := Color.WHITE if now or been else Color(0.60, 0.58, 0.56) if row > int(st.row) else Color(0.30, 0.30, 0.30)
			if now: draw_arc(p, r + 12.0 + 4.0 * sin(t * 4.0), 0, TAU, 48, Color("ffe08a") if c == pick else Color(1, 0.94, 0.75, 0.5), 7.0 if c == pick else 4.0, true)
			Ui.disc(self, p + Vector2(0, 6), r + 5.0, Color(0, 0, 0, 0.5)); Ui.disc(self, p, r, (Color("7a2018") if o.elite or o.pay == "glory" else Color("2b3a52")) * tone); draw_texture_rect(Ui.art(RouteUi.TASK[D.stops[o.id].task]), Rect2(p - Vector2(r, r) * 0.82, Vector2(r, r) * 1.64), false, tone)
			if o.pay != "glory": Ui.disc(self, p + Vector2(r, r) * 0.72, 25, Color("2a1608")); draw_texture_rect(Ui.art(RouteUi.PAY[o.pay]), Rect2(p + Vector2(r, r) * 0.72 - Vector2(22, 22), Vector2(44, 44)), false, tone)
			Ui.text(self, Ui.serif, Tx.t("mt_" + String(D.stops[o.id].task)), p + Vector2(0, r + 30.0), 34, Ui.PAPER if now or been else Ui.MUTED, 9)
class Lord extends Ui.Btn: ## a captain who may lead the march
	var w: String; var on: bool; var shut: bool; var need := 0
	func _init(a: String, chosen: bool, closed: bool, f: Callable, far: int) -> void: super("", f, "lord", Vector2(212, 300), 40); name = "lord_" + a; w = a; need = far; on = chosen; shut = closed
	func _draw() -> void:
		var b := Rect2(0, 0, 212, 283); draw_rect(b.grow(5.0), Color(0.05, 0.035, 0.02)); draw_texture_rect(Ui.art("card_" + w), b, false, Color(0.32, 0.32, 0.34) if shut else Color.WHITE); draw_texture_rect(Menus.Backdrop._fade(), Rect2(0, 175, 212, 108), false); draw_rect(b.grow(2.0), Color("ffe08a") if on else Color("8a642a"), false, 9.0 if on else 4.0); Ui.text(self, Ui.serif, Tx.t("who_" + w), Vector2(106, 246), 46, Ui.MUTED if shut else Color("fbe6b0"), 8)
		if shut: Ui.text(self, Ui.sans, Tx.t("mr_need", need), Vector2(106, 130), 34, Ui.PAPER, 9)
class Offer extends Ui.Btn: ## one of three
	var pic: Texture2D; var head: String
	func _init(k: int, o: Array, D: Dictionary, f: Callable) -> void:
		super("", f, "offer", Vector2(1040, 216), 60); name = "offer_%d" % k; pic = Ui.art(D.relics[o[1]].pic) if o[0] == "relic" else RouteUi.pic_of(o[1]) if o[0] == "squad" else Ui.art({"all": "card_light", "fill": "g_cup", "drill": "hall_drill"}[o[1]])
		head = Tx.t("mx_" + String(o[1])) if o[0] != "squad" else Tx.t("fu_" + String(o[1])); var d := Ui.label(Tx.t("mx_%s_d" % o[1]) if o[0] != "squad" else Tx.t("mu_" + String(o[1])), 38, Ui.PAPER, false, HORIZONTAL_ALIGNMENT_LEFT); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.position = Vector2(250, 108); d.custom_minimum_size = Vector2(750, 90); add_child(d)
	func _draw() -> void:
		var o := Vector2(0, 5 if is_pressed() else 0); Ui.frame(self, "fr_plain", Rect2(o, size), Color(1.1, 1.1, 1.15)); Ui.disc(self, o + Vector2(130, 108), 86, Color("8a642a")); Ui.disc(self, o + Vector2(130, 108), 81, Color("1c2536")); draw_texture_rect(pic, Rect2(o + Vector2(130 - 74, 108 - 74), Vector2(148, 148)), false); draw_string(Ui.serif, o + Vector2(250, 84), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Ui.GOLD)
class Gear extends Ui.Btn: ## what gold buys before they set out
	var id: String; var G: Dictionary; var on: bool
	func _init(k: String, g: Dictionary, chosen: bool, dear: bool, f: Callable) -> void: super("", f, "gear", Vector2(330, 150), 40); name = "gear_" + k; id = k; G = g; on = chosen; disabled = dear
	func _draw() -> void:
		Ui.frame(self, "fr_main" if on else "fr_plain", Rect2(Vector2.ZERO, size), Color(0.5, 0.5, 0.55) if disabled else Color.WHITE); draw_texture_rect(Ui.art(G.pic), Rect2(16, 27, 96, 96), false, Color(0.5, 0.5, 0.5) if disabled else Color.WHITE); draw_string(Ui.serif, Vector2(122, 70), Tx.t("mg_" + id), HORIZONTAL_ALIGNMENT_LEFT, 200, 42, Ui.MUTED if disabled else Ui.PAPER); draw_string(Ui.sans, Vector2(122, 116), Tx.t("mg_cost", int(G.cost)), HORIZONTAL_ALIGNMENT_LEFT, 200, 34, Ui.MUTED if disabled else Ui.GOLD)
