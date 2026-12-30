class_name Trek extends RefCounted
## The road of beacons (PG-REQ-284): six battles of the hero story one after another, each with a commander, a field and an aim of its own. One of three boons after every victory lasts to the end; a defeat costs a flag; without flags it is over.
## Plain data in, plain data out: the state is a dictionary kept in the save.
static func can(b: Dictionary) -> bool: return Tale.won(b, "Y4") ## all three commanders are known
static func begin(T: Dictionary, seed_: int) -> Dictionary: return {"seed": seed_, "step": 0, "flags": int(T.trek.flags), "gifts": [], "offer": [], "end": "", "time": 0.0}
static func war(T: Dictionary, S: Dictionary) -> Dictionary: var l: Array = T.trek.road; return l[mini(int(S.step), l.size() - 1)]
static func on_road(T: Dictionary, id: String) -> bool: return (T.trek.road as Array).any(func(w: Dictionary) -> bool: return w.id == id)
static func raise(c: Dictionary, T: Dictionary, S: Dictionary, seed_: int) -> Tale:
	var r := Tale.new(c, T, war(T, S).id, seed_, false, String(T.trek.guest.who) if called(S) else ""); r.bless(S.gifts); return r
static func over(T: Dictionary, S: Dictionary, id: String, won: bool, secs: float) -> int: ## the battle is decided: what it pays
	if S.is_empty() or S.end != "" or not S.offer.is_empty() or war(T, S).id != id: return 0
	S.time = float(S.time) + secs
	if not won:
		S.flags = int(S.flags) - 1; if int(S.flags) <= 0: S.end = "lost"
		return 0
	var pay := int(T.trek.pay[int(S.step)]); S.step = int(S.step) + 1
	if int(S.step) >= T.trek.road.size(): S.end = "won"; return pay + int(T.trek.crown)
	var l: Array = T.trek.gifts.filter(func(k: String) -> bool: return not k in S.gifts); var g := RandomNumberGenerator.new(); g.seed = int(S.seed) * 31 + int(S.step)
	while S.offer.size() < 3 and not l.is_empty(): S.offer.append(l.pop_at(g.randi() % l.size()))
	return pay
## Once on a journey the riverman may fight in another's place (PG-REQ-294). He is spent when a battle is won with him; after a defeat he may stay or be sent back. Kept to the last battle he goes with the three.
static func called(S: Dictionary) -> bool: return int(S.get("guest", -1)) == int(S.step)
static func may_call(T: Dictionary, S: Dictionary, b: Dictionary) -> bool: return Tale.won(b, T.trek.guest.after) and S.end == "" and int(S.get("guest", -1)) in [-1, int(S.step)]
static func call_(T: Dictionary, S: Dictionary, b: Dictionary) -> void: if may_call(T, S, b): S.guest = -1 if called(S) else int(S.step)
static func take(S: Dictionary, i: int) -> void: if i >= 0 and i < S.offer.size(): S.gifts.append(S.offer[i]); S.offer = []
