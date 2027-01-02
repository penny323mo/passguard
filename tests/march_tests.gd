extends SceneTree
## The march (PG-REQ-407 to 409): an army that keeps its losses, and three tasks.
var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
func ok(id: String, good: bool, note := "") -> void: print("%s %s %s" % ["PASS" if good else "FAIL", id, note])
func army() -> Array: return [{"u": "o_yun", "n": 7, "xp": 0, "hp": 1.0}, {"u": "spear", "n": 6, "xp": 0}, {"u": "spear", "n": 6, "xp": 0}, {"u": "shield", "n": 5, "xp": 0}, {"u": "bow", "n": 5, "xp": 0}, {"u": "horse", "n": 4, "xp": 0}]
func play(c: March, plan: Callable, most := 600.0) -> void:
	while c.out == Camp.Out.RUN and c.clock() < most:
		if c.tick % 90 == 0: plan.call(c)
		c.step(); c.notes.clear(); c.events.clear()
func men(c: March, p: int) -> int:
	var k := 0; for q: Dictionary in c.squads: if q.own == p and not q.dead: k += q.m.size()
	return k
func all(c: March, to: Vector2) -> void: for id: int in c.squads_of(0): var q: Dictionary = c.squads[id]; if q.road.is_empty() and q.aim < 0 and c.centre(q).distance_to(to) > 3.0: c.send(id, c.map.near_open(to))
func nearest(c: March, from: Vector2, carts := false) -> Vector2:
	var b := Vector2.INF; var bv := 1e9; for q: Dictionary in c.squads: if q.own == 1 and not q.dead and (not carts or q.u == "cart"): var v := c.centre(q); var l := v.distance_to(from); if v != Vector2.INF and l < bv: bv = l; b = v
	return b
func hold(c: March) -> void: var f := nearest(c, c.map.starts[0]); all(c, f if f.y < 44.0 else Vector2(0, 30))
func loot(c: March) -> void: var f := nearest(c, Vector2(-34, 53), true); all(c, f if f.y < 200.0 else Vector2(-2, 46))
func storm(c: March) -> void:
	for h: Dictionary in c.halls: if h.get("tag", "") == ("zhai_gate" if c.left_of("zhai_gate") > 1 else "hall"): for id: int in c.squads_of(0): if c.squads[id].aim < 0 and not c.squads[id].has("siege"): c.storm(id, h)
func wise(c: March) -> void: ## archers on the hill, the others before its foot, all upon whoever comes
	var f := nearest(c, c.map.starts[0]); var l := f.x < 0.0
	for id: int in c.squads_of(0): var q: Dictionary = c.squads[id]; var to := (Vector2(-7, 35) if l else Vector2(4, 35)) if q.u == "bow" else f if f.distance_to(Vector2(0, 30)) < 17.0 else Vector2(-9, 36) if l else Vector2(8, 36); if q.aim < 0 and c.centre(q).distance_to(to) > 2.0: c.send(id, c.map.near_open(to))
func _init() -> void:
	var M := March.stops(); var plans := {"hold": hold, "loot": loot, "storm": storm}
	for h: float in [-0.3, 0.0]: for id: String in M.stops:
		var c := March.start(bal, conf, id, army(), h); var w := c.map.path(c.map.starts[0] + Vector2(0, 4), Vector2(M.stops[id].beats[0]["do"][-1][2], M.stops[id].beats[0]["do"][-1][3]) if M.stops[id].task != "storm" else Vector2(4, 56)); ok("REQ-408-%s-way" % id, w[-1].distance_to(Vector2(M.stops[id].beats[0]["do"][-1][2], M.stops[id].beats[0]["do"][-1][3]) if M.stops[id].task != "storm" else Vector2(4, 56)) < 1.5, str(w[-1]))
		ok("REQ-407-%s-army" % id, c.squads_of(0).size() == 6 and men(c, 0) == 33, str(men(c, 0))); play(c, plans[M.stops[id].task]); var l := c.tally()
		print("RUN %.1f %s %s %.0f s, ours %d, theirs %d, carts %d/%d" % [h, id, ["run", "win", "lose"][c.out] if c.out < 3 else str(c.out), c.clock(), men(c, 0), men(c, 1), c.took, c.lost_carts])
	for h: float in [-0.3, 0.0, 0.3]:
		var c := March.start(bal, conf, "G1", army(), h); play(c, wise); print("WISE %s %.0f s, ours %d, theirs %d" % [c.out, c.clock(), men(c, 0), men(c, 1)])
	quit()
