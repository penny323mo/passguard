class_name Merits
## Merits, daily orders and rank (PG-REQ-242): what there is to strive for across every mode. Reads the save, pays gold once. No nodes; the day is given from outside.
## group -> [id, what is counted, how many, gold]
const LIST := {
	"march": [["mrow4", "mrows", 4, 100], ["mrow8", "mrows", 8, 250], ["mwin1", "mwins", 1, 400], ["mwin5", "mwins", 5, 900], ["mlord3", "mlords", 3, 600], ["mlord6", "mlords", 6, 1200], ["mstop20", "march_won", 20, 250], ["mstop80", "march_won", 80, 800]],
	"camp": [["free1", "frees", 1, 150], ["free6", "frees", 6, 500], ["free16", "frees", 16, 1200], ["saga1", "sagas", 1, 150], ["saga6", "sagas", 6, 700], ["feat6", "sfeats", 6, 300], ["feat18", "sfeats", 18, 1000], ["unite1", "unites", 1, 1000]],
	"war": [["city1", "cities", 1, 60], ["city6", "cities", 6, 150], ["city12", "cities", 12, 300], ["city18", "cities", 18, 700], ["stars30", "stars", 30, 300], ["stars54", "stars", 54, 800], ["hard6", "hard", 6, 400], ["hard18", "hard", 18, 1200]],
	"arms": [["kills500", "kills", 500, 80], ["kills3000", "kills", 3000, 200], ["kills10000", "kills", 10000, 500], ["train3", "drill", 3, 80], ["train_top", "top", 1, 300], ["stand10", "stand", 10, 150], ["stand20", "stand", 20, 350]],
	"run": [["run1", "runs", 1, 200], ["run5", "runs", 5, 500], ["tier3", "tier", 3, 300], ["orders10", "orders", 10, 200], ["orders30", "orders", 30, 500]],
	"realm": [["realm1", "realms", 1, 100], ["war5", "wars", 5, 250], ["war15", "wars", 15, 800], ["war20", "wars", 20, 1000], ["war25", "wars", 25, 1200], ["war30", "wars", 30, 1500], ["war35", "wars", 35, 1800], ["creed3", "creeds", 3, 250], ["creed6", "creeds", 6, 600], ["reign1", "reigns", 1, 600], ["burn40", "burnt", 40, 400], ["elite10", "elites", 10, 500], ["steel7", "steels", 7, 600], ["steel35", "steels", 35, 2000]],
	"tale": [["tale4", "tales", 4, 150], ["tale12", "tales", 12, 400], ["tale20", "tales", 20, 900], ["tale24", "tales", 24, 1200], ["tale28", "tales", 28, 1400], ["tstars40", "tstars", 40, 500], ["trial5", "trials", 5, 300], ["trial20", "trials", 20, 1200], ["trek1", "treks", 1, 700], ["joint50", "joints", 50, 500]]}
const RANKS := [0, 2, 5, 9, 14, 19, 24] ## merits needed for each rank
## The orders of a day are three of these: [what is counted, how many]
const ORDERS := [["kills", 200], ["guard_won", 1], ["siege_won", 1], ["won", 3], ["run_won", 2], ["realms", 1], ["creed_won", 1], ["tale_won", 1], ["march_won", 2], ["camp_won", 1]]
const PAY := 60

static func tally(b: Dictionary) -> Dictionary:
	if not b.get("tally") is Dictionary: b.tally = {}
	return b.tally
static func add(b: Dictionary, k: String, v := 1) -> void: var t := tally(b); t[k] = int(t.get(k, 0)) + v
static func battle(b: Dictionary, mode: String, won: bool, kills: int, run := false) -> void:
	add(b, "kills", kills); if not won: return
	add(b, "won"); add(b, "siege_won" if mode == "C" else "guard_won"); if run: add(b, "run_won")
static func field(b: Dictionary, k: String, won: bool, kills: int) -> void: ## the open lands: k is march or camp (PG-REQ-414)
	add(b, "kills", kills); if won: add(b, "won"); add(b, k + "_won")
static func tale(b: Dictionary, won: bool, kills: int, joints := 0) -> void: add(b, "kills", kills); add(b, "joints", joints); if won: add(b, "won"); add(b, "tale_won")
static func realm(b: Dictionary, won: bool, kills: int, creed: String) -> void:
	add(b, "kills", kills); if not won: return
	add(b, "won"); add(b, "realms"); if creed == "": return
	add(b, "creed_won"); var t := tally(b); var l: Array = t.get("creeds", []); if not creed in l: l.append(creed)
	t.creeds = l

static func _sum(l: Array, less: int) -> int:
	var s := 0
	for v: Variant in l: s += int(v) - less
	return s
