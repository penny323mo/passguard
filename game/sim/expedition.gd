class_name Expedition extends RefCounted
## One expedition (PG-REQ-116): ten steps across a map that is new every time, a gate whose damage stays, and relics that change the rules. Plain data in the save; no nodes, no clock.
const ID := "R01" ## the stage name every expedition battle is played under
const ROWS := 10; const HP := 12; const TIERS := 10
const SCHOOLS := {"E": ["hero", "prism"], "B": ["archer", "repeater"], "C": ["light", "orders"]} ## element archers, bows shields and stones, the marching army: [picture, first relic]
## relic: [schools it can turn up for, picture]
const RELICS := {
	"banner": ["EBC", "ic_run"], "plate": ["EBC", "ic_elite"], "swift": ["EBC", "card_cavalry"], "tiger": ["EBC", "lead"], "salve": ["EBC", "ic_rest"], "blood": ["EBC", "ic_boss"], "grain": ["EBC", "card_stores"], "counsel": ["EBC", "ic_log"], "storm": ["EBC", "card_archer"],
	"powder": ["EB", "card_rocks"], "frost": ["EB", "el_ice"], "raiders": ["EB", "way_blade"], "caravan": ["EBC", "spoil_grain"], "plunder": ["EBC", "spoil_flag"],
	"repeater": ["B", "card_archer"], "spikes": ["B", "card_guard"], "twin": ["B", "card_catapult"], "reserve": ["B", "card_guard"], "hoof": ["B", "card_cavalry"],
	"third": ["E", "card_hero"], "prism": ["E", "el_arcane"], "shatter": ["E", "el_ice"], "wildfire": ["E", "el_fire"], "gale": ["E", "el_tornado"],
	"vanguard": ["C", "card_light"], "orders": ["C", "ic_war"], "ram": ["C", "ic_stand"], "martyr": ["C", "card_axe"], "bargain": ["C", "card_giant"], "wardrum": ["C", "card_drum"]}
const TRAITS := ["iron", "haste", "fury", "horde", "fog"] ## what makes an elite, shown before the road is chosen
const EVENTS := {"altar": ["blood_price", "leave"], "deserter": ["take_in", "leave"], "gambler": ["gamble", "leave"], "well": ["drink", "drill"],
	"smith": ["reforge", "melt", "leave"], "ambush": ["break_out", "detour"], "convoy": ["escort", "leave"], "beacon": ["light_up", "strip"]} ## the second line: PG-REQ-275
const LORDS := ["stone", "horn", "iron"] ## how the warlord at the end of the road fights (PG-REQ-276); told on the map from the first step
func lord() -> String: return "" if s.school == "C" else LORDS[_rng([s.seed, "lord"]).randi() % LORDS.size()]
const SPIED := 18 ## percent the next enemy is weaker once the beacon burns
var s: Dictionary
func _init(state: Dictionary) -> void: s = state
static func start(seed_: int, school: String, tier: int, lead: String, lv: Dictionary, daily := "") -> Expedition:
	var e := Expedition.new({"seed": seed_, "school": school, "tier": clampi(tier, 1, TIERS), "lead": lead, "lv": lv.duplicate(), "daily": daily, "row": -1, "col": 0, "path": [], "hp": HP, "top": HP, "relics": [SCHOOLS[school][1]], "drill": 0, "map": _map(seed_), "choice": [], "event": "", "fight": false, "end": "", "wins": 0, "kills": 0, "paid": 0}); return e
static func _rng(a: Array) -> RandomNumberGenerator: # whole numbers come back from the save as fractions, which would hash differently
	var r := RandomNumberGenerator.new(); r.seed = absi(hash(a.map(func(v: Variant) -> Variant: return int(v) if v is float else v))); return r
static func _map(seed_: int) -> Array: # rows of three places: {t: kind, to: columns that can be reached next, trait}
	var r := _rng([seed_, "map"]); var m: Array = []
	for y in ROWS:
		var row: Array = []
		for c in 3:
			var t := "fight"
			if y == ROWS - 1: t = "boss"
			elif y == 4: t = "chest"
			elif y == ROWS - 2: t = "rest"
			elif y > 0: var p := r.randf(); t = "fight" if p < 0.44 else ("elite" if p < 0.66 and y >= 2 else ("event" if p < 0.86 else ("rest" if y >= 3 else "event")))
			row.append({"t": t, "to": [], "trait": TRAITS[r.randi() % 5] if t == "elite" else ""})
		if y > 0 and y != 4 and y < ROWS - 2 and row.all(func(n: Dictionary) -> bool: return not n.t in ["fight", "elite"]): row[r.randi() % 3].t = "fight" # no row can be walked without a battle in reach
		m.append(row)
	for y in ROWS - 1: for c in 3:
		if y == ROWS - 2: m[y][c].to = [1]; continue
		var to := [c]; var k := c + (1 if r.randf() < 0.5 else -1)
		if k >= 0 and k < 3: to.append(k)
		m[y][c].to = to
	return m
