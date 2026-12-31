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
var labour := 1.0                            # works that can be built now; grows with time (PG-REQ-141)
var charge := 0.35                           # the commander's skill is ready at 1
var offer: Array = []; var offers := 0; var boons: Array = [] # three choices; the battle waits until one is taken
var boss := {}                              # the warlord of a last city: {i, gen, max, phase, next, cells, t, thrown, dead}
const SOIL := ["", "hill", "well", "rubble"] ## the number is the kind in sim.gd
const SKILL_TIME := 38.0
const WORKS := ["stakes", "oil", "pit"]      ## what can be built on the road; the number is the kind in sim.gd
const BOONS := ["sharp", "tough", "swift", "zeal", "stock"]

func _init(conf: Dictionary, stage_id: String, st: Dictionary) -> void:
	id = stage_id; stage = st; sim = Sim.new(conf, int(st.seed)); sim.gate_hp = int(st.gate)
	sim.bonded = st.mode != "C"; sim.soil.resize(10)
	sim.brink = st.get("scene", "") == "bridge"
	if sim.bonded: for z: String in st.get("ground", {}): sim.soil[cell(z)] = SOIL.find(st.ground[z])
	if st.has("grit"): for k: int in [Sim.Kind.AXE, Sim.Kind.GIANT, Sim.Kind.GENERAL]: sim.K[k] = sim.K[k].duplicate(); sim.K[k].hp = roundf(sim.K[k].hp * float(st.grit)) # tougher men, since the road can be fortified; the light ones still fall to one good arrow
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
	_lead(); if builds(): labour = minf(float(sim.cfg.works.most), labour + DT / float(sim.cfg.works.time))
	_waves(); _boss(); sim.step(); _spoils(); _relics(); _drops(); peak = maxi(peak, sim.live_foe + sim.live_friend)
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
		if next_wave >= (5 + 6 * offers if stage.has("endless") else roundi(stage.waves.size() * (0.3 + 0.32 * offers))) and (offers < most() or stage.has("endless")): _offer()

# ---------------------------------------------------------------- the warlord: three phases, and blows that are shown before they land
const WARN := 2.6; const FLIGHT := 1.25
func style() -> String: return stage.get("boss", {}).get("style", "stone")
func lord_key() -> String: return id if style() == "stone" else id + "_" + style() ## whose name and words are shown
func _near(b: int) -> int: return range(sim.n).filter(func(i: int) -> bool: return i != b and sim.foe[i] and sim.alive[i] and Vector2(sim.x[i] - sim.x[b], sim.d[i] - sim.d[b]).length() < 1.7).size()
func _thin() -> int: ## the column with the fewest of the defenders
	var w := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in sim.n: if not sim.foe[i] and sim.alive[i]: w[clampi(int(floor(sim.x[i] + 2.5)), 0, 4)] += sim.hp[i]
	return w.find(w.min())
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
	if style() == "iron": # his guard keeps him on his feet: while three of them stand by him he mends
		if clock() < boss.next: return
		boss.next = clock() + 5.0 - 0.6 * boss.phase
		if _near(b) >= 3: sim.hp[b] = minf(sim.hp[b] + float(boss.max) * 0.05, float(boss.max) * (3 - boss.phase) / 3.0); events.append({"type": "mend"})
		else: sim.add_wave(Sim.Kind.LIGHT, clampf(sim.x[b], -1.6, 1.6), minf(sim.d[b] + 1.0, float(sim.cfg.trial.entry_depth)), 3, 1)
		return
	if boss.cells.is_empty():
		if clock() < boss.next: return
		if style() == "horn": var c := _thin(); boss.cells = [c, c + 5]; boss.t = WARN; boss.thrown = false; events.append({"type": "danger"}); return
		var l: Array = sim.mine.filter(func(q: int) -> bool: return not sim.squads[q].dead and sim.squads[q].cell >= 0); var men := func(q: int) -> int: return sim.squads[q].m.reduce(func(n: int, i: int) -> int: return n + sim.alive[i], 0) * 10 - sim.squads[q].cell
		l.sort_custom(func(p: int, q: int) -> bool: return men.call(p) > men.call(q))
		if l.is_empty(): boss.next = clock() + 1.0; return
		boss.cells = l.slice(0, 1 + boss.phase).map(func(q: int) -> int: return sim.squads[q].cell); boss.t = WARN; boss.thrown = false; events.append({"type": "danger"})
	boss.t -= DT
	if not boss.thrown and boss.t <= FLIGHT: boss.thrown = true; _blow()
	if boss.t <= -0.2: boss.cells = []; boss.next = clock() + 7.5 - 1.2 * boss.phase
func _blow() -> void:
	if style() == "horn": sim.add_wave(Sim.Kind.AXE, float(int(boss.cells[0]) - 2), float(sim.cfg.trial.entry_depth) * 0.62, 2, 1 + boss.phase); return
	for c: int in boss.cells: sim.cmd_rocks(c)

