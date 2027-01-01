class_name Realm extends Sim
## The strategy mode (PG-REQ-172 to 177): two keeps on one field, the same rules, prices and orders for both.
## Side 0 is the player at the near end, side 1 the enemy at the far end (foe = 1). Holds no nodes.
enum Out { RUN, WIN, LOSE }
enum Res { FOOD, WOOD, GOLD }
var LONG := 28.0; var HALF := 6.5; var keeps := [Vector2.ZERO, Vector2.ZERO] ## the field: from keep to keep, and from the middle to the hedge
const STOCK: Array[String] = ["food", "wood", "gold"]
var side: Array = []      ## per side: stock, age, marks, hp, queue of peasants and of soldiers, the age being built
var nodes: Array = []     ## {what, side, x, d, left}
var sites: Array = []     ## {x, d, own (-1 nobody), take (-1 to 1: whose hands it is slipping into)}
var hold := [0.0, 0.0]    ## how long a side has held all three
var out := Out.RUN; var why := ""
var log: Array = []       ## orders of the player: [tick, name, ...]
var notes: Array = []     ## news for the interface: {type, ...}; emptied by the reader
var R: Dictionary; var brain: RealmBrain
var beats: Array = []; var walls := PackedFloat32Array()

static func kinds_of(c: Dictionary) -> Array: return c.train.keys()
static func kind_id(n: String) -> int: return Kind.PEASANT if n == "peasant" else NAMES.find(n)
static func kind_name(k: int) -> String: return "peasant" if k == Kind.PEASANT else NAMES[k]

## What the ruler of each side has decreed before the war (Reign): names of gifts, each worth what R.reign.gifts says.
var gifts := [[], []]; var reign := -1 ## reign: which war of a reign this is, -1 a war by itself
func gift(s: int, id: String) -> float:
	var v := (float(R.reign.gifts[id]) if id in gifts[s] else 0.0) + float(creed_of(s, "gifts").get(id, 0.0))
	for f: String in crafts(s): v += float(R.forge.does[f].get(id, 0.0))
	return v
## The forge (PG-REQ-306): when there is no age left to rise to, the same button betters the whole army, three times, one of two things each time. What it does is written like a gift.
func crafts(s: int) -> Array: return side[s].get("forge", []) if s < side.size() else []
func ladder(s: int) -> Dictionary: ## what can be raised next, {} when all is done
	if side[s].age <= R.ages.size(): return R.ages[side[s].age - 1]
	return R.forge.steps[crafts(s).size()] if crafts(s).size() < R.forge.steps.size() else {}
func _forged(s: int, f: String) -> void:
	var S: Dictionary = side[s]; var hp0 := {}; for i in n: if alive[i] and int(foe[i]) == s: hp0[i] = hp[i] / max_hp(s, kind[i])
	var stone := gift(s, "stone"); S.forge = crafts(s) + [f]; for i: int in hp0: hp[i] = hp0[i] * max_hp(s, kind[i])
	var more := roundf(float(R.keep.hp) * (gift(s, "stone") - stone)); S.full += more; S.hp += more; notes.append({"type": "forged", "side": s, "mark": f})
## A creed (PG-REQ-241): what a realm is good at and what it pays for that, chosen before the war. Both sides may have one; "" is a realm without.
var creed := ["", ""]
## A war of the campaign (Wars, PG-REQ-243) has an aim of its own: {type: keep | hold (every ring for secs) | carts (n brought home) | lord (his commander falls) | last (stand for secs)}. Losing the keep loses any war.
var steel := false; var meagre := 1.0 ## a won war fought again under the harder rule of its land (PG-REQ-309); what the land yields then
var war := ""; var goal := {"type": "keep"}; var hauled := [0, 0]; var tally := [0.0, 0.0]; var cart_gap := 0.0 ## hauled: wagons each side has brought in; tally: in a race, a point a second for every ring held
func hold_need(s: int) -> float: return float(goal.secs) if s == 0 and goal.type == "hold" else float(R.site.win)
func hold_from(s: int) -> float: return 0.0 if s == 0 and goal.type == "hold" else float(R.site.from)
func creed_of(s: int, what: String) -> Dictionary: return R.creeds[creed[s]].get(what, {}) if creed[s] != "" else {}
func follow(s: int, id: String) -> void: ## once, before the first step and before any gifts
	if not R.creeds.has(id): return
	creed[s] = id; var S: Dictionary = side[s]; S.full = roundf(float(R.keep.hp) * (1.0 + gift(s, "stone"))); S.hp = S.full
	var l: Array = R.creeds[id].get("stock", [0, 0, 0]); for i in 3: S.stock[i] += float(l[i])
	for i in n: if alive[i] and int(foe[i]) == s: hp[i] = max_hp(s, kind[i])
static func foe_creed(conf: Dictionary, who_: String, roll: int) -> String: return conf.foe_creeds[who_][absi(roll) % 2]
func men_of(s: int, w: String) -> int: return int(R.train[w].men) + (int(gift(s, "crew")) if w in ["light", "archer", "lancer", "guard"] else 0) + int(creed_of(s, "men").get(w, 0))
func age_of(s: int, w: String) -> int: return int(creed_of(s, "age").get(w, R.train[w].age)) ## from which age on a kind can be trained
func grant(s: int, l: Array) -> void: ## given once, before the first step
	gifts[s] = l.duplicate(); var S: Dictionary = side[s]
	S.full = roundf(float(R.keep.hp) * (1.0 + gift(s, "stone"))); S.hp = S.full
	for i in 3: S.stock[i] += gift(s, "store")
	if gift(s, "van") > 0.0: muster(s, Kind.LIGHT); muster(s, Kind.ARCHER)
	for i in n: if alive[i] and int(foe[i]) == s: hp[i] = max_hp(s, kind[i])
	events.clear(); notes.clear()
func toll(s: int) -> Array: return ladder(s).get("cost", [0, 0, 0]).map(func(v: float) -> float: return roundf(v * (1.0 - gift(s, "tax")))) ## the price of the next age
## A merchant's wagon that crosses the middle of the valley now and then (PG-REQ-218). Whoever stands by it alone takes it, and it drives to his keep;
## on the way it can be taken back. {x, d, own (-1 nobody), take (-1 to 1), yaw, from (-1 or 1: the side it came in by), halt}. Empty when there is none. Not in the ford: the river lies across its road.
## A horseman who has had room to gallop (PG-REQ-226) comes faster, strikes far harder and rides over those beside the man he hits; not over spears: they stop him and hurt him.
var ran := PackedFloat32Array()
func _ride(i: int, t: int) -> void:
	var W: Dictionary = R.ride; var far_ := ran[i] >= float(W.from); ran[i] = 0.0; var hx := x[t]; var hd := d[t]
	if not far_: hurt(t, _might(i), x[i], d[i], Kind.LANCER, 0.5); return
	if kind[t] == Kind.LIGHT:
		notes.append({"type": "spears", "side": int(foe[t]), "x": hx, "d": hd}); hurt(t, _might(i), x[i], d[i], Kind.LANCER, 0.3); hurt(i, float(K[Kind.LIGHT].dmg), hx, hd, Kind.LIGHT, 0.6); return
	notes.append({"type": "charge", "side": int(foe[i]), "x": hx, "d": hd, "yaw": yaw[i]}); hurt(t, _might(i) * float(W.edge), x[i], d[i], Kind.LANCER, float(W.push))
	for j in n: if j != t and alive[j] and foe[j] != foe[i] and kind[j] != Kind.LIGHT and (x[j] - hx) ** 2 + (d[j] - hd) ** 2 < float(W.r) ** 2: hurt(j, _might(i) * float(W.side), x[i], d[i], Kind.LANCER, float(W.push) * 0.8)
## High grass (PG-REQ-220): a squad of foot that stands in it unseen can neither be aimed at nor be drawn for the other side, until an enemy is almost upon it or it strikes. Its first blows fall harder.
var bush: Array = []; const LOW := [Kind.LIGHT, Kind.ARCHER, Kind.GUARD]
func bush_at(p: Vector2, more := 0.0) -> int:
	for i in bush.size(): if not ash.has(i) and p.distance_to(Vector2(bush[i][0], bush[i][1])) < float(bush[i][2]) + more: return i
	return -1
## Fire in the grass (PG-REQ-300): a rain of fire, a burning stone or now and then an arrow sets it alight. Whoever is in it is seen and burns, friend and foe alike; then the place is bare until it has grown again.
var haste_ := [1.0, 1.0] ## how fast each side marches, set anew every step
var ash := {} ## which patch -> seconds since it caught fire
var wet := false; var scorched := 0; var lairs := {} ## rain: no grass burns (PG-REQ-301); how many foes have died in burning grass; side -> [patch it was last ambushed from, when] (PG-REQ-302)
## By night (PG-REQ-348) a soldier is seen only near a fire or near the other side's men. Fires burn at both keeps, on every ring that is held, at the places of work, and wherever something is alight. This is for the page alone: nobody fights differently.
const FIRES := [7.0, 4.6, 3.4, 4.8, 6.0] ## how far a keep, a ring, a place of work, a squad of ours and a row of stakes show what comes
func fires() -> Array: ## [x, d, how far]
	var l := []
	for s in 2: l.append([keeps[s].x, keeps[s].y, FIRES[0]])
	for z: Dictionary in sites: if z.own >= 0 and not z.has("ash"): l.append([z.x, z.d, FIRES[1]])
	for z: Dictionary in nodes: if z.left > 0.0: l.append([z.x, z.d, FIRES[2]])
	for f: Dictionary in pales: if f.t >= 1.0: l.append([f.x, f.d, FIRES[4]]) # stakes driven in have torches tied to them (PG-REQ-350)
	return l
func unseen() -> Dictionary: ## the squads of his that the dark hides from us
	var o := {}; var l := fires(); for id in squads.size(): var q: Dictionary = squads[id]; if q.side == 0 and not q.dead and not (q.m as Array).is_empty(): var c := centre(id); l.append([c.x, c.y, FIRES[3]])
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.side != 1 or q.dead or q.kind in [Kind.PEASANT, Kind.CATAPULT] or (q.m as Array).is_empty() or q.kind == Kind.GENERAL and brain.hunt_out: continue # a lord who rides out has torches borne before him
		if not (q.m as Array).any(func(i: int) -> bool: return l.any(func(f: Array) -> bool: return Vector2(x[i], d[i]).distance_squared_to(Vector2(f[0], f[1])) < f[2] * f[2])): o[id] = true
	return o
func rained(sky: String) -> void: wet = sky == "rain" and not land in COLD; wet0 = wet; air_on = true; air_seed = rng_state ## it does not rain on snow
## The sky turns in the middle of a battle (PG-REQ-311): rain puts out burning grass, thick fog shortens every bow, a gale carries fire further, and where it rains from the start the rain may stop. What comes and when follows from the seed of the battle, by dice of its own, and is told beforehand; it is the same for both sides.
const COLD := ["snow", "crag", "gate"]
var wet0 := false; var air_on := false; var air_seed := 0; var air := ""; var air_next := ""; var air_t := -1.0; var air_n := 0
static func turning(conf: Dictionary, id: String) -> bool: return not id in conf.skies.fixed
func _air_dice(k: int) -> int: return hash([air_seed, air_n, k]) & 0xffff
func _air_span(k: int, l: Array) -> float: return lerpf(float(l[0]), float(l[1]), float(_air_dice(k) % 1000) / 999.0)
func airs() -> Array: ## what may come over this field: a war that is won by burning grass is never rained on
	var S: Dictionary = R.skies; return S.wet if wet0 else S.cold if land in COLD or goal.get("type", "") == "scorch" else S.dry
func _airs() -> void:
	if not air_on or not turning(R, war): return
	var S: Dictionary = R.skies
	if air_t < 0.0 and air == "" and air_next == "" and air_n == 0: air_t = _air_span(1, S.first); return
	air_t -= DT
	if air == "" and air_next == "" and air_t <= float(S.warn):
		var l := airs(); air_next = l[(absi(hash(air_seed)) + air_n) % l.size()]; notes.append({"type": "air_soon", "side": 0, "k": air_next})
	if air_t > 0.0: return
	if air == "":
		air = air_next; air_next = ""; air_n += 1; air_t = _air_span(2, S.stay); wet = air == "rain"
		if wet: for i: int in ash: ash[i] = maxf(float(ash[i]), float(R.blaze.secs))
		notes.append({"type": "air", "side": 0, "k": air})
	else: notes.append({"type": "air_off", "side": 0, "k": air}); air = ""; wet = wet0; air_t = _air_span(3, S.gap)
## A messenger (PG-REQ-321): a few times in a battle both sides hear the same news and may answer it in one of two ways, each with its price. Which news and when follows from the seed. Whoever does not answer in time has let it pass.
var news := ""; var news_t := -1.0; var news_n := 0; var news_took := [-1, -1]
func _news_dice(q: int) -> int: return hash([air_seed, news_n, q, "news"]) & 0xffff
func _news_span(l: Array) -> float: return lerpf(float(l[0]), float(l[1]), float(_news_dice(1) % 1000) / 999.0)
## Orders from the court (PG-REQ-338): now and then one thing to be done somewhere on the field within a set time. Done, it pays; let go, it costs nothing.
var duty := {}; var duty_t := -1.0; var duty_n := 0; var duty_won := 0
func duty_at() -> Vector2: ## where it is to be done; INF when that cannot be seen
	if duty.is_empty(): return Vector2.INF
	if duty.k == "take": return Vector2(sites[duty.at].x, sites[duty.at].d)
	if duty.k == "hunt": return Vector2.INF if squads[duty.at].get("hid", false) or centre(duty.at) == Vector2.ZERO else centre(duty.at)
	var best := Vector2.INF; var bv := 1e9
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or q.side != 1 or q.kind != Kind.PEASANT: continue
		var c := centre(id); if c != Vector2.ZERO and c.distance_to(keep_at(0)) < bv: bv = c.distance_to(keep_at(0)); best = c
	return best
