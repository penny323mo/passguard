class_name Reign extends RefCounted
## A reign (PG-REQ-195): six wars of the strategy mode one after another, or eight in the greater one. Each one won gives a choice of three gifts that last to the end; each one lost costs a flag; without flags the reign is over.
## Plain data in, plain data out: the state is a dictionary kept in the save.
static func begin(R: Dictionary, seed_: int, creed := "", great := false) -> Dictionary:
	return {"creed": creed, "seed": seed_, "step": 0, "flags": int(R.reign.flags), "gifts": [], "offer": [], "end": "", "time": 0.0, "great": great}
static func can_great(b: Dictionary) -> bool: return int(b.get("reigns", 0)) > 0 and Wars.won(b, "M5") ## whoever has won a reign and seen the open lands is given the longer road (PG-REQ-282)
static func plan(R: Dictionary, S: Dictionary) -> Dictionary: return R.empire if S.get("great", false) else R.reign ## the road, what the others are given and what it pays
static func war(R: Dictionary, S: Dictionary) -> Array: var l: Array = plan(R, S).road; return l[mini(int(S.step), l.size() - 1)] ## [foe, land, level], and in the greater reign also the aim and the weather
static func _pick(R: Dictionary, seed_: int, many: int, not_: Array) -> Array:
	var l: Array = R.reign.gifts.keys().filter(func(k: String) -> bool: return not k in not_); var g := RandomNumberGenerator.new(); g.seed = seed_; var o := []
	while o.size() < many and not l.is_empty(): o.append(l.pop_at(g.randi() % l.size()))
	return o
static func theirs(R: Dictionary, S: Dictionary) -> Array: return _pick(R, int(S.seed) * 7 + 3, int(plan(R, S).theirs[mini(int(S.step), plan(R, S).theirs.size() - 1)]), []) ## the other side is known before the war, and only adds to what it had
static func rival(R: Dictionary, S: Dictionary) -> String: return Realm.foe_creed(R, war(R, S)[0], int(S.seed) + int(S.step)) if S.get("creed", "") != "" else "" ## the creed of the next foe; none in a reign begun before there were creeds
static func over(R: Dictionary, S: Dictionary, won: bool, secs: float) -> int: ## the war is decided: what it pays
	if S.end != "": return 0
	S.time = float(S.time) + secs
	if not won:
		S.flags = int(S.flags) - 1; if int(S.flags) <= 0: S.end = "lost"
		return 0
	var pay := int(plan(R, S).pay[int(S.step)]); S.step = int(S.step) + 1
	if int(S.step) >= plan(R, S).road.size(): S.end = "won"; return pay + int(plan(R, S).crown)
	S.offer = _pick(R, int(S.seed) * 31 + int(S.step), 3, S.gifts); return pay
static func take(S: Dictionary, i: int) -> void: if i >= 0 and i < S.offer.size(): S.gifts.append(S.offer[i]); S.offer = []
static func raise(conf: Dictionary, S: Dictionary, seed_: int) -> Realm: ## the next war, both sides with what they have been given
	var w: Array = war(conf, S); var r := Realm.new(conf, seed_, w[0], w[1], int(w[2])); r.reign = int(S.step); r.follow(0, S.get("creed", "")); r.follow(1, rival(conf, S)); r.grant(0, S.gifts); r.grant(1, theirs(conf, S))
	if w.size() > 4: r.rained(String(w[4]))
	if w.size() > 3:
		r.goal = (w[3] as Dictionary).duplicate(); if r.goal.has("posts"): r.station(1 if r.goal.type == "raze" else 0, r.goal.posts, r.goal.get("men", []))
		if r.goal.type == "carts": r.cart_t = 60.0; r.cart_gap = 60.0
		r.events.clear(); r.notes.clear()
	return r
