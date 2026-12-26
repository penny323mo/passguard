class_name Battle extends RefCounted
## One stage from the first card to the result: deals, waves, hand, commands and outcome. Holds no nodes and reads no clock.
enum Out { RUN, WIN, LOSE }
const DT := Sim.DT
const HAND := 3
const LANE := ["tornado", "cavalry", "light", "axe", "giant", "general", "drum"] ## cards played on a column, not on a cell
const EL := {"ice": Sim.El.ICE, "thunder": Sim.El.THUNDER, "fire": Sim.El.FIRE, "arcane": Sim.El.ARCANE}
const UNIT := {"hero": Sim.Kind.HERO, "archer": Sim.Kind.ARCHER, "guard": Sim.Kind.GUARD, "catapult": Sim.Kind.CATAPULT}
const FOES := {"light": Sim.Kind.LIGHT, "axe": Sim.Kind.AXE, "giant": Sim.Kind.GIANT, "general": Sim.Kind.GENERAL}
var sim: Sim; var stage: Dictionary; var id := ""; var out := Out.RUN
var hand: Array = []                         # {uid, card}
var queue: Array = []
var next_uid := 1; var next_wave := 0
var carriers: Array = []                     # {card, due, units: [[index, generation]], done}
var events: Array = []                       # {type, ...}; drained by the view
var log: Array = []                          # accepted commands, for replays
var leaks := [0, 0, 0, 0, 0]; var first_leak := -1.0; var dealt := 0; var played := 0; var peak := 0
var table := ""                              # fingerprint of the stage as published, before the campaign touched it
var army := {}                               # campaign loadout: {lead, lv, raid}; empty in a plain battle
var charge := 0.35                           # the commander's skill is ready at 1
var offer: Array = []; var offers := 0; var boons: Array = [] # three choices; the battle waits until one is taken
var boss := {}                              # the warlord of a last city: {i, gen, max, phase, next, cells, t, thrown, dead}
const SKILL_TIME := 38.0
const BOONS := ["sharp", "tough", "swift", "zeal", "stock"]

func _init(conf: Dictionary, stage_id: String, st: Dictionary) -> void:
	id = stage_id; stage = st; sim = Sim.new(conf, int(st.seed)); sim.gate_hp = int(st.gate)
	if st.mode == "C": return # the garrison and the deck: siege.gd
	for u: Array in st.start: sim.add_friend(UNIT[u[0]], cell(u[1]))
	for c: String in st.hand: _deal(c, Vector2.INF, "start")
	sim.events.clear(); events.clear() # the view reads the opening hand directly

## "F1".."F5" is the front row, "R1".."R5" the rear.
static func cell(s: String) -> int: return int(s.substr(1)) - 1 + (0 if s[0] == "F" else 5)
func clock() -> float: return sim.tick * DT
func waves_left() -> int: return stage.waves.size() - next_wave

func step() -> void:
	if out != Out.RUN or not offer.is_empty(): return
	_lead(); _waves(); _boss(); sim.step(); _drops(); peak = maxi(peak, sim.live_foe + sim.live_friend)
	for e: Array in sim.events:
		if e[0] == Sim.Ev.GATE:
			leaks[clampi(int(floor(e[1] + 2.5)), 0, 4)] += int(e[3])
			if first_leak < 0.0: first_leak = clock()
	if sim.gate_hp <= 0: _end(Out.LOSE)
	elif next_wave >= stage.waves.size() and sim.live_foe == 0 and (not stage.has("boss") or boss.get("dead", false)): _end(Out.WIN)

func _end(o: int) -> void: out = o; events.append({"type": "end", "win": o == Out.WIN})

func _waves() -> void:
	while next_wave < stage.waves.size() and float(stage.waves[next_wave].t) <= clock():
		var w: Dictionary = stage.waves[next_wave]; next_wave += 1; var units := []
		for g: Array in w.foes: # [kind, column 1-5, across, deep, optional extra depth]
			for i in sim.add_wave(FOES[g[0]], float(g[1]) - 3.0, float(sim.cfg.trial.entry_depth) + (float(g[4]) if g.size() > 4 else 0.0), g[2], g[3]): units.append([i, sim.gen[i]]); if w.has("hp"): sim.hp[i] = roundf(sim.hp[i] * float(w.hp))
		if w.has("card"): carriers.append({"card": w.card, "due": clock() + float(w.get("due", stage.due)), "units": units, "done": false})
		if w.has("say"): events.append({"type": "say", "key": w.say})
		if next_wave >= (5 + 6 * offers if stage.has("endless") else roundi(stage.waves.size() * (0.3 + 0.32 * offers))) and (offers < 2 or stage.has("endless")): _offer()

