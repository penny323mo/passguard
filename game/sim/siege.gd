class_name Siege extends Battle
## The player attacks. The simulation is the same one: its marching side is now the player's army and its ten cells hold the enemy garrison.
const COST := {"light": 2, "axe": 3, "giant": 4, "general": 6, "drum": 2, "rocks": 3}
const SQUAD := {"light": [3, 2], "axe": [3, 1], "giant": [1, 1], "general": [1, 1]}
const POWER_MAX := 10.0;  const START := 9.3 ## depth where the army enters
var power := 4.0; var rate := 1.0 / 1.5; var deck_i := 0; var next_think := 3.0; var sortie := {} ## a cavalry charge that has been announced: {col, t}
var sent := 0

## l: the campaign's loadout. Without one the battle is the plain stage.
static func make(conf: Dictionary, stage_id: String, st: Dictionary, l := {}) -> Battle:
	var table := JSON.stringify(st).md5_text()
	if not l.get("skip", []).is_empty() and st.mode == "C": st = st.duplicate(); st.deck = st.deck.filter(func(k: String) -> bool: return not k in l.skip)
	var c := conf if l.is_empty() else Campaign.trained(conf, l, st.mode == "C"); var b: Battle = Siege.new(c, stage_id, st) if st.mode == "C" else Battle.new(c, stage_id, st)
	b.army = l; b.table = table
	if l.has("relics"): b.equip(); if b is Siege and b.has("orders"): b.rate *= 1.3
	if l.has("bring"): b._deal(l.bring, Vector2.INF, "bring"); b.events.clear()
	return b
func _init(conf: Dictionary, stage_id: String, st: Dictionary) -> void:
	super(conf, stage_id, st)
	for u: Array in st.start: _garrison(u)
	for i in HAND: _draw()
	sim.events.clear(); events.clear()
func _garrison(u: Array) -> void: # [kind, cell, tier or element, element tier]
	var c := cell(u[1]); var q := sim.squad_at(c)
	if q >= 0:
		if sim.squads[q].kind == UNIT[u[0]]: sim.cmd_reinforce(q)
		return
	if q < 0 and u.size() > 2 and u[2] is String:
		q = sim.add_friend(UNIT[u[0]], c); sim.squads[q].el = EL[u[2]]; sim.squads[q].etier = int(u[3])
	else: sim.add_friend(UNIT[u[0]], c, int(u[2]) if u.size() > 2 else 1)
	sim.events.append([Sim.Ev.DROP, sim.cell_x(c), sim.cell_d(c), 0])
func _draw() -> void:
	for q in stage.deck.size(): # an order still in hand is not dealt again (PG-REQ-238): two drums would leave nothing to choose
		var k: String = stage.deck[deck_i % stage.deck.size()]
		if not k in ["drum", "rocks"] or not hand.any(func(h: Dictionary) -> bool: return h.card == k): break
		deck_i += 1
	var c := {"uid": next_uid, "card": stage.deck[deck_i % stage.deck.size()]}; next_uid += 1; deck_i += 1; dealt += 1; hand.append(c); events.append({"type": "card", "uid": c.uid, "card": c.card, "at": Vector2.INF, "why": "deck", "queued": false})

func left() -> float: return maxf(0.0, float(stage.time) - clock())
func step() -> void:
	if out != Out.RUN or not offer.is_empty(): return
	_lead(); if offers < most() and clock() >= 25.0 + 30.0 * offers: _offer()
	power = minf(POWER_MAX, power + rate * DT); _enemy(); _storm(); sim.step(); _spoils(); _relics(); peak = maxi(peak, sim.live_foe + sim.live_friend)
	for e: Array in sim.events:
		if e[0] == Sim.Ev.GATE: leaks[clampi(int(floor(e[1] + 2.5)), 0, 4)] += int(e[3])
	if sim.gate_hp <= 0: _end(Out.WIN)
	elif left() <= 0.0: _end(Out.LOSE)

func _enemy() -> void:
	while next_wave < stage.waves.size() and float(stage.waves[next_wave].t) <= clock():
		var w: Dictionary = stage.waves[next_wave]; next_wave += 1
		for u: Array in w.get("units", []): _garrison(u)
		if w.has("ride"): var col := _busiest() if int(w.ride) == 0 else int(w.ride) - 1; sortie = {"col": col, "t": 2.0}; events.append({"type": "sortie", "col": col})
		if w.has("say"): events.append({"type": "say", "key": w.say})
	if not sortie.is_empty():
		sortie.t -= DT
		if sortie.t <= 0.0: sim.cmd_cavalry(sortie.col); sortie = {}
	if float(stage.think) > 0.0 and clock() >= next_think: next_think = clock() + float(stage.think); _shift()
