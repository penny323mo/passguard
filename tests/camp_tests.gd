extends SceneTree
## The free camp (PG-REQ-356 to 358).
var bal: Dictionary; var conf: Dictionary; var bad := 0
func ok(id: String, v: bool, note := "") -> void: print(("PASS " if v else "FAIL ") + id + ("  " + note if note != "" else "")); bad += int(not v)
func mk(n: int, size := "small", lv := -1, sd := 3) -> Camp:
	var l := []; for p in n: l.append({"faction": ["iron", "wolf"][p % 2], "team": p, "level": lv})
	return Camp.new(bal, conf, {"size": size, "seed": sd, "players": l})
func _init() -> void:
	bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
	for w: Array in [[2, "small"], [4, "middle"], [6, "large"]]:
		for sd in [1, 2, 3, 4]:
			var c := mk(w[0], w[1], -1, sd); var fair := true; var open := true
			for p in int(w[0]): var near_: Array = c.map.nodes.filter(func(z: Dictionary) -> bool: return Vector2(z.x, z.d).distance_to(c.map.starts[p]) < 9.0); fair = fair and near_.size() >= 5
			for p in range(1, int(w[0])): var r := c.map.path(c.map.starts[0] + Vector2(0, 3), c.map.starts[p]); open = open and (r[-1] as Vector2).distance_to(c.map.starts[p]) < 4.0
			if not fair or not open or sd == 1: ok("REQ-356-%d-players-alike-and-open" % w[0], fair and open, "seed %d" % sd)
	var c := mk(2); var s: Vector2 = c.map.starts[0]; c.players[0].stock = [2000.0, 2000.0, 2000.0]; var who := c.squads_of(0, false)
	var at_ := Vector2.INF; for r in range(4, 9): for a in 12: var q := (s + Vector2.from_angle(a * 0.5) * r).round(); if at_ == Vector2.INF and c.can_place(0, "barracks", q): at_ = q
	ok("REQ-357-builds-where-he-likes", at_ != Vector2.INF and c.build(0, "barracks", at_, who) and not c.can_place(0, "house", at_)); for k in 60 * 40: c.step()
	var h: Dictionary = c.halls_of(0, "barracks")[0]; ok("REQ-357-it-is-built", h.built >= 1.0, str(h.built)); ok("REQ-357-then-they-work-again", who.all(func(id: int) -> bool: return c.squads[id].node >= 0))
	ok("REQ-357-no-room-no-men", c.why_not(0, h, "spear") == "room"); for a in 40: var q := (s + Vector2.from_angle(a * 0.5) * (6.0 + a * 0.05)).round(); if c.build(0, "house", q, who.slice(0, 1)): break
	for k in 60 * 40: c.step()
	ok("REQ-357-trains", c.train(0, h, "spear") and not c.train(0, h, "bow")); var had := c.squads_of(0).size(); for k in 60 * 16: c.step()
	ok("REQ-357-and-they-come", c.squads_of(0).size() == had + 1); ok("REQ-358-each-his-own", c.why_not(0, {"k": "castle", "built": 1.0, "line": []}, "wolfrider") == "place" and c.tech(0, "own").id != c.tech(1, "own").id)
	ok("REQ-357-gathers", c.players[1].mined > 30.0, str(c.players[1].mined)); ok("REQ-357-ages", c.rise(0)); for k in 60 * 41: c.step()
	ok("REQ-357-a-new-age", c.players[0].age == 2)
	var keep: Dictionary = c.halls_of(1, "keep")[0]; c.strike_hall(keep, 1e6, 0); ok("REQ-357-taking-the-keep-wins", c.out == Camp.Out.WIN and c.players[1].out)
	print("CAMP failed ", bad); quit(mini(bad, 1))