# ---------------------------------------------------------------- supplies lost on the road: whoever stands by them long enough, with no enemy at hand, has them (PG-REQ-166)
var spoil := {}; var spoils := 0; var next_spoil := -1.0; var taken := 0 ## spoil: {kind, x, d, left, held, met}
func _spoils() -> void:
	var P: Dictionary = sim.cfg.spoil
	if next_spoil < 0.0: next_spoil = float(P.first)
	if spoil.is_empty():
		if clock() < next_spoil or not attack() and waves_left() == 0: return
		var h := absi(hash([int(stage.seed), spoils, "spoil"])); spoils += 1
		spoil = {"kind": _worth(h >> 8), "x": float(h % 5) - 2.0, "d": 4.0 + float((h >> 4) % 3) if not attack() else 3.6 + 0.8 * float((h >> 4) % 3), "left": float(P.life), "held": 0.0, "met": false}; events.append({"type": "spoil", "kind": spoil.kind}); return
	var ours := false; var theirs := false; var r2 := float(P.reach) ** 2
	for i in sim.n:
		if not sim.alive[i] or sim.st[i] == Sim.St.LIFT or sim.st[i] == Sim.St.CHARGE or (sim.x[i] - spoil.x) ** 2 + (sim.d[i] - spoil.d) ** 2 > r2: continue
		if bool(sim.foe[i]) == attack(): ours = true
		else: theirs = true
	spoil.met = ours and theirs
	if ours and not theirs: spoil.held += DT
	elif theirs: spoil.held = 0.0; spoil.lost = float(spoil.get("lost", 0.0)) + DT # the enemy is loading it up
	elif not ours: spoil.held = maxf(0.0, spoil.held - DT); spoil.left -= DT # it is not lost while somebody fights for it
	if spoil.held >= float(P.pass if attack() else P.hold): _take(spoil.kind); events.append({"type": "taken", "kind": spoil.kind}); sim.events.append([Sim.Ev.SPOIL, spoil.x, spoil.d, 1]); taken += 1; spoil = {}; next_spoil = clock() + float(P.every)
	elif float(spoil.get("lost", 0.0)) >= float(P.seize): events.append({"type": "seized", "kind": spoil.kind}); sim.events.append([Sim.Ev.SPOIL, spoil.x, spoil.d, 0]); spoil = {}; next_spoil = clock() + float(P.every)
	elif spoil.left <= 0.0: sim.events.append([Sim.Ev.SPOIL, spoil.x, spoil.d, 0]); spoil = {}; next_spoil = clock() + float(P.every) * 0.5
func _worth(h: int) -> String: # never something of no use
	if attack(): return "flag" if h % 2 and not army.is_empty() and charge < 0.8 else "grain"
	var l := ["chest", "chest"]
	if sim.gate_hp < int(stage.gate): l += ["grain", "grain"]
	if not army.is_empty() and charge < 0.8: l.append("flag")
	return l[h % l.size()]
func _take(k: String) -> void:
	var P: Dictionary = sim.cfg.spoil
	if has("plunder"): sim.cmd_mend(attack(), 0.25); charge = minf(1.0, charge + 0.25)
	match k:
		"flag": charge = minf(1.0, charge + float(P.charge))
		"grain":
			if attack(): set("power", minf(10.0, float(get("power")) + float(P.power))) # the attacker's orders: siege.gd
			else: sim.gate_hp = mini(maxi(int(stage.gate), sim.gate_hp), sim.gate_hp + 1)
		"chest": var l: Array = stage.waves.filter(func(w: Dictionary) -> bool: return w.has("card")).map(func(w: Dictionary) -> String: return w.card); if not l.is_empty(): _deal(l[absi(hash([int(stage.seed), spoils])) % l.size()], Vector2(spoil.x, spoil.d), "spoil")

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

## Only a defender builds, on the road in front of his gate.
func builds() -> bool: return stage.mode != "C"
func why_not_build(p: int) -> String:
	if p < 0: return "road_only"
	if labour < 1.0: return "no_labour"
	return "built" if sim.work_at(p) >= 0 else ""
func build(k: int, p: int) -> String:
	if out != Out.RUN or not builds() or k < 0 or k >= WORKS.size(): return "gone"
	var r := why_not_build(p)
	if r != "": return r
	labour -= 1.0; sim.cmd_build(k, p); log.append([sim.tick, "build", k, p]); return ""
func promote(q: int, second: bool) -> bool: # a squad of nine takes up one of two trades, once
	if out != Out.RUN or q < 0 or q >= sim.squads.size() or not sim.can_promote(q): return false
	sim.cmd_promote(q, second); log.append([sim.tick, "way", q, second]); return true
func ripe() -> int: # the squad whose turn it is to choose
	for q: int in sim.mine: if sim.can_promote(q): return q
	return -1
