class_name Hud extends Control
## Battle interface: gate, wave progress, hand, hints, and marks drawn over units. Input arrives from App; this class only shows and hits.
signal pause
signal faster
var quick: Ui.Btn
func show_speed(n: int) -> void: quick.t = "×%d" % n; quick.kind = "main_s" if n > 1 else "small"; quick.queue_redraw()
var build: String = ProjectSettings.get_setting("application/config/version")
var b: Battle; var cam: Camera3D; var cards := {}; var sel := -1; var sel_at := Vector2.ZERO; var hold := 0.0; var hover := -1; var col := -1; var bad := ""; var shake := 0.0; var gate_seen := 0; var t := 0.0; var banner: Label; var hint: Label; var hint_t := 0.0; var banner_t := 0.0; var top_y := 40.0; var low_y := 40.0; var btn: Ui.Btn; var reduce := false; var red := 0.0; var left_hand := false; var frame: Frame; var war: Siege ## set in attack mode
func _init(battle: Battle, cam_: Camera3D) -> void:
	b = battle; war = b as Siege; cam = cam_; gate_seen = b.sim.gate_hp; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame = Frame.new(); frame.h = self; frame.set_anchors_preset(Control.PRESET_FULL_RECT); frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(frame)
	if not b.army.is_empty(): _medal()
	if b.builds(): _workshop()
	if war: orders = ColorRect.new(); orders.mouse_filter = Control.MOUSE_FILTER_IGNORE; var om := ShaderMaterial.new(); om.shader = load("res://shaders/orders.gdshader"); orders.material = om; add_child(orders)
	btn = Ui.Btn.new("", func() -> void: pause.emit(), "pause", Vector2(112, 112)); add_child(btn); quick = Ui.Btn.new("×1", func() -> void: faster.emit(), "small", Vector2(112, 96), 50); add_child(quick)
	banner = Ui.label("", 50, Ui.PAPER, true); hint = Ui.label("", 46, Color("ffd9a0")); hint.add_theme_constant_override("outline_size", 14); hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); add_child(hint); add_child(banner)
	for h: Dictionary in b.hand: _make(h, Vector2.INF, 0.0)
	add_child(streak); resized.connect(_place); _place.call_deferred()
func _place() -> void:
	var s := Platform.safe(); top_y = 34.0 + s.x * size.y; var nook := Platform.nook()
	if nook.x > 0.0: top_y = nook.y * size.y if not BattleEnv.turned(size) else top_y + 50.0
	bar_y = nook.y * size.y if nook.x > 0.0 else top_y
	low_y = (40.0 if war == null else 112.0) + s.y * size.y * 0.7; var w := _span(); btn.position = Vector2(size.x * 0.5 + w * 0.5 - 112, top_y); btn.size = Vector2(112, 112); quick.position = btn.position + Vector2(0, 126); quick.size = Vector2(112, 96); turned = BattleEnv.turned(size); cs = 1.0; edge = Platform.sides() * size.x + Vector2(48, 48); btn.scale = Vector2.ONE; quick.scale = Vector2.ONE
	if turned: cs = clampf(((size.y - low_y - top_y - 230.0) / 3.0 - 30.0) / Card.SIZE.y, 1.0, 1.6); btn.scale = Vector2.ONE * 1.5; quick.scale = btn.scale; quick.size = Vector2(112, 112); btn.position = Vector2(slot(0).x + 14.0, top_y); quick.position = Vector2(slot(0).x - 14.0 - 168.0, top_y)
	# upright, the banner sits beside the speed button, level with it: it covers neither the button nor the men who are just marching in
	banner.size = Vector2(size.x, 90); banner.position = Vector2(0, top_y + (150 if turned and (war or not b.stage.has("boss")) else (262 if turned else 126))); _seat(); hint.size = Vector2(size.x, 70); hint.position = Vector2(0, slot(0).y - Card.SIZE.y * 0.5 - 118 if not turned else size.y * 0.72)