func _pick_duty() -> Dictionary:
	var D: Dictionary = R.duty; var l: Array = D.kinds.keys(); var from: int = absi(hash([air_seed, "duty"])) + duty_n
	for j in l.size():
		var k: String = l[(from + j) % l.size()]; var at_ := -1; var bv := 1e9
		match k:
			"take":
				for i in sites.size(): var v := Vector2(sites[i].x, sites[i].d).distance_to(keep_at(0)); if sites[i].own != 0 and not sites[i].has("ash") and not sites[i].has("post") and v < bv: bv = v; at_ = i
			"hunt":
				for id in squads.size():
					var q: Dictionary = squads[id]; if q.dead or q.side != 1 or q.kind in [Kind.PEASANT, Kind.GENERAL] or q.get("hid", false) or q.has("stay") or centre(id) == Vector2.ZERO: continue
					var v := centre(id).distance_to(keep_at(0)); if v < bv: bv = v; at_ = id
			"raid": if count(1, Kind.PEASANT) >= 2: at_ = 0
		if at_ >= 0: return {"k": k, "at": at_, "t": float(D.span), "got": 0, "need": int(D.hands) if k == "raid" else 1}
	return {}
func duty_pays() -> Array: return R.duty.kinds[duty.k].map(func(v: float) -> float: return v * (float(R.duty.more) if duty.has("foe") else 1.0))
func _duty() -> void:
	if not R.has("duty"): return
	var D: Dictionary = R.duty; if not air_on or war in D.never: return
	if duty.is_empty():
		if duty_n >= int(D.most): return
		if duty_t < 0.0: duty_t = float(D.first if duty_n == 0 else D.gap)
		duty_t -= DT; if duty_t > 0.0: return
		duty_t = -1.0; duty = _pick_duty(); if not duty.is_empty(): duty_n += 1; notes.append({"type": "duty", "side": 0, "k": duty.k})
		return
	duty.t -= DT; if duty.k == "take" and sites[duty.at].own == 0 or duty.k == "hunt" and squads[duty.at].dead: duty.got = 1
	if duty.got >= duty.need: var k_ := duty_pays(); _pay(0, k_, 1.0); duty_won += 1; notes.append({"type": "duty_done", "side": 0, "k": duty.k, "pay": k_}); duty = {}
	elif duty.t <= 0.0: notes.append({"type": "duty_off", "side": 0, "k": duty.k}); duty = {}
func _messenger() -> void:
	var N: Dictionary = R.news
	if not air_on or war in N.never or news_n >= int(N.most): return
	if news_t < 0.0 and news == "": news_t = _news_span(N.first if news_n == 0 else N.gap); return
	news_t -= DT
	if news_t > 0.0: return
	if news == "":
		var l: Array = N.kinds.keys(); news = l[(absi(hash([air_seed, "news"])) + news_n) % l.size()]; news_t = float(N.stay); news_took = [-1, -1]; notes.append({"type": "news", "side": 0, "k": news})
	else:
		if news_took[0] < 0: notes.append({"type": "news_off", "side": 0})
		news = ""; news_n += 1; news_t = -1.0
func why_not_news(s: int, i: int) -> String:
	if news == "" or news_took[s] >= 0: return "late"
	var o: Dictionary = R.news.kinds[news][i]; var no := lacks(s, o.get("pay", [0, 0, 0])); if no != "": return no
	return "most" if count(s) + waiting(s) + (o.get("men", []) as Array).filter(func(w: String) -> bool: return w != "peasant").size() > int(R.most) else ""
func take_news(s: int, i: int) -> String:
	var no := why_not_news(s, i); if no != "": return no
	var o: Dictionary = R.news.kinds[news][i]; var S: Dictionary = side[s]; news_took[s] = i; _write(s, ["news", i])
	_pay(s, o.get("pay", [0, 0, 0])); _pay(s, o.get("get", [0, 0, 0]), 1.0)
	if o.has("wall"): S.hp = clampf(S.hp + S.full * float(o.wall), minf(S.hp, S.full * 0.1), S.full)
	if o.has("heal"): for j in n: if alive[j] and int(foe[j]) == s and kind[j] != Kind.PEASANT: hp[j] = max_hp(s, kind[j])
	for w: String in o.get("men", []):
		var id := muster(s, kind_id(w)); if w == "peasant": var nd := _want_node(s); if nd >= 0: _gather(id, nd)
	notes.append({"type": "news_took", "side": s, "k": news, "i": i}); return ""
func set_alight(p: Vector2, more: float, by: int) -> void:
	for i in bush.size(): if not ash.has(i) and p.distance_to(Vector2(bush[i][0], bush[i][1])) < float(bush[i][2]) + more: _catch(i, by, -1)
func _catch(i: int, by: int, from: int) -> void:
	if wet: notes.append({"type": "damp", "side": by}); return
	ash[i] = 0.0; notes.append({"type": "blaze", "side": by, "i": i, "x": bush[i][0], "d": bush[i][1], "from": from})
## Men in the reeds (PG-REQ-305): a war may have squads of his lie hidden in chosen patches of high grass, who never leave them. When one falls another comes from the keep after a while.
var lurk_t := 0.0
func lay_wait(at_once := false) -> void:
	if not goal.has("hide"): return
	if not at_once: lurk_t += DT; if lurk_t < float(goal.again): return
	lurk_t = 0.0
	var full := func(k: int) -> bool: return squads.any(func(g: Dictionary) -> bool: return g.has("stay") and not g.dead and Vector2(g.gx, g.gd).distance_to(Vector2(bush[k][0], bush[k][1])) < 0.5)
	var more: int = (goal.hide as Array).size() - squads.filter(func(g: Dictionary) -> bool: return g.has("stay") and not g.dead).size(); if more <= 0: return
	for v: Variant in (goal.hide as Array) + range(bush.size()): # his own places first; where those are burnt, any other
		var at := int(v); if more <= 0: return
		if ash.has(at) or full.call(at): continue
		var p := Vector2(bush[at][0], bush[at][1]); var id := muster(1, kind_id(goal.men[more % goal.men.size()])); var q: Dictionary = squads[id]; q.stay = true; q.gx = p.x; q.gd = p.y; more -= 1
		if not at_once: notes.append({"type": "creep", "side": 1, "x": p.x, "d": p.y}); return # one at a time
		var by := p - centre(id); for i: int in q.m: x[i] = p.x + (x[i] + by.x - p.x) * 0.6; d[i] = p.y + (d[i] + by.y - p.y) * 0.6; px[i] = x[i]; pd[i] = d[i]
func _leap(i: int) -> void: ## the flames reach over to grass that stands near
	for j in bush.size(): if not ash.has(j) and Vector2(bush[i][0], bush[i][1]).distance_to(Vector2(bush[j][0], bush[j][1])) < float(bush[i][2]) + float(bush[j][2]) + float(R.blaze.leap) + (float(R.skies.leap) if air == "gale" else 0.0): _catch(j, -1, i)
func _recall(s: int, p: Vector2) -> void: ## side s has been fallen upon out of the grass, and remembers which
	var best := -1; var bv := 3.0
	for i in bush.size(): var v := p.distance_to(Vector2(bush[i][0], bush[i][1])); if v < bv: bv = v; best = i
	if best >= 0: lairs[s] = [best, clock()]
func _blaze() -> void:
	var B: Dictionary = R.blaze
	for i: int in ash.keys():
		var was := float(ash[i]); ash[i] += DT; if was < float(B.after) and ash[i] >= float(B.after): _leap(i)
		if ash[i] > float(B.secs) + float(B.bare): ash.erase(i); continue
		if ash[i] > float(B.secs) or tick % 30 != 0: continue
		for j in n: if alive[j] and Vector2(x[j], d[j]).distance_to(Vector2(bush[i][0], bush[i][1])) < float(bush[i][2]): hurt(j, float(B.dmg), x[j], d[j] - 0.1, -2, 0.0, true); scorched += int(foe[j] and not alive[j])
	if goal.type == "scorch" and scorched >= int(goal.n): _end(0, "scorch")
## The night raid (PG-REQ-351): after dark our foot and horse go unseen where no fire shines, and fall upon him as they would out of the high grass. Engines, giants and commanders are too easily heard. He has his own advantage: the page does not show him to us.
var raid_at := -99.0; var raids := 0 ## how often we have fallen upon him by night (PG-REQ-353)
var raided := Vector2.INF ## where we last fell upon him by night (PG-REQ-352)
var dark_from := -1.0 ## when it is dark enough, -1 not yet asked, 1e9 never
func night() -> bool:
	if dark_from < 0.0:
		dark_from = 1e9
		if war != "" and lie and proven():
			var w_: Dictionary = Wars.war(R, war); if w_.get("sky", "") == "night": dark_from = 0.0
			elif float(w_.get("fall", 0.0)) > 0.0: dark_from = float(w_.fall) + 16.0
	return clock() >= dark_from
func _shaded(q: Dictionary, l: Array) -> bool: ## none of them in the light; to slip away again there must be nobody near
	for i: int in q.m:
		if alive[i] and l.any(func(f: Array) -> bool: return Vector2(x[i], d[i]).distance_to(Vector2(f[0], f[1])) < float(f[2]) * float(R.lurk.glow)): return false
	if q.get("hid", false): return true
	var c := centre(squads.find(q)); for j in n: if alive[j] and int(foe[j]) != q.side and Vector2(x[j], d[j]).distance_to(c) < float(R.lurk.slip): return false
	return true
func _lurk() -> void:
	var W: Dictionary = R.lurk; var late_ := night(); var glow: Array = fires() if late_ else []
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.kind in LOW and not (late_ and q.side == 0 and q.kind == Kind.LANCER): continue
		var was: bool = q.get("hid", false); var dimmed: bool = q.get("dim", false); var seen := maxf(0.0, float(q.get("seen", 0.0)) - DT); q.amb = maxf(0.0, float(q.get("amb", 0.0)) - DT); var fought := false
		for i: int in q.m: if alive[i]: fought = fought or st[i] == St.ATTACK or st[i] == St.HIT
		if fought: seen = float(W.shown)
		q.seen = seen
		var hid := was and not fought
		if (tick + id) % 6 == 0 and not fought:
			hid = seen <= 0.0 and not (q.m as Array).is_empty()
			for i: int in q.m:
				if not hid: break
				if alive[i] and bush_at(Vector2(x[i], d[i]), 0.25) < 0 or q.kind == Kind.LANCER: hid = false
			q.dim = not hid and late_ and q.side == 0 and seen <= 0.0 and not (q.m as Array).is_empty() and _shaded(q, glow); hid = hid or q.dim
			if hid: for j in n: if alive[j] and int(foe[j]) != q.side and Vector2(x[j], d[j]).distance_to(centre(id)) < float(W.eye): hid = false; break
		if was and not hid: # out of the grass and upon them
			var c := centre(id)
			for j in n:
				if not alive[j] or int(foe[j]) == q.side or kind[j] == Kind.PEASANT or Vector2(x[j], d[j]).distance_to(c) >= float(W.spring) + 0.8: continue
				q.amb = float(W.window); notes.append({"type": "ambush", "side": q.side, "id": id, "dim": dimmed})
				if not dimmed: _recall(1 - q.side, c)
				elif q.side == 0:
					raided = c
					if clock() - raid_at < float(W.apart): break # one clash is one raid, however many squads have a part in it
					raid_at = clock(); raids += 1; notes.append({"type": "raid", "side": 0, "n": raids})
					if goal.type == "raid" and out == Out.RUN and raids >= int(goal.n): _end(0, "raid")
				break
		q.hid = hid
		for i: int in q.m: veil[i] = int(hid) + int(hid and q.get("dim", false))
