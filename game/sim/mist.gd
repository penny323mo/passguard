class_name Mist extends RefCounted
## What our side can see of a free camp (PG-REQ-403): nothing, what was seen once, and what is in sight now. It only reads the war and never changes it. Holds no nodes.
const DARK := 0; const ONCE := 110; const SEEN := 255
const EYE := {"hands": 7.0, "cart": 6.0, "horse": 12.0, "wolfrider": 12.0, "bow": 10.5, "repeater": 10.5, "engine": 6.0}; const MAN := 9.5
const POST := {"keep": 12.0, "castle": 13.0, "pride": 11.0, "tower": 14.0, "wall": 5.0, "gate": 6.0}; const HOUSE := 7.5; const RAW := 3.5; const LIFT := 1.6 ## what each step of height adds
var r: Camp; var base := PackedByteArray(); var now := PackedByteArray(); var met := {} ## buildings of others that we know of
func _init(c: Camp, kept := "", known: Array = []) -> void:
	r = c; base.resize(r.map.size * r.map.deep)
	if kept != "": var b := Marshalls.base64_to_raw(kept).decompress(base.size(), FileAccess.COMPRESSION_DEFLATE); if b.size() == base.size(): base = b
	for id: int in known: met[id] = true
	look()
func pack() -> String: return Marshalls.raw_to_base64(base.compress(FileAccess.COMPRESSION_DEFLATE))
func look() -> void:
	now = base.duplicate(); var done := {}
	for h: Dictionary in r.halls: if r.ally(h.own, 0): _round(Vector2(h.x, h.d), float(POST.get(h.k, HOUSE)) if h.built >= 1.0 else RAW, done)
	for q: Dictionary in r.squads:
		if q.dead or not r.ally(q.own, 0): continue
		var c: Vector2 = r.centre(q); if c != Vector2.INF: _round(c, float(EYE.get(q.u, MAN)), done)
	for o: Dictionary in r.posts: if o.own >= 0 and r.ally(o.own, 0): _round(Vector2(o.x, o.d), float(r.C.posts.sight), done)
	for h: Dictionary in r.halls: if not met.has(h.id) and not r.ally(h.own, 0) and sees(Vector2(h.x, h.d)): met[h.id] = true
func _round(p: Vector2, far: float, done: Dictionary) -> void:
	var c: Vector2i = r.map.cell(p); var s: int = r.map.size; var R := far + LIFT * r.map.up(p.x, p.y); var key := c.y * s + c.x; if float(done.get(key, 0.0)) >= R: return
	done[key] = R
	for j in range(maxi(0, c.y - int(R)), mini(r.map.deep - 1, c.y + int(R)) + 1):
		var w := int(sqrt(maxf(0.0, R * R - (j - c.y) * (j - c.y)))); for o in range(j * s + maxi(0, c.x - w), j * s + mini(s - 1, c.x + w) + 1): now[o] = SEEN; base[o] = ONCE
func at(p: Vector2) -> int: var c: Vector2i = r.map.cell(p); return now[clampi(c.y, 0, r.map.deep - 1) * r.map.size + clampi(c.x, 0, r.map.size - 1)]
func sees(p: Vector2) -> bool: return at(p) == SEEN
func knows(h: Dictionary) -> bool: return r.ally(h.own, 0) or met.has(h.id)
func lost() -> Dictionary: ## the squads of others that are out of sight
	var o := {}; for id in r.squads.size(): var q: Dictionary = r.squads[id]; if not q.dead and not r.ally(q.own, 0): var c: Vector2 = r.centre(q); if c == Vector2.INF or not sees(c): o[id] = true
	return o
