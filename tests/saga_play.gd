extends SceneTree
## Plays a whole chapter at three moments of giving orders and tells how hard it was. Not part of the quick tests.
## CH=S1 [SLOW=1] tools/godot.sh --headless --path game -s ../tests/saga_play.gd   (S1, S2, S4; SLOW gives one order to train every ten seconds)
var bal: Dictionary; var conf: Dictionary; var low := {}; var log_ := []; var goal_ := ""
class Steward extends CampBrain: ## keeps house; the war is led by the script
	func _war(_c: Camp) -> void: pass
	func _build(c: Camp) -> void:
		if c.heads(p) + 8 <= c.cap(p) or c.halls_of(p).any(func(h: Dictionary) -> bool: return h.built < 1.0) or not c.can_pay(p, c.price(p, c.C.buildings.house.cost, "house")): return
		var at_ := _place(c, "house", c.map.starts[p], 6.0)
		if at_ != Vector2.INF: c.build(p, "house", at_, _builders(c, at_, 1))
	func _spend(c: Camp) -> void:
		if OS.get_environment("SLOW") != "": # one order every ten seconds or so
			if turn % 11 != 0: return
			var l: Array = c.halls_of(p).filter(func(h: Dictionary) -> bool: return h.built >= 1.0 and h.k in ["keep", "barracks", "range", "stable"] and h.line.is_empty() and (h.k != "keep" or c.squads_of(p, false).size() < 7))
			if not l.is_empty(): var h: Dictionary = l[(turn / 11) % l.size()]; c.train(p, h, {"keep": "hands", "barracks": "spear", "range": "bow", "stable": "horse"}[h.k])
			return
		for h: Dictionary in c.halls_of(p):
			if h.built < 1.0 or h.line.size() > 1: continue
			if h.k == "keep" and c.squads_of(p, false).size() < 9: c.train(p, h, "hands")
			elif h.k == "barracks": c.train(p, h, ["spear", "shield"][turn % 2])
			elif h.k == "range": c.train(p, h, "bow")
			elif h.k == "stable": c.train(p, h, "horse")
func _init() -> void:
	bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
	var which := OS.get_environment("CH")
	for off: int in [0, 20, 40]:
		low = {}; log_ = []; goal_ = ""; var c: Saga = river(off) if which == "S4" else camp(which, off)
		print("YY ", which, " off ", off, " out ", c.out, " at ", int(c.clock()), " ", c.goal, " medals ", c.medals(), " ", log_)
	quit()
func note(c: Saga) -> void:
	for w: String in ["yu", "fei", "bei", "liao", "chu", "cao", "zhou", "ning", "liang"]: if c.officers.has(w) and c.officers[w].state == "in" and c.squads[c.officers[w].id].own == 0: low[w] = mini(low.get(w, 100), roundi(c.part(w) * 100))
	if c.goal != goal_: log_.append("%s@%d %s n%d" % [goal_.substr(3), int(c.clock()), low.values(), c.squads_of(0).size()]); goal_ = c.goal; low = {}
func duel(c: Saga) -> bool:
	if c.duel.is_empty(): return false
	if c.duel.t == 5: c.choose((int(c.duel.his) + 1) % 3)
	for w: String in ["yu", "fei", "bei"]: if c.officers.has(w) and c.duel.t > 0 and c.goal == "s1_g3": c.join(w)
	return true
func go(c: Saga, id: int, to: Vector2, near_ := 4.0) -> void:
	var q: Dictionary = c.squads[id]; if q.road.is_empty() and q.aim < 0 and c.centre(q).distance_to(to) > near_: c.order(id, c.map.near_open(to))
func hit(c: Saga, id: int, tag: String) -> void:
	var q: Dictionary = c.squads[id]; if q.has("siege") or q.has("breach") or q.aim >= 0: return
	var b: Variant = null; var bv := 1e9; for h: Dictionary in c.halls: if h.get("tag", "") == tag: var v := Vector2(h.x, h.d).distance_to(c.centre(q)); if v < bv: bv = v; b = h
	if b != null: c.storm(id, b)