func _might(i: int) -> float: return float(K[kind[i]].dmg) * (float(R.vets.edge[grade(squads[squad[i]])]) if squad[i] >= 0 else 1.0) * (float(R.lurk.edge) if squad[i] >= 0 and float(squads[squad[i]].get("amb", 0.0)) > 0.0 else 1.0)
var cart := {}; var cart_t := 0.0; var carts := 0
var lie: Land; const RISE := 0.5 ## the heights of the hero story, or null; from this much higher on a place commands another
var aim_x := PackedFloat32Array(); var aim_d := PackedFloat32Array(); var via_x := PackedFloat32Array(); var via_d := PackedFloat32Array(); var via_t := PackedInt32Array() ## the way round cliffs: where each man is going, his next turning, and when he looks again
var land := "vale"; var river: Dictionary = {} ## which valley; in "ford" a river {half, fords: [x...], wide} lies across the middle and is crossed only where it is shallow
func _init(conf: Dictionary, seed_ := 1, foe_ := "boom", land_ := "vale", level_ := 1) -> void:
	super(conf, seed_); R = conf; land = land_; var M: Dictionary = conf.maps.get(land_, {}); river = M.get("river", {}); lie = Land.of(land_); keeps = [Vector2(0, float(R.keep.d)), Vector2(0, LONG - float(R.keep.d))]
	if lie: LONG = lie.long; HALF = lie.half; keeps = lie.keeps.duplicate(); GO = HALF + 0.7; GX = ceili(GO * 2.0 / GS); GD = ceili((LONG + 3.2) / GS); head.resize(GX * GD)
	for v: Array in M.get("road", []): wain_road.append(Vector2(v[0], v[1]))
	for v: Array in M.get("lane", []): wain_lane.append(Vector2(v[0], v[1]))
	if lie: M = {"sites": lie.sites, "bush": lie.bush, "pay": M.get("pay", 1.0), "nodes": M.get("nodes", R.nodes)}
	K.append(conf.kinds.peasant); rim = HALF; even = true; gate_infinite = true
	for k in Kind.size():
		var row := PackedFloat32Array(); row.resize(Kind.size()); row.fill(1.0); var o: Dictionary = R.beats.get(kind_name(k), {})
		for j: String in o: row[kind_id(j)] = o[j]
		beats.append(row); walls.append(float(R.walls.get(kind_name(k), 0.5)))
	for s in 2:
		side.append({"stock": (R.start.stock as Array).duplicate(), "age": 1, "marks": [], "hp": float(R.keep.hp), "full": float(R.keep.hp), "cd": 1.0, "line": {"peasant": [], "army": []}, "rise": {}, "made": 0, "lost": 0, "mined": 0.0, "rally": keeps[s] + Vector2(0, 2.85 if s == 0 else -2.85), "struck": 0.0, "shut": false, "arts": {}, "brace": false})
		for q: Dictionary in M.get("nodes", R.nodes): nodes.append({"what": int(q.what), "side": s, "x": q.x if s == 0 else -float(q.x), "d": q.d if s == 0 else LONG - float(q.d), "left": float(R.mine) if int(q.what) == Res.GOLD else INF})
	for q: Dictionary in M.get("sites", R.sites): sites.append({"x": float(q.x), "d": float(q.d), "own": -1, "take": 0.0, "fort": 0.0, "cd": 0.0, "pay": float(R.site.gold) * float(M.get("pay", 1.0))})
	bush = M.get("bush", R.bush); ran.resize(MAXU)
	aim_x.resize(MAXU); aim_d.resize(MAXU); via_x.resize(MAXU); via_d.resize(MAXU); via_t.resize(MAXU)
	for s in 2:
		for i in int(R.start.peasant): var id := muster(s, Kind.PEASANT); _gather(id, s * (nodes.size() / 2) + i)
		for i in int(R.start.light): muster(s, Kind.LIGHT)
	if lie and not lie.camps.is_empty() and R.has("hire"): for p: Array in lie.camps: var at_ := lie.open(Vector2(p[0], p[1])); tents.append({"x": at_.x, "d": at_.y, "t": float(R.hire.first), "take": 0.0, "n": 0})
	cart_t = float(R.caravan.first); brain = RealmBrain.new(1, foe_, level_); events.clear(); notes.clear()

## Gold for the war chest of the other modes: the harder the foe the more, and more again the first time. A lost war that was truly fought still pays a little.
static func prize(conf: Dictionary, who_: String, won: bool, first: bool, secs: float, level_ := 1) -> int:
	var P: Dictionary = conf.prize; if not won: return int(P.lost) if secs >= 180.0 else 0
	return int(int(P[who_]) * [0.5, 1.0][level_]) + (int(P.first) if first else 0)
func advice() -> String: ## the one thing that most held side 0 back, for the page after a lost war
	if why == "plunder": return "loot"
	if side[0].age < side[1].age: return "age"
	if side[0].mined < side[1].mined * 0.8: return "mine"
	if why in ["late", "boats"]: return why
	if why != "keep": return "sites"
	return "army" if side[0].made < side[1].made else "home"
static func record(land_: String, who_: String, level_ := 1) -> String: return ("" if land_ == "vale" else land_ + ":") + who_ + ["@0", ""][level_] ## the name a best time is kept under
func told() -> bool: return war != "" or goal.type != "keep" ## the aim is something to be reminded of
func keep_at(s: int) -> Vector2: return keeps[s]
func clock() -> float: return tick * DT
func has(s: int, m: String) -> bool: return m in side[s].marks
func max_hp(s: int, k: int) -> float: return float(K[k].hp) * (1.6 if s == 1 and k == Kind.GENERAL and goal.type == "lord" else 1.0) * ((float(R.marks.drill_hp) if has(s, "drill") else 1.0) * (1.0 + gift(s, "mail")) if k != Kind.PEASANT else 1.0)

# ---------------------------------------------------------------- squads
func off(q: Dictionary, sl: int) -> Vector2: ## place in the ranks, seen from the squad's own side
	var k: int = q.kind; var many: int = q.size
	if many == 1: return Vector2.ZERO
	var cols := 3 if many > 2 else 2; var sp := 0.40 if k != Kind.LANCER else 0.74; if k == Kind.GIANT: sp = 0.85
	var row := sl / cols; var here := mini(cols, many - row * cols)
	return Vector2((sl % cols - (here - 1) * 0.5) * sp, -row * sp * (1.0 if q.side == 0 else -1.0))
func muster(s: int, k: int) -> int:
	var id := squads.size(); var m: Array[int] = []; var at := keep_at(s); var dir := 1.0 if s == 0 else -1.0
	var q := {"foe": s == 1, "side": s, "kind": k, "tier": 1, "size": men_of(s, kind_name(k)), "m": m, "dead": false, "gx": side[s].rally.x, "gd": side[s].rally.y, "node": -1, "rush": 0.0, "lift": false, "cell": -9, "el": El.NONE}
	for j in int(q.size):
		var o := off(q, j); var i := spawn(k, s == 1, at.x + o.x, at.y + dir * 0.9 + o.y * 0.5, id, j)
		if i >= 0: hp[i] = max_hp(s, k); m.append(i)
	squads.append(q); side[s].made += 1; events.append([Ev.DROP, at.x, at.y + dir, id]); return id
## The commander (PG-REQ-213): one to a side. Men near him strike harder and bear more; whoever brings him down is paid for it.
func chief(s: int) -> int: ## the living commander of a side, or -1
	for i in n: if alive[i] and kind[i] == Kind.GENERAL and int(foe[i]) == s: return i
	return -1
func led(s: int, p: Vector2) -> bool: var l: int = chiefs[s]; return l >= 0 and alive[l] and Vector2(x[l], d[l]).distance_to(p) < float(R.lead.r)
var chiefs := [-1, -1]
func count(s: int, k := -1) -> int: ## living squads of a side
	var c := 0
	for q: Dictionary in squads: if not q.dead and q.side == s and (k < 0 or q.kind == k): c += 1
	return c
## The troop side s can train now that does best against the soldiers the other side has in the field; "" while there are too few of them or nothing stands out.
func answer(s: int) -> String:
	var has_ := {}; var all := 0
	for q: Dictionary in squads: if not q.dead and q.side != s and q.kind != Kind.PEASANT and not q.get("hid", false): has_[q.kind] = has_.get(q.kind, 0) + 1; all += 1
	if all < 2: return ""
	var best := ""; var bv := 0.35
	for w: String in R.train:
		if w in ["peasant", "general"] or side[s].age < age_of(s, w): continue
		var k := kind_id(w); var v := 0.0
		for f: int in has_: v += (beats[k][f] - beats[f][k]) * has_[f] / float(all)
		if v > bv: bv = v; best = w
	return best
func waiting(s: int, n_ := "") -> int:
	var c := 0; for l: Array in side[s].line.values(): for e: Dictionary in l: c += int(n_ == "" or e.what == n_)
	return c
func centre(id: int) -> Vector2:
	var v := Vector2.ZERO; var m: Array = squads[id].m; var c := 0
	for i: int in m: if alive[i]: v += Vector2(x[i], d[i]); c += 1
	return v / maxf(1.0, c)
func squad_near(p: Vector2, s: int, r := 0.75) -> int: ## the squad under a finger: soldiers before peasants at the same distance
	var best := -1; var bv := r
	for i in n:
		if alive[i] and int(foe[i]) == s:
			var v := Vector2(x[i], d[i] + 0.15).distance_to(p) + (0.1 if kind[i] == Kind.PEASANT else 0.0)
			if v < bv: bv = v; best = squad[i]
	return best
func node_near(p: Vector2, s: int, r := 1.0) -> int:
	var best := -1; var bv := r
	for i in nodes.size(): if nodes[i].side == s and nodes[i].left > 0.0: var v := p.distance_to(Vector2(nodes[i].x, nodes[i].d)); if v < bv: bv = v; best = i
	return best
func crew(nd: int) -> int:
	var c := 0; for q: Dictionary in squads: if not q.dead and q.node == nd: c += (q.m as Array).size()
	return c

# ---------------------------------------------------------------- orders; each answers "" or why it cannot be done
func price(s: int, what: String) -> Array:
	var c: Array = (R.train[what].cost as Array).duplicate()
	var less := float(creed_of(s, "cost").get(what, 1.0)); if less != 1.0: for i in 3: c[i] = roundf(float(c[i]) * less)
	if what == "catapult" and has(s, "foundry"): for i in 3: c[i] = roundf(float(c[i]) * float(R.marks.foundry_cost))
	if side[s].brace and what != "peasant": for i in 3: c[i] = roundf(float(c[i]) * (1.0 - float(R.brace.off)))
	return c
func lacks(s: int, cost: Array) -> String:
	for i in 3: if side[s].stock[i] < float(cost[i]): return STOCK[i]
	return ""
func _pay(s: int, cost: Array, sign_ := -1.0) -> void: for i in 3: side[s].stock[i] += float(cost[i]) * sign_
func why_not_train(s: int, what: String) -> String:
	var l: Array = side[s].line["peasant" if what == "peasant" else "army"]
	if side[s].age < age_of(s, what): return "age"
	if what == "general" and (chief(s) >= 0 or waiting(s, what) > 0): return "one"
	if l.size() >= int(R.queue): return "queue"
	if count(s) + waiting(s) >= int(R.most): return "most"
	return lacks(s, price(s, what))
func train(s: int, what: String) -> String:
	var no := why_not_train(s, what); if no != "": return no
	var c := price(s, what); _pay(s, c); side[s].line["peasant" if what == "peasant" else "army"].append({"what": what, "t": 0.0, "paid": c}); _write(s, ["train", what]); return ""
func cancel(s: int, what: String) -> bool: ## the last one of its kind in the line is called off and paid back
	var l: Array = side[s].line["peasant" if what == "peasant" else "army"]
	for j in range(l.size() - 1, -1, -1): if l[j].what == what: _pay(s, l[j].paid, 1.0); l.remove_at(j); _write(s, ["cancel", what]); return true
	return false
func why_not_rise(s: int, m: String) -> String:
	if not side[s].rise.is_empty() or not m in ladder(s).get("marks", []): return "age"
	return lacks(s, toll(s))
func rise(s: int, m: String) -> String:
	var no := why_not_rise(s, m); if no != "": return no
	_pay(s, toll(s)); side[s].rise = {"mark": m, "t": 0.0}; _write(s, ["rise", m]); return ""
func fair(s: int) -> int: return int(R.trade.market if has(s, "market") else R.trade.get) + (int(R.creeds[creed[s]].get("fair", 0)) if creed[s] != "" else 0) ## what the trade gold buys of food or wood
func trade(s: int, what: int) -> String:
	if what == Res.GOLD or side[s].stock[Res.GOLD] < float(R.trade.gold): return "gold"
	side[s].stock[Res.GOLD] -= float(R.trade.gold); side[s].stock[what] += float(fair(s)); _write(s, ["trade", what]); return ""
## Every landmark brings one art of war (PG-REQ-203). It is aimed at a place, which is marked on the ground for a moment before it comes, so men can be led out of it.
var spells: Array = [] ## {s, what, x, d, t (until the next beat), n (beats left)}
func why_not_cast(s: int, what: String) -> String: return "age" if not side[s].arts.has(what) else ("cool" if side[s].arts[what] > 0.0 else "")
func cast(s: int, what: String, to: Vector2) -> String:
	var no := why_not_cast(s, what); if no != "": return no
	side[s].arts[what] = float(R.arts.wait); spells.append({"s": s, "what": what, "x": to.x, "d": to.y, "t": float(R.arts.warn), "n": int(R.arts[what].beats)}); notes.append({"type": "art", "side": s, "what": what}); _write(s, ["cast", what, to.x, to.y]); return ""