static func count(b: Dictionary, k: String) -> int:
	var c: Dictionary = b.get("campaign", {}); var h: Dictionary = c.get("held", {}); var R: Dictionary = b.get("runs", {}); var W: Dictionary = b.get("realm_won", {}); var t: Dictionary = b.get("tally", {})
	match k:
		"cities": return h.size()
		"stars": return _sum(h.values(), 0)
		"drill": return _sum(c.get("lv", {}).values(), 1)
		"top": return int(c.get("lv", {}).values().any(func(v: Variant) -> bool: return int(v) >= Campaign.TOP))
		"stand": return int(b.get("progress", {}).get("best", {}).get("E01", 0))
		"runs": return int(R.get("won", 0))
		"tier": return int(R.get("tier", 1))
		"mrows": return int(b.get("march_best", {}).get("rows", 0))
		"mwins": return int(b.get("march_best", {}).get("wins", 0))
		"mlords": return b.get("march_best", {}).get("by", {}).size()
		"frees": return (b.get("free_won", {}) as Dictionary).keys().filter(func(q: String) -> bool: return q != "n").size()
		"sagas": return b.get("saga", {}).size()
		"sfeats": return _sum((b.get("saga", {}) as Dictionary).values().map(func(v: Dictionary) -> int: return v.get("feats", []).size()), 0)
		"unites": return int(b.has("grand_won"))
		"reigns": return int(b.get("reigns", 0))
		"treks": return int(b.get("treks", 0))
		"realms": return maxi(int(t.get("realms", 0)), W.size()) # wars won before they were counted
		"wars": return b.get("wars", {}).size()
		"hard": return b.get("hard", {}).size()
		"tales": return b.get("tales", {}).size()
		"tstars": return (b.get("tales", {}) as Dictionary).keys().reduce(func(q: int, id: String) -> int: return q + Tale.stars(b, id), 0)
		"steels": return b.get("steel", {}).size()
		"trials": return b.get("trials", {}).size()
		"creeds": return (t.get("creeds", []) as Array).size()
	return int(t.get(k, 0))

static func got(b: Dictionary, id: String) -> bool: return b.get("merits", {}).has(id)
static func claim(b: Dictionary, id: String) -> int: ## the gold it pays, or 0 when it is not earned or was already taken
	if got(b, id): return 0
	for g: String in LIST:
		for m: Array in LIST[g]:
			if m[0] != id or count(b, m[1]) < int(m[2]): continue
			if not b.get("merits") is Dictionary: b.merits = {}
			b.merits[id] = 1; return int(m[3])
	return 0
static func rank(b: Dictionary) -> int:
	var h: int = b.get("merits", {}).size(); var r := 0
	for i in RANKS.size():
		if h >= int(RANKS[i]): r = i
	return r

## A new day brings three new orders, counted from that moment. An old day that comes back after the clock was set back brings nothing new.
static func day(b: Dictionary, today: String) -> Dictionary:
	var o: Dictionary = b.get("orders", {}) if b.get("orders") is Dictionary else {}
	if o.has("day") and String(o.day) >= today: return o
	var g := RandomNumberGenerator.new(); g.seed = absi(hash(today)); var l := range(ORDERS.size()); var pick := []
	while pick.size() < 3: pick.append(l.pop_at(g.randi() % l.size()))
	var base := {}; for i: int in pick: base[ORDERS[i][0]] = int(tally(b).get(ORDERS[i][0], 0))
	b.orders = {"day": today, "pick": pick, "base": base, "got": []}; return b.orders
static func done(b: Dictionary, i: int) -> int: var o: Array = ORDERS[int(b.orders.pick[i])]; return mini(int(o[1]), int(tally(b).get(o[0], 0)) - int(b.orders.base.get(o[0], 0)))
static func ended(b: Dictionary, i: int) -> bool: return b.orders.got.any(func(v: Variant) -> bool: return int(v) == i)
static func obey(b: Dictionary, i: int) -> int:
	if ended(b, i) or done(b, i) < int(ORDERS[int(b.orders.pick[i])][1]): return 0
	b.orders.got.append(i); add(b, "orders"); return PAY
static func waiting(b: Dictionary) -> int: ## how many rewards lie ready
	var c := 0
	for g: String in LIST:
		for m: Array in LIST[g]: c += int(not got(b, m[0]) and count(b, m[1]) >= int(m[2]))
	if b.get("orders") is Dictionary:
		for i in 3: c += int(not ended(b, i) and done(b, i) >= int(ORDERS[int(b.orders.pick[i])][1]))
	return c
## Which of the three strengths of foe a house has beaten in a free camp, whatever the number of sides (PG-REQ-430).
static func beaten(won: Dictionary, house: String) -> Array:
	return range(3).map(func(l: int) -> bool: return won.keys().any(func(k: String) -> bool: return k == "%s_%d" % [house, l] or k.begins_with("%s_%d_" % [house, l])))
## What a victory adds to what was known: "first", "faster" with the old time, or nothing.
static func news(won: Dictionary, k: String, t: float) -> Array: return ["first", 0.0] if not won.has(k) else ["faster", float(won[k])] if t < float(won[k]) else []