var streak := Streak.new()
var bar_y := 34.0 ## where the strength of the gate and the waves are shown: beside the clock where there is room
var turned := false; var cs := 1.0; var edge := Vector2.ZERO ## a screen on its side: hand in a column at one side, gate and commander at the other
func _side(hand: bool, half: float) -> float: return size.x - edge.y - half if hand != left_hand else edge.x + half
func _span() -> float: return minf(size.x - 72.0, 1134.0) if not turned else 960.0
func slot(i: int) -> Vector2: # centre of a hand slot
	if turned: return Vector2(_side(true, Card.SIZE.x * cs * 0.5 + 60.0), size.y - low_y - Card.SIZE.y * cs * 0.5 - (2 - i) * (Card.SIZE.y * cs + 30.0))
	return Vector2(size.x * 0.5 + (i - 1) * (Card.SIZE.x + 34.0), size.y - low_y - Card.SIZE.y * 0.5 + absf(i - 1) * 10.0)
## Where a card is thrown away: beside the hand, across from the commander, below the wall. It never lies over the board (PG-REQ-145).
func bin() -> Rect2:
	if turned: return Rect2(_side(false, 170.0) - 150, size.y * 0.42, 300, 300)
	var s := skill_box(); return Rect2(size.x - s.end.x, s.position.y, s.size.x, s.size.y)
var over := 0.0 ## how long the finger has rested on it
func tossing(p: Vector2) -> bool: return war == null and over > 0.2 and bin().has_point(p) and not on_board(p)
func on_board(p: Vector2) -> bool: # the cell under the carried card
	for c in 10:
		var x := b.sim.cell_x(c); var d := b.sim.cell_d(c); if Geometry2D.is_point_in_polygon(p + Vector2(0, -40), PackedVector2Array([to_screen(x - 0.5, d - 0.5), to_screen(x + 0.5, d - 0.5), to_screen(x + 0.5, d + 0.5), to_screen(x - 0.5, d + 0.5)])): return true
	return false
func skill_box() -> Rect2:
	if turned: return Rect2(_side(false, 170.0) - 152, size.y - 40.0 - Platform.safe().y * size.y - 470, 304, 384)
	var x := size.x * 0.5 + (Card.SIZE.x * 1.5 + 34.0 + 84.0) * (1.0 if left_hand else -1.0); return Rect2(x - 76, slot(1).y - 96, 152, 192)
## The engineers' medal, above the commander's: a touch changes what they build, a drag to the road builds it.
func works_box() -> Rect2:
	var s := skill_box(); return Rect2(s.position.x, s.position.y - s.size.y - 14.0, s.size.x, s.size.y) if b.builds() else Rect2()
## Two medals on the side across from the commander while a squad of nine has yet to choose its trade.
var trades: Array[ColorRect] = []; var ripe := -1; const WAYS := ["fire", "swift", "blade", "wall"]
func way_box(i: int) -> Rect2:
	var s := skill_box() if i == 1 else works_box()
	if turned: return Rect2(s.position + Vector2((s.size.x + 24.0) * (-1.0 if left_hand else 1.0), 0), s.size)
	return Rect2(Vector2(size.x - s.end.x, s.position.y), s.size)
func way_at(p: Vector2) -> int:
	if ripe >= 0 and sel < 0: for i in 2: if way_box(i).has_point(p): return i
	return -1
func _ways() -> void:
	ripe = b.ripe() if b.out == Battle.Out.RUN else -1; var on := ripe >= 0 and sel < 0
	for i in 2:
		trades[i].visible = on; if not on: continue
		var r := way_box(i); var q: Dictionary = b.sim.squads[ripe]; var w := (0 if q.kind == Sim.Kind.ARCHER else 2) + i; var k := r.size.x / 152.0; var m: ShaderMaterial = trades[i].material; m.set_shader_parameter("face", Ui.art("way_" + WAYS[w])); m.set_shader_parameter("part", Vector4(0.0, 0.0, 1.0, 1.0)); m.set_shader_parameter("charge", 1.0); m.set_shader_parameter("beat", 0.5 + 0.5 * sin(t * 4.0))
		trades[i].size = Vector2(r.size.x, r.size.x); trades[i].position = Vector2(r.position.x, r.position.y + 14.0); Ui.text(self, Ui.serif, Tx.t("way_" + WAYS[w]), Vector2(r.get_center().x, r.position.y + r.size.x + 14.0 + 28.0 * k), int(38 * k * (1.0 if not turned else 0.85)), Ui.GOLD, 10)
	if on: var q: Dictionary = b.sim.squads[ripe]; if not q.lift: _corners(q.cell, Color(1.0, 0.82, 0.40, 0.65 + 0.35 * sin(t * 4.0)))
func to_screen(x: float, d: float, h := 0.0) -> Vector2: return cam.unproject_position(Vector3(x, h, -d))