func _arts() -> void:
	for S: Dictionary in side: for m: String in S.arts: S.arts[m] = maxf(0.0, S.arts[m] - DT)
	for i in n:
		if slow_t[i] > 0.0: slow_t[i] -= DT
		if burn_n[i] > 0 and alive[i]:
			burn_t[i] -= DT
			if burn_t[i] <= 0.0: burn_n[i] -= 1; burn_t[i] += 0.5; hurt(i, burn_d[i], x[i], d[i] - 0.1, -2, 0.0, true)
	for z: Dictionary in spells:
		z.t -= DT; if z.t > 0.0: continue
		var struck := false
		if z.what == "foundry": set_alight(Vector2(z.x, z.d), float(z.get("P", R.arts[z.what]).r), z.s)
		z.n -= 1; var P: Dictionary = z.get("P", R.arts[z.what]); z.t += float(P.gap); events.append([Ev.ART, z.x, z.d, z.what, z.n])
		for i in n:
			if not alive[i] or (int(foe[i]) == z.s) != (z.what == "market") or Vector2(x[i] - z.x, d[i] - z.d).length() > float(P.r): continue
			if z.what == "market": hp[i] = minf(max_hp(z.s, kind[i]), hp[i] + max_hp(z.s, kind[i]) * float(P.heal)); events.append([Ev.MEND, x[i], d[i], i]); continue
			var big := 0.5 if kind[i] in [Kind.GIANT, Kind.CATAPULT, Kind.GENERAL] else 1.0; struck = true
			if z.what == "tower": slow_t[i] = float(P.slow); slow_k[i] = float(P.k) * big; events.append([Ev.ICE, x[i], d[i], i])
			elif z.what == "drill": slow_t[i] = float(P.stun) * big; slow_k[i] = 1.0; cd[i] = maxf(cd[i], float(P.stun) * big); events.append([Ev.ZAP, z.x, z.d, x[i], d[i], 0])
			elif z.what == "foundry": burn_n[i] = int(P.ticks); burn_t[i] = 0.5; burn_d[i] = float(P.burn)
			hurt(i, float(P.dmg), z.x, z.d, -2, 0.35 if z.what == "foundry" else 0.0, true)
		if z.what == "foundry" and wet and not struck and not z.has("P"): side[z.s].arts["foundry"] = minf(side[z.s].arts["foundry"], float(R.skies.spent)); notes.append({"type": "spent", "side": z.s}) # it fell on wet grass and nobody (PG-REQ-312)
	spells = spells.filter(func(z: Dictionary) -> bool: return z.n > 0)
## A watchtower on a ring that is held (PG-REQ-201): it shoots at who comes near and the ring is lost half as fast. It falls with the ring.
func why_not_fort(s: int, i: int) -> String:
	if i < 0 or i >= sites.size() or sites[i].has("ash") or sites[i].own != s or sites[i].fort > 0.0: return "own"
	return "wood" if side[s].stock[Res.WOOD] < float(R.site.fort.wood) else ""
func fort(s: int, i: int) -> String:
	var no := why_not_fort(s, i); if no != "": return no
	side[s].stock[Res.WOOD] -= float(R.site.fort.wood); sites[i].fort = 0.001; sites[i].cd = 0.0; _write(s, ["fort", i]); return ""
func _forts() -> void:
	var F: Dictionary = R.site.fort
	for z: Dictionary in sites:
		if z.fort <= 0.0: continue
		if z.own < 0: z.fort = 0.0; notes.append({"type": "fort_lost", "side": 0 if z.take < 0.0 else 1, "id": sites.find(z)}); continue
		if z.fort < 1.0:
			z.fort = minf(1.0, z.fort + DT / float(F.time))
			if z.fort >= 1.0: notes.append({"type": "fort", "side": z.own, "id": sites.find(z)})
			continue
		z.cd -= DT; if z.cd > 0.0: continue
		var c := []; for j in n: if alive[j] and int(foe[j]) != z.own and not veil[j]: var v := Vector2(x[j], d[j]).distance_to(Vector2(z.x, z.d)); if v < float(F.reach): c.append([v, j])
		if c.is_empty(): z.cd = 0.2; continue
		c.sort(); z.cd = float(F.period)
		for q in int(F.arrows): _shoot(z.x, z.d, 1.2, c[q % c.size()][1], float(F.dmg), 0)
func send(id: int, to: Vector2) -> String: ## peasants put on a node work there, everyone else marches and fights what he meets
	var q: Dictionary = squads[id]; if q.dead: return "dead"
	to = Vector2(clampf(to.x, 0.3 - HALF, HALF - 0.3), clampf(to.y, 1.5, LONG - 1.5)); var nd := node_near(to, q.side) if q.kind == Kind.PEASANT else -1
	if nd >= 0 and q.node != nd and crew(nd) + (q.m as Array).size() > int(R.crew): return "crew"
	q.erase("safe"); q.erase("mend"); q.erase("pale")
	if nd < 0 and q.kind == Kind.PEASANT and can_mend(q.side, to):
		if menders(q.side) + (q.m as Array).size() > int(R.mend.most): return "crew"
		if side[q.side].stock[Res.WOOD] < 10.0: return "wood"
		q.mend = true; q.node = -1; _march_to(q, keeps[q.side])
	elif nd >= 0: _gather(id, nd)
	elif q.kind == Kind.PEASANT and can_fence(q.side, to): q.node = -1; q.pale = to; _march_to(q, to)
	else:
		q.node = -1; var k := keep_at(q.side); var out_ := 1.0 if q.side == 0 else -1.0
		if proven() and absf(to.x - k.x) < 1.9 and (to.y - k.y) * out_ < 2.6: to = Vector2(clampf(k.x + (to.x - k.x) * 1.4, 0.4 - HALF, HALF - 0.4), k.y + out_ * 2.7) # before the gate, not inside the walls
		_march_to(q, to)
	_write(q.side, ["send", id, to.x, to.y]); return ""
## Hands at work with the enemy upon them can be called in under the walls (PG-REQ-308); they go back by themselves when he has gone.
func danger(nd: int, near := 3.5) -> bool:
	var z: Dictionary = nodes[nd]; for i in n: if alive[i] and int(foe[i]) != int(z.side) and kind[i] != Kind.PEASANT and not veil[i] and Vector2(x[i] - z.x, d[i] - z.d).length() < near: return true
	return false
func shelter(s: int, nd: int) -> int:
	if nd < 0 or nd >= nodes.size() or nodes[nd].side != s: return 0
	var c := 0; var dir := 1.0 if s == 0 else -1.0
	for q: Dictionary in squads: if not q.dead and q.side == s and q.kind == Kind.PEASANT and q.node == nd: q.node = -1; q.erase("mend"); q.erase("pale"); q["safe"] = nd; _march_to(q, keeps[s] + Vector2(signf(nodes[nd].x) * 1.2, dir * 0.9)); c += 1
	if c > 0: _write(s, ["safe", nd])
	return c
func _back() -> void:
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.has("safe") or danger(q.safe, 5.5): continue
		var nd: int = q.safe; q.erase("safe"); if nodes[nd].left > 0.0 and crew(nd) + (q.m as Array).size() <= int(R.crew): _gather(id, nd)
func send_all(s: int, to: Vector2) -> int: ## every soldier, side by side round the place
	var l: Array = range(squads.size()).filter(func(id: int) -> bool: return not squads[id].dead and squads[id].side == s and squads[id].kind != Kind.PEASANT and not squads[id].has("stay") and not squads[id].has("sent") and not (s == 1 and goal.type == "lord" and squads[id].kind == Kind.GENERAL)) # the commander who is hunted stays before his keep
	var rank := func(k: int) -> int: return [Kind.GUARD, Kind.GIANT, Kind.LIGHT, Kind.GENERAL, Kind.LANCER, Kind.ARCHER, Kind.CATAPULT].find(k)
	l.sort_custom(func(a: int, b: int) -> bool: var ra: int = rank.call(squads[a].kind); var rb: int = rank.call(squads[b].kind); return ra < rb or ra == rb and a < b)
	var dir := 1.0 if s == 0 else -1.0; to.x = clampf(to.x, 1.9 - HALF, HALF - 1.9)
	for j in l.size(): var row := j / 3; var here := mini(3, l.size() - row * 3); _march_to(squads[l[j]], Vector2(clampf(to.x + dir * (j % 3 - (here - 1) * 0.5) * 1.45, 0.4 - HALF, HALF - 0.4), clampf(to.y - dir * row * 1.0, 1.5, LONG - 1.5)))
	side[s].rally = Vector2(to.x, clampf(to.y - 0.8, 3.0, LONG * 0.5) if s == 0 else LONG - clampf(LONG - to.y - 0.8, 3.0, LONG * 0.5))
	_write(s, ["all", to.x, to.y]); return l.size()
## Men given a new place break off and go; the same order given again, or one hardly different, does not stop a man in the middle of a fight.
func _march_to(q: Dictionary, to: Vector2) -> void:
	var far_ := Vector2(q.gx, q.gd).distance_to(to) > 1.6; q.gx = to.x; q.gd = to.y
	if far_: q.rush = float(R.haste); for i: int in q.m: tgt[i] = -1
func _gather(id: int, nd: int) -> void: var q: Dictionary = squads[id]; q.erase("mend"); q.erase("pale"); q.node = nd; q.gx = nodes[nd].x; q.gd = nodes[nd].d; q.rush = float(R.haste)
func _write(s: int, c: Array) -> void: if s == 0: log.append([tick] + c)
func apply(c: Array) -> void: ## a recorded order
	match c[1]:
		"train": train(0, c[2])
		"cancel": cancel(0, c[2])
		"rise": rise(0, c[2])
		"safe": shelter(0, int(c[2]))
		"trade": trade(0, int(c[2]))
		"news": take_news(0, int(c[2]))
		"fort": fort(0, int(c[2]))
		"cast": cast(0, c[2], Vector2(c[3], c[4]))
		"send": send(int(c[2]), Vector2(c[3], c[4]))
		"all": send_all(0, Vector2(c[2], c[3]))

# ---------------------------------------------------------------- blows
func hurt(i: int, dmg: float, fx: float, fd: float, by: int, push := 0.0, elemental := false) -> void:
	if by == Kind.ARCHER and bush_at(Vector2(x[i], d[i])) >= 0 and rnd() < float(R.blaze.arrow): set_alight(Vector2(x[i], d[i]), 0.0, 1 - int(foe[i]))
	if by >= 0: var s := 1 - int(foe[i]); dmg *= (1.0 + gift(s, "edge")) * beats[by][kind[i]] * (float(R.marks.tower_dmg) if by == Kind.ARCHER and has(s, "tower") else 1.0) * (float(R.marks.foundry_dmg) if by == Kind.CATAPULT and has(s, "foundry") else 1.0) * (float(R.lead.edge) if led(s, Vector2(fx, fd)) else 1.0); dmg *= float(R.lead.ward) if led(1 - s, Vector2(x[i], d[i])) else 1.0
	if by >= 0 and squad[i] >= 0: dmg *= float(R.vets.less[grade(squads[squad[i]])])
	if by >= 0 and lie: var up := above(fx, fd, x[i], d[i]); if up != 0: dmg *= float(R.high.edge) if up > 0 else float(R.high.under)
	var was := alive[i]; super(i, dmg, fx, fd, by, push, elemental)
	if was and not alive[i]:
		var own := int(foe[i]); side[own].lost += 1; if by >= 0 and proven(): _credit(by, 1 - own, Vector2(fx, fd), 3.0 if kind[i] in [Kind.GIANT, Kind.GENERAL, Kind.CATAPULT] else 0.0 if kind[i] == Kind.PEASANT else 1.0)
		if own == 1 and kind[i] == Kind.PEASANT and by >= 0 and duty.get("k", "") == "raid": duty.got += 1
		if kind[i] == Kind.GENERAL: chiefs[own] = -1; side[1 - own].stock[Res.GOLD] += float(R.lead.bounty); notes.append({"type": "lord_fell", "side": own}); if own == 1 and goal.type == "lord": _end(0, "lord")
	elif st[i] == St.HIT and kind[i] == Kind.LANCER: _state(i, St.IDLE) # horsemen ride on
## Men who have fought and lived fight better (PG-REQ-331): what falls to a squad is counted, twice it is raised a grade. Under their own walls, while all is quiet, the hurt recover and the fallen are replaced; the grade stays.
func proven() -> bool: return true
var elites := 0 ## how many of our squads came to the highest grade
func _struck_down(q: Dictionary) -> void: ## the colours of the best are worth gold to whoever takes them (PG-REQ-333)
	if not proven() or grade(q) < 2: return
	side[1 - q.side].stock[Res.GOLD] += float(R.vets.prize); notes.append({"type": "colours", "side": 1 - q.side, "what": kind_name(q.kind)})
func bravest() -> Dictionary: ## our squad that did most, whether it lived or not; nothing if none earned a grade
	var best := {}
	for q: Dictionary in squads: if q.side == 0 and grade(q) > 0 and float(q.won) > float(best.get("won", 0.0)): best = q
	return best
func grade(q: Dictionary) -> int: var w := float(q.get("won", 0.0)); return int(w >= float(R.vets.at[0])) + int(w >= float(R.vets.at[1]))
func _credit(by: int, s: int, p: Vector2, worth: float) -> void: ## to the squad of that arm that stands nearest to where the blow came from
	if worth <= 0.0 or by in [Kind.PEASANT, Kind.GENERAL]: return
	var best := -1; var bv := 1e9
	for j in n: if alive[j] and kind[j] == by and int(foe[j]) == s and squad[j] >= 0: var v := Vector2(x[j], d[j]).distance_to(p); if v < bv: bv = v; best = squad[j]
	if best < 0: return
	var q: Dictionary = squads[best]; var was := grade(q); q["won"] = float(q.get("won", 0.0)) + worth
	if grade(q) > was and grade(q) == 2 and s == 0: elites += 1
	if grade(q) > was: var c := centre(best); notes.append({"type": "raised", "side": s, "id": best, "what": kind_name(q.kind), "grade": grade(q), "x": c.x, "d": c.y})
func worn_out(q: Dictionary) -> bool: ## has it anything to gain by going home
	var c := 0; var h := 0.0
	for i: int in q.m: if alive[i]: c += 1; h += hp[i]
	return c > 0 and h < max_hp(q.side, q.kind) * float(q.size) * 0.97