func here() -> Dictionary: return s.map[int(s.row)][int(s.col)] if int(s.row) >= 0 else {}
func open() -> Array: # columns of the next row that can be chosen now
	if s.end != "" or busy() or int(s.row) >= ROWS - 1: return []
	return [0, 1, 2] if int(s.row) < 0 else here().to
func busy() -> bool: return s.fight or not s.choice.is_empty() or s.event != ""
func enter(c: int) -> bool:
	if not (float(c) in open().map(func(k: Variant) -> float: return float(k))): return false
	s.row = int(s.row) + 1; s.col = c; s.path.append(c)
	match here().t:
		"fight", "elite", "boss": s.fight = true
		"chest": _choose(3)
		"rest": s.event = "camp"
		"event": s.event = EVENTS.keys()[_rng([s.seed, s.row, "event"]).randi() % EVENTS.size()]
	return true
func pool() -> Array: return RELICS.keys().filter(func(k: String) -> bool: return s.school in RELICS[k][0] and not k in s.relics)
func _choose(n: int) -> void:
	var l := pool(); var r := _rng([s.seed, s.row, s.col, s.relics.size(), "relic"]); s.choice = []
	for i in mini(n, l.size()): s.choice.append(l.pop_at(r.randi() % l.size()))
func take(i: int) -> String:
	if i < 0 or i >= s.choice.size(): return ""
	var k: String = s.choice[i]; s.choice = []; _own(k); return k
func skip() -> void: if not s.choice.is_empty(): s.choice = []; heal(2) # nothing of use here: mend the gate instead
func _own(k: String) -> void:
	s.relics.append(k); if k == "grain": s.top = int(s.top) + 4; heal(4)
func heal(n: int) -> void: s.hp = mini(int(s.top), int(s.hp) + n)
func options() -> Array: return ["mend", "drill"] if s.event == "camp" else EVENTS.get(s.event, [])
func can(o: String) -> bool:
	if o in ["reforge", "melt"] and s.relics.size() < 2: return false
	return int(s.hp) > {"blood_price": 4, "gamble": 3, "take_in": 2, "detour": 2, "escort": 3}.get(o, 0)
func _lose_last() -> void: if s.relics.pop_back() == "grain": s.top = int(s.top) - 4; s.hp = mini(int(s.hp), int(s.top))
## Returns what came of it: a text key.
func answer(o: String) -> String:
	if not o in options() or not can(o): return ""
	s.event = ""
	match o:
		"mend": heal(5)
		"drink": heal(3)
		"drill": s.drill = int(s.drill) + 1
		"blood_price": s.hp = int(s.hp) - 4; _choose(3)
		"take_in": s.hp = int(s.hp) - 2; s.drill = int(s.drill) + 2
		"reforge": _lose_last(); _choose(3)
		"melt": _lose_last(); s.drill = int(s.drill) + 2
		"break_out": var n := here(); n.t = "elite"; n["trait"] = TRAITS[_rng([s.seed, s.row, "ambush"]).randi() % 5]; s.fight = true
		"detour": s.hp = int(s.hp) - 2
		"escort": s.hp = int(s.hp) - 3; s.top = int(s.top) + 5
		"light_up": s.spy = 1
		"strip": heal(3)
		"gamble":
			if _rng([s.seed, s.row, "dice"]).randf() < 0.5: _choose(3); return "gamble_won"
			s.hp = int(s.hp) - 3; return "gamble_lost"
	return "did_" + o
