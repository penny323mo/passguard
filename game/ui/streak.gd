class_name Streak extends Control
## Foes who fall one soon after another are counted aloud over the place where they fall (PG-REQ-199). Looks only.
signal rank(n: int) ## a new name has been earned: 1 to 3
const GAP := 1.15; const RANKS := [8, 18, 32]
var count := 0; var left := 0.0; var pop := 0.0; var at := Vector2.ZERO; var step := 0; var fade := 0.0; var shown := 0; var title := 0; var calm := false
var corner := Vector2.INF ## seen from far above the count would hide the whole fight: there it is written small, out of the way, from this left edge on
func _init() -> void: set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; set_process(false)
func fell(p: Vector2) -> void:
	if left <= 0.0: count = 0; step = 0
	at = p if count == 0 else at.lerp(p, 0.18); count += 1; left = GAP; set_process(true)
	if count < RANKS[0]: return
	shown = count; pop = 1.0; fade = 1.0
	if step < RANKS.size() and count >= int(RANKS[step]): step += 1; title = step; rank.emit(step)
func _process(dt: float) -> void:
	left -= dt; pop = maxf(0.0, pop - dt * 5.0)
	if left <= 0.0: fade = maxf(0.0, fade - dt * 2.2)
	if left <= 0.0 and fade <= 0.0: set_process(false)
	queue_redraw()
func _draw() -> void:
	if fade <= 0.0 or shown < RANKS[0]: return
	var k := clampf(minf(size.x / 1206.0, size.y / 1900.0), 0.7, 1.4); var c := Vector2(clampf(at.x, 210.0 * k, size.x - 210.0 * k), clampf(at.y - 150.0 * k, 330.0 * k, size.y * 0.62)); if corner.is_finite(): k *= 0.62; c = corner + Vector2((90.0 + 30.0 * str(shown).length()) * k, 0)
	var g := Color([Ui.GOLD, Color("ffb04a"), Color("ff7a3c")][title - 1], fade); var z := 1.0 + (0.0 if calm else 0.35 * pop * pop)
	Ui.text(self, Ui.serif, str(shown), c + Vector2(-72.0 * k, -4.0 * k), int(112.0 * k * z), g, int(20 * k)); Ui.text(self, Ui.serif, Tx.t("streak_%d" % title), c + Vector2((76.0 + 34.0 * maxi(0, str(shown).length() - 2)) * k, 4.0 * k), int(60.0 * k), Color(1.0, 0.96, 0.86, fade), int(14 * k))