func camp(n: String, off: int) -> Saga:
	var c := Saga.begin(bal, conf, n); c.brains[0] = Steward.new(0, 1); var k := 0; var gate_at := Vector2(-11, 51); var sly := false
	while c.out == Camp.Out.RUN and k < 60 * 1500:
		c.step(); k += 1; if k % 15 == 0: note(c)
		if duel(c) or k % 60 != off or c.goal == "": continue
		var men: Array = c.squads_of(0).filter(func(i: int) -> bool: return not c.squads[i].u in ["hands", "cart"])
		for w: String in ["yu", "fei", "bei", "liao", "chu", "cao"]: if c.may_feat(w) and c.foes_by(w, 2.5).size() > 2: c.feat(w)
		if c.goal == "s2_g4" and not sly and c.ready("guise"): sly = c.guise(men.filter(func(i: int) -> bool: return c.led(i) in ["chu", "liao"] or c.squads[i].u == "horse"))
		for id: int in men:
			var who := c.led(id); var eng: bool = c.squads[id].u == "engine"; var many := men.size()
			var g := c.goal; var home := Vector2(0, 28) if n == "S1" else Vector2(-8, 28)
			if g == "s1_g1": go(c, id, Vector2(16, 42) if who == "yu" else home)
			elif g == "s1_g3" and who != "" and c.here("bu") and c.at_of("bu").y < 42.0: go(c, id, c.at_of("bu"))
			elif g == "s1_g4" and many >= 9 and eng: hit(c, id, "hulao_gate")
			elif g == "s1_g4" and many >= 9: go(c, id, gate_at)
			elif g in ["s1_g5", "s2_g5"]: hit(c, id, "hall")
			elif g == "s2_g1" and who != "cao" and c.here("he"): go(c, id, c.at_of("he"))
			elif g == "s2_g2" and who != "cao": hit(c, id, "mound")
			elif g == "s2_g4" and (who in ["chu", "liao"] or c.masked(c.squads[id])):
				if c.centre(c.squads[id]).distance_to(Vector2(24, 76)) > 9.0: go(c, id, Vector2(24, 74))
				else: hit(c, id, "wuchao")
			elif OS.get_environment("POSTS") != "" and not c.posts.is_empty() and who == "" and not eng and g in ["s1_g2", "s1_g3", "s1_g4", "s2_g2", "s2_g3", "s2_g4"] and men.find(id) % 5 in [1, 2]: var o: Dictionary = c.posts[men.find(id) % 5 - 1]; go(c, id, Vector2(o.x, o.d - 1.5), 2.5)
			else: go(c, id, home)
	note(c); log_.append("end %s n%d" % [low.values(), c.squads_of(0).size()]); return c
func river(off: int) -> Saga:
	var vi := Saga.begin(bal, conf, "S4"); var mine := func(k_: String) -> Array: return Fleet.afloat(vi, k_).map(func(b: Dictionary) -> int: return b.id)
	var k := 0
	for z in 120 + off: vi.step()
	Fleet.row(vi, mine.call("straw"), Vector2(0, 53))
	while vi.out == Camp.Out.RUN and k < 60 * 900:
		vi.step(); k += 1; if k % 15 == 0: note(vi)
		if duel(vi): continue
		if vi.goal == "s4_g1" and k % 30 == 0 and not Fleet.afloat(vi, "straw").is_empty(): var b0: Dictionary = Fleet.afloat(vi, "straw")[0]; if (b0.s0 if b0.face > 0 else b0.s1) >= minf(Fleet.FULL, (b0.s1 if b0.face > 0 else b0.s0) + 62.0): Fleet.turn(vi)
		if vi.goal == "s4_g5": for b: Dictionary in Fleet.afloat(vi, "fire"): if b.d > 48.5: Fleet.kindle(vi, [b.id])
		if k % 60 != off: continue
		if vi.goal == "s4_g2" and k % 300 == off: Fleet.row(vi, mine.call("straw"), Vector2(0, 27))
		if vi.goal == "s4_g5" and k % 300 == off: Fleet.row(vi, mine.call("fire"), Vector2(0, 55))
		for w: String in ["zhou", "ning"]: if vi.here(w) and vi.may_feat(w) and vi.foes_by(w, 2.3).size() > 2: vi.feat(w)
		for id: int in vi.squads_of(0):
			if vi.led(id) == "liang" or vi.squads[id].has("ring"): continue
			if vi.goal == "s4_g6" and vi.here("cao"): go(vi, id, vi.at_of("cao"), 2.0)
			if not vi.goal in ["s4_g3", "s4_g4"]: continue
			var c_ := vi.centre(vi.squads[id]); var far_ := 1e9; var to_ := Vector2.INF
			for e_: int in vi.squads_of(1): var p_ := vi.centre(vi.squads[e_]); if p_.y < 36.0 and p_.distance_to(c_) < far_: far_ = p_.distance_to(c_); to_ = p_
			if to_ != Vector2.INF and far_ > 3.0: go(vi, id, to_, 3.0)
	note(vi); log_.append("end %s" % low); return vi
