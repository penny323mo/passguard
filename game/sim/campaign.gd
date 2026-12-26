class_name Campaign extends RefCounted
## The war between battles: which cities are held, what they pay, what the army has learned. Plain data in the save; no nodes, no clock.
## city: [x, y on the map 0-1, cities that open it, all of them needed]
const MAP := {
	"A01": [0.50, 0.94, [], false], "C01": [0.27, 0.84, ["A01"], false], "B01": [0.73, 0.84, ["A01"], false],
	"A02": [0.14, 0.72, ["C01"], false], "C02": [0.50, 0.73, ["C01", "B01"], false], "B02": [0.86, 0.72, ["B01"], false],
	"A03": [0.17, 0.59, ["A02"], false], "C03": [0.50, 0.60, ["C02"], false], "B03": [0.83, 0.59, ["B02"], false],
	"A04": [0.31, 0.48, ["A03", "C03"], false], "B04": [0.69, 0.48, ["C03", "B03"], false],
	"A05": [0.15, 0.36, ["A04"], false], "C04": [0.50, 0.37, ["A04", "B04"], false], "B05": [0.85, 0.36, ["B04"], false],
	"A06": [0.22, 0.23, ["A05"], false], "C05": [0.50, 0.25, ["C04"], false], "B06": [0.78, 0.23, ["B05"], false],
	"C06": [0.50, 0.09, ["C05"], false]}
const TROOPS := ["archer", "hero", "guard", "catapult", "lancer", "light", "axe", "giant", "general"]
const PRICE := [90, 150, 230, 330]; const TOP := 5; const GAIN := 0.12
const LEADS := {"huo": 0, "su": 3, "yue": 7} ## cities to hold before each commander joins
var s: Dictionary
func _init(state: Dictionary) -> void:
	s = state
	for k: Array in [["gold", 0], ["held", {}], ["lv", {}], ["lead", "huo"], ["raid", ""], ["raid_left", 0], ["wins", 0], ["skip", []], ["bring", {}]]: if not s.has(k[0]): s[k[0]] = k[1]
## Cities already won in the old stage list are held from the start.
static func from_best(best: Dictionary) -> Dictionary:
	var h := {}
	for id: String in MAP: if int(best.get(id, 0)) > 0: h[id] = 1
	return {"held": h, "gold": 60 * h.size()}
func held(id: String) -> bool: return s.held.has(id)
func open(id: String) -> bool: return held(id) or MAP[id][2].is_empty() or MAP[id][2].any(held)
func level(k: String) -> int: return int(s.lv.get(k, 1))
func price(k: String) -> int: return PRICE[level(k) - 1] if level(k) < TOP else 0
func train(k: String) -> bool:
	if level(k) >= TOP or int(s.gold) < price(k): return false
	s.gold = int(s.gold) - price(k); s.lv[k] = level(k) + 1; return true
func has_lead(l: String) -> bool: return s.held.size() >= int(LEADS[l])
func choose(l: String) -> bool:
	if not has_lead(l): return false
	s.lead = l; return true
const STAND_NEEDS := 3 ## cities to hold before the last stand opens
func stand(waves: int) -> int: var g := 12 * waves; s.gold = int(s.gold) + g; return g
static func depth(id: String) -> int: return int(id.substr(1))
func pay(id: String, stars: int) -> int:
	var full := 80 + 25 * depth(id) + 35 * stars; return full if not held(id) or s.raid == id else roundi(full * 0.35)
## What a battle for this city is fought with. The enemy is stronger the deeper the war goes; foe is in percent.
func loadout(id: String) -> Dictionary:
	if id[0] == "E": return {"lead": s.lead, "lv": s.lv.duplicate(), "raid": false, "foe": 100}
	var l := {"lead": s.lead, "lv": s.lv.duplicate(), "raid": s.raid == id, "foe": 100 + 8 * (depth(id) - 1)}
	if id[0] == "C": l.skip = s.skip.duplicate()
	elif s.bring.has(id[0]): l.bring = s.bring[id[0]]
	return l
## Attack: which kinds of card stay at home. At least three kinds march.
func leave(card: String, deck: Array) -> bool:
	if card in s.skip: s.skip.erase(card); return true
	var kinds := {}; for c: String in deck: if not c in s.skip: kinds[c] = true
	if kinds.size() <= 3: return false
	s.skip.append(card); return true
## Books the result. Returns what changed, for the result screen.
func settle(id: String, win: bool, stars: int) -> Dictionary:
	var r := {"gold": 0, "taken": false, "lost": false, "raid": "", "lead": "", "fell": ""}; var n: int = s.held.size()
	if win:
		r.gold = pay(id, stars); r.taken = not held(id); s.wins = int(s.wins) + 1; s.held[id] = maxi(stars, int(s.held.get(id, 0)))
		if s.raid == id: s.raid = ""
	else:
		r.gold = 20
		if s.raid == id: s.held.erase(id); s.raid = ""; r.lost = true
	s.gold = int(s.gold) + int(r.gold)
	if s.raid != "" and s.raid != id: # a city under attack does not wait for ever
		s.raid_left = int(s.raid_left) - 1
		if s.raid_left <= 0: s.held.erase(s.raid); r.fell = s.raid; s.raid = ""
	for l: String in LEADS: if LEADS[l] > n and LEADS[l] <= s.held.size(): r.lead = l
	if r.taken and s.raid == "" and r.fell == "" and s.held.size() % 3 == 0: # the enemy strikes back at a city the player defends
		var c: Array = s.held.keys().filter(func(k: String) -> bool: return k[0] != "C" and k != id and MAP.has(k)); c.sort()
		if not c.is_empty(): s.raid = c[(int(s.wins) * 7) % c.size()]; s.raid_left = 3; r.raid = s.raid
	return r
## The balance table with the army's training in it. Both sides use the same kinds, so training only counts on the player's side of this battle.
const DEFEND := ["archer", "guard", "lancer", "hero", "catapult"]; const MARCH := ["light", "axe", "giant", "general"]
static func trained(conf: Dictionary, l: Dictionary, attack: bool) -> Dictionary:
	var c := conf.duplicate(true); var foe := float(l.get("foe", 100)) / 100.0 * (1.25 if l.get("raid", false) else 1.0); var lead: String = l.get("lead", "")
	for k: String in (MARCH if attack else DEFEND):
		var f := 1.0 + GAIN * (int(l.get("lv", {}).get(k, 1)) - 1); var P: Dictionary = c.kinds[k]; var hit := f * (1.08 if lead == "su" else 1.0)
		P.hp = roundf(P.hp * f * (1.10 if lead == "huo" else 1.0)); P.dmg = P.dmg * hit; if P.has("dmg9"): P.dmg9 = P.dmg9 * hit
		if lead == "yue": P.period = P.period * 0.93
	for k: String in (DEFEND if attack else MARCH): c.kinds[k].hp = roundf(c.kinds[k].hp * foe)
	if l.has("relics"): Expedition.arm(c, l, attack)
	return c