func _any_foe(p: Vector2, far: float, s: int) -> bool:
	for i in n: if alive[i] and int(foe[i]) == s and kind[i] != Kind.PEASANT and Vector2(x[i], d[i]).distance_to(p) < far: return true
	return false
func _recover() -> void: ## twice a second
	var V: Dictionary = R.vets
	for s in 2:
		var k := keep_at(s); if clock() - float(side[s].struck) < float(V.still) or _any_foe(k, float(V.quiet), 1 - s): continue
		for id in squads.size():
			var q: Dictionary = squads[id]; if q.dead or q.side != s or q.kind == Kind.PEASANT or centre(id).distance_to(k) > float(V.near) or not worn_out(q): continue
			var full := max_hp(s, q.kind); var here := []
			for i: int in q.m:
				if not alive[i]: continue
				here.append(slot[i]); if hp[i] >= full: continue
				hp[i] = minf(full, hp[i] + full * float(V.heal) * 0.5); if tick % 120 == 0: events.append([Ev.MEND, x[i], d[i], i])
			if here.size() >= int(q.size): continue
			q["rest"] = float(q.get("rest", 0.0)) + 0.5; if float(q.rest) < float(V.again): continue
			var cost := price(s, kind_name(q.kind)).map(func(v: Variant) -> float: return ceilf(float(v) / float(q.size) * float(V.share))); if lacks(s, cost) != "": continue
			var sl := 0
			while sl in here: sl += 1
			var o := off(q, sl); var dir := 1.0 if s == 0 else -1.0; var i := spawn(q.kind, s == 1, k.x + o.x, k.y + dir * 0.9, id, sl); if i < 0: continue
			hp[i] = full; q.m.append(i); q.rest = 0.0; _pay(s, cost); events.append([Ev.DROP, k.x, k.y + dir, id]); notes.append({"type": "filled", "side": s, "id": id, "x": k.x, "d": k.y})
## A side that holds no ring while the other holds them all is under siege: its keep shoots half as much and suffers twice.
func sieged(s: int) -> bool:
	if clock() < float(R.site.siege): return false
	for z: Dictionary in sites: if z.own != 1 - s: return false
	return true
func worn() -> float: return 1.0 + maxf(0.0, clock() - float(R.worn.from)) / 60.0 * float(R.worn.grow) ## a long war wears both walls out, so that it ends by a storm and not by the clock (PG-REQ-326)
func batter(s: int, dmg: float, by: int, ux: float, ud: float) -> void: ## a blow on the keep of side s
	if out != Out.RUN: return
	side[s].hp = maxf(0.0, side[s].hp - dmg * worn() * walls[by] * (1.0 + gift(1 - s, "raze")) * (float(R.creeds[creed[1 - s]].get("walls", 1.0)) if creed[1 - s] != "" else 1.0) * (float(R.site.siege_hurt) if side[s].shut else 1.0)); events.append([Ev.GATE, ux, ud, 0, s])
	if clock() - side[s].struck > 12.0: notes.append({"type": "struck", "side": s})
	side[s].struck = clock()
	if side[s].hp <= 0.0: _end(1 - s, "keep")
func _end(s: int, how: String) -> void: if out == Out.RUN: out = Out.WIN if s == 0 else Out.LOSE; why = how; notes.append({"type": "end", "side": s, "why": how})
func _release(i: int) -> void: veil[i] = 0; ran[i] = 0.0; alive[i] = 0; used[i] = 0; free.append(i); squads[squad[i]].m.erase(i)

# ---------------------------------------------------------------- step
func step() -> void:
	tick += 1
	for i in n: px[i] = x[i]; pd[i] = d[i]; pyaw[i] = yaw[i]
	for s in 2: chiefs[s] = chief(s)
	for s in 2: haste_[s] = 1.0 + gift(s, "pace")
	_grid(); _sides_(); _sites_(); _caravan(); _boats(); _forts(); _arts(); _airs(); _tents(); _messenger(); _duty(); _pales(); _loot(); _blaze(); lay_wait(); _lurk(); _men(); _separate(); _shore(); _projectiles(); _stones(); _ends()
	if tick % 60 == 15: _back()
	if tick % 30 == 0: _recover()
	_chronicle()
	if out == Out.RUN: brain.step(self)
func _sides_() -> void:
	if tick % 60 == 30 and clock() >= float(R.brace.from): # the side that has far fewer men trains faster and pays less, until it stands again (PG-REQ-205)
		var m := [RealmBrain.might(self, 0), RealmBrain.might(self, 1)]
		for s in 2: var low: bool = m[s] < m[1 - s] * (float(R.brace.under) + (0.2 if side[s].brace else 0.0)) and m[1 - s] > 10.0; if low != side[s].brace: side[s].brace = low; notes.append({"type": "brace", "side": s, "on": low})
	for s in 2:
		var S: Dictionary = side[s]
		if tick % 60 == 0 and S.line.peasant.is_empty() and count(s, Kind.PEASANT) == 0 and lacks(s, price(s, "peasant")) != "": # nobody left to gather and nothing to pay with: the keep sends out its own people, so no war is ever stuck
			S.line.peasant.append({"what": "peasant", "t": 0.0, "paid": [0, 0, 0]}); notes.append({"type": "alms", "side": s})
		for l: Array in S.line.values():
			if l.is_empty(): continue
			l[0].t += DT * (1.0 + gift(s, "drill")) * (float(R.brace.speed) if S.brace else 1.0)
			if l[0].t >= float(R.train[l[0].what].time):
				var e: Dictionary = l.pop_front(); var id := muster(s, kind_id(e.what)); notes.append({"type": "ready", "side": s, "what": e.what, "id": id})
				if e.what == "peasant": var nd := _want_node(s); if nd >= 0: _gather(id, nd)
		if not S.rise.is_empty():
			S.rise.t += DT
			if S.rise.t >= float(ladder(s).time) and S.age > R.ages.size(): var f: String = S.rise.mark; S.rise = {}; _forged(s, f)
			elif S.rise.t >= float(ladder(s).time): S.marks.append(S.rise.mark); S.age += 1; S.arts[S.rise.mark] = float(R.arts.first); notes.append({"type": "age", "side": s, "mark": S.rise.mark}); S.rise = {}; if has(s, "drill"): _drill(s)
		S.cd -= DT / minf(3.0, worn()); if S.cd <= 0.0 and S.hp > 0.0: _tower(s)
func _drill(s: int) -> void: for i in n: if alive[i] and int(foe[i]) == s and kind[i] != Kind.PEASANT and side[s].marks[-1] == "drill": hp[i] *= float(R.marks.drill_hp)
func _want_node(s: int) -> int: ## new peasants go where the hands and the stores are fewest
	var best := -1; var bv := 1e9
	for i in nodes.size(): if nodes[i].side == s and nodes[i].left > 0.0: var c := crew(i) + (2.0 if nodes[i].what == Res.GOLD else 0.0) + minf(side[s].stock[nodes[i].what] / 60.0, 8.0); if c < bv and crew(i) + 3 <= int(R.crew): bv = c; best = i
	return best
func _tower(s: int) -> void: ## the keep's own archers
	var S: Dictionary = side[s]; var at := keep_at(s); var c := []; var P: Dictionary = R.keep; S_shot = 0
	for j in n: if alive[j] and int(foe[j]) != s and not veil[j]: var v := Vector2(x[j], d[j]).distance_to(at); if v < float(P.reach): c.append([v, j])
	if c.is_empty(): side[s].cd = 0.2; return
	c.sort(); side[s].cd = float(P.period)
	var many := int(P.arrows) + (int(R.marks.tower_arrows) if has(s, "tower") else 0) + int(gift(s, "arrows")); if S.shut: many = ceili(many * float(R.site.siege_arrows))
	for q in many: var t: int = c[q % c.size()][1]; _shoot(at.x + (q % 5 - 2) * 0.3, at.y, 1.5, t, float(P.dmg), 0)
var S_shot := 0
func _shoot(ux: float, ud: float, _h: float, t: int, dmg: float, tier: int) -> void:
	var l := Vector2(x[t] - ux, d[t] - ud).length()
	proj.append({"x0": ux, "d0": ud, "x1": x[t], "d1": d[t], "t": 0.0, "dur": clampf(l / 9.0, 0.18, 0.6), "tgt": t, "gen": gen[t], "dmg": dmg, "h1": 0.45 if kind[t] != Kind.GIANT and kind[t] != Kind.GENERAL else 0.8, "el": El.NONE, "et": 0}); events.append([Ev.SHOT, ux, ud, tier, El.NONE])
func posts() -> Array: return sites.filter(func(z: Dictionary) -> bool: return z.has("post")) ## the camps a war is about: theirs to be burnt, or ours to be kept
func station(s: int, which: Array, men: Array = []) -> void: ## camps that stand from the start, each with its tower and its own men, who never leave it
	for q in which.size():
		var z: Dictionary = sites[int(which[q])]; z.post = true; z.own = s; z.take = 1.0 if s == 0 else -1.0; z.fort = 1.0
		if q >= men.size(): continue
		for k: String in men[q]:
			var id := muster(s, kind_id(k)); var g: Dictionary = squads[id]; var c := centre(id); var by := Vector2(z.x, z.d) - c; g.stay = true; g.gx = z.x; g.gd = z.d
			for i: int in g.m: x[i] += by.x; d[i] += by.y; px[i] = x[i]; pd[i] = d[i]
func _raze(z: Dictionary) -> void:
	z.ash = true; z.own = -1; z.take = 0.0; z.fort = 0.0; tally[0] += 1.0; for g: Dictionary in squads: if g.has("stay") and Vector2(g.gx, g.gd).distance_to(Vector2(z.x, z.d)) < 1.0: g.erase("stay") # whoever is left goes back to the army
	notes.append({"type": "razed", "side": 0, "id": sites.find(z)}); events.append([Ev.BOOM, z.x, z.d, 0])
	if posts().all(func(q: Dictionary) -> bool: return q.has("ash")): _end(0, "raze")
func crown_at() -> Vector2: return Vector2(sites[int(goal.at)].x, sites[int(goal.at)].d) if goal.type == "crown" else Vector2.INF ## the one height a war is about (PG-REQ-355)
func disputed(s: int) -> bool: ## while the other side has men upon it nobody's time runs
	var c := crown_at(); for i in n: if alive[i] and int(foe[i]) != s and kind[i] != Kind.PEASANT and Vector2(x[i], d[i]).distance_to(c) < float(R.site.reach): return true
	return false
func _sites_() -> void:
	if tick == int(float(R.site.from) / DT): notes.append({"type": "ground", "side": -1})
	if tick % 6 == 0:
		for z: Dictionary in sites:
			if z.has("ash"): continue # burnt to the ground: nobody holds it again
			var c := [0, 0]; for i in n: if alive[i] and kind[i] != Kind.PEASANT and Vector2(x[i] - z.x, d[i] - z.d).length() < float(R.site.reach): c[foe[i]] += 1
			if (c[0] > 0) == (c[1] > 0):
				if c[0] == 0: z.take = move_toward(z.take, 0.0 if z.own < 0 else (1.0 if z.own == 0 else -1.0), 0.02)
			else:
				var s := 0 if c[0] > 0 else 1; z.take = clampf(z.take + (6.0 * DT / float(R.site.take)) * (float(R.site.fort.hold) if z.fort >= 1.0 and z.own != s else 1.0) * (1.0 if s == 0 else -1.0), -1.0, 1.0)
				if z.own == 1 - s and z.take * (1.0 if s == 0 else -1.0) >= 0.0: z.own = -1
				if z.own != s and absf(z.take) >= 0.999 and s == 0 and goal.type == "raze" and z.has("post"): _raze(z); continue
				if z.own != s and absf(z.take) >= 0.999: z.own = s; notes.append({"type": "site", "side": s, "id": sites.find(z)}); events.append([Ev.SPOIL, z.x, z.d, 1])
	for s in 2:
		if sieged(s) != side[s].shut: side[s].shut = not side[s].shut; notes.append({"type": "shut" if side[s].shut else "free", "side": s})
		var h := 0
		for z: Dictionary in sites: if z.own == s: h += 1; side[s].stock[Res.GOLD] += float(z.pay) * (1.0 + gift(s, "road")) * DT
		if goal.type == "crown" and sites[int(goal.at)].own == s and not disputed(s):
			tally[s] += DT
			if tally[s] >= float(goal.n): _end(s, "crown")
		if goal.type == "race":
			tally[s] += h * DT
			if tally[s] >= float(goal.n): _end(s, "race")
		var all := h >= (int(goal.n) if s == 0 and goal.type == "hold" and goal.has("n") else sites.size()) and clock() >= hold_from(s); if all: if hold[s] == 0.0: notes.append({"type": "holding", "side": s})
		hold[s] = hold[s] + DT if all else (maxf(0.0, hold[s] - DT * 0.4) if s == 0 and goal.has("n") and goal.type == "hold" else 0.0) # early on the ground only pays; it wins a war that has gone on too long
		if hold[s] >= hold_need(s): _end(s, "sites")