## What the battle is fought with. relics and drill are read by Battle, Siege and arm() below.
func loadout() -> Dictionary: return {"lead": s.lead, "lv": s.lv.duplicate(), "raid": false, "foe": 100 + 8 * int(s.row) + 24 * (int(s.tier) - 1) - SPIED * int(s.get("spy", 0)), "relics": s.relics.duplicate(), "drill": int(s.drill), "trait": here().get("trait", "")}
func settle(win: bool, gate: int, kills: int) -> void:
	s.fight = false; s.kills = int(s.kills) + kills
	if s.school != "C": s.hp = clampi(gate, 0, int(s.top)) if win else 0
	elif not win: s.worn = maxi(1, gate); s.hp = maxi(0, int(s.hp) - 5) # the breach stays open for the next attempt; a beaten assault costs men; the road is still open while any are left
	if int(s.hp) <= 0: s.end = "lost"; return
	if win: s.wins = int(s.wins) + 1; s.worn = 0; s.spy = 0
	if here().t == "boss":
		if win: s.end = "won"
		else: s.fight = true
	elif win: _choose(3)
	else: s.fight = true # the same place must be taken again
func give_up() -> void: s.end = "lost"; s.fight = false; s.choice = []; s.event = ""
func reward() -> int: return int(s.wins) * 25 + (int(s.tier) * 60 + 140 if s.end == "won" else 0) + (100 if s.daily != "" and s.end == "won" else 0)
func weather() -> String: return here().get("trait", "")

# ---------------------------------------------------------------- battles, made from the seed and the place on the map
func stage() -> Dictionary:
	var L := int(s.row) + 1; var r := _rng([s.seed, s.row, s.col, "stage"]); var boss: bool = here().t == "boss"; var horde: bool = here().trait == "horde"; var scene := "ruin" if L > 7 and boss else "fort" if L > 7 else "bridge" if L > 5 else ("pine" if L > 2 else "forest")
	if s.school == "C": return _assault(L, r, boss, horde, scene)
	var hero: bool = s.school == "E"; var n := 7 + L / 2 + (2 if boss else 0); var W: Array = []; var t := 0.0; var deal: Array = (["hero", "EL", "EL", "tornado", "hero", "EL", "EL", "EL", "tornado"] if hero else ["guard", "archer", "catapult", "archer", "guard", "cavalry", "guard", "archer", "catapult", "cavalry"]); var els := ["ice", "thunder", "fire", "arcane"]; var main: String = els[r.randi() % 4]
	for i in n:
		var left := (2.0 + 0.62 * L) * (0.75 + 0.55 * i / float(n)) * (0.9 if hero else 1.19) * (1.3 if horde else 1.0); var foes: Array = []; var cols := [1.5, 3.0, 4.5]; if r.randf() < 0.5: cols = [2.0, 4.0]
		while left > 0.6 and not cols.is_empty():
			var c: float = cols.pop_at(r.randi() % cols.size()); var p := r.randf()
			if left >= 7.0 and L >= 5 and p < 0.35: foes.append(["general", c, 1, 1]); left -= 7.0
			elif left >= 4.0 and L >= 2 and p < 0.55: foes.append(["giant", c, 1, 1]); left -= 4.0
			elif left >= 2.2 and L >= 2 and p < 0.75: var d := clampi(int(left / 2.2), 1, 2); foes.append(["axe", c, 3, d]); left -= 2.2 * d
			else: var d := clampi(roundi(left), 1, 3); foes.append(["light", c, 3, d]); left -= d
		if i == 0: for f: Array in foes: f.append(-5.0)
		var card: String = deal[i % deal.size()]; if card == "EL": card = main if r.randf() < 0.6 else els[r.randi() % 4]
		W.append({"t": snappedf(t, 0.1), "foes": foes, "card": card}); t += r.randf_range(5.6, 7.6)
	var st := {"mode": "A" if hero else "B", "scene": scene, "gate": int(s.hp), "seed": absi(hash([int(s.seed), int(s.row), int(s.col)])) % 100000, "due": 10 if not hero else 14, "start": [["hero", "R2"], ["hero", "R4"]] if hero else [["archer", "R2"], ["archer", "R4"], ["guard", "F3"]], "hand": [main, main] if hero else ["guard", "archer"], "cards": (["hero"] + els + ["tornado"]) if hero else ["archer", "guard", "catapult", "cavalry"], "waves": W, "grit": 1.5 if hero else 1.3}
	var places := ["F1", "F2", "F3", "F4", "F5", "R1", "R2", "R3", "R4", "R5"]; var ground := {}; var rg := _rng([s.seed, s.row, s.col, "ground"])
	for z: String in ["hill", "well", "rubble"] + (["hill"] if L > 5 else []): ground[places.pop_at(rg.randi() % places.size())] = z
	st.ground = ground
	if boss: st.boss = {"col": 3, "hp": 2.6, "t": t - 6.0, "style": lord()}
	return st