func _make(h: Dictionary, from: Vector2, delay: float) -> void:
	var c := Card.new(h.card, h.uid); if war: c.cost = war.cost(h.card)
	add_child(c); cards[h.uid] = c; c.position = (from if from != Vector2.INF else Vector2(size.x * 0.5, size.y + 300)) - Card.SIZE * 0.5; c.scale = Vector2.ONE * (0.15 if from != Vector2.INF else 0.8); c.set_meta("fly", delay + (0.55 if from != Vector2.INF else 0.0)); c.set_meta("from", from)
func event(e: Dictionary) -> void:
	match e.type:
		"card":
			var at: Vector2 = Vector2.INF if e.at == Vector2.INF else to_screen(e.at.x, e.at.y, 0.6); var h := {"uid": e.uid, "card": e.card}; _make(h, at, 0.0)
		"say": if e.key != "boss_" + b.id: say(Tx.t(e.key)) # the commander himself is announced by the herald
func say(s: String, secs := 4.2) -> void: banner.text = s; banner_t = secs; _seat()
func wide() -> float: return banner.get_theme_font("font").get_string_size(banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x + 100.0
func boss_box() -> Rect2: var w := _span() - 270.0; return Rect2(size.x * 0.5 - w * 0.5, top_y + 140.0, w, 96) if not war and not b.boss.is_empty() and not b.boss.get("dead", false) else Rect2() ## his strength and his name
func _seat() -> void:
	if not turned: banner.position.y = top_y + (244.0 if boss_box().has_area() else 126.0) # below the commander's bar while he is on the field
	banner.position.x = 0.0 if turned else minf(0.0, quick.position.x - 18.0 - wide() * 0.5 - size.x * 0.5)
func complain(s: String) -> void: hint.text = s; hint_t = 1.6
func card_at(p: Vector2) -> int:
	for i in b.hand.size(): if Rect2(slot(i) - Card.SIZE * cs * 0.5, Card.SIZE * cs).grow(14).has_point(p): return b.hand[i].uid
	return -1
func drop_card(uid: int) -> void:
	if cards.has(uid): cards[uid].queue_free(); cards.erase(uid)

func _process(dt: float) -> void:
	t += dt; shake = maxf(0.0, shake - dt * 3.0); red = maxf(0.0, red - dt * 1.4)
	if b.sim.gate_hp != gate_seen: shake = 1.0; red = 0.0 if war else 1.0; gate_seen = b.sim.gate_hp
	banner_t -= dt; banner.modulate.a = clampf(banner_t * 3.0, 0.0, 1.0); hint_t -= dt; hint.modulate.a = clampf(hint_t * 4.0, 0.0, 1.0)
	over = over + dt if sel >= 0 and bin().has_point(sel_at) else 0.0
	if sel >= 0: hold += dt
	for i in b.hand.size():
		if not cards.has(b.hand[i].uid): _make(b.hand[i], Vector2.INF, 0.0)
		var c: Card = cards[b.hand[i].uid]
		var fly := maxf(0.0, float(c.get_meta("fly", 0.0)) - dt); c.set_meta("fly", fly); c.visible = true; var to := slot(i); var sc := cs; var rot := deg_to_rad((i - 1) * 2.4) if not turned else 0.0; var k := minf(1.0, dt * 14.0)
		if fly > 0.0: to = c.get_meta("from") + Vector2(0, -90); sc = 0.62; rot = 0.0; k = minf(1.0, dt * 9.0) # pops up where the squad fell, then flies to the hand
		elif c.uid == sel: to = sel_at + Vector2(0, -190); sc = 0.62; rot = 0.0; k = minf(1.0, dt * 26.0)
		c.position = c.position.lerp(to - Card.SIZE * 0.5, k); c.scale = c.scale.lerp(Vector2.ONE * sc, k); c.rotation = lerp_angle(c.rotation, rot, k); c.z_index = 5 if c.uid == sel or fly > 0.0 else 0; c.modulate.a = 0.92 if c.uid == sel else 1.0
	for h: Dictionary in b.queue: # waiting cards fly up, then wait out of sight behind the counter
		var c: Card = cards.get(h.uid); if c == null: continue
		var fly := maxf(0.0, float(c.get_meta("fly", 0.0)) - dt); c.set_meta("fly", fly); var to: Vector2 = (Vector2(size.x * 0.5 + _span() * 0.5 - 40, size.y - low_y - 40) if not turned else slot(2)) if fly <= 0.0 else c.get_meta("from") + Vector2(0, -90); c.position = c.position.lerp(to - Card.SIZE * 0.5, minf(1.0, dt * 9.0)); c.scale = c.scale.lerp(Vector2.ONE * (0.62 if fly > 0.0 else 0.12), minf(1.0, dt * 8.0))
	if war: for h: Dictionary in b.hand: var c: Card = cards.get(h.uid); if c and c.poor != (war.power < c.cost): c.poor = not c.poor; c.queue_redraw()
	queue_redraw()
	# the frame is redrawn only when something in it changed: every polygon drawn costs the graphics driver a new buffer
	var now := [size, top_y, left_hand, b.sim.gate_hp, b.next_wave, b.hand.size(), b.queue.size(), banner.text if banner_t > 0.0 else "", snappedf(clampf(banner_t * 3.0, 0.0, 1.0), 0.05), snappedf(shake, 0.01) if not reduce else 0.0, ceili(war.left()) if war else 0, war.power >= 9.99 if war else false]
	if now != shown: shown = now; frame.queue_redraw()
var shown := []
class Frame extends Control:
	var h: Hud
	func _draw() -> void: h.draw_frame(self)

func _cell_poly(c: int, col_: Color) -> void:
	var x := b.sim.cell_x(c); var d := b.sim.cell_d(c); var p := PackedVector2Array()
	for o: Vector2 in [Vector2(-0.44, -0.44), Vector2(0.44, -0.44), Vector2(0.44, 0.44), Vector2(-0.44, 0.44)]: p.append(to_screen(x + o.x, d + o.y))
	draw_colored_polygon(p, Color(col_, 0.20)); p.append(p[0]); draw_polyline(p, Color(col_, 0.8), 4.0, true)
## Four corners round a cell in danger, drawn over the men who hide the glowing ground.
func _corners(c: int, col_: Color) -> void:
	var x := b.sim.cell_x(c); var d := b.sim.cell_d(c)
	for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var l := PackedVector2Array([to_screen(x + o.x * 0.22, d + o.y * 0.5), to_screen(x + o.x * 0.5, d + o.y * 0.5), to_screen(x + o.x * 0.5, d + o.y * 0.22)]); draw_polyline(l, Color(0.10, 0.01, 0.0, 0.8), 13.0, true); draw_polyline(l, col_, 6.0, true)
func _bar(p: Vector2, w: float, f: float, c: Color) -> void: draw_rect(Rect2(p.x - w * 0.5 - 3, p.y - 3, w + 6, 16), Color(0, 0, 0, 0.72)); draw_rect(Rect2(p.x - w * 0.5, p.y, w * clampf(f, 0.0, 1.0), 10), c)
func _draw() -> void:
	var s := b.sim
	if red > 0.0 and not reduce: draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 0.05, 0.03, 0.22 * red))
	# marks over units
	for i in s.n:
		if not s.alive[i]: continue
		var k := s.kind[i]; var top: float = {5: 2.05, 6: 2.15, 7: 1.45, 8: 1.35}.get(k, 0.0)
		if top == 0.0: continue
		var f: float = s.hp[i] / float(s.K[k].hp)
		if f < 0.995 and (b.boss.is_empty() or b.boss.get("i", -1) != i): _bar(to_screen(s.x[i], s.d[i], top), 120.0 if k == 6 else 84.0, f, Color("e0503a") if bool(s.foe[i]) != (war != null) else Color("6fbf5a"))
		if k == Sim.Kind.HERO:
			var q: Dictionary = s.squads[s.squad[i]]
			if q.el >= 0:
				var p := to_screen(s.x[i], s.d[i], top) + Vector2(0, -34); var ec: Color = [Color("2f8fd0"), Color("c08a12"), Color("c2401a"), Color("7a3fc4")][q.el]; Ui.disc(self, p, 34, Color(0.04, 0.05, 0.08, 0.85)); Ui.disc(self, p, 30, ec.darkened(0.25)); draw_texture_rect(Ui.art("el_" + ["ice", "thunder", "fire", "arcane"][q.el]), Rect2(p - Vector2(29, 29), Vector2(58, 58)), false, Color(1.35, 1.35, 1.35))
				for z in int(q.etier): Ui.diamond(self, p + Vector2((z - (q.etier - 1) * 0.5) * 20.0, 34), 8, Ui.GOLD)
	_errand()
	if not b.boss.is_empty() and not b.boss.dead: _boss()
	if war: _power(); _rally()
	if not b.army.is_empty(): _skill()
	if yard: _works(); _ways()
	# possible places for the held card
	if sel >= 0 and b.find(sel) >= 0:
		var card: String = b.hand[b.find(sel)].card; var pulse := 0.65 + 0.35 * sin(t * 7.0)
		if not card in Battle.LANE:
			for c in 10: if b.why_not(card, c, -1) in ["", "power"]: _cell_poly(c, Color(0.45, 0.85, 1.0, 1.0) if c != hover else Color(1.0, 0.9, 0.5) * pulse)
			if hover >= 0 and bad != "": _cell_poly(hover, Color(1.0, 0.3, 0.2))
		if hold > 0.15 and war == null:
			var r := bin(); var on := tossing(sel_at); Ui.plate(self, r, Color("7a2320") if on else Color(0.18, 0.10, 0.10, 0.9), Color("3a0f0f"), Ui.GOLD if on else Color(0.8, 0.5, 0.4, 0.8), 24.0); Ui.text(self, Ui.serif, Tx.t("discard"), r.get_center(), 54 if turned else 46, Ui.PAPER if on else Color(Ui.PAPER, 0.7))