func discard(uid: int) -> bool:
	var i := find(uid)
	if i < 0 or out != Out.RUN: return false
	_use(i); log.append([sim.tick, "discard", uid]); return true
func lift(q: int) -> bool:
	if out != Out.RUN or not sim.cmd_lift(q): return false
	log.append([sim.tick, "lift", q]); return true
func rally(_on: bool) -> bool: return false # attackers only: siege.gd
func recall(q: int) -> bool:
	if out != Out.RUN or q < 0 or q >= sim.squads.size() or sim.squads[q].dead or not Sim.out_now(sim.squads[q]): return false
	sim.cmd_recall(q); log.append([sim.tick, "recall", q]); return true
func drag(q: int, x: float, d: float) -> void: sim.cmd_drag(q, x, d); log.append([sim.tick, "drag", q, x, d])
func drop(q: int, x: float, d: float) -> int: log.append([sim.tick, "drop", q, x, d]); return sim.cmd_drop(q, x, d)
func apply(c: Array) -> void:
	match c[1]:
		"play": play(c[2], c[3], c[4])
		"discard": discard(c[2])
		"lift": lift(c[2])
		"drag": drag(c[2], c[3], c[4])
		"drop": drop(c[2], c[3], c[4])
		"recall": recall(int(c[2]))
		"rally": rally(bool(c[2]))
		"cast": cast(c[2])
		"build": build(c[2], c[3])
		"way": promote(int(c[2]), bool(c[3]))
		"pick": pick(c[2])

# ---------------------------------------------------------------- expedition relics that act during the battle
var fallen := 0
func has(r: String) -> bool: return army.has("relics") and r in army.relics
func most() -> int: return 3 if has("counsel") else 2
func every(secs: float) -> bool: return sim.tick > 0 and sim.tick % roundi(secs * 60.0) == 0
func equip() -> void: # once, before the first step
	if has("shatter"): sim.frail = 1.5
	if has("wildfire"): sim.blaze = 2.0
	if has("third"): sim.add_friend(Sim.Kind.HERO, 7)
	if has("reserve"): for c in [1, 3]: sim.add_friend(Sim.Kind.GUARD, c)
	if has("prism"): var k := int(stage.seed); for q: int in sim.mine: if sim.squads[q].kind == Sim.Kind.HERO: sim.squads[q].el = k % 4; sim.squads[q].etier = 1; k += 1
	sim.events.clear()
func _relics() -> void:
	if not army.has("relics"): return
	var war := attack(); var mine := own(); var i := 0; var boom := has("martyr") if war else has("powder"); var thorn := has("spikes"); var blood := has("blood")
	while i < sim.events.size(): # what a blast kills can blast in turn
		var e: Array = sim.events[i]; i += 1
		if e[0] == Sim.Ev.DEATH:
			var ours: bool = e[3] in mine
			if blood and not ours: fallen += 1; if fallen % (20 if not war else 5) == 0: charge = minf(1.0, charge + 0.4)
			if boom and ours == war: _blast(e[1], e[2], 0.75, 8.0 if not war else 16.0, not war)
		elif thorn and e[0] == Sim.Ev.STEEL and int(e[3]) >= 0 and int(e[3]) < sim.n and sim.foe[e[3]] and sim.alive[e[3]]: sim.hurt(e[3], 6.0, e[1], e[2], -3)
	if has("salve") and every(6.0): sim.cmd_mend(war, 0.07)
	if has("storm") and every(20.0) and sim.live_foe > 0: sim.cmd_rain(thickest(), not war, 3.0)
	if has("hoof") and every(26.0) and sim.live_foe > 3: sim.cmd_cavalry(thickest())
	if has("gale") and every(24.0) and sim.live_foe > 3: sim.cmd_tornado(thickest())
	if has("wardrum") and every(14.0) and sim.live_foe > 2: sim.cmd_drum((self as Object).call("_busiest"))
func _blast(px: float, pd: float, r: float, dmg: float, at_foe: bool) -> void:
	sim.events.append([Sim.Ev.BOOM, px, pd, 0])
	for j in sim.n: if sim.alive[j] and bool(sim.foe[j]) == at_foe and absf(sim.x[j] - px) < r and absf(sim.d[j] - pd) < r: sim.hurt(j, dmg, px, pd, -3)

# ---------------------------------------------------------------- the commander and the choices in battle; campaign only
func attack() -> bool: return stage.mode == "C"
func _lead() -> void: if not army.is_empty(): charge = minf(1.0, charge + DT / SKILL_TIME * (1.6 if has("tiger") else 1.0))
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
		if not k in o or typeof(o.get(k)) != typeof(v[k]) and not (o.get(k) is Object or o.get(k) == null or v[k] == null or typeof(v[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(o.get(k)) in [TYPE_INT, TYPE_FLOAT]): continue # a save of another version may hold what is no more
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