func _assault(L: int, r: RandomNumberGenerator, boss: bool, horde: bool, scene: String) -> Dictionary:
	var cells := ["R1", "R2", "R3", "R4", "R5", "F1", "F2", "F3", "F4", "F5"]; var start_: Array = []; var W: Array = []; var free := cells.duplicate(); var n := mini(8, 2 + L / 2 + ((2 if L > 3 else 1) if horde else 0) + (1 if boss else 0)); var put := func(late: bool) -> Array:
		var c: String = free.pop_at(r.randi() % free.size()) if not free.is_empty() else cells[r.randi() % 10]; var p := r.randf()
		if c[0] == "F": return ["guard", c] if late or r.randf() < 0.7 else ["guard", c, 2]
		if p < 0.16 and L >= 3: return ["catapult", c]
		if p < 0.42 and L >= 2: return ["hero", c, ["ice", "thunder", "fire", "arcane"][r.randi() % 4], 1 + int(L >= 7)]
		return ["archer", c] if late or L < 4 or p < 0.7 else ["archer", c, 2]
	for i in n: start_.append(put.call(false))
	for i in (3 + L / 3 if L > 4 or here()["trait"] == "" else 2): W.append({"t": 18.0 + i * 17.0, "units": [put.call(true)]}); if L >= 4 and i % 2 == 1: W.append({"t": 26.0 + i * 17.0, "ride": 0})
	W.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t); var deck := ["light", "axe", "rocks", "giant", "light", "drum", "axe", "general"] if L >= 4 else ["light", "axe", "giant", "light", "rocks", "drum"]
	var st := {"mode": "C", "scene": scene, "gate": int(s.get("worn", 0)) if int(s.get("worn", 0)) > 0 else (9 + L + 2 * (int(s.tier) - 1) if L < 5 else 15 + L + 5 * (int(s.tier) - 1) + (11 if int(s.tier) > 2 else 0)), "seed": absi(hash([int(s.seed), int(s.row), int(s.col), int(s.hp)])) % 100000, "time": 120, "think": 6, "start": start_, "hand": [], "deck": deck, "cards": ["light", "axe", "giant", "rocks", "drum"] + (["general"] if L >= 4 else []), "waves": W}
	if boss: st.boss = {"col": 0, "hp": 0, "t": 14}
	return st

# ---------------------------------------------------------------- relics and traits that live in the tables; the rest are in Battle._relics
static func arm(c: Dictionary, l: Dictionary, attack: bool) -> void:
	var R: Array = l.get("relics", []); var mine: Array = Campaign.MARCH if attack else Campaign.DEFEND; var theirs: Array = Campaign.DEFEND if attack else Campaign.MARCH; var up := pow(1.09, int(l.get("drill", 0)))
	for k: String in mine:
		var P: Dictionary = c.kinds[k]; P.hp = roundf(P.hp * up * (1.22 if "plate" in R else 1.0)); var hit := up * (1.18 if "banner" in R else 1.0); P.dmg *= hit; if P.has("dmg9"): P.dmg9 *= hit
		if "swift" in R: P.period *= 0.86; P.speed *= 1.12
	if "raiders" in R: c.sally.time *= 1.6; c.sally.rest *= 0.5; c.sally.force *= 1.25
	if "caravan" in R: c.spoil.first *= 0.6; c.spoil.every *= 0.5
	if "repeater" in R: c.kinds.archer.period *= 0.72
	if "twin" in R: c.kinds.catapult.period *= 0.62; c.kinds.catapult.splash *= 1.25
	if "hoof" in R: c.kinds.lancer.dmg *= 1.5
	if "ram" in R: for k: String in Campaign.MARCH: c.kinds[k].gate = int(c.kinds[k].gate) + 1
	for k: String in theirs:
		var P: Dictionary = c.kinds[k]; if "frost" in R: P.speed *= 0.86
		match l.get("trait", ""):
			"iron": P.hp = roundf(P.hp * 1.28)
			"haste": if attack: P.period *= 0.82 
			"fury":
				P.dmg *= 1.35; if P.has("dmg9"): P.dmg9 *= 1.35
	if l.get("trait", "") == "haste" and not attack: for k: String in theirs: c.kinds[k].speed *= 1.2
	if l.get("trait", "") == "fog": # defenders see less far; an army feels its way forward
		if attack: for k: String in mine: c.kinds[k].speed *= 0.85
		else: for k: String in ["archer", "hero"]: c.kinds[k].range *= 0.8