## What lies on the road and how much of it is won, and how long the squad outside will stay (PG-REQ-166, 167)
var teach := false ## the player has never sent a squad out: show the way until he does
func _lesson(z: Dictionary) -> void: # dots run from a squad that can go to the thing it can win
	if b.sim.sallied() >= 0 or sel >= 0: return
	var best := -1; var bv := 1e9
	for q: int in b.sim.mine:
		var s: Dictionary = b.sim.squads[q]; if s.dead or s.lift or s.cell < 0 or b.sim.why_not_sally(q, z.x, z.d) != "": continue
		var v: float = absf(b.sim.cell_x(s.cell) - z.x) - (0.5 if s.kind == Sim.Kind.GUARD else 0.0); if v < bv: bv = v; best = q
	if best < 0: return
	var c: int = b.sim.squads[best].cell; var from := to_screen(b.sim.cell_x(c), b.sim.cell_d(c), 0.3); var to := to_screen(z.x, z.d, 0.1); var mid := (from + to) * 0.5 + Vector2(90.0 if z.x >= b.sim.cell_x(c) else -90.0, 0)
	for i in 14:
		var u := fposmod(i / 14.0 + (t * 0.28 if not reduce else 0.0), 1.0); var a := minf(u * 6.0, minf((1.0 - u) * 6.0, 1.0)); var p := from.lerp(mid, u).lerp(mid.lerp(to, u), u); Ui.disc(self, p, 13.0, Color(0.03, 0.05, 0.08, 0.55 * a)); Ui.disc(self, p, 8.5, Color(0.55, 0.85, 1.0, a))
	_corners(c, Color(0.55, 0.85, 1.0, 0.6 + 0.4 * sin(t * 5.0)))