## Grain boats (PG-REQ-289): on open country with a river the enemy's stores come down it. A boat shoots at whoever is near; men of ours who wade up to it slow it down and strip it. Enough of them taken wins, too many let through loses.
var boats: Array = []; var boat_t := -1.0; var sent := 0
func stream(x_: float) -> float: return LONG * 0.5 + lie.slope * x_ + lie.bend * sin(x_ * 0.5) ## the middle of the river
func _boats() -> void:
	if goal.type != "boats": return
	var B: Dictionary = R.boats; if boat_t < 0.0: boat_t = float(goal.first)
	boat_t -= DT
	if boat_t <= 0.0:
		sent += 1; boat_t = float(goal.gap); boats.append({"id": sent, "x": -HALF + 0.8, "d": stream(-HALF + 0.8), "hp": float(B.hp) * float(goal.get("tough", 1.0)), "full": float(B.hp) * float(goal.get("tough", 1.0)), "cd": 1.0, "held": 0, "aim": 0.0}); notes.append({"type": "boat", "side": 1, "x": boats[-1].x, "d": boats[-1].d})
	for b: Dictionary in boats.duplicate():
		var p := Vector2(b.x, b.d); var c := []; b.held = 0
		for i in n:
			if not alive[i] or foe[i] or kind[i] == Kind.PEASANT: continue
			var v := p.distance_to(Vector2(x[i], d[i])); if v < float(B.reach): b.held += _pull(i)
			if v < float(B.shot) and not veil[i]: c.append([v, i])
		b.cd -= DT
		if b.cd <= 0.0 and not c.is_empty(): c.sort(); b.cd = float(B.period); b.aim = atan2(x[c[0][1]] - b.x, b.d - d[c[0][1]]); for q in int(B.arrows): _shoot(b.x, b.d, 1.0, c[q % c.size()][1], float(B.dmg), 0)
		b.hp -= minf(float(b.held), float(B.hands)) * DT
		if b.hp <= 0.0:
			boats.erase(b); hauled[0] += 1; for i in 3: side[0].stock[i] += float(B.load[i])
			notes.append({"type": "boat_us", "side": 0, "x": b.x, "d": b.d, "id": b.id}); events.append([Ev.SPOIL, b.x, b.d, 1]); if hauled[0] >= int(goal.n): _end(0, "boats")
			continue
		var lean := lie.slope + lie.bend * 0.5 * cos(b.x * 0.5); b.snag = maxf(0.0, float(b.get("snag", 0.0)) - DT); b.x += float(B.pace) * (0.0 if b.snag > 0.0 else float(B.drag) if b.held > 0 else 1.0) * DT / sqrt(1.0 + lean * lean); b.d = stream(b.x)
		if b.x > HALF - 0.8:
			boats.erase(b); hauled[1] += 1; for i in 3: side[1].stock[i] += float(B.load[i])
			notes.append({"type": "boat_foe", "side": 1, "x": b.x, "d": b.d, "id": b.id}); if hauled[1] >= int(goal["let"]): _end(1, "boats")
func _pull(_i: int) -> int: return 1 ## how many hands a man is worth beside a boat
## In open country a wagon keeps to a road (PG-REQ-322): across the field through its middle, and whoever takes it drives it down the middle road to his keep. Both are written for our half and turned for theirs.
var wain_road: Array[Vector2] = []; var wain_lane: Array[Vector2] = []
func _wain_lane(s: int) -> Array: return wain_lane.duplicate() if s == 0 else wain_lane.map(func(v: Vector2) -> Vector2: return Vector2(-v.x, LONG - v.y))
func _cart_home(s: int) -> Array: ## from where it stands to the middle, on or back, and then down to the keep
	var c: Vector2 = wain_road[wain_road.size() / 2]; var way: Array = cart.via; var i := way.find(c)
	if i < 0: way = (cart.done as Array).duplicate(); way.reverse(); i = way.find(c)
	return way.slice(0, i + 1) + _wain_lane(s)
func _caravan() -> void:
	if not river.is_empty() or lie and wain_road.is_empty(): return # no road for a wagon across a river or over cliffs
	var C: Dictionary = R.caravan
	if cart.is_empty():
		var was := cart_t; cart_t -= DT
		if was > float(C.warn) and cart_t <= float(C.warn): notes.append({"type": "cart_soon", "side": -1})
		if cart_t > 0.0: return
		var from := 1.0 if carts % 2 == 0 else -1.0; carts += 1; cart = {"x": from * (HALF + 0.9), "d": float(C.d), "own": -1, "take": 0.0, "yaw": -from * PI * 0.5, "from": from, "halt": false, "gone": 0.0}
		if lie:
			var w: Array = wain_road.duplicate()
			if from > 0.0: w.reverse()
			cart.x = w[0].x; cart.d = w[0].y; cart.done = [w.pop_front()]; cart.via = w
		return
	var here := [0, 0]; var p := Vector2(cart.x, cart.d)
	for i in n: if alive[i] and kind[i] != Kind.PEASANT and Vector2(x[i], d[i]).distance_to(p) < float(C.reach): here[foe[i]] += 1
	cart.halt = here[0] + here[1] > 0 if cart.own < 0 else here[1 - int(cart.own)] > 0 # a merchant stops for anyone, a prize only for the enemy
	if (here[0] > 0) != (here[1] > 0):
		var s := 0 if here[0] > 0 else 1; var way := 1.0 if s == 0 else -1.0
		cart.take = clampf(cart.take + DT / float(C.take) * way, -1.0, 1.0)
		if cart.own != s and cart.take * way >= 0.999:
			if cart.has("via"): cart.via = _cart_home(s); cart.done = []
			cart.own = s; cart.halt = false; notes.append({"type": "cart", "side": s}); events.append([Ev.SPOIL, cart.x, cart.d, 1])
	elif here[0] == 0: cart.take = move_toward(cart.take, 0.0 if cart.own < 0 else (1.0 if cart.own == 0 else -1.0), DT * 0.3)
	if cart.halt: return
	var to := Vector2(-cart.from * (HALF + 1.2), C.d) if cart.own < 0 else keep_at(cart.own) + Vector2(0, 1.7 if cart.own == 0 else -1.7)
	if cart.has("via"): to = cart.via[0]
	var v := to - p; var l := v.length(); var turn := atan2(v.x, v.y)
	if l < 0.25 and cart.has("via") and cart.via.size() > 1: cart.done.append(cart.via.pop_front()); return
	if l < 0.1:
		if cart.own >= 0:
			for i in 3: side[cart.own].stock[i] += float(C.load[i])
			notes.append({"type": "cart_home", "side": cart.own, "x": cart.x, "d": cart.d}); hauled[cart.own] += 1
			if goal.type == "carts" and hauled[0] >= int(goal.n): _end(0, "carts")
		cart = {}; cart_t = cart_gap if cart_gap > 0.0 else float(C.every); return
	cart.yaw = lerp_angle(cart.yaw, turn, minf(1.0, DT * 1.6)); v = v / l * minf(l, float(C.pace if cart.own < 0 else C.home) * (1.6 if lie else 1.0) * DT * clampf(cos(angle_difference(cart.yaw, turn)), 0.25, 1.0)); cart.x += v.x; cart.d += v.y; cart.gone += v.length()
func _men() -> void:
	for q: Dictionary in squads:
		if q.dead: continue
		q.rush = maxf(0.0, q.rush - DT); var any := false; var s: int = q.side; var work: bool = q.node >= 0; if work and nodes[q.node].left <= 0.0: q.node = _want_node(s); work = q.node >= 0; if work: _gather(squads.find(q), q.node)
		var ring := 0
		for i: int in q.m:
			if not alive[i]: continue
			any = true; st_t[i] += DT; cd[i] -= DT; ring += 1
			if st[i] == St.HIT: if st_t[i] < 0.30: continue
			if st[i] == St.HIT or st[i] == St.BLOCK and st_t[i] > 0.34: _state(i, St.IDLE)
			if work: _labour(i, q, ring); continue
			if q.has("mend"): _patch(i, q, ring); continue
			if q.has("pale"): _drive(i, q, ring); continue
			if st[i] == St.ATTACK: _strike(i, q); continue
			_soldier(i, q)
		if not any and not q.dead: q.dead = true; _struck_down(q)
## Hired men (PG-REQ-328): in the tents that stand on the open lands a squad waits for whoever keeps the enemy away for a few seconds; then the tents are empty for a while.
var tents := []
func hiring(z: Dictionary) -> bool: return z.t <= 0.0 and not String(war) in (R.hire.never as Array)
func hireling(z: Dictionary) -> String: ## who waits there: the same in the two places that mirror each other
	var l: Array = R.hire.kinds; var i := tents.find(z) % maxi(1, tents.size() / 2); return String(R.hire.late) if clock() > float(R.hire.late_from) and (int(z.n) + i) % 2 == 0 else String(l[(absi(hash(air_seed)) + int(z.n) + i) % l.size()])
func _tents() -> void:
	for z: Dictionary in tents:
		if z.t > 0.0:
			z.t -= DT; if z.t <= 0.0 and hiring(z): notes.append({"type": "tent", "side": -1, "x": z.x, "d": z.d, "what": hireling(z)})
			continue
		if not hiring(z): continue
		var here := [0, 0]; for i in n: if alive[i] and kind[i] != Kind.PEASANT and Vector2(x[i] - z.x, d[i] - z.d).length() < float(R.hire.reach): here[foe[i]] += 1
		if (here[0] > 0) == (here[1] > 0): z.take = move_toward(z.take, 0.0, DT * 0.2) if here[0] == 0 else z.take; continue
		var s := 0 if here[0] > 0 else 1; var what := hireling(z)
		if count(s) + waiting(s) >= int(R.most): continue
		var way := 1.0 if s == 0 else -1.0; z.take = clampf(z.take + DT / float(R.hire.take) * way, -1.0, 1.0)
		if z.take * way < 0.999: continue
		var id := muster(s, kind_id(what)); var q: Dictionary = squads[id]; q.gx = z.x; q.gd = z.d; z.take = 0.0; z.t = float(R.hire.every); z.n += 1
		for i: int in q.m:
			var o := off(q, slot[i]); var p := lie.open(Vector2(z.x + o.x, z.d + o.y)); x[i] = p.x; d[i] = p.y; px[i] = p.x; pd[i] = p.y
		notes.append({"type": "hired", "side": s, "x": z.x, "d": z.d, "what": what})
## Hands put on their own keep mend its walls with wood (PG-REQ-327). They rest while it is being struck, and the more a long war has worn the walls the less it helps.
func can_mend(s: int, to: Vector2) -> bool: return R.has("mend") and side[s].hp < side[s].full - 1.0 and to.distance_to(keep_at(s)) < float(R.mend.near)
func menders(s: int) -> int:
	var c := 0
	for q: Dictionary in squads: if not q.dead and q.side == s and q.has("mend"): c += (q.m as Array).size()
	return c
func _patch(i: int, q: Dictionary, r: int) -> void:
	var s: int = q.side; var S: Dictionary = side[s]; var k := keep_at(s); var a := (float(r) - 2.0) * 0.55 + (0.28 if squads.find(q) % 2 else -0.28) + (PI * 0.5 if s == 0 else -PI * 0.5)
	var to := k + Vector2(cos(a) * 2.0, sin(a) * 1.35); if lie: to = lie.open(to)
	if S.hp >= S.full - 0.5 or S.stock[Res.WOOD] < 0.5:
		notes.append({"type": "mended", "side": s, "whole": S.hp >= S.full - 0.5}); var id := squads.find(q); q.erase("mend"); var nd := _want_node(s); if nd >= 0: _gather(id, nd)
		return
	if _go(i, to, 1.0): return
	yaw[i] = lerp_angle(yaw[i], atan2(k.x - x[i], d[i] - k.y), 0.1)
	if clock() - float(S.struck) < float(R.mend.still): return
	if st[i] != St.ATTACK or st_t[i] >= float(K[Kind.PEASANT].total): _state(i, St.ATTACK)
	var g := minf(float(R.mend.hp) * DT / worn(), float(S.full) - float(S.hp)); S.hp += g; S.stock[Res.WOOD] -= minf(S.stock[Res.WOOD], g * worn() * float(R.mend.wood))
## Soldiers who stand on the other side's field, wood or mine with none of his soldiers near carry off what he has in store (PG-REQ-342).
var looted := [0.0, 0.0] ## how much each side has carried off
func _loot() -> void:
	if not R.has("loot") or String(war) in (R.loot.never as Array): return
	var L: Dictionary = R.loot
	for z: Dictionary in nodes:
		var own: int = z.side; var in_ := 0; var held_ := 0; var was_ := z.has("rob"); z.erase("rob"); z["rob_t"] = maxf(0.0, float(z.get("rob_t", 0.0)) - DT)
		for i in n:
			if not alive[i] or kind[i] == Kind.PEASANT: continue
			var l := Vector2(x[i] - z.x, d[i] - z.d).length(); if int(foe[i]) != own: in_ += int(l < float(L.reach)) 
			else: held_ += int(l < float(L.guard))
		if in_ < int(L.men) or held_ > 0: continue
		var much := minf(float(L.rate) * DT, float(side[own].stock[z.what])); var tale_ := float(L.rate) * DT if goal.type == "plunder" else much; if tale_ <= 0.0: continue # where it is the aim of the war, what is spoilt counts as well
		side[own].stock[z.what] -= much; side[1 - own].stock[z.what] += much; looted[1 - own] += tale_ * (float(goal.get("his", 1.0)) if own == 0 else 1.0); z["rob"] = 1 - own
		if not was_ and z.rob_t <= 0.0: z.rob_t = 25.0; notes.append({"type": "loot", "side": 1 - own, "x": z.x, "d": z.d, "what": z.what})
	if goal.type == "plunder" and out == Out.RUN: for s in 2: if looted[s] >= float(goal.n): _end(s, "plunder"); break