# ---------------------------------------------------------------- the warlord: three phases, and blows that are shown before they land
const WARN := 2.6; const FLIGHT := 1.25
func _boss() -> void:
	if not stage.has("boss") or boss.get("dead", false): return
	if boss.is_empty():
		if clock() < float(stage.boss.t): return
		var i: int = sim.add_wave(Sim.Kind.GENERAL, float(stage.boss.col) - 3.0, float(sim.cfg.trial.entry_depth), 1, 1)[0]; sim.hp[i] *= float(stage.boss.hp); sim.lord = i
		boss = {"i": i, "gen": sim.gen[i], "max": sim.hp[i], "phase": 0, "next": clock() + 7.0, "cells": [], "t": 0.0, "thrown": false, "dead": false}; events.append({"type": "say", "key": "boss_" + id}); events.append({"type": "boss"}); return
	var b: int = boss.i
	if sim.gen[b] != boss.gen or not sim.alive[b]: boss.dead = true; sim.lord = -1; boss.cells = []; events.append({"type": "say", "key": "boss_down"}); return
	var ph := clampi(3 - ceili(sim.hp[b] / float(boss.max) * 3.0), 0, 2)
	if ph > boss.phase: # wounded and furious: his guard comes running
		boss.phase = ph; boss.next = clock() + 2.0; events.append({"type": "say", "key": "boss_rage"}); events.append({"type": "boss"})
		for c in [-1.5, 1.5]: sim.add_wave(Sim.Kind.LIGHT, clampf(sim.x[b] + c, -1.8, 1.8), minf(sim.d[b] + 2.5, float(sim.cfg.trial.entry_depth)), 3, 1 + ph)
	if boss.cells.is_empty():
		if clock() < boss.next: return
		var l: Array = sim.mine.filter(func(q: int) -> bool: return not sim.squads[q].dead and sim.squads[q].cell >= 0); var men := func(q: int) -> int: return sim.squads[q].m.reduce(func(n: int, i: int) -> int: return n + sim.alive[i], 0) * 10 - sim.squads[q].cell
		l.sort_custom(func(p: int, q: int) -> bool: return men.call(p) > men.call(q))
		if l.is_empty(): boss.next = clock() + 1.0; return
		boss.cells = l.slice(0, 1 + boss.phase).map(func(q: int) -> int: return sim.squads[q].cell); boss.t = WARN; boss.thrown = false; events.append({"type": "danger"})
	boss.t -= DT
	if not boss.thrown and boss.t <= FLIGHT: boss.thrown = true; for c: int in boss.cells: sim.cmd_rocks(c)
	if boss.t <= -0.2: boss.cells = []; boss.next = clock() + 7.5 - 1.2 * boss.phase

func _drops() -> void:
	## A card appears where its squad fell. If the squad is still there at the due time, or slipped past, it comes anyway, once.
	for c: Dictionary in carriers:
		if c.done: continue
		var left := 0; var fell := 0; var at := Vector2.INF; var newest := 1e9
		for u: Array in c.units:
			var i: int = u[0]
			if sim.gen[i] != u[1] or not sim.used[i]: continue
			if sim.alive[i]: left += 1
			else:
				fell += 1
				if sim.st_t[i] < newest: newest = sim.st_t[i]; at = Vector2(sim.x[i], sim.d[i])
		if left == 0 and fell > 0: c.done = true; _deal(c.card, at, "kill")
		elif left == 0 or clock() >= c.due: c.done = true; _deal(c.card, Vector2.INF, "due")