func _errand() -> void:
	var z := b.spoil; var k := 1.35 if turned else 1.0
	if teach and not war and not z.is_empty(): _lesson(z)
	if not z.is_empty():
		var p := to_screen(z.x, z.d, 1.75 if z.kind == "flag" else 1.05); Ui.text(self, Ui.serif, Tx.t("prize_" + z.kind), p, int(42 * k), Color("ff9a78") if z.met else Ui.GOLD, 12)
		if z.held > 0.0: _bar(p + Vector2(0, -48 * k), 110.0 * k, float(z.held) / float(b.sim.cfg.spoil.pass if war else b.sim.cfg.spoil.hold), Ui.GOLD if not z.met else Color("e0503a"))
	var o := b.sim.sallied() if not war else -1
	if o >= 0:
		var q: Dictionary = b.sim.squads[o]; var at := Vector2.ZERO; var n := 0
		for i: int in q.m: if b.sim.alive[i]: at += Vector2(b.sim.x[i], b.sim.d[i]); n += 1
		if n > 0: at /= n; _bar(to_screen(at.x, at.y, 1.15), 120.0 * k, float(q.out_t) / float(b.sim.cfg.sally.time), Color("5fb4ff"))
func _boss() -> void:
	var beat := 0.55 + 0.45 * sin(t * 12.0)
	if war: return
	for c: int in b.boss.cells: _corners(c, Color(1.0, 0.42 + 0.4 * beat, 0.22 + 0.35 * beat))
	var w := _span() - 270.0; var y := top_y + 140.0; var x0 := size.x * 0.5 - w * 0.5; var f: float = clampf(b.sim.hp[b.boss.i] / float(b.boss.max), 0.0, 1.0); Ui.gauge(self, Rect2(x0, y, w, 28), f, Color("c02a1c").lerp(Color("ff7a3c"), beat * 0.4 * b.boss.phase))
	for k in 2: draw_rect(Rect2(x0 + w * (k + 1) / 3.0 - 2, y, 4, 28), Color(0, 0, 0, 0.9))
	Ui.text(self, Ui.serif, Tx.t("boss_name_" + HardStage.city(b.lord_key())), Vector2(size.x * 0.5, y + 62), 46, Color("ffd9a0"), 12)