func _storm() -> void: # the lord of the last city answers a crowded lane with arrows, after two seconds' warning
	if not stage.has("boss"): return
	if boss.is_empty(): boss = {"phase": 0, "next": float(stage.boss.t), "cells": [], "t": 0.0, "dead": false}
	if boss.phase == 0 and sim.gate_hp * 2 <= int(stage.gate): boss.phase = 1; events.append({"type": "say", "key": "boss_rage_c"}); events.append({"type": "boss"})
	if boss.cells.is_empty():
		if clock() < boss.next or sim.live_foe < 4: return
		boss.cells = [_busiest()]; boss.t = 2.2; events.append({"type": "sortie", "col": boss.cells[0]}); events.append({"type": "say", "key": "boss_storm"})
	boss.t -= DT
	if boss.t <= 0.0: # a wound, not a massacre: a healed or trained squad comes through
		sim.cmd_rain(boss.cells[0], true, 2.0); boss.cells = []; boss.next = clock() + (15.0 if boss.phase == 0 else 10.0)
func pressure() -> Array: # the army's weight in every column; the closer, the heavier
	var w := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in sim.n:
		if sim.foe[i] and sim.alive[i]: w[clampi(int(floor(sim.x[i] + 2.5)), 0, 4)] += sim.hp[i] / (3.0 + maxf(sim.d[i], 0.0))
	return w
func _busiest() -> int: var w := pressure(); return w.find(w.max())
func _shift() -> void: # one squad walks towards the column in danger. It cannot shoot while it walks: a feint costs the enemy time
	var w := pressure(); var to := _busiest(); var best := -1; var least: float = w[to] * 0.6
	if w[to] <= 1.0: return
	for q: int in sim.mine:
		var s: Dictionary = sim.squads[q]
		if s.dead or not s.kind in [Sim.Kind.ARCHER, Sim.Kind.GUARD, Sim.Kind.HERO]: continue
		var c: int = s.cell % 5
		if absi(c - to) <= (0 if s.kind == Sim.Kind.GUARD else 1): continue
		var here: float = w[c]; var goal: int = s.cell + signi(to - c)
		if here < least and sim.squad_at(goal) < 0: least = here; best = q
	if best >= 0: sim.cmd_shift(best, sim.squads[best].cell + signi(to - sim.squads[best].cell % 5))

func cost(card: String) -> int: return COST[card] - (1 if card in ["giant", "general"] and has("bargain") else 0)
func why_not(card: String, c: int, col: int) -> String:
	if power < float(cost(card)): return "power"
	if card == "rocks": return "" if c >= 0 else "bad_target"
	return "" if col >= 0 else "bad_lane"
func play(uid: int, c: int, col: int) -> String:
	var i := find(uid)
	if out != Out.RUN or i < 0: return "gone"
	var card: String = hand[i].card; var r := why_not(card, c, col)
	if r != "": return r
	power -= float(cost(card))
	if card == "rocks": sim.cmd_rocks(c)
	elif card == "drum": sim.cmd_drum(col)
	else: var q: Array = SQUAD[card]; var from := rear(float(col) - 2.0, float(sim.K[FOES[card]].radius)); sent += sim.add_wave(FOES[card], float(col) - 2.0, from, q[0], q[1] + int(card == "light" and has("vanguard"))).size(); sim.events.append([Sim.Ev.DROP, float(col) - 2.0, from, 0])
	played += 1; hand.remove_at(i); log.append([sim.tick, "play", uid, c, col]); _draw(); return ""
func rear(cx: float, r: float) -> float: # a new squad falls in behind the one that still stands at the edge, not inside it
	var at := START
	for i in sim.n: if sim.foe[i] and sim.alive[i] and absf(sim.x[i] - cx) < 0.62: at = maxf(at, minf(START + 1.7, sim.d[i] + float(sim.K[sim.kind[i]].radius) + r + 0.12))
	return at
func discard(_uid: int) -> bool: return false # cards come round again
func rally(on: bool) -> bool:
	if out != Out.RUN or on == (sim.line > 0.0): return false
	sim.cmd_rally(on); log.append([sim.tick, "rally", on]); return true
func waiting() -> int: return range(sim.n).reduce(func(c: int, i: int) -> int: return c + int(sim.alive[i] and sim.foe[i] and sim.line > 0.0 and sim.d[i] > sim.line - 0.5), 0) # men at the line or behind it
func lift(_q: int) -> bool: return false
func stars() -> int: return 0 if out != Out.WIN else (3 if clock() <= float(stage.time) * 0.6 else (2 if clock() <= float(stage.time) * 0.8 else 1))
func score() -> int: return stars()
func state_hash() -> int: return hash([super(), power, deck_i, sortie, next_think])
func _stock() -> void: rate *= 1.3; power = minf(POWER_MAX, power + 4.0)
