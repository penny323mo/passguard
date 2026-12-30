class_name WarUi
## Pieces of the campaign screens: cities on the map, commander and troop plates, the cards of a choice.
const TROOP_ART := {"lancer": "card_cavalry"}; const TROOP_NAME := {"lancer": "cavalry", "general": "own_general"}
static func troop_art(k: String) -> Texture2D: return Ui.art(TROOP_ART.get(k, "card_" + k))
static func troop_name(k: String) -> String: return Tx.t(TROOP_NAME.get(k, k))
static func coin(ci: CanvasItem, at: Vector2, r: float) -> void: Ui.disc(ci, at, r, Color("6b4a16")); Ui.disc(ci, at, r * 0.88, Color("e3b64f")); Ui.disc(ci, at, r * 0.62, Color("b98527")); ci.draw_rect(Rect2(at - Vector2.ONE * r * 0.22, Vector2.ONE * r * 0.44), Color("6b4a16"))

class City extends Ui.Btn: ## a city on the map: whose it is, what kind of battle it needs, how well it was won
	var id: String; var war: Campaign; var best := 0; var crown := false ## its harder battle is won as well
	func _init(i: String, w: Campaign, open: bool, stars: int, fn: Callable) -> void:
		super("", fn, "city", Vector2(246, 232), 38); name = i; id = i; war = w; best = stars; disabled = not open; size = custom_minimum_size
	func _process(_d: float) -> void: if not disabled and (not war.held(id) or war.s.raid == id): queue_redraw()
	func _draw() -> void:
		var mine := war.held(id); var raid: bool = war.s.raid == id; var mid := Vector2(size.x * 0.5, 84); var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		if not disabled and not mine or raid: var c := Color("ff6a3c") if raid else Ui.GOLD; for k in 3: Ui.disc(self, mid + Vector2(0, 26), 104.0 - k * 22.0 + beat * 10.0, Color(c, 0.10 + 0.05 * beat))
		var a := Ui.art("city_%s%s" % ["blue" if mine else "red", "_keep" if Campaign.depth(id) >= 4 or id[0] == "C" else ""]); var w := 262.0 if not is_pressed() else 248.0
		draw_texture_rect(a, Rect2(mid.x - w * 0.5, mid.y - w * 0.444, w, w * 0.889), false, Color(0.66, 0.66, 0.70) if disabled else Color.WHITE)
		var tw := Ui.serif.get_string_size(Tx.t("at_" + id), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 34.0; draw_rect(Rect2(mid.x - tw * 0.5, 160, tw, 48), Color(0.04, 0.05, 0.07, 0.80)); draw_rect(Rect2(mid.x - tw * 0.5, 160, tw, 3), Color("ff7a4a") if raid else (Color("6fa8ea") if mine else Color("d2553f"))); Ui.text(self, Ui.serif, Tx.t("at_" + id), Vector2(mid.x, 184), 36, Ui.PAPER if not disabled else Ui.MUTED)
		Ui.disc(self, Vector2(34, 42), 29, Ui.GOLD if not disabled else Color(0.4, 0.4, 0.4)); Ui.disc(self, Vector2(34, 42), 25, Color("20396a") if id[0] != "C" else Color("7a2320")); Ui.text(self, Ui.serif, Tx.t("kind_" + ("c" if id[0] == "C" else "d")), Vector2(34, 42), 32, Ui.PAPER)
		if crown: Ui.disc(self, Vector2(212, 42), 27.0, Color("2a0f0c")); Ui.diamond(self, Vector2(212, 42), 19, Color("ff7a3a"))
		if raid: draw_rect(Rect2(mid.x - 100, 212, 200, 40), Color("7a1c10")); Ui.text(self, Ui.sans, Tx.t("raid_left", int(war.s.raid_left)), Vector2(mid.x, 232), 28, Color("ffd9a0"))
		elif mine: for i in 3: Ui.diamond(self, Vector2(mid.x + (i - 1) * 30, 222), 10, Ui.GOLD if i < best else Color(0, 0, 0, 0.6))

class Lead extends Ui.Btn:
	var id: String; var on: bool; var need: int
	func _init(i: String, chosen: bool, open: bool, cities: int, sz: Vector2, fn: Callable) -> void: super("", fn, "lead", sz, 56); name = "lead_" + i; id = i; on = chosen; need = cities; disabled = not open
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); Ui.plate(self, r, Color("3d4f73") if on else Color("2a303c"), Ui.INK, Ui.GOLD.lightened(0.2) if on else Color(Ui.GOLD, 0.35), 24.0, 7.0 if on else 3.0, false)
		var h := size.y - 26.0; var w := h * 0.8; var pic := Ui.art("lead_" + id); var vis := minf(w, size.x - 20.0); var k := pic.get_height() / h; draw_texture_rect_region(pic, Rect2(size.x * 0.5 - vis * 0.5, 12, vis, h), Rect2((w - vis) * 0.5 * k, 0, vis * k, pic.get_height()), Color.WHITE if not disabled else Color(0.12, 0.13, 0.16))
		draw_rect(Rect2(8, size.y - 128, size.x - 16, 116), Color(0.04, 0.05, 0.07, 0.82)); Ui.text(self, Ui.serif, Tx.t("lead_" + id), Vector2(size.x * 0.5, size.y - 92), 54, Ui.PAPER if not disabled else Ui.MUTED); Ui.text(self, Ui.sans, Tx.t("skill_" + id) if not disabled else Tx.t("lead_need", need), Vector2(size.x * 0.5, size.y - 40), 34, Ui.GOLD if not disabled else Ui.MUTED)