const FACE := {"huo": Rect2(80, 135, 250, 250), "su": Rect2(172, 30, 245, 245), "yue": Rect2(105, 180, 245, 245)} ## the face in each commander's picture
var medal: ColorRect
func _medal() -> void:
	medal = ColorRect.new(); medal.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/medal.gdshader"); medal.material = m; add_child(medal)
	var pic := Ui.art("lead_" + b.army.lead); var f: Rect2 = FACE[b.army.lead]; var ps := pic.get_size(); m.set_shader_parameter("face", pic); m.set_shader_parameter("part", Vector4(f.position.x / ps.x, f.position.y / ps.y, f.size.x / ps.x, f.size.y / ps.y))
func _skill() -> void: # the commander: a ring that fills while the skill gathers, then it glows. The medal is one rectangle with its own shader
	var r := skill_box(); var full := b.charge >= 1.0; var beat := 0.5 + 0.5 * sin(t * 5.0); var m: ShaderMaterial = medal.material; m.set_shader_parameter("charge", b.charge); m.set_shader_parameter("beat", beat if full else 0.0)
	var w := r.size.x * (1.0 + 0.04 * beat if full and not reduce else 1.0); medal.size = Vector2(w, w); medal.position = Vector2(r.get_center().x, r.position.y + r.size.x * 0.5 + 14.0) - medal.size * 0.5
	Ui.text(self, Ui.serif, Tx.t("skill_" + b.army.lead), Vector2(r.get_center().x, r.position.y + r.size.x + 14.0 + 28.0 * r.size.x / 152.0), int(38 * r.size.x / 152.0 * (1.0 if not turned else 0.85)), Ui.GOLD if full else Ui.PAPER, 10)
var yard: ColorRect; var work := 0
func _workshop() -> void:
	yard = ColorRect.new(); yard.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/medal.gdshader"); yard.material = m; add_child(yard); choose(0)
	for i in 2: var c := ColorRect.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.material = m.duplicate(); c.visible = false; add_child(c); trades.append(c)
func choose(k: int) -> void: work = k % Battle.WORKS.size(); (yard.material as ShaderMaterial).set_shader_parameter("face", Ui.art("work_" + Battle.WORKS[work])); (yard.material as ShaderMaterial).set_shader_parameter("part", [Vector4(0.06, 0.10, 0.88, 0.88), Vector4(0.12, 0.10, 0.84, 0.84), Vector4(0.0, 0.06, 1.0, 1.0)][work])
func _works() -> void:
	var r := works_box(); var k := r.size.x / 152.0; var have := int(b.labour + 0.001); var beat := 0.5 + 0.5 * sin(t * 4.0); var m: ShaderMaterial = yard.material; m.set_shader_parameter("charge", 1.0 if have >= int(b.sim.cfg.works.most) else maxf(fposmod(b.labour, 1.0), 0.0)); m.set_shader_parameter("beat", beat * 0.5 if have > 0 else 0.0)
	yard.size = Vector2(r.size.x, r.size.x); yard.position = Vector2(r.position.x, r.position.y + 14.0); yard.modulate = Color.WHITE if have > 0 else Color(0.62, 0.62, 0.66)
	Ui.text(self, Ui.serif, Tx.t("work_" + Battle.WORKS[work]) + (" ×%d" % have if have > 0 else ""), Vector2(r.get_center().x, r.position.y + r.size.x + 14.0 + 28.0 * k), int(38 * k * (1.0 if not turned else 0.85)), Ui.GOLD if have > 0 else Ui.PAPER, 10)