## Hands put on open ground drive sharpened stakes into it for wood (PG-REQ-340): a gallop ends there and costs the horse dearly, men on foot get through slowly, and all of it wears the stakes down.
var pales := [] ## {x, d, s, hp, t (0 to 1: how far it is built)}
func can_fence(s: int, to: Vector2) -> bool:
	if not R.has("fence") or not proven() or lie == null: return false
	var F: Dictionary = R.fence; if side[s].stock[Res.WOOD] < float(F.wood) or lie.at(to.x, to.y) < -0.2 or lie.open(to).distance_to(to) > 0.25: return false
	for k in 2: if to.distance_to(keep_at(k)) < 2.8: return false
	if pales.any(func(f: Dictionary) -> bool: return Vector2(f.x, f.d).distance_to(to) < 1.5): return false
	return pales.filter(func(f: Dictionary) -> bool: return f.s == s).size() + squads.filter(func(q: Dictionary) -> bool: return not q.dead and q.side == s and q.has("pale") and _pale_at(q.pale) < 0).size() < int(F.most)
func _pale_at(p: Vector2) -> int:
	for j in pales.size(): if Vector2(pales[j].x, pales[j].d).distance_to(p) < 0.05: return j
	return -1
func _drive(i: int, q: Dictionary, r: int) -> void:
	var s: int = q.side; var p: Vector2 = q.pale; var to: Vector2 = lie.open(p + Vector2((r - 2) * 0.42, -0.62 if s == 0 else 0.62))
	if _go(i, to, 1.0): return
	yaw[i] = lerp_angle(yaw[i], 0.0 if s == 1 else PI, 0.1)
	if st[i] != St.ATTACK or st_t[i] >= float(K[Kind.PEASANT].total): _state(i, St.ATTACK)
	if r != 1: return
	var j := _pale_at(p); var done := false
	if j < 0:
		if side[s].stock[Res.WOOD] >= float(R.fence.wood): side[s].stock[Res.WOOD] -= float(R.fence.wood); pales.append({"x": p.x, "d": p.y, "s": s, "hp": float(R.fence.hp), "t": 0.0})
		else: done = true
	else:
		pales[j].t = minf(1.0, pales[j].t + DT / float(R.fence.secs)); done = pales[j].t >= 1.0
		if done: notes.append({"type": "pale", "side": s, "x": p.x, "d": p.y})
	if done: q.erase("pale"); var nd := _want_node(s); if nd >= 0: _gather(squads.find(q), nd)
func _pales() -> void:
	var F: Dictionary = R.get("fence", {})
	for f: Dictionary in pales.duplicate():
		if f.t < 1.0:
			if not squads.any(func(q: Dictionary) -> bool: return not q.dead and q.has("pale") and (q.pale as Vector2).distance_to(Vector2(f.x, f.d)) < 0.05): pales.erase(f)
			continue
		for i in n:
			if not alive[i] or int(foe[i]) == int(f.s) or kind[i] == Kind.PEASANT or absf(x[i] - f.x) > float(F.wide) or absf(d[i] - f.d) > float(F.deep): continue
			if slow_t[i] <= 0.2: slow_t[i] = 0.2; slow_k[i] = float(F.slow)
			f.hp -= DT * float(F.heavy if kind[i] in [Kind.GIANT, Kind.CATAPULT] else F.worn)
			if kind[i] == Kind.LANCER and ran[i] >= float(R.ride.from) * 0.6: ran[i] = 0.0; f.hp -= float(F.horse); notes.append({"type": "pale_hit", "side": f.s, "x": x[i], "d": d[i]}); hurt(i, max_hp(int(foe[i]), Kind.LANCER) * float(F.dmg), f.x, f.d, -1, 0.5)
		if f.hp <= 0.0: pales.erase(f); notes.append({"type": "pale_down", "side": f.s, "x": f.x, "d": f.d})
func _labour(i: int, q: Dictionary, r: int) -> void:
	var nd: Dictionary = nodes[q.node]; var a := (slot[i] + int(q.get("spot", 0)) * 3) * TAU / 9.0 + (0.3 if q.side == 0 else 0.3 + PI)
	var to := Vector2(nd.x + cos(a) * 0.62, nd.d + sin(a) * 0.62)
	if r == 1 and not q.has("spot") or q.get("spot_of", -1) != q.node: q.spot = _spot(q); q.spot_of = q.node
	if _go(i, to, 1.0): return
	yaw[i] = lerp_angle(yaw[i], atan2(nd.x - x[i], d[i] - nd.d), 0.1)
	if st[i] != St.ATTACK or st_t[i] >= float(K[Kind.PEASANT].total): _state(i, St.ATTACK) # swings his tool
	var g: float = float(R.gather[nd.what]) * DT * (float(R.marks.market) if has(q.side, "market") else 1.0) * (1.0 + gift(q.side, "till")) * meagre; g *= RealmBrain.LAZY if q.side == 1 and brain.level == 0 else 1.0; g = minf(g, nd.left); nd.left -= g; side[q.side].stock[nd.what] += g; side[q.side].mined += g
func _spot(q: Dictionary) -> int: # three squads share a node, a third of the ring each
	var had := []; for o: Dictionary in squads: if not o.dead and not is_same(o, q) and o.node == q.node and o.get("spot_of", -1) == q.node: had.append(o.spot)
	for j in 3: if not j in had: return j
	return 0
# ---- the river
func _shallow(px_: float) -> float: ## the ford this place lies in, or INF
	for f: float in river.fords: if absf(px_ - f) < float(river.wide): return f
	return INF
func _bank(pd_: float) -> int: var o := pd_ - LONG * 0.5; return 0 if absf(o) < float(river.half) else (1 if o > 0.0 else -1) ## near side -1, far side 1, in the water 0
func parted(a: Vector2, b: Vector2) -> bool: return lie.apart(a, b) if lie else not river.is_empty() and _bank(a.y) * _bank(b.y) < 0 ## on opposite banks
func dry(p: Vector2, s: int) -> Vector2: ## nobody can be told to stand in deep water: he stops on his own bank
	if lie: return lie.open(p)
	if river.is_empty() or _bank(p.y) != 0 or _shallow(p.x) != INF: return p
	return Vector2(p.x, LONG * 0.5 + (float(river.half) + 0.15) * (-1.0 if s == 0 else 1.0))
func _way(p: Vector2, to: Vector2) -> Vector2: ## the next place to walk to when the river lies between: down to the nearest ford, then straight over
	if river.is_empty(): return to
	var a := _bank(p.y); var b := _bank(to.y); var here := _shallow(p.x); var w: float = river.wide; var over := float(river.half) + 0.12
	if a == b and a != 0: return to
	if a == 0 and here != INF: return to if b == 0 and _shallow(to.x) == here else Vector2(clampf(p.x, here - w * 0.72, here + w * 0.72), LONG * 0.5 + over * (b if b != 0 else (1 if p.y > LONG * 0.5 else -1)))
	var f := INF; var fv := INF
	for q: float in river.fords: var v := p.distance_to(Vector2(q, LONG * 0.5)) + Vector2(q, LONG * 0.5).distance_to(to) + (50.0 if b == 0 and _shallow(to.x) != q else 0.0); if v < fv: fv = v; f = q
	var lane := clampf(p.x, f - w * 0.72, f + w * 0.72)
	if absf(p.x - f) < w * 0.8: return to if b == 0 else Vector2(lane, LONG * 0.5 + over * b)
	return Vector2(lane, LONG * 0.5 + over * (a if a != 0 else (1 if p.y > LONG * 0.5 else -1)))
func above(ax: float, ad: float, bx: float, bd: float) -> int: ## 1 when the first place commands the second, -1 when it lies below it
	if not lie: return 0
	var v := lie.at(ax, ad) - lie.at(bx, bd); return 1 if v > RISE else (-1 if v < -RISE else 0)
func _turning(i: int, to: Vector2) -> Vector2: ## each man keeps his next turning and looks again now and then
	var p := Vector2(x[i], d[i]); var had := Vector2(aim_x[i], aim_d[i]); var v := Vector2(via_x[i], via_d[i])
	if tick < via_t[i] and had.distance_squared_to(to) < 0.36: if v == had: return to
	if tick >= via_t[i] or had.distance_squared_to(to) >= 0.36 or p.distance_squared_to(v) < 0.05:
		v = lie.way(p, to); aim_x[i] = to.x; aim_d[i] = to.y; if v == to: v = Vector2(aim_x[i], aim_d[i])
		via_x[i] = v.x; via_d[i] = v.y; via_t[i] = tick + 26 + i % 11
	return v
func _cliffs() -> void: ## nobody is pushed through rock: he slides along it, or stays where he was
	for i in n:
		if not alive[i] or not lie.closed(x[i], d[i]) or _flies(i): continue
		if not lie.closed(x[i], pd[i]): d[i] = pd[i]
		elif not lie.closed(px[i], d[i]): x[i] = px[i]
		elif not lie.closed(px[i], pd[i]): x[i] = px[i]; d[i] = pd[i]
		else: var p := lie.open(Vector2(x[i], d[i])); x[i] = move_toward(x[i], p.x, 0.12); d[i] = move_toward(d[i], p.y, 0.12)
func _flies(_i: int) -> bool: return false
func _shore() -> void: ## whoever is pushed into deep water is back on the bank or in the shallows at once
	if lie: _cliffs(); return
	if river.is_empty(): return
	for i in n:
		if not alive[i] or _bank(d[i]) != 0 or _shallow(x[i]) != INF: continue
		var up := float(river.half) - absf(d[i] - LONG * 0.5); var side_ := INF; var f0 := 0.0
		for f: float in river.fords: if absf(x[i] - f) - float(river.wide) < side_: side_ = absf(x[i] - f) - float(river.wide); f0 = f
		if side_ < up: x[i] = f0 + signf(x[i] - f0) * (float(river.wide) - 0.01)
		else: d[i] = LONG * 0.5 + signf(d[i] - LONG * 0.5) * (float(river.half) + 0.01) if d[i] != LONG * 0.5 else LONG * 0.5 - float(river.half) - 0.01
func _go(i: int, to: Vector2, k: float) -> bool: ## one step towards a place, round the keeps; false when he stands on it
	to = _turning(i, to) if lie else _way(Vector2(x[i], d[i]), to)
	var dx := to.x - x[i]; var dd := to.y - d[i]; var l := sqrt(dx * dx + dd * dd)
	if l < (0.09 if st[i] == St.MOVE else 0.30): return false
	var v: float = float(K[kind[i]].speed) * k * (haste_[foe[i]] if kind[i] != Kind.PEASANT else 1.0) * (1.0 - slow_k[i] if slow_t[i] > 0.0 else 1.0) * (0.96 + 0.08 * float(i % 7) / 6.0); if kind[i] == Kind.LANCER and ran[i] > float(R.ride.from) * 0.5: v *= float(R.ride.swift)
	if lie and lie.river and lie.at(x[i], d[i]) < -0.30: v *= 0.68 # wading
	var m := minf(v * DT, l); ran[i] += m; var vx := dx / l; var vd := dd / l
	for s in 2:
		var at := keep_at(s); var ax := x[i] + vx * 0.3 - at.x; var ad := d[i] + vd * 0.3 - at.y
		if absf(ax) < float(R.keep.wide) and absf(ad) < float(R.keep.deep): vx = signf(ax if absf(ax) > 0.05 else (1.0 if i % 2 else -1.0)); vd = 0.35 * (1.0 if s == 0 else -1.0); break
	x[i] = clampf(x[i] + vx * m, -HALF, HALF); d[i] = clampf(d[i] + vd * m, 0.2, LONG - 0.2); spd[i] = v
	if st[i] != St.MOVE: _state(i, St.MOVE)
	_turn(i, atan2(vx, -vd), 8.0); return true
func _seek(i: int, r: float) -> int:
	if kind[i] != Kind.ARCHER: return _nearest(i, r, 1 - int(foe[i]), 9.0)
	var best := -1; var bv := 1e9 # archers spread their arrows, and take the kind they are good against first
	var ux := x[i]; var ud := d[i]; var fi := foe[i]; var row: Array = beats[Kind.ARCHER]
	for j in n:
		if foe[j] == fi or not alive[j] or veil[j]: continue
		var dd := d[j] - ud; if absf(dd) >= r: continue
		var dx := x[j] - ux; var l := sqrt(dx * dx + dd * dd); if l >= r: continue
		var v: float = l + 0.4 * ((i + j) % 3) - 0.5 * float(row[kind[j]])
		if v < bv: bv = v; best = j
	return best
