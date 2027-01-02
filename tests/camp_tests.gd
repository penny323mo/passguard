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
	# kept and taken up again, it goes on exactly as it would have (PG-REQ-360)
	var bal9: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); var conf9: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")); var w9 := Camp.new(bal9, conf9, {"size": "small", "seed": 5, "players": [{"faction": "iron", "team": 0, "level": 2}, {"faction": "wolf", "team": 1, "level": 2}]})
	for k9 in 60 * 200: w9.step()
	var z9 := Camp.thaw(w9.freeze(), bal9, conf9); ok("REQ-360-thaws", z9 != null and z9.tick == w9.tick and z9.halls.size() == w9.halls.size() and z9.heads(0) == w9.heads(0) and z9.map.nodes[0].left == w9.map.nodes[0].left)
	if z9:
		for k9 in 60 * 60: z9.step()
		ok("REQ-360-goes-on", z9.players[0].mined > w9.players[0].mined + 50.0 and z9.players[1].mined > w9.players[1].mined + 50.0)
	var c8 := mk(2); var s8: Vector2 = c8.map.starts[0]; c8.players[0].stock = [2000.0, 2000.0, 2000.0]; var one8 := c8.squads_of(0, false).slice(0, 1)
	for a8 in 40: var q8 := (s8 + Vector2.from_angle(a8 * 0.5) * (5.0 + a8 * 0.05)).round(); if c8.build(0, "house", q8, one8): break
	c8.gather(one8[0], c8.near_node(0, 0, s8)); for k8 in 60 * 45: c8.step()
	ok("REQ-360-a-site-is-not-forgotten", c8.halls_of(0, "house").size() == 1 and c8.halls_of(0, "house")[0].built >= 1.0)
	var c7 := mk(2); var k7: int = -1; for k in c7.map.nodes.size(): if c7.map.nodes[k].what == 0 and k7 < 0: k7 = k
	c7.map.nodes[k7].left = 1.0; for id7: int in c7.squads_of(0, false): c7.gather(id7, k7)
	for k8 in 60 * 30: c7.step()
	ok("REQ-360-a-field-is-sown-again", c7.players[0].mined > 20.0 and c7.map.nodes[k7].left >= 1.0, str(c7.players[0].mined))
	var c6 := mk(4, "middle", 0, 977); for k8 in 60 * 300: c6.step() # the map on which a gang once stood for ever behind a corner
	ok("REQ-361-no-site-stands-still", range(4).all(func(p: int) -> bool: return c6.halls_of(p).size() >= 5), str(range(4).map(func(p: int) -> int: return c6.halls_of(p).size())))
	var c5 := Camp.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")), JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")), {"size": "small", "seed": 3, "players": [{"faction": "ember", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": -1}]})
	var k5: Dictionary = c5.halls_of(1, "keep")[0]; c5.strike_hall(k5, 10.0, 0); var h5: float = k5.hp; for k8 in 60 * 3: c5.step()
	ok("REQ-362-what-the-kilns-strike-burns-on", k5.hp < h5 - 5.0 and k5.hp > h5 - 60.0, str(h5 - k5.hp)); for k8 in 60 * 6: c5.step()
	h5 = k5.hp; for k8 in 60 * 3: c5.step()
	ok("REQ-362-and-goes-out", k5.hp == h5); for id5: int in c5.squads_of(1, false): c5.send(id5, c5.map.starts[1])
	var g5: float = c5.players[1].stock[2]; c5.raise(1, "store", c5.map.near_open(c5.map.starts[1] + Vector2(0, 5)), true); for k8 in 60 * 20: c5.step()
	ok("REQ-362-a-store-of-the-river-brings-gold", c5.players[1].stock[2] > g5 + 3.0, str(c5.players[1].stock[2] - g5))
	ok("REQ-362-each-with-its-own-men", ["iron", "wolf", "jiang", "ember"].all(func(f: String) -> bool: return c5.C.units.values().filter(func(u: Dictionary) -> bool: return u.get("of", "") == f).size() == 1))
	var c63 := Camp.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")), JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")), {"size": "small", "seed": 3, "players": [{"faction": "ember", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": 0}]})
	var w63 := 0; while c63.clock() < 470.0: c63.step(); c63.events.clear(); c63.notes.clear(); w63 = maxi(w63, c63.squads_of(1).size())
	ok("REQ-363-a-gentle-neighbour-keeps-a-small-army", w63 <= 5, str(w63))
	var c64 := Camp.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")), JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")), {"size": "small", "seed": 3, "players": [{"faction": "wolf", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": -1}]})
	for q64 in 2: c64.players[q64].stock = [900.0, 900.0, 900.0]
	var n64: int = c64.squads_of(0).size(); var t64: float = c64.gift(1, "trade"); c64.rise(0, 1); c64.rise(1, 0); for k8 in 60 * 41: c64.step()
	ok("REQ-364-the-chosen-way-brings-its-own", c64.players[0].age == 2 and c64.squads_of(0).size() == n64 + 2 and is_equal_approx(c64.gift(1, "trade"), t64 + 0.8) and c64.gift(0, "till") == 0.0, str([c64.squads_of(0).size(), c64.gift(1, "trade")]))
	ok("REQ-364-two-ways-for-every-age", c64.C.factions.keys().all(func(f: String) -> bool: return c64.C.marks[f].size() == 3 and c64.C.marks[f].all(func(a: Array) -> bool: return a.size() == 2 and a.all(func(m: Dictionary) -> bool: return Tx.t("fm_" + m.id) != "fm_" + m.id))))
	var c65 := Camp.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")), JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")), {"size": "small", "seed": 3, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": -1}]})
	var g65: Vector2 = c65.map.thicket(c65.map.mid)
	ok("REQ-365-there-is-high-grass", g65 != Vector2.INF and c65.map.starts.all(func(s: Vector2) -> bool: return not c65.map.reedy(s)))
	var a65 := c65.muster(0, "bow", g65); for k8 in 30: c65.step()
	ok("REQ-365-men-in-it-are-not-seen", c65.squads[a65].hid and c65.foe_near(1, g65, 5.0) < 0, str(c65.squads[a65].get("hid")))
	var b65 := c65.muster(1, "spear", c65.map.near_open(g65 + Vector2(5.0, 0))); var s65 := false
	for k8 in 60 * 4: c65.step(); s65 = s65 or c65.notes.any(func(e: Dictionary) -> bool: return e.type == "ambush" and e.own == 0 and e.on == 1)
	ok("REQ-365-and-spring-out-of-it", s65 and not c65.squads[a65].hid, str(c65.squads[b65].m.size()))
	var c66 := Camp.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")), JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")), {"size": "small", "seed": 3, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": 1}]})
	var h66 := 0; while c66.clock() < 240.0: c66.step(); c66.events.clear(); c66.notes.clear(); h66 = maxi(h66, c66.squads_of(1).filter(func(id: int) -> bool: return c66.squads[id].get("hid", false)).size())
	ok("REQ-365-an-even-foe-lies-in-wait-too", h66 > 0, str(h66)); var f66 := Camp.thaw(c66.freeze(), JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")), JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))); ok("REQ-365-kept-with-the-war", f66 != null and f66.veil == c66.veil and f66.map.reeds == c66.map.reeds)
	var b67: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); var d67: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
	var c67 := Camp.new(b67, d67, {"size": "small", "seed": 3, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": -1}]}); c67.players[0].age = 2; c67.players[0].stock = [0.0, 900.0, 900.0]
	var s67: Vector2 = c67.map.starts[0]; var ring67: Array = []; for e67: Array in [[Vector2(-5, -5), Vector2(5, -5)], [Vector2(5, -4), Vector2(5, 5)], [Vector2(4, 5), Vector2(-5, 5)], [Vector2(-5, 4), Vector2(-5, -4)]]: ring67.append(c67.line_of(0, s67 + e67[0], s67 + e67[1]))
	ok("REQ-366-a-long-wall-has-a-gate", ring67[0].filter(func(w: Array) -> bool: return w[0] == "gate").size() == 2 and ring67[0].size() > 4, str(ring67[0].size()))
	var w67: float = c67.players[0].stock[1]; var hands67: Array = c67.squads_of(0, false); ok("REQ-366-laid-in-one-go", c67.build_line(0, ring67[0], hands67) and c67.players[0].stock[1] == w67 - c67.line_price(0, ring67[0])[1]); for k8 in 60 * 60: c67.step()
	ok("REQ-366-and-all-of-it-goes-up", c67.halls.filter(func(h: Dictionary) -> bool: return h.k in Camp.WALLS and h.built >= 1.0).size() == ring67[0].size())
	for l67: Array in ring67.slice(1): for o67: Array in l67: if c67.can_place(0, o67[0], o67[1]): c67.raise(0, o67[0], o67[1], true)
	var in67 := func(id: int) -> bool: var v: Vector2 = c67.centre(c67.squads[id]) - s67; return maxf(absf(v.x), absf(v.y)) < 4.6
	var out67: Vector2 = c67.map.near_open(s67 + (c67.map.mid - s67).normalized() * 10.0); var our67 := c67.muster(0, "spear", s67 + Vector2(0, 3)); c67.send(our67, out67); for k8 in 60 * 15: c67.step()
	ok("REQ-366-our-own-go-through", not in67.call(our67) and c67.centre(c67.squads[our67]).distance_to(out67) < 2.5, str(c67.centre(c67.squads[our67]) - out67)); c67.send(our67, s67 + Vector2(0, 3)); for k8 in 60 * 15: c67.step()
	var foe67 := c67.muster(1, "horse", out67); var gate67 := [c67.halls_of(0, "gate").size(), c67.halls_of(0, "wall").size()]; c67.storm(foe67, c67.halls_of(0, "keep")[0]); var early := false
	for k8 in 60 * 6: c67.step(); early = early or in67.call(foe67)
	ok("REQ-366-theirs-do-not", not early); for a67 in 3: c67.storm(c67.muster(1, "shield", out67), c67.halls_of(0, "keep")[0])
	for k8 in 60 * 90: c67.step()
	ok("REQ-366-until-they-have-broken-it", c67.halls_of(0, "gate").size() < gate67[0] or c67.halls_of(0, "wall").size() < gate67[1], str([gate67, c67.halls_of(0, "gate").size(), c67.halls_of(0, "wall").size()]))
	var t67 := Camp.thaw(c67.freeze(), b67, d67); ok("REQ-366-kept-with-the-war", t67 != null and t67.map.gates.size() == c67.map.gates.size())
	var c68 := Camp.new(b67, d67, {"size": "small", "seed": 3, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "jiang", "team": 1, "level": -1}]}); c68.players[0].age = 2; var s68: Vector2 = c68.map.starts[0]
	for o68: Array in c68.line_of(0, s68 + Vector2(-5, -5), s68 + Vector2(5, -5)): c68.raise(0, o68[0], o68[1], true)
	var b68 := c68.muster(0, "bow", s68 + Vector2(0, -2.5)); var q68: Dictionary = c68.squads[b68]; ok("REQ-367-archers-may-man-a-wall", c68.man(b68, c68.halls_of(0, "wall")[1]) and not c68.man(c68.muster(0, "spear", s68 + Vector2(0, 3)), c68.halls_of(0, "wall")[1])); for k8 in 60 * 8: c68.step()
	ok("REQ-367-and-stand-on-it", q68.m.all(func(i: int) -> bool: return c68.high[i] >= 1.0 and c68.at_wall(Vector2(c68.x[i], c68.d[i]))), str(q68.m.map(func(i: int) -> float: return snappedf(c68.high[i], 0.1))))
	var f68: Vector2 = Vector2(c68.halls_of(0, "wall")[1].x, c68.halls_of(0, "wall")[1].d); var m68 := c68.muster(1, "spear", c68.map.near_open(f68 + Vector2(0, -3.5))); for k8 in 60 * 6: c68.step()
	ok("REQ-367-no-blade-reaches-them", c68.foe_near(1, f68, 4.0, true, false) < 0 or not c68.foe_near(1, f68, 4.0, true, false) in q68.m); ok("REQ-367-they-shoot-down", c68.squads[m68].dead or c68.squads[m68].m.size() < 6 or c68.squads[m68].m.any(func(i: int) -> bool: return c68.hp[i] < c68.life(i)))
	var t68 := Camp.thaw(c68.freeze(), b67, d67); ok("REQ-367-kept-with-the-war", t68 != null and t68.squads[b68].has("slots") and t68.map.tops.size() == c68.map.tops.size())
	c68.send(b68, s68 + Vector2(0, 3)); for k8 in 60 * 12: c68.step()
	ok("REQ-367-and-come-down-again", q68.m.all(func(i: int) -> bool: return c68.high[i] <= 0.0) and c68.centre(q68).y > s68.y - 4.5, str(c68.centre(q68) - s68))
	c68.man(b68, c68.halls_of(0, "wall")[1]); for k8 in 60 * 9: c68.step()
	for h68: Dictionary in c68.halls_of(0, "wall"): c68._fell(h68, 1)
	for k8 in 90: c68.step()
	ok("REQ-367-it-falls-and-they-with-it", not q68.has("slots") and q68.m.all(func(i: int) -> bool: return not c68.alive[i] or c68.high[i] <= 0.5 and c68.hp[i] < c68.life(i)))
	var c69 := Camp.new(b67, d67, {"size": "small", "seed": 3, "players": [{"faction": "ember", "team": 0, "level": -1}, {"faction": "iron", "team": 1, "level": -1}]}); var g69: Vector2 = c69.map.thicket(c69.map.starts[1])
	var h69 := c69.muster(1, "spear", g69); for k9 in 60 * 5: c69.step()
	var hid69: bool = c69.squads[h69].get("hid", false); var far69 := c69.muster(0, "spear", c69.map.starts[0]); ok("REQ-368-out-of-reach", hid69 and not c69.torch_grass(far69)); ok("REQ-368-only-the-kilns", not c69.torch_grass(h69))
	var l69 := c69.muster(0, "bow", c69.map.near_open(g69 + Vector2(5.5, 0))); c69.players[1].faction = "iron"; ok("REQ-368-kindled", c69.torch_grass(l69) and c69.fires.size() == 1, str(c69.centre(c69.squads[l69]).distance_to(g69))); for k9 in 60 * 4: c69.step()
	var t69 := Camp.thaw(c69.freeze(), b67, d67); ok("REQ-368-kept-with-the-war", t69 != null and t69.fires.size() == c69.fires.size() and t69.map.reeds == c69.map.reeds); for k9 in 60 * 16: c69.step()
	ok("REQ-368-nothing-left-to-hide-in", c69.fires.is_empty() and c69.ash.size() > 12 and not c69.map.reedy(g69), str(c69.ash.size()))
	ok("REQ-368-it-burns-them", c69.squads[h69].dead or not c69.squads[h69].get("hid", false) and c69.squads[h69].m.all(func(i: int) -> bool: return not c69.alive[i] or c69.hp[i] < c69.life(i)), str(c69.squads[h69].m.map(func(i: int) -> float: return snappedf(c69.hp[i] / c69.life(i), 0.01))))
	var c70 := Camp.new(b67, d67, {"size": "small", "seed": 3, "players": [{"faction": "jiang", "team": 0, "level": -1}, {"faction": "iron", "team": 1, "level": -1}]}); var s70: Vector2 = c70.map.starts[0]; var u70 := (c70.map.mid - s70).normalized()
	for o70: int in c70.squads_of(0, false): c70.send(o70, s70 + Vector2(0, 3)) # nobody digs: what comes in comes by cart
	c70.raise(0, "store", c70.map.near_open(s70 + u70 * 12.0), true); var g70: float = c70.players[0].stock[2]; var heads70: int = c70.heads(0); for k0 in 90: c70.step()
	var carts70 := range(c70.squads.size()).filter(func(i: int) -> bool: return c70.squads[i].u == "cart"); ok("REQ-369-a-cart-sets-out", carts70.size() == 1 and c70.heads(0) == heads70 and not carts70[0] in c70.squads_of(0) + c70.squads_of(0, false))
	for k0 in 60 * 60: c70.step()
	var rate70: float = (c70.players[0].stock[2] - g70) / 60.0; ok("REQ-369-brings-gold", rate70 > 0.12 and rate70 < 0.5, str(snappedf(rate70, 0.01))); ok("REQ-369-far-pays-better", c70.worth(Vector2.ZERO, Vector2(20, 0)) / 20.0 > c70.worth(Vector2.ZERO, Vector2(6, 0)) / 6.0 * 1.3)
	var t70 := Camp.thaw(c70.freeze(), b67, d67); ok("REQ-369-kept-with-the-war", t70 != null and t70.squads[carts70[0]].has("hall") and is_same(t70.squads[carts70[0]].hall, t70.halls_of(0, "store")[0]))
	for k0 in 60 * 60: if c70.centre(c70.squads[carts70[0]]).distance_to(s70) < 9.5 or c70.squads[carts70[0]].load <= 0.0: c70.step()
	var e70: float = c70.players[1].stock[2]; c70.muster(1, "horse", c70.centre(c70.squads[carts70[0]]) + Vector2(1, 1)); for k0 in 60 * 12: c70.step()
	ok("REQ-369-may-be-robbed", c70.squads[carts70[0]].dead and c70.players[1].stock[2] >= e70 + 25.0, str([c70.players[1].stock[2] - e70, c70.squads[carts70[0]].dead, c70.centre(c70.squads[carts70[0]]), c70.centre(c70.squads[-1]), c70.squads[-1].aim, c70.squads[-1].u, c70.squads[-1].dead, c70.squads.size()]))
	var c71 := Camp.new(b67, d67, {"size": "small", "seed": 3, "players": [{"faction": "wolf", "team": 0, "level": -1}, {"faction": "iron", "team": 1, "level": -1}]}); var s71: Vector2 = c71.map.starts[0]; var u71 := (c71.map.mid - s71).normalized(); c71.players[0].age = 3
	var near71 := Vector2.ZERO; for k1 in range(1, 60): near71 = (s71 + u71 * 6.0 + Vector2.from_angle(k1 * 2.4) * k1 * 0.2).round(); if c71.can_place(0, "castle", near71): break
	c71.raise(0, "castle", near71, true); var far71 := Vector2.ZERO; for k1 in range(1, 60): far71 = (s71 + u71 * 15.0 + Vector2.from_angle(k1 * 2.4) * k1 * 0.2).round(); if c71.can_place(0, "castle", far71): break
	c71.halls_of(0, "castle")[0].hp *= 0.6; ok("REQ-370-not-the-keep", not c71.pack(0, c71.halls_of(0, "keep")[0], far71)); ok("REQ-370-struck", c71.pack(0, c71.halls_of(0, "castle")[0], far71) and c71.halls_of(0, "castle").is_empty())
	c71._fell(c71.halls_of(0, "keep")[0], 1); ok("REQ-370-not-beaten-on-the-road", not c71.players[0].out); var t71 := Camp.thaw(c71.freeze(), b67, d67); ok("REQ-370-kept-with-the-war", t71 != null and t71.squads[-1].has("pack"))
	for k1 in 60 * 40: c71.step()
	var l71: Array = c71.halls_of(0, "castle"); ok("REQ-370-stands-again", l71.size() == 1 and Vector2(l71[0].x, l71[0].d).distance_to(far71) < 0.1 and absf(l71[0].hp / l71[0].full - 0.6) < 0.05 and c71.squads[-1].dead)
	for k1 in 60 * 40: t71.step()
	var w71 := t71.pack(0, t71.halls_of(0, "castle")[0], near71); for i1: int in t71.squads[-1].m: t71.hurt(i1, 9999.0, 0.0, 0.0, 1)
	t71.step(); ok("REQ-370-lost-with-its-wagon", w71 and t71.players[0].out)
	for w93: Array in [[2, "small"], [4, "middle"], [6, "large"]]: # hills in the free camp (PG-REQ-393)
		var l93 := []; for p93 in int(w93[0]): l93.append({"faction": ["iron", "wolf"][p93 % 2], "team": p93, "level": 1})
		var c93 := Camp.new(bal, conf, {"size": w93[1], "seed": 5, "lie": "hills", "players": l93}); var m93 := c93.map; var even93 := true; var way93 := true
		for s93: Vector2 in m93.starts: even93 = even93 and m93.up(s93.x, s93.y) < 0.01; way93 = way93 and m93.path(s93 + Vector2(0, 3), m93.mid)[-1].distance_to(m93.mid) < 1.5
		ok("REQ-393-%d-start-level-and-may-climb" % w93[0], even93 and way93 and m93.up(m93.mid.x, m93.mid.y) > 1.0, str(m93.up(m93.mid.x, m93.mid.y)))
		if int(w93[0]) == 2:
			var top93 := 0; var t93 := 0
			while c93.out == Camp.Out.RUN and t93 < 60 * 1500:
				c93.step(); t93 += 1
				if t93 % 60 == 0: for q93: int in c93.squads_of(1): var z93: Vector2 = c93.centre(c93.squads[q93]); top93 += int(m93.up(z93.x, z93.y) > 0.5)
				if t93 == 60 * 200: var k93 := Camp.thaw(c93.freeze(), bal, conf); ok("REQ-393-kept-with-its-hills", k93 != null and k93.map.rise == m93.rise and k93.map.ground == m93.ground)
			ok("REQ-393-a-war-is-decided", c93.out != Camp.Out.RUN, "%d s, seconds of foes on the slopes %d" % [t93 / 60, top93])
	var c97 := Saga.new(bal, conf.duplicate(true), {"saga": "free", "size": "small", "seed": 5, "lie": "hills", "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": 1}]}) # captains in the free camp (PG-REQ-397)
	c97.players[0].age = 2; c97.players[0].stock = [2000.0, 2000.0, 2000.0]; c97.raise(0, "house", c97.map.near_open(c97.map.starts[0] + Vector2(0, -6)), true); var k97: Dictionary = c97.halls_of(0, "keep")[0]
	var cap97: float = c97.C.pop.keep; c97.C.pop.keep = 0; ok("REQ-397-never-shut-out", c97.why_not(0, k97, "hands") == "room" and c97.why_not(0, k97, "o_cao") == "", c97.why_not(0, k97, "hands") + "/" + c97.why_not(0, k97, "o_cao")); c97.C.pop.keep = cap97
	ok("REQ-397-three-to-choose-from", c97.C.units.keys().filter(func(u: String) -> bool: return u.begins_with("o_") and c97.offers(0, u)).size() == 3 and c97.train(0, k97, "o_cao") and not c97.offers(0, "o_chu"))
	for z97 in 60 * 40: c97.step()
	ok("REQ-397-he-comes", c97.here("cao") and c97.chief(0) == "cao" and c97.may_feat("cao")); ok("REQ-397-people-still-work", c97.builds().size() > 8 and not c97.tented and c97.squads_of(0, false).size() >= 3)
	c97.hurt(c97.officers.cao.i, 99999.0, 0.0, 0.0, 1); c97.step(); ok("REQ-397-struck-down", c97.officers.cao.state == "hurt" and not c97.offers(0, "o_chu"))
	var t97 := Camp.thaw(c97.freeze(), bal, conf.duplicate(true)) as Saga; ok("REQ-397-kept", t97 != null and t97.chap == "free" and t97.officers.cao.state == "hurt")
	for z97 in 60 * 62: t97.step()
	ok("REQ-397-and-returns", t97.here("cao"), str(t97.officers.cao))
	var r97 := Saga.new(bal, conf.duplicate(true), {"saga": "free", "size": "small", "seed": 5, "lie": "hills", "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": 1}]}); r97.players[1].age = 2; r97.players[1].stock = [600.0, 600.0, 600.0]; for z97 in 3: r97.muster(1, "spear", r97.map.near_open(r97.map.starts[1] + Vector2(3, z97)))
	for z97 in 60 * 60: r97.step() # he can afford one and has men to lead: whatever the machine, long before the war is over
	ok("REQ-397-the-other-has-one-too", r97.out == Camp.Out.RUN and r97.chief(1) in ["bu", "he", "miao"] and r97.here(r97.chief(1)), r97.chief(1))
	var c98 := Camp.new(bal, conf, {"size": "small", "seed": 5, "players": [{"faction": "jiang", "team": 0, "level": -1}, {"faction": "iron", "team": 1, "level": -1}]}) # a store at the door of the keep
	var s98: Vector2 = c98.map.starts[0]; c98.raise(0, "store", s98 + (c98.map.mid - s98).normalized().round() * 4.0, true); var g98: float = c98.players[0].stock[2]; for z98 in 60 * 60: c98.step()
	ok("REQ-398-no-gold-out-of-nothing", c98.players[0].stock[2] - g98 < 30.0, str(c98.players[0].stock[2] - g98))
	var c03 := Camp.new(bal, conf, {"size": "small", "seed": 7, "fog": true, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": -1}]}); var m03 := Mist.new(c03) # what is in sight (PG-REQ-403)
	var k03: Dictionary = c03.halls_of(1, "keep")[0]; var a03: Vector2 = c03.map.starts[0]; var b03: Vector2 = c03.map.starts[1]; var own03: int = c03.squads_of(0, true)[0]
	ok("REQ-403-home-seen-foe-not", m03.sees(a03) and not m03.sees(b03) and not m03.knows(k03) and c03.squads_of(1, true).all(func(id: int) -> bool: return m03.lost().has(id)) and not m03.lost().has(own03))
	for i03: int in c03.squads[own03].m: c03.x[i03] = b03.x; c03.d[i03] = b03.y
	m03.look(); ok("REQ-403-a-scout-finds-them", m03.sees(b03) and m03.knows(k03) and c03.squads_of(1, true).any(func(id: int) -> bool: return not m03.lost().has(id)))
	for i03: int in c03.squads[own03].m: c03.x[i03] = a03.x; c03.d[i03] = a03.y
	m03.look(); ok("REQ-403-known-not-seen", m03.at(b03) == Mist.ONCE and m03.knows(k03) and c03.squads_of(1, true).all(func(id: int) -> bool: return m03.lost().has(id)))
	var n03 := Mist.new(c03, m03.pack(), m03.met.keys()); ok("REQ-403-kept", n03.base == m03.base and n03.knows(k03)); c03.setup["known"] = m03.pack(); var d03 := Camp.thaw(c03.freeze(), bal, conf); ok("REQ-403-kept-in-the-save", d03 != null and d03.setup.known == m03.pack())
	var t03 := Time.get_ticks_usec(); for z03 in 20: m03.look()
	print("INFO one look takes ms ", (Time.get_ticks_usec() - t03) / 20000.0)
	for f04: String in conf.factions: # landmarks stand on the land (PG-REQ-404)
		var c04 := Camp.new(bal, conf, {"size": "small", "seed": 9, "lie": "hills", "players": [{"faction": f04, "team": 0, "level": -1}, {"faction": "iron", "team": 1, "level": -1}]}); var g04: Dictionary = c04.players[0].gifts.duplicate()
		for a04 in 3: c04.players[0].mark = a04 % 2; c04._mark(0); c04.players[0].age += 1
		var l04: Array = c04.halls_of(0, "pride"); var full04: Dictionary = c04.players[0].gifts.duplicate(); ok("REQ-404-%s-three-stand" % f04, l04.size() == 3 and l04.all(func(h: Dictionary) -> bool: return h.built >= 1.0 and h.look in ["war", "folk"] and ResourceLoader.exists("res://assets/env/hall_pride_%s_%s.glb" % [f04, h.look])), str(l04.size()))
		for h04: Dictionary in l04.duplicate(): c04._fell(h04, 1)
		var same04 := func(a: Dictionary, b: Dictionary) -> bool: return (a.keys() + b.keys()).all(func(g: String) -> bool: return absf(float(a.get(g, 0.0)) - float(b.get(g, 0.0))) < 0.001)
		ok("REQ-404-%s-gone-with-them" % f04, same04.call(c04.players[0].gifts, g04) and c04.lost_marks(0).size() == 3 and c04.out == Camp.Out.RUN, str(c04.players[0].gifts))
		c04.players[0].stock = [3000.0, 3000.0, 3000.0]; for z04 in 3: c04.restore(0, c04.squads_of(0, false)); for y04 in 60 * 60: c04.step()
		ok("REQ-404-%s-built-again" % f04, c04.lost_marks(0).is_empty() and same04.call(c04.players[0].gifts, full04), str(c04.players[0].gifts)); var t04 := Camp.thaw(c04.freeze(), bal, conf); ok("REQ-404-%s-kept" % f04, t04 != null and t04.halls_of(0, "pride").size() == 3 and t04.halls_of(0, "pride")[0].has("mark"))
	var c05 := Camp.new(bal, conf, {"size": "small", "seed": 9, "lie": "hills", "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "iron", "team": 1, "level": -1}]}); var at05 := c05.pride_spot(0); var id05: int = c05.muster(0, "spear" if conf.units.has("spear") else conf.units.keys()[1], at05)
	c05._mark(0); var away05: Vector2 = c05.map.near_open(at05 + (c05.map.mid - at05).normalized() * 8.0); c05.send(id05, away05); for y05 in 60 * 20: c05.step()
	ok("REQ-404-nobody-walled-in", c05.centre(c05.squads[id05]).distance_to(away05) < 3.0, str(c05.centre(c05.squads[id05]).distance_to(away05)))
	for w06: Array in [[2, "small"], [2, "middle"], [4, "middle"], [6, "large"]]: # the river (PG-REQ-405)
		var dry06 := 0; var back06 := true; var bad06 := []
		for s06 in 12:
			var m06 := CampMap.new(conf.maps[w06[1]], w06[0], s06 + 1, {}, "river"); var n06: int = w06[0]; for c06 in m06.ground.size(): if m06.ground[c06] == CampMap.G.WATER: dry06 += 1
			for a06 in n06:
				var to06: Vector2 = m06.starts[(a06 + 1) % n06]; if m06.path(m06.starts[a06], to06)[-1].distance_to(to06) > 1.5: bad06.append([s06, "way"])
				var b06: Vector2 = m06.bridges[a06][0]; var u06: Vector2 = m06.bridges[a06][1] * 4.0; if m06.shut(b06) or m06.path(b06 - u06, b06 + u06).size() > 3 or m06.shut(b06 - u06) or m06.shut(b06 + u06): bad06.append([s06, "bridge"])
			for z06: Dictionary in m06.nodes: back06 = back06 and m06.at(Vector2(z06.x, z06.d)) == CampMap.G.GRASS and not m06.spans.has(m06.cell(Vector2(z06.x, z06.d)))
		ok("REQ-405-%d-%s-all-may-cross" % w06, bad06.is_empty() and back06 and dry06 > 12 * 60, str([bad06.slice(0, 4), back06, dry06]))
	var l06 := []; for p06 in 2: l06.append({"faction": ["iron", "wolf"][p06], "team": p06, "level": 1})
	var r06 := Camp.new(bal, conf, {"size": "small", "seed": 5, "lie": "river", "players": l06}); var t06 := 0; var over06 := 0; while r06.out == Camp.Out.RUN and t06 < 60 * 600: r06.step(); t06 += 1; if t06 % 60 == 0: for q06: int in r06.squads_of(1): over06 += int(r06.map.spans.has(r06.map.cell(r06.centre(r06.squads[q06]))))
	ok("REQ-405-armies-use-the-bridges", over06 > 0 and not r06.can_place(0, "house", r06.map.bridges[0][0]), str([over06, t06 / 60]))
	var pw := Camp.new(bal9, conf9, {"size": "small", "seed": 977, "lie": "hills", "posts": true, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": -1}]}); var pst: Array = pw.posts.filter(func(o: Dictionary) -> bool: return o.k == "store"); var pf: Dictionary = pw.posts[0]
	ok("REQ-424-alike-for-both", pw.posts.size() == 3 and pf.k == "fire" and absf(Vector2(pst[0].x, pst[0].d).distance_to(pw.map.mid) - Vector2(pst[1].x, pst[1].d).distance_to(pw.map.mid)) < 0.01 and not pw.can_place(0, "house", Vector2(pf.x, pf.d) + Vector2(1, 1)))
	var pg := pw.squads_of(0)[0] as int; var p0: float = pw.might(pw.squads[pg].m[0], pw.squads[pg]); pw.send(pg, pw.map.near_open(Vector2(pf.x, pf.d) + Vector2(1.4, 0))); for k in 60 * 60: if pf.own != 0: pw.step()
	ok("REQ-424-who-stands-there-has-it", pf.own == 0 and is_equal_approx(pw.might(pw.squads[pg].m[0], pw.squads[pg]), p0 * 1.1), str(pf)); var pr := pw.muster(1, "spear", Vector2(pst[0].x, pst[0].d) + Vector2(1.4, 0)); for k in 60 * 14: pw.step()
	var g0: float = pw.players[1].stock[2]; var pz := Camp.thaw(pw.freeze(), bal9, conf9); ok("REQ-424-kept", pz != null and pz.posts[1].own == pst[0].own and pst[0].own == 1); for k in 300: pz.step()
	ok("REQ-424-it-feeds-him", pz.players[1].stock[2] >= g0 + 1.5); var ph := pz.muster(0, "spear", Vector2(pst[0].x, pst[0].d) + Vector2(-1.4, 0)); for k in 31: pz.step()
	ok("REQ-424-both-stand-there", pz.posts[1].held and not pz.squads[pr].dead and not pz.squads[ph].dead); var po := Camp.new(bal9, conf9, {"size": "small", "seed": 977, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": -1}]}); ok("REQ-424-old-wars-have-none", po.posts.is_empty())
	var pb := Camp.new(bal9, conf9, {"size": "small", "seed": 977, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "ember", "team": 1, "level": -1}]}); pb.players[0].stock = [5000.0, 5000.0, 5000.0]; var s0: float = pb.gift(0, "stone"); pb.rise(0, 0); for k in 60 * 60: if pb.players[0].age < 2: pb.step()
	var pl: Dictionary = pb.halls_of(0, "pride")[0]; var had9: bool = pb.gift(0, "stone") > s0 + 0.1; pl["fire"] = 4.0; pl["torched"] = 1; for k in 60: pb.step()
	pb.strike_hall(pl, 1e6, 1); ok("REQ-404-burnt-down-it-gives-no-more", had9 and is_equal_approx(pb.gift(0, "stone"), s0), "%.2f %.2f" % [s0, pb.gift(0, "stone")])
	var two := [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": -1}]; var rg := Camp.new(bal9, conf9, {"size": "small", "seed": 977, "posts": true, "reign": true, "players": two})
	for o: Dictionary in rg.posts: o.own = 0; o.by = 0; o.t = 1.0
	for k in 60 * 100: rg.step()
	var half9: float = rg.reign_t; rg = Camp.thaw(rg.freeze(), bal9, conf9); ok("REQ-427-the-time-runs-and-is-kept", rg != null and rg.reign_by == 0 and absf(rg.reign_t - half9) < 0.01 and absf(half9 - 100.0) < 1.5, str(half9)); rg.posts[1].own = -1
	for k in 31: rg.step()
	ok("REQ-427-one-place-lost-and-it-is-over", rg.reign_by == -1 and rg.reign_t == 0.0 and rg.out == Camp.Out.RUN); rg.posts[1].own = 0; for k in 60 * 181: if rg.out == Camp.Out.RUN: rg.step()
	ok("REQ-427-won-without-a-siege", rg.out == Camp.Out.WIN and not rg.players[1].out, str(rg.reign_t)); rg = Camp.new(bal9, conf9, {"size": "small", "seed": 977, "posts": true, "reign": true, "players": two}); for o: Dictionary in rg.posts: o.own = 1; o.by = 1; o.t = 1.0
	for k in 60 * 181: if rg.out == Camp.Out.RUN: rg.step()
	ok("REQ-427-theirs-is-our-end", rg.out == Camp.Out.LOSE); var foe9 := two.duplicate(true); foe9[1].level = 0; rg = Camp.new(bal9, conf9, {"size": "small", "seed": 977, "posts": true, "reign": true, "players": foe9}); rg.muster(1, "spear", rg.map.near_open(rg.map.starts[1] + Vector2(3, 3))); for o: Dictionary in rg.posts: o.own = 0; o.by = 0; o.t = 1.0
	for k in 60 * 170: if rg.out == Camp.Out.RUN and not rg.posts.any(func(o: Dictionary) -> bool: return o.own != 0): rg.step()
	ok("REQ-427-even-a-gentle-one-comes-for-it", rg.posts.any(func(o: Dictionary) -> bool: return o.own != 0), "%.0f" % rg.clock()); rg = Camp.new(bal9, conf9, {"size": "small", "seed": 977, "posts": true, "players": two}); for o: Dictionary in rg.posts: o.own = 0
	for k in 60 * 5: rg.step()
	var gn := Camp.new(bal9, conf9, {"size": "small", "seed": 977, "posts": true, "reign": true, "players": foe9}); for k in 5: gn.muster(1, "spear", gn.map.near_open(gn.map.starts[1] + Vector2(3, k - 2))); gn.tick = 60 * 310
	for k in 60 * 150: if gn.reign_by < 0: gn.step()
	ok("REQ-427-a-gentle-one-leaves-us-a-place", gn.reign_by < 0 and gn.posts.any(func(o: Dictionary) -> bool: return o.own == 1), str(gn.posts.map(func(o: Dictionary) -> int: return o.own)))
	var late := [] # on these lands one man was caught behind a corner and his whole squad walked to and fro for ever
	for g9: Array in [["hills", "small", 2], ["hills", "small", 5], ["plain", "small", 2], ["river", "middle", 1]]:
		var sq := Camp.new(bal9, conf9, {"size": g9[1], "seed": int(g9[2]) * 1313, "lie": g9[0], "posts": true, "players": two}); var i9: int = sq.squads_of(0)[0]
		for o: Dictionary in sq.posts:
			var t9 := sq.clock(); sq.send(i9, sq.map.near_open(Vector2(o.x, o.d) + Vector2(0.8, -0.8))); while o.own != 0 and sq.clock() < t9 + 120.0: sq.step()
			if o.own != 0: late.append(g9)
	ok("REQ-428-nobody-is-left-behind-a-corner", late.is_empty(), str(late))
	var gone9 := []
	for away in [true, false]: # told to go home they break off, told to go through the enemy they fight
		var sl := Camp.new(bal9, conf9, {"size": "small", "seed": 977, "lie": "plain", "players": two}); var m9: int = sl.squads_of(0)[0]; var at9 := sl.centre(sl.squads[m9]); var to9: Vector2 = sl.map.near_open(at9 + (sl.map.mid - at9).normalized() * 7.0)
		sl.send(m9, to9); for k in 60 * 12: sl.step()
		var c9 := sl.centre(sl.squads[m9]); var dir9 := (sl.map.mid - c9).normalized(); sl.muster(1, "shield", sl.map.near_open(c9 + dir9 * 2.5)); for k in 60 * 3: sl.step()
		var was9 := sl.centre(sl.squads[m9]); var aim9: int = sl.squads[m9].aim; sl.order(m9, sl.map.near_open(was9 - dir9 * 9.0) if away else sl.map.near_open(was9 + dir9 * 9.0)); for k in 60 * 4: sl.step()
		gone9.append([aim9 >= 0, sl.centre(sl.squads[m9]).distance_to(was9), sl.squads[m9].aim >= 0])
	ok("REQ-429-called-away-they-break-off", gone9[0][0] and gone9[0][1] > 3.0 and gone9[1][0] and gone9[1][2], str(gone9))
	ok("REQ-427-only-where-it-was-agreed", rg.reign_by == -1)
	print("CAMP failed ", bad); quit(mini(bad, 1))