## Attack only: one medal that gathers the army and sends it in (PG-REQ-171)
var horn: ColorRect; var horn_up := false
func rally_box() -> Rect2: var s := skill_box(); return Rect2(s.position.x, s.position.y - s.size.y - 14.0, s.size.x, s.size.y) if war else Rect2()
func _rally() -> void:
	var on := b.sim.line > 0.0; var r := rally_box(); var k := r.size.x / 152.0; var n := war.waiting() if on else 0; var beat := 0.5 + 0.5 * sin(t * 5.0)
	if horn == null: horn = ColorRect.new(); horn.mouse_filter = Control.MOUSE_FILTER_IGNORE; var g := ShaderMaterial.new(); g.shader = load("res://shaders/medal.gdshader"); horn.material = g; g.set_shader_parameter("part", Vector4(0.0, 0.0, 1.0, 1.0)); add_child(horn); horn_up = not on
	var m: ShaderMaterial = horn.material
	if horn_up != on: horn_up = on; m.set_shader_parameter("face", Ui.art("way_blade" if on else "rally"))
	m.set_shader_parameter("charge", clampf(n / 12.0, 0.0, 1.0) if on else 1.0); m.set_shader_parameter("beat", beat if n >= 6 else 0.0); horn.size = Vector2(r.size.x, r.size.x); horn.position = Vector2(r.position.x, r.position.y + 14.0)
	Ui.text(self, Ui.serif, (Tx.t("charge") + (" %d" % n if n > 0 else "")) if on else Tx.t("rally"), Vector2(r.get_center().x, r.position.y + r.size.x + 14.0 + 28.0 * k), int(38 * k * (1.0 if not turned else 0.85)), Ui.GOLD if n >= 6 else Ui.PAPER, 10)
	if on:
		var a := to_screen(-2.6, b.sim.line - 0.35); var z := to_screen(2.6, b.sim.line - 0.35) # the line they stand at
		for i in 16: draw_line(a.lerp(z, i / 16.0), a.lerp(z, (i + 0.55) / 16.0), Color(0.45, 0.75, 1.0, 0.28), 5.0, true)
var orders: ColorRect
func _power() -> void: # orders: one rectangle with its own shader, so it may change every frame
	var w := Card.SIZE.x * 3.0 + 68.0 if not turned else Card.SIZE.x * cs + 60.0; var x0 := (size.x * 0.5 if not turned else slot(0).x) - w * 0.5; var y := size.y - low_y + 22.0
	orders.size = Vector2(w + 12.0, 48.0); orders.position = Vector2(x0 - 6.0, y - 7.0); var m: ShaderMaterial = orders.material; m.set_shader_parameter("size", orders.size); m.set_shader_parameter("have", war.power); m.set_shader_parameter("beat", 0.5 + 0.5 * sin(t * 5.0) if war.power >= 9.99 and not reduce else 0.0)
func _war_frame(ci: CanvasItem) -> void:
	var s := b.sim; var w := _span(); var x0 := size.x * 0.5 - w * 0.5; var bw := w - 112.0 - 28.0; var full := float(b.stage.gate); var r := Rect2(x0, bar_y, bw, 112); Ui.plate(ci, r, Color(Ui.IRON, 0.92), Color(Ui.INK, 0.94), Color(Ui.GOLD, 0.7), 20.0, 3.5)
	Ui.shield(ci, Vector2(x0 + 58 + (sin(t * 60.0) * 7.0 * shake if not reduce else 0.0), bar_y + 53), 25.0, true, true); var bar := Rect2(x0 + 104, bar_y + 34, bw - 104 - 250, 44); Ui.gauge(ci, bar, s.gate_hp / full, Color("d0402c"))
	Ui.text(ci, Ui.sans, "%d / %d" % [s.gate_hp, int(full)], bar.get_center(), 38, Ui.PAPER, 9); var left := ceili(war.left()); Ui.text(ci, Ui.sans, "%d:%02d" % [left / 60, left % 60], Vector2(x0 + bw - 122, bar_y + 56), 62, Ui.PAPER if left > 20 else Color("ff8a6a"), 10)
	Ui.text(ci, Ui.sans, build, Vector2(x0 + bw * 0.5, bar_y + 132), 22, Color(Ui.PAPER, 0.6), 5)