func _soldier(i: int, q: Dictionary) -> void:
	var k := kind[i]; var P: Dictionary = K[k]; var s: int = q.side; var shoots := k == Kind.ARCHER; var engine := k == Kind.CATAPULT; var reach := float(P.range) * (float(R.skies.bow) if shoots and air == "fog" else 1.0)
	var t := tgt[i]; if t >= 0 and not alive[t]: t = -1
	if q.rush <= 0.0 and (tick + i) % 8 == 0: t = _seek(i, 0.8 if k == Kind.PEASANT else float(R.lurk.spring) if q.get("hid", false) else maxf(float(R.sight), reach if not engine else 0.0))
	var goal := dry(Vector2(q.gx, q.gd) + off(q, slot[i]), s); var here := Vector2(x[i], d[i])
	if t >= 0 and parted(here, Vector2(x[t], d[t])) and here.distance_to(Vector2(x[t], d[t])) > reach: t = -1 # nobody runs round by the ford after a man on the other bank
	if engine: tgt[i] = t; _engine(i, q, goal); return
	# sent against the keep (PG-REQ-231): nobody who has reached the wall leaves it to run after villagers, and a giant who can reach it strikes it whoever stands about him
	var e := 1 - s; var at := keep_at(e); var gate := Vector2(absf(here.x - at.x) - float(R.keep.wide), absf(here.y - at.y) - float(R.keep.deep)); var gap := Vector2(maxf(0.0, gate.x), maxf(0.0, gate.y)).length()
	var siege := Vector2(q.gx, q.gd).distance_to(at) < 3.0 and k != Kind.PEASANT; var touches := siege and gap < reach * (0.8 if shoots else 1.0) + 0.12
	if siege and t >= 0 and (kind[t] == Kind.PEASANT and (touches or k == Kind.GIANT) and here.distance_to(Vector2(x[t], d[t])) >= reach + float(K[kind[t]].radius) + 0.05 or k == Kind.GIANT and touches): t = -1
	tgt[i] = t
	if t >= 0 and q.rush <= 0.0:
		var l := here.distance_to(Vector2(x[t], d[t])); var near := reach + float(K[kind[t]].radius) + 0.05
		if shoots and lie: near += float(R.high.reach) * above(here.x, here.y, x[t], d[t])
		if l < near:
			_face(i, t, 9.0)
			if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(P.period) * (0.95 + 0.1 * rnd())
			elif st[i] == St.MOVE: _state(i, St.IDLE if k != Kind.GUARD else St.BRACE)
			return
		if here.distance_to(goal) < 4.4 or l < 1.2: _go(i, Vector2(x[t], d[t]), 1.0); return
	if siege and (touches or q.rush <= 0.0):
		if touches:
			_turn(i, atan2(at.x - x[i], d[i] - at.y), 7.0); tgt[i] = -1
			if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(P.period) * (0.95 + 0.1 * rnd())
			elif st[i] == St.MOVE: _state(i, St.IDLE)
			return
		_go(i, Vector2(clampf(x[i], at.x - 1.0, at.x + 1.0), at.y), 1.0); return
	if _go(i, goal, 1.0): return
	ran[i] = 0.0
	if st[i] == St.MOVE or st[i] == St.BRACE: _state(i, St.IDLE)
	_turn(i, PI if s == 0 else 0.0, 4.0)
func _strike(i: int, q: Dictionary) -> void:
	var k := kind[i]; var P: Dictionary = K[k]; var t := tgt[i]; if t >= 0 and not alive[t]: t = -1
	if k == Kind.ARCHER:
		if t >= 0 and st_t[i] < 0.45: _face(i, t, 12.0)
		if not fired[i] and st_t[i] >= 0.45:
			fired[i] = 1
			if t >= 0: _shoot(x[i] + sin(yaw[i]) * 0.2, d[i] - cos(yaw[i]) * 0.2, 0.5, t, _might(i), 1)
			elif Vector2(q.gx, q.gd).distance_to(keep_at(1 - q.side)) < 3.0: _at_wall(i, q, float(P.dmg))
		if st_t[i] >= 1.0: _state(i, St.IDLE)
		return
	if k == Kind.CATAPULT: _engine(i, q, Vector2.ZERO); return
	if t >= 0 and st_t[i] < float(P.contact) * 0.8: _face(i, t, 8.0)
	if not fired[i] and st_t[i] >= float(P.contact):
		fired[i] = 1
		if k == Kind.GIANT:
			var sx := x[i] + sin(yaw[i]) * 0.7; var sd := d[i] - cos(yaw[i]) * 0.7; events.append([Ev.SLAM, sx, sd, 0]); if t < 0: _at_wall(i, q, float(P.dmg))
			for j in n: if alive[j] and foe[j] != foe[i] and (x[j] - sx) ** 2 + (d[j] - sd) ** 2 < 0.6: hurt(j, _might(i), x[i], d[i], k, 0.5)
		elif k == Kind.GENERAL:
			events.append([Ev.SWEEP, x[i], d[i], yaw[i]]); if t < 0: _at_wall(i, q, float(P.dmg))
			for j in n: if alive[j] and foe[j] != foe[i]: var v := Vector2(x[j] - x[i], d[j] - d[i]); if v.length() < float(R.lead.reach) and absf(angle_difference(yaw[i], atan2(v.x, -v.y))) < deg_to_rad(float(R.lead.arc) * 0.5): hurt(j, float(P.dmg), x[i], d[i], k, 0.4)
		elif t >= 0:
			if Vector2(x[t] - x[i], d[t] - d[i]).length() < float(P.range) + float(K[kind[t]].radius) + 0.25: _ride(i, t) if k == Kind.LANCER else hurt(t, _might(i), x[i], d[i], k, 0.14)
		elif k != Kind.PEASANT: _at_wall(i, q, float(P.dmg))
	if st_t[i] >= float(P.total): _state(i, St.IDLE)
func _at_wall(i: int, q: Dictionary, dmg: float) -> void:
	var at := keep_at(1 - q.side); if Vector2(x[i], d[i]).distance_to(at) > 5.6: return
	var px_ := clampf(x[i], at.x - float(R.keep.wide), at.x + float(R.keep.wide)); var pd_ := at.y + float(R.keep.deep) * (1.0 if q.side == 1 else -1.0)
	if kind[i] == Kind.ARCHER: proj.append({"x0": x[i], "d0": d[i], "x1": px_, "d1": pd_, "t": 0.0, "dur": 0.4, "tgt": i, "gen": -1, "dmg": 0.0, "h1": 1.0, "el": El.NONE, "et": 0}); events.append([Ev.SHOT, x[i], d[i], 1, El.NONE])
	batter(1 - q.side, dmg, kind[i], px_, pd_)
func _engine(i: int, q: Dictionary, goal: Vector2) -> void: ## the stone thrower stops to shoot: the keep first when it was sent there, then the thickest crowd
	var P: Dictionary = K[Kind.CATAPULT]; var here := Vector2(x[i], d[i])
	if st[i] == St.ATTACK:
		var o: Vector2 = q.aim; _turn(i, atan2(o.x - x[i], d[i] - o.y), 6.0)
		if not fired[i] and st_t[i] >= 0.65: fired[i] = 1; stones.append({"x0": x[i] - sin(yaw[i]) * 0.53, "d0": d[i] + cos(yaw[i]) * 0.53, "x1": o.x, "d1": o.y, "t": 0.0, "dur": clampf(o.distance_to(here) / 6.0, 0.55, 1.0), "side": q.side, "wall": q.get("wall", false)}); events.append([Ev.THROW, x[i], d[i], i])
		if st_t[i] >= 1.3: _state(i, St.IDLE)
		return
	if q.rush <= 0.0 and cd[i] <= 0.0:
		var at := keep_at(1 - q.side); var aim := Vector2.INF; q.wall = false
		if here.distance_to(at) < float(P.range): aim = at; q.wall = true
		else:
			var bv := 0.0
			for j in n:
				if not alive[j] or foe[j] == foe[i] or veil[j]: continue
				var p := Vector2(x[j], d[j]); var l := here.distance_to(p); if l > float(P.range) or l < float(P.min): continue
				var c := 0.0; for e in n: if alive[e] and foe[e] == foe[j] and absf(x[e] - p.x) < 0.7 and absf(d[e] - p.y) < 0.7: c += 1.0
				if c > bv: bv = c; aim = p
		if aim != Vector2.INF: q.aim = aim; _state(i, St.ATTACK); cd[i] = float(P.period); return
		cd[i] = 0.3
	if _seek(i, float(P.range) * 0.9) >= 0 and q.rush <= 0.0 or not _go(i, goal, 1.0): if st[i] == St.MOVE: _state(i, St.IDLE)
func _stones() -> void:
	var w := 0
	for p: Dictionary in stones:
		p.t += DT
		if p.t < p.dur: stones[w] = p; w += 1; continue
		events.append([Ev.BOOM, p.x1, p.d1, 0]); var P: Dictionary = K[Kind.CATAPULT]; set_alight(Vector2(p.x1, p.d1), 0.3, p.side)
		if p.wall: batter(1 - p.side, float(P.dmg) * (float(R.marks.foundry_dmg) if has(p.side, "foundry") else 1.0), Kind.CATAPULT, p.x1, p.d1)
		for j in n: if alive[j] and int(foe[j]) != p.side and (x[j] - p.x1) ** 2 + (d[j] - p.d1) ** 2 < float(P.splash) ** 2: hurt(j, float(P.dmg), p.x1, p.d1 - 0.05, Kind.CATAPULT, 1.2)
	stones.resize(w)
## How the war went (PG-REQ-316): every five seconds the strength of both armies is written down, and when an age, an armoury or a sky changed.
const BEAT := 300
var chron: Array = []; var chron_marks: Array = []; var chron_was: Array = []
func _chronicle() -> void:
	if tick % BEAT != 1: return
	var now := [int(side[0].age), int(side[1].age), crafts(0).size(), crafts(1).size(), air]
	if not chron_was.is_empty():
		for s in 2:
			if now[s] > chron_was[s]: chron_marks.append([chron.size(), "age", s])
			if now[2 + s] > chron_was[2 + s]: chron_marks.append([chron.size(), "forge", s])
		if now[4] != chron_was[4] and air != "": chron_marks.append([chron.size(), air, -1])
	chron_was = now; chron.append([int(brain.might(self, 0)), int(brain.might(self, 1))])
func turning_point() -> Array: ## [side that bled, when it began, whether it stayed behind ever after]; nothing if no fight stands out
	var best := 0.0; var at := -1; var s := 0 if out != Out.WIN else 1; var top := 1.0
	for v: Array in chron: top = maxf(top, float(v[s]))
	for i in chron.size() - 1:
		var j := mini(i + 6, chron.size() - 1); var fell := float(chron[i][s] - chron[j][s]) - 0.7 * maxf(0.0, float(chron[i][1 - s] - chron[j][1 - s]))
		if fell > best: best = fell; at = i
	if at < 0 or best < top * 0.18: return []
	var rest := chron.slice(mini(at + 6, chron.size() - 1)); return [s, at, chron[at][s] >= chron[at][1 - s] * 0.9 and rest.all(func(v: Array) -> bool: return v[s] < v[1 - s])]
func verdict(g: Array) -> float: ## who has done better at sundown (PG-REQ-313): the share of the rings and what is left of the walls weigh alike; above nothing is ours
	return float(g[0] - g[1]) / maxf(1.0, float(sites.size())) + side[0].hp / float(side[0].full) - side[1].hp / float(side[1].full)
func _ends() -> void:
	live_foe = 0; live_friend = 0
	for i in n:
		if not used[i]: continue
		flash[i] = maxf(0.0, flash[i] - DT * 6.5)
		if alive[i]: live_foe += foe[i]; live_friend += 1 - foe[i]; continue
		st_t[i] += DT; x[i] += kx[i] * DT; d[i] += kd[i] * DT; kx[i] *= 0.9; kd[i] *= 0.9
		if st_t[i] > CORPSE + 0.6: _release(i)
	if clock() >= float(R.worn.from) and clock() - DT < float(R.worn.from): notes.append({"type": "worn", "side": 0})
	if goal.type == "guard":
		if posts().all(func(z: Dictionary) -> bool: return z.own != 0): _end(1, "guard")
		elif clock() >= float(goal.secs): _end(0, "guard")
	if goal.type == "last" and clock() >= float(goal.secs): _end(0, "last")
	if clock() >= float(R.limit) and out == Out.RUN and goal.type == "plunder": _end(0 if looted[0] > looted[1] else 1, "plunder")
	if clock() >= float(R.limit) and out == Out.RUN and goal.type in ["race", "crown"]: _end(0 if tally[0] > tally[1] else 1, goal.type)
	if clock() >= float(R.limit) and out == Out.RUN and not goal.type in ["keep", "last"]: _end(1, "late")
	if clock() >= float(R.limit) and out == Out.RUN: # the sun goes down: ground first, then walls
		var g := [0, 0]; for z: Dictionary in sites: if z.own >= 0: g[z.own] += 1
		_end(0 if verdict(g) > 0.0 else 1, "time")

func state_hash() -> int: return hash([tick, n, x, d, hp, st, alive, rng_state, side, sites, hold, out, cart, cart_t, ash])
# ---------------------------------------------------------------- snapshot
const FORM := 1 ## raise it when an unfinished battle of an older version can no longer be carried on (PG-REQ-298)
func freeze() -> String:
	var v := Battle._vars(self, ["cfg", "K", "R", "events", "notes", "beats", "walls", "brain", "lie"]); return Marshalls.raw_to_base64(var_to_bytes({"v": 1, "form": FORM, "sim": v, "brain": Battle._vars(brain, [])}).compress(FileAccess.COMPRESSION_DEFLATE))
static func thaw(text: String, conf: Dictionary) -> Realm:
	var raw := Marshalls.base64_to_raw(text).decompress_dynamic(8 << 20, FileAccess.COMPRESSION_DEFLATE); if raw.is_empty(): return null
	var o: Variant = bytes_to_var(raw); if not o is Dictionary or o.get("v") != 1 or o.get("form", FORM) != FORM or not o.get("sim") is Dictionary: return null
	var r := Realm.new(conf, 1, "boom", String(o.sim.get("land", "vale"))); Battle._put(r, o.sim); Battle._put(r.brain, o.brain); return r
