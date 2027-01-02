class_name MarchHud extends SagaHud
## A stop of the march: what is to be done and how far it is done, always in sight (PG-REQ-408).
func _hint() -> String:
	if w.at != CampWar.At.PLAY or not s.duel.is_empty() or turned and not said.is_empty(): return ""
	var m := s as March; var t := Tx.t(s.goal) if s.goal != "" else ""
	if s.clock_left("hold") > 0.0: return Tx.t("mr_hold", Tx.clock(ceili(s.clock_left("hold")))) + "　" + t
	if s.clock_left("train") > 0.0: return Tx.t("mr_train", Tx.clock(ceili(s.clock_left("train")))) + "　" + t
	if m.S.chapters[m.chap].task == "loot": return Tx.t("mr_carts", [m.took, m.lost_carts]) + "　" + t
	return t
func _who(x: float, wide: float) -> void: ## the captain, and what is left of everybody who set out with him
	super(x, wide); var m := s as March; var all_ := 0; for a: Dictionary in m.setup.army: all_ += int(a.n)
	var now := 0; for q: Dictionary in m.squads: if q.has("card"): now += int(q.safe) if q.has("safe") else 0 if q.dead else q.m.size()
	var at_ := Vector2(x + wide * 0.40, top + 50.0 * k); draw_string(Ui.serif, at_, Tx.t("mr_men", [now, all_]), HORIZONTAL_ALIGNMENT_LEFT, wide * 0.58, int(36 * k), Ui.PAPER if now * 2 > all_ else Color("ffb09a")); var b := Rect2(at_.x, top + 66.0 * k, wide * 0.54, 16.0 * k); draw_rect(b.grow(3.0), Color(0, 0, 0, 0.6)); draw_rect(Rect2(b.position, Vector2(b.size.x * now / maxf(1.0, all_), b.size.y)), Color("7cc060") if now * 2 > all_ else Color("ff8a70"))
