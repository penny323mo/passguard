class_name HardStage
## A held city can be fought for again under one harder rule (PG-REQ-273). The rule belongs to the city and is never chosen. Such a battle is a stage of its own, made from the city's: its id ends in "x".
const RULES := {
	"A01": "thin", "A02": "haste", "A03": "empty", "A04": "giants", "A05": "grim", "A06": "thin",
	"B01": "giants", "B02": "empty", "B03": "grim", "B04": "haste", "B05": "thin", "B06": "giants",
	"C01": "wall", "C02": "short", "C03": "sharp", "C04": "wall", "C05": "short", "C06": "vets"}
const FOE := 15 ## percent more strength for the enemy
static func is_hard(id: String) -> bool: return id.ends_with("x")
static func city(id: String) -> String: return id.trim_suffix("x")
static func add(stages: Dictionary) -> void: for id: String in RULES: if stages.has(id): stages[id + "x"] = make(stages[id], RULES[id])
static func make(st: Dictionary, rule: String) -> Dictionary:
	var s := st.duplicate(true); s.rule = rule; s.seed = int(st.seed) + 7
	match rule:
		"thin": s.gate = 2
		"grim": s.grit = float(s.get("grit", 1.0)) * 1.35
		"empty": s.start = [s.start[0]]; s.hand = []
		"haste":
			s.due = float(s.due) * 0.85
			for w: Dictionary in s.waves: w.t = snappedf(float(w.t) * 0.85, 0.1)
		"giants": for i in s.waves.size(): if i % 3 == 2: s.waves[i].foes.append(["giant", 1.0 + (i * 2) % 5, 1, 1, 0.6])
		"wall": s.gate = roundi(float(s.gate) * 1.35)
		"short": s.time = roundi(float(s.time) * 0.8)
		"sharp": s.think = 3
		"vets":
			for u: Array in s.start:
				if not u[0] in ["archer", "guard"]: continue
				if u.size() > 2: u[2] = 2
				else: u.append(2)
	return s
static func loadout(w: Campaign, id: String) -> Dictionary:
	var l := w.loadout(city(id)); if is_hard(id): l.raid = false; l.foe = int(l.foe) + FOE
	return l
static func done(b: Dictionary, id: String) -> bool: return b.get("hard", {}).has(city(id))
static func pay(w: Campaign, b: Dictionary, id: String) -> int: return roundi((80 + 25 * Campaign.depth(id)) * (1.5 if not done(b, id) else 0.4))
static func settle(w: Campaign, b: Dictionary, id: String, win: bool, stars: int) -> Dictionary:
	var g := pay(w, b, id) if win else 20; var fresh := win and not done(b, id)
	if win:
		if not b.get("hard") is Dictionary: b.hard = {}
		b.hard[city(id)] = maxi(stars, int(b.hard.get(city(id), 0)))
	w.s.gold = int(w.s.gold) + g; return {"gold": g, "taken": false, "lost": false, "raid": "", "lead": "", "fell": "", "hard": fresh}