func _deal(card: String, at: Vector2, why: String) -> void:
	var c := {"uid": next_uid, "card": card}; next_uid += 1; dealt += 1
	if hand.size() < HAND: hand.append(c)
	else: queue.append(c)
	events.append({"type": "card", "uid": c.uid, "card": card, "at": at, "why": why, "queued": hand.size() >= HAND and not hand.has(c)})

func find(uid: int) -> int:
	for i in hand.size(): if hand[i].uid == uid: return i
	return -1
func _use(i: int) -> void:
	hand.remove_at(i)
	if not queue.is_empty(): hand.append(queue.pop_front()); events.append({"type": "refill", "uid": hand[-1].uid})

## Why a card cannot go to this place; "" means it can. col is used by the two column cards.
func why_not(card: String, c: int, col: int) -> String:
	if card in ["tornado", "cavalry"]: return "" if col >= 0 else "bad_place"
	if c < 0: return "bad_place"
	var q := sim.squad_at(c)
	if UNIT.has(card):
		if q >= 0: return "occupied" if sim.squads[q].kind != UNIT[card] else ("" if grows(q) or sim.wounded(q) else "full")
		return "rear_only" if card == "catapult" and c < 5 else ""
	if q < 0 or sim.squads[q].kind != Sim.Kind.HERO: return "need_archer"
	var s: Dictionary = sim.squads[q]
	if s.el != Sim.El.NONE and s.el != EL[card]: return "locked"
	return "max_tier" if s.etier >= 2 else ""

func grows(q: int) -> bool: return sim.squads[q].tier == 1 and sim.squads[q].kind in [Sim.Kind.ARCHER, Sim.Kind.GUARD]
func play(uid: int, c: int, col: int) -> String:
	var i := find(uid)
	if out != Out.RUN or i < 0: return "gone"
	var card: String = hand[i].card; var r := why_not(card, c, col)
	if r != "": return r
	if card == "tornado": sim.cmd_tornado(col)
	elif card == "cavalry": sim.cmd_cavalry(col)
	elif UNIT.has(card) and sim.squad_at(c) >= 0: # the same kind of squad: three become nine, a full one gets its men and strength back
		var q := sim.squad_at(c); if grows(q): sim.squads[q].tier = 2
		sim.cmd_reinforce(q)
	elif UNIT.has(card): sim.add_friend(UNIT[card], c); sim.events.append([Sim.Ev.DROP, sim.cell_x(c), sim.cell_d(c), 0])
	else: sim.cmd_enchant(sim.squad_at(c), EL[card])
	played += 1; _use(i); log.append([sim.tick, "play", uid, c, col]); return ""

func discard(uid: int) -> bool:
	var i := find(uid)
	if i < 0 or out != Out.RUN: return false
	_use(i); log.append([sim.tick, "discard", uid]); return true
func lift(q: int) -> bool:
	if out != Out.RUN or not sim.cmd_lift(q): return false
	log.append([sim.tick, "lift", q]); return true
func drag(q: int, x: float, d: float) -> void: sim.cmd_drag(q, x, d); log.append([sim.tick, "drag", q, x, d])
func drop(q: int, x: float, d: float) -> int: log.append([sim.tick, "drop", q, x, d]); return sim.cmd_drop(q, x, d)
func apply(c: Array) -> void:
	match c[1]:
		"play": play(c[2], c[3], c[4])
		"discard": discard(c[2])
		"lift": lift(c[2])
		"drag": drag(c[2], c[3], c[4])
		"drop": drop(c[2], c[3], c[4])
		"cast": cast(c[2])
		"pick": pick(c[2])

# ---------------------------------------------------------------- the commander and the choices in battle; campaign only
func attack() -> bool: return stage.mode == "C"
func _lead() -> void: if not army.is_empty(): charge = minf(1.0, charge + DT / SKILL_TIME)
func own() -> Array: # kinds the player fields in this battle
	return [Sim.Kind.LIGHT, Sim.Kind.AXE, Sim.Kind.GIANT, Sim.Kind.GENERAL] if attack() else [Sim.Kind.ARCHER, Sim.Kind.GUARD, Sim.Kind.LANCER, Sim.Kind.HERO, Sim.Kind.CATAPULT]
func thickest() -> int: # the column with most enemies
	var w := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in sim.n: if sim.alive[i] and bool(sim.foe[i]) != attack(): w[clampi(int(floor(sim.x[i] + 2.5)), 0, 4)] += sim.hp[i]
	return w.find(w.max())
