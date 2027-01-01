class_name Wars
## The wars of the strategy mode (PG-REQ-243): eight lands, five wars in each, one after another. Every war has its own field, foe, weather and aim, written in realm.json; nothing is put together by the player.
## Reads and writes the save: wars = {id: shields won, a bit for each}. No nodes.
const LANDS: Array[String] = ["glen", "bank", "gate", "mesa", "crag", "rift", "marsh", "steppe"]
static func land_of(id: String) -> String: return {"V": "glen", "F": "bank", "S": "gate", "M": "mesa", "K": "crag", "R": "rift", "L": "marsh", "G": "steppe"}[id[0]]
static func aim(g: Dictionary) -> String: ## what a war is won by, in words
	match String(g.type):
		"hold": return Tx.t("w_goal_hold", int(g.secs))
		"carts", "race", "scorch", "plunder", "raid", "crown": return Tx.t("w_goal_" + String(g.type), int(g.n))
		"boats": return Tx.t("w_goal_boats", [int(g.n), int(g["let"])])
		"raze": return Tx.t("w_goal_raze", (g.posts as Array).size())
		"guard": return Tx.t("w_goal_guard", Tx.clock(int(g.secs)))
		"last": return Tx.t("w_goal_last", Tx.clock(int(g.secs)))
	return Tx.t("w_goal_" + String(g.type))
static func all(R: Dictionary) -> Array: ## every war in its order
	var o := []; for l: String in LANDS: o.append_array(R.wars.land[l])
	return o
static func war(R: Dictionary, id: String) -> Dictionary:
	for w: Dictionary in all(R): if w.id == id: return w
	return {}
static func won(b: Dictionary, id: String) -> bool: return id == "" or b.get("wars", {}).has(id)
static func stars(b: Dictionary, id: String) -> int: var v := int(b.get("wars", {}).get(id, 0)); return (v & 1) + (v >> 1 & 1) + (v >> 2 & 1)
static func open(R: Dictionary, b: Dictionary, id: String) -> bool: ## the first is open; each one won opens the next
	var before := ""
	for w: Dictionary in all(R):
		if w.id == id: return won(b, before)
		before = w.id
	return false
static func next(R: Dictionary, id: String) -> String: ## the war after this one, "" after the last
	var l := all(R).map(func(w: Dictionary) -> String: return w.id); var i := l.find(id); return l[i + 1] if i >= 0 and i + 1 < l.size() else ""
static func front(R: Dictionary, b: Dictionary) -> String: ## the first war not yet won, "" when all are
	for w: Dictionary in all(R): if not won(b, w.id): return w.id
	return ""
static func creed_open(R: Dictionary, b: Dictionary, k: String) -> bool: return won(b, String(R.wars.creeds[k]))
static func reign_open(b: Dictionary) -> bool: return won(b, "V5") or b.has("reign") or int(b.get("reigns", 0)) > 0 ## whoever had begun one keeps it
static func steeled(b: Dictionary, id: String) -> int: return int(b.get("steel", {}).get(id, 0))
static func _temper(r: Realm, L: Dictionary) -> void: ## the harder rule, one for each land
	r.steel = true; r.meagre = float(L.get("yield", 1.0)); r.brain.level = 1
	if L.has("forge"): r.side[1].forge = (L.forge as Array).duplicate()
	var S: Dictionary = r.side[0]; S.full = roundf(S.full * float(L.get("keep", 1.0))); S.hp = S.full
	for k: String in L.get("troops", []): r.muster(1, Realm.kind_id(k))
	for m: String in L.get("arts", []): r.side[1].arts[m] = float(r.R.arts.first)
static func raise(R: Dictionary, id: String, creed: String, seed_: int, steel := false) -> Realm:
	var w := war(R, id); var r := Realm.new(R, seed_, w.foe, land_of(id), int(w.level)); r.war = id; r.rained(w.sky); r.goal = (w.goal as Dictionary).duplicate()
	r.follow(0, creed); r.follow(1, w.creed); r.grant(1, (w.get("gifts", []) as Array) + (R.wars.steel.land[land_of(id)].get("gifts", []) if steel else []))
	var S: Dictionary = r.side[1]; S.full = roundf(S.full * float(w.get("foe_hp", 1.0))); S.hp = S.full
	var l: Array = w.get("stock", [0, 0, 0]); for i in 3: S.stock[i] += float(l[i])
	for k: String in w.get("troops", []): r.muster(1, Realm.kind_id(k))
	for k: String in w.get("our_troops", []): r.muster(0, Realm.kind_id(k))
	if w.has("carts"): r.cart_t = float(w.carts[0]); r.cart_gap = float(w.carts[1])
	if r.goal.has("posts"): r.station(1 if r.goal.type == "raze" else 0, r.goal.posts, r.goal.get("men", []))
	for m: String in w.get("our_arts", []): r.side[0].arts[m] = float(R.arts.first)
	if steel: _temper(r, R.wars.steel.land[land_of(id)])
	r.lay_wait(true); r.brain.next = float(w.get("late", 1.0)); r.brain.meek = float(w.get("meek", 0.0)); r.brain.few = int(w.get("few", 99)); r.events.clear(); r.notes.clear(); return r
## The three shields: the war is won; quickly (or, where one has to last, with many foes down); with the keep hardly touched.
static func shields(r: Realm) -> int:
	if r.out != Realm.Out.WIN: return 0
	var w := war(r.R, r.war); var second: bool = r.kills >= int(w.par) if w.goal.type in ["last", "guard"] else r.clock() <= float(w.par)
	return 1 + 2 * int(second) + 4 * int(r.side[0].hp >= r.side[0].full * float(r.R.wars.par_keep))
static func settle(b: Dictionary, r: Realm) -> Dictionary: ## the war is over: {gold, fresh, stars (now), had (before)}
	var w := war(r.R, r.war); var s := shields(r); var had := int(b.get("wars", {}).get(r.war, 0)); var fresh := s > 0 and had == 0
	if s == 0: return {"gold": int(r.R.prize.lost) if r.clock() >= 180.0 else 0, "fresh": false, "shields": 0}
	if r.steel: # kept apart from the campaign
		if not b.get("steel") is Dictionary: b.steel = {}
		var was := int(b.steel.get(r.war, 0)); b.steel[r.war] = was | s; return {"gold": int(float(w.pay) * float(r.R.wars.steel.pay if was == 0 else r.R.wars.steel.again)), "fresh": false, "shields": s}
	if not b.get("wars") is Dictionary: b.wars = {}
	b.wars[r.war] = had | s; var more := 0; for i in 3: more += int((s & ~had) >> i & 1)
	return {"gold": int(float(w.pay) * (1.0 if fresh else float(r.R.wars.again))) + more * int(r.R.wars.star), "fresh": fresh, "shields": s}
