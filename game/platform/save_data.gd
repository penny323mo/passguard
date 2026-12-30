class_name SaveData extends RefCounted
## Platform-neutral save. Envelope: {"schema", "sum", "body"}; body is a JSON string and sum its SHA-256.
const SCHEMA := 1
var body := {"rev": 0, "cloud_rev": 0, "updated_at": 0, "settings": {}, "progress": {"unlocked": [], "best": {}}}
var status := "new" ## new, ok, damaged, newer
var newer := ""     ## untouched text of a save written by a later version

static func load_from(text: String) -> SaveData:
	var s := SaveData.new()
	if text == "": return s
	var j := JSON.new(); s.status = "damaged"
	if j.parse(text) != OK or not j.data is Dictionary: return s
	var e: Dictionary = j.data
	if int(e.get("schema", 0)) > SCHEMA: s.status = "newer"; s.newer = text; return s
	if not e.get("body") is String or String(e.body).sha256_text() != e.get("sum", ""): return s
	if j.parse(e.body) != OK or not j.data is Dictionary: return s
	s.body = _merge_defaults(s.body, _upgrade(int(e.schema), j.data)); s.status = "ok"; return s

static func _upgrade(_from: int, d: Dictionary) -> Dictionary: return d # one step per schema version is added here
static func _merge_defaults(base: Dictionary, d: Dictionary) -> Dictionary:
	var o := base.duplicate(true); o.merge(d, true); return o

func pack() -> String:
	if status == "newer": return newer # an old build never overwrites a newer save
	body.rev = int(body.rev) + 1; body.updated_at = int(Time.get_unix_time_from_system()); return envelope()
func envelope() -> String:
	var b := JSON.stringify(body); return JSON.stringify({"schema": SCHEMA, "sum": b.sha256_text(), "body": b})
func best_kills(mode: String) -> int: return int(body.progress.best.get(mode, 0))
func set_best_kills(mode: String, n: int) -> void: body.progress.best[mode] = maxi(n, best_kills(mode))

## Two devices changed the same save: progress never goes backwards, settings come from the later edit.
static func merge(a: SaveData, b: SaveData) -> SaveData:
	var o := SaveData.new(); o.status = "ok"; var late := a if int(a.body.updated_at) >= int(b.body.updated_at) else b
	o.body.settings = late.body.settings.duplicate(true); o.body.updated_at = late.body.updated_at; o.body.rev = maxi(int(a.body.rev), int(b.body.rev)); o.body.cloud_rev = maxi(int(a.body.cloud_rev), int(b.body.cloud_rev))
	var u := {}
	for s: SaveData in [a, b]:
		for k: Variant in s.body.progress.unlocked: u[k] = true
		for m: String in s.body.progress.best: o.set_best_kills(m, int(s.body.progress.best[m]))
	for s: SaveData in [b if late == a else a, late]: if s.body.get("campaign") is Dictionary: o.body.campaign = s.body.campaign.duplicate(true) # one war cannot be mixed from two
	if late.body.has("replays"): o.body.replays = late.body.replays.duplicate(true)
	var won := {}
	for s: SaveData in [a, b]:
		if s.body.get("realm_seen", false): o.body.realm_seen = true
		for w: String in s.body.get("realm_won", {}): won[w] = minf(float(won.get(w, 9999.0)), float(s.body.realm_won[w]))
	if not won.is_empty(): o.body.realm_won = won
	var wars := {}
	for s: SaveData in [a, b]: for w: String in s.body.get("wars", {}): wars[w] = int(wars.get(w, 0)) | int(s.body.wars[w])
	if not wars.is_empty(): o.body.wars = wars
	var tales := {}
	for s: SaveData in [a, b]: for w: String in s.body.get("tales", {}): tales[w] = int(tales.get(w, 0)) | int(s.body.tales[w])
	if not tales.is_empty(): o.body.tales = tales
	var hard := {}
	for s: SaveData in [a, b]: for w: String in s.body.get("hard", {}): hard[w] = maxi(int(hard.get(w, 0)), int(s.body.hard[w]))
	if not hard.is_empty(): o.body.hard = hard
	var trials := {}
	for s: SaveData in [a, b]: for w: String in s.body.get("trials", {}): trials[w] = int(trials.get(w, 0)) | int(s.body.trials[w])
	if not trials.is_empty(): o.body.trials = trials
	var merits := {}
	for s: SaveData in [a, b]: for w: String in s.body.get("merits", {}): merits[w] = 1
	if not merits.is_empty(): o.body.merits = merits
	for s: SaveData in [b if late == a else a, late]:
		for w: String in ["orders", "realm_creed"]: if s.body.has(w): o.body[w] = s.body[w]
		var had: Dictionary = o.body.get("tally", {}); var now: Dictionary = (s.body.get("tally", {}) as Dictionary).duplicate(true)
		for w: String in had:
			if had[w] is Array: now[w] = had[w] if (had[w] as Array).size() >= (now.get(w, []) as Array).size() else now[w]
			else: now[w] = maxi(int(now.get(w, 0)), int(had[w]))
		if not now.is_empty(): o.body.tally = now
	for s: SaveData in [b if late == a else a, late]:
		if not s.body.get("runs") is Dictionary: continue
		var had: Dictionary = o.body.get("runs", {}); var now: Dictionary = s.body.runs.duplicate(true)
		for k: String in ["tier", "won", "best"]: now[k] = maxi(int(now.get(k, 0)), int(had.get(k, 0)))
		o.body.runs = now
	if late.body.has("trek"): o.body.trek = late.body.trek.duplicate(true)
	if a.body.has("treks") or b.body.has("treks"): o.body.treks = maxi(int(a.body.get("treks", 0)), int(b.body.get("treks", 0)))
	if late.body.has("reign"): o.body.reign = late.body.reign.duplicate(true)
	if a.body.has("reigns") or b.body.has("reigns"): o.body.reigns = maxi(int(a.body.get("reigns", 0)), int(b.body.get("reigns", 0)))
	if late.body.has("realm"): o.body.realm = late.body.realm
	o.body.progress.unlocked = u.keys(); o.body.progress.unlocked.sort(); return o