class Troop extends Ui.Btn: ## tap to train
	var k: String; var lv: int; var price: int; var can: bool
	func _init(kind_: String, war: Campaign, fn: Callable) -> void: super("", fn, "troop", Vector2(534, 196), 44); k = kind_; name = "train_" + k; lv = war.level(k); price = war.price(k); can = price > 0 and int(war.s.gold) >= price
	func _draw() -> void:
		var d := is_pressed(); Ui.plate(self, Rect2(Vector2.ZERO, size), Ui.IRON.lightened(0.06 if not d else 0.0), Ui.INK, Color(Ui.GOLD, 0.8 if can else 0.3), 22.0, 4.0, false); draw_texture_rect(WarUi.troop_art(k), Rect2(8, 6, 184, 184), false)
		var f := Ui.serif; draw_string(f, Vector2(204, 62), WarUi.troop_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Ui.PAPER)
		for i in Campaign.TOP: Ui.gauge(self, Rect2(208 + i * 42, 83, 32, 15), 1.0 if i < lv else 0.0, Ui.GOLD, 2.0)
		var btn := Rect2(204, 118, 308, 60); Ui.frame(self, "fr_main" if can else "fr_small", btn, Color.WHITE if can else Color(0.6, 0.6, 0.6), 20.0)
		if price > 0: WarUi.coin(self, Vector2(240, 148), 20); Ui.text(self, Ui.sans, str(price), Vector2(312, 148), 40, Ui.PAPER if can else Ui.MUTED); Ui.text(self, Ui.serif, Tx.t("train"), Vector2(434, 148), 38, Ui.PAPER if can else Ui.MUTED)
		else: Ui.text(self, Ui.serif, Tx.t("top_level"), btn.get_center(), 38, Ui.GOLD)

class Pick extends Ui.Btn: ## a card in the preview that can be chosen or left at home
	var card: Card; var words: String; var state: int ## 0 plain, 1 chosen, 2 stays home
	func _init(c: String, cost: int, text_: String, w: float, st: int, fn: Callable) -> void:
		super("", fn, "pick", Vector2(w, 236), 32); name = "card_" + c; state = st; card = Card.new(c); card.cost = cost; card.dim = st == 2; card.scale = Vector2.ONE * 0.54; card.pivot_offset = Vector2.ZERO; card.position = Vector2(16, 16); add_child(card)
		var d := Ui.label(Ui.even(text_, int((w - 188) / 32.0)), 32, Ui.PAPER if st != 2 else Color(Ui.MUTED, 0.6), false, HORIZONTAL_ALIGNMENT_LEFT); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.custom_minimum_size = Vector2(w - 188, 204); d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; d.position = Vector2(170, 14); add_child(d)
	func _draw() -> void:
		Ui.plate(self, Rect2(Vector2.ZERO, size), Color("3d4f73") if state == 1 else Ui.IRON, Ui.INK, Ui.GOLD.lightened(0.2) if state == 1 else Color(Ui.GOLD, 0.5 if state == 0 else 0.15), 24.0, 7.0 if state == 1 else 3.5, false)

class Boon extends Ui.Btn: ## one of three choices in battle
	const ART := {"sharp": "card_axe", "tough": "card_guard", "swift": "card_cavalry", "zeal": "", "stock": "card_stores"}
	var id: String; var lead: String; var war: bool
	func _init(i: String, n: int, lead_: String, attack: bool, fn: Callable) -> void:
		super("", fn, "boon", Vector2(350, 640), 60); name = "boon_%d" % n; id = i; lead = lead_; war = attack; var d := Ui.label(Ui.even(Tx.t("boon_%s_d%s" % [i, "_c" if attack and i == "stock" else ""]), 7), 38, Ui.PAPER); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.position = Vector2(26, 462); d.custom_minimum_size = Vector2(298, 150); add_child(d)
	func _draw() -> void:
		Ui.plate(self, Rect2(Vector2(0, 6 if is_pressed() else 0), size), Color("41557d"), Color("141a28"), Ui.GOLD, 30.0, 6.0); var a := Ui.art(ART[id] if ART[id] != "" else "lead_" + lead); draw_texture_rect(Card.glow_tex, Rect2(5, 20, 340, 340), false, Color(0.6, 0.75, 1.0, 0.5)); var w := 320.0 if ART[id] != "" else 256.0
		draw_texture_rect(a, Rect2(175 - w * 0.5, 30, w, 320), false); Ui.text(self, Ui.serif, Tx.t("boon_" + id), Vector2(175, 408), 66, Color("f6e4ba"))
const MAP_SIZE := Vector2i(1500, 2185)
static func spot(id: String) -> Vector2: ## where a city lies on the picture, 0-1
	var m: Array = Campaign.MAP[id]; return Vector2(0.5 + (m[0] - 0.5) * 0.62, 0.10 + m[1] * 0.76)