func cast(col := -1) -> bool:
	if out != Out.RUN or army.is_empty() or charge < 1.0: return false
	charge = 0.0; log.append([sim.tick, "cast", col])
	match army.lead:
		"huo": sim.cmd_mend(attack(), 0.45)
		"su": sim.cmd_rain(col if col >= 0 else thickest(), not attack())
		"yue": sim.cmd_dread(not attack(), 3.0)
	return true
func _offer() -> void:
	if army.is_empty(): return
	var l := BOONS.duplicate(); var h := hash([int(stage.seed), offers, sim.kills]); offer = []; offers += 1
	for i in 3: offer.append(l.pop_at(absi(h >> (i * 5)) % l.size()))
	events.append({"type": "offer"})
func pick(i: int) -> bool:
	if i < 0 or i >= offer.size(): return false
	var b: String = offer[i]; offer = []; boons.append(b); log.append([sim.tick, "pick", i]); _boon(b, true); return true
func _boon(b: String, fresh: bool) -> void: # fresh = false: only the tables, after loading a saved battle
	for k: int in own():
		var P: Dictionary = sim.K[k]
		match b:
			"sharp":
				P.dmg *= 1.25; if P.has("dmg9"): P.dmg9 *= 1.25
			"tough":
				P.hp = roundf(P.hp * 1.25)
				if fresh: for i in sim.n: if sim.alive[i] and sim.kind[i] == k: sim.hp[i] *= 1.25
			"swift": P.period *= 0.82; P.speed *= 1.15
	if not fresh: return
	match b:
		"zeal": charge = 1.0
		"stock": _stock()
func _stock() -> void: sim.gate_hp += 2
func stars() -> int: return 0 if out != Out.WIN else (3 if sim.gate_hp >= int(stage.gate) else (2 if sim.gate_hp * 2 >= int(stage.gate) else 1))
func held_waves() -> int: return next_wave if out == Out.WIN else maxi(0, next_wave - 1) ## last stand: waves met and survived
func score() -> int: return held_waves() if stage.has("endless") else sim.gate_hp ## what the save keeps as the best result
## Stars for a saved best result.
static func stars_for(st: Dictionary, best: int) -> int: return 0 if st.has("endless") else best if st.mode == "C" else (0 if best <= 0 else (3 if best >= int(st.gate) else (2 if best * 2 >= int(st.gate) else 1)))
func state_hash() -> int: return hash([sim.state_hash(), hand, queue, next_wave, out] + ([] if boss.is_empty() else [boss.phase, boss.next, boss.cells, boss.dead]))

# ---------------------------------------------------------------- snapshot: every script variable of both objects
static func _vars(o: Object, skip: Array) -> Dictionary:
	var r := {}
	for p in o.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in skip: r[p.name] = o.get(p.name)
	return r
static func _put(o: Object, v: Dictionary) -> void:
	for k: String in v:
		if v[k] is Array: (o.get(k) as Array).assign(v[k])
		else: o.set(k, v[k])
func freeze() -> String: return Marshalls.raw_to_base64(var_to_bytes({"v": 2, "id": id, "table": table if table != "" else JSON.stringify(stage).md5_text(), "battle": _vars(self, ["sim", "stage", "events", "log"]), "sim": _vars(sim, ["cfg", "K", "events"])}).compress(FileAccess.COMPRESSION_DEFLATE))
static func thaw(text: String, conf: Dictionary, stages: Dictionary) -> Battle:
	var raw := Marshalls.base64_to_raw(text).decompress_dynamic(4 << 20, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty(): return null
	var o: Variant = bytes_to_var(raw)
	if not (o is Dictionary) or o.get("v") != 2 or not stages.has(o.get("id")) or o.get("table") != JSON.stringify(stages[o.id]).md5_text(): return null # the stage has changed since
	var b: Battle = load("res://sim/siege.gd").make(conf, o.id, stages[o.id], o.battle.get("army", {})); _put(b, o.battle); _put(b.sim, o.sim); b.events.clear()
	for k: String in b.boons: b._boon(k, false)
	return b