func draw_frame(ci: CanvasItem) -> void:
	var w := _span()
	tf = Transform2D.IDENTITY if not turned else Transform2D(0.0, Vector2.ONE * 1.2, 0.0, Vector2((edge.x if not left_hand else size.x - edge.y - (w - 140.0) * 1.2) - 1.2 * (size.x * 0.5 - w * 0.5), bar_y * -0.2)); ci.draw_set_transform_matrix(tf)
	if war: _war_frame(ci)
	else: _bar_frame(ci)
	ci.draw_set_transform(Vector2.ZERO)
	for i in 3: if i >= b.hand.size(): var r := Rect2(slot(i) - Card.SIZE * cs * 0.5, Card.SIZE * cs); var p := Ui.cut(r, 24); ci.draw_colored_polygon(p, Color(0, 0, 0, 0.28)); p.append(p[0]); ci.draw_polyline(p, Color(Ui.GOLD, 0.28), 3.0, true)
	if banner_t > 0.0: var bw := wide(); var a := clampf(banner_t * 3.0, 0.0, 1.0); Ui.plate(ci, Rect2(banner.position.x + size.x * 0.5 - bw * 0.5, banner.position.y - 4, bw, 96), Color(Ui.IRON, 0.86 * a), Color(Ui.INK, 0.9 * a), Color(Ui.GOLD, 0.7 * a), 22.0, 3.0, false)
	if not b.queue.is_empty(): var p := Vector2(size.x * 0.5 + w * 0.5 - 60, slot(0).y - Card.SIZE.y * 0.5 - 40) if not turned else Vector2(slot(0).x, slot(0).y - Card.SIZE.y * cs * 0.5 - 36); Ui.text(ci, Ui.sans, Tx.t("queued", b.queue.size()), p, 40, Ui.GOLD, 10)
func _bar_frame(ci: CanvasItem) -> void:
	var s := b.sim; var w := _span(); var x0 := size.x * 0.5 - w * 0.5
	var g := int(b.stage.gate); var many := g > 6; var gw := 58.0 * g + 44.0 if not many else 300.0; Ui.plate(ci, Rect2(x0, bar_y, gw, 112), Color(Ui.IRON, 0.92), Color(Ui.INK, 0.94), Color(Ui.GOLD, 0.7), 20.0, 3.5)
	if many: Ui.shield(ci, Vector2(x0 + 62 + (sin(t * 60.0) * 7.0 * shake if not reduce else 0.0), bar_y + 53), 27.0, true); Ui.text(ci, Ui.sans, "%d / %d" % [maxi(0, s.gate_hp), g], Vector2(x0 + 188, bar_y + 56), 50, Ui.PAPER if s.gate_hp * 3 > g else Color("ff8a6a"), 9)
	else: for i in g: Ui.shield(ci, Vector2(x0 + 51 + i * 58.0 + (sin(t * 60.0) * 7.0 * shake if not reduce else 0.0), bar_y + 53), 21.0, i < s.gate_hp)
	var n: int = b.stage.waves.size(); var px := x0 + gw + 28.0; var pw := x0 + w - 112.0 - 28.0 - px; var y := bar_y + 78.0; var done := b.next_wave
	Ui.text(ci, Ui.sans, Tx.t("wave") % [mini(done, n), n], Vector2(px + pw * 0.5, bar_y + 34), 40, Ui.PAPER, 10); ci.draw_line(Vector2(px, y), Vector2(px + pw, y), Color(0, 0, 0, 0.7), 14.0); ci.draw_line(Vector2(px, y), Vector2(px + pw * done / n, y), Ui.GOLD, 8.0)
	Ui.text(ci, Ui.sans, build, Vector2(px + pw * 0.5, bar_y + 110), 22, Color(Ui.PAPER, 0.6), 5)
	for i in n: var at := Vector2(px + pw * (i + 0.5) / n, y); var boss: bool = b.stage.waves[i].foes[0][0] == "general"; _gem(ci, at, 17 if boss else 9, Color(0, 0, 0, 0.8)); _gem(ci, at, 13 if boss else 6, (Color("f05038") if boss else Ui.PAPER) if i >= done else (Color("7a2a22") if boss else Color("7a5a24")))
var tf := Transform2D.IDENTITY
func _gem(ci: CanvasItem, at: Vector2, r: float, c: Color) -> void: Ui.diamond(ci, tf * at, r * tf.x.x, c); ci.draw_set_transform_matrix(tf) # a diamond is a turned square, so it sets its own transform
