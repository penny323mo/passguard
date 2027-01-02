extends Node3D
## The game: menus, one battle at a time, results and saving. The M0 stress scene (main.gd) is only reached through its test routes.
enum At { MENU, COUNT, BATTLE, PAUSE, OVER }
var arg := {"mode": "play", "out": "", "scale": "1.0", "x": "", "phone": "0", "seed": ""}
var conf: Dictionary; var stages: Dictionary; var save: SaveData; var opt := {"sound": true, "music": true, "flash": false, "vibrate": true, "shake": true, "hand": false, "speed": 1}
const DOOR := Vector3(0, 0.1, 0.70) ## the enemy's gate, seen in attack mode
var env: BattleEnv; var crowd: CrowdR3; var fx: Fx; var litter: Litter; var machines: Machines; var cam: Camera3D; var layer: CanvasLayer; var menus: Menus; var hud: Hud; var sfx: Sfx; var tele := Telemetry.new()
var b: Battle; var at := At.MENU; var acc := 0.0; var held := -1; var laying := false; var grab := Vector2.ZERO; var count := 0.0; var over_t := 0.0; var speed := 1; var replay: Array = []; var replay_i := -1; var partial := false; var show_bot: Bot; var low := 0.0; var snap := 0.0; var step_us := 0.0; var bot: Bot; var counted := 0; var fresh := false; var scrim: TextureRect; var stage_id := ""; var war: Campaign; var gain := {}; var casting := false; var grid_on := 0.0; var run: Expedition

func _fence_spot(r: Realm, h: RealmHud, f: Callable) -> Array: ## for the browser tests: where a finger let go would mean "stakes here"
	for y in [0.52, 0.46, 0.58, 0.40]: for x in [0.5, 0.4, 0.6, 0.3, 0.7]: var p := Vector2(h.size.x * x, h.size.y * y); if h.over(p) == "" and r.can_fence(0, arena.goal(p)) and r.node_near(arena.goal(p), 0) < 0 and not range(r.squads.size()).any(func(i: int) -> bool: return not r.squads[i].dead and r.centre(i).distance_to(arena.goal(p)) < 2.5): return f.call(p)
	return []
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("=", true, 1); arg[p[0]] = p[1] if p.size() > 1 else "1"
	var Stress := load("res://main.gd")
	if arg.mode in ["bench", "demo", "stress"] or arg.has("dense") or arg.has("auto") or arg.has("skip") or not Stress.again.is_empty(): var m: Node3D = Stress.new(); add_child(m); set_process(false); set_process_unhandled_input(false); return
	if arg.phone == "1": get_window().borderless = true; get_window().size = Vector2i(1206, 2622); get_window().position = Vector2i.ZERO
	conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); stages = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json")); HardStage.add(stages); save = SaveData.load_from(Platform.load_save()); opt.merge(save.body.settings, true); open_war()
	_scene("forest"); crowd = CrowdR3.new(UnitAssets.all()); add_child(crowd); fx = Fx.new(); add_child(fx); litter = Litter.new(fx.ar.mesh); add_child(litter); machines = Machines.new(); add_child(machines); sfx = Sfx.new(); add_child(sfx); sfx.options(opt.sound, opt.music); Platform.vibration = opt.vibrate
	if arg.has("calm"): opt.flash = true # pictures for FX-03
	_calm()
	cam = Camera3D.new(); cam.keep_aspect = Camera3D.KEEP_HEIGHT; cam.near = 1.0; cam.far = 60.0; add_child(cam); sfx.cam = cam; cam.current = true; fx.cam = cam; get_viewport().size_changed.connect(_frame); get_viewport().scaling_3d_scale = clampf(float(arg.scale), 0.3, 1.0)
	layer = CanvasLayer.new(); add_child(layer); scrim = TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = [Color(0.04, 0.05, 0.07, 0.0), Color(0.04, 0.05, 0.07, 0.94)]; gt.gradient = gr; gt.fill_to = Vector2(0, 1); scrim.texture = gt; scrim.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); scrim.offset_top = -640; scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(scrim)
	herald = Herald.new(); layer.add_child(herald); menus = Menus.new(self); layer.add_child(menus); RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	go_title(); Platform.ready(ProjectSettings.get_setting("application/config/version"), RenderingServer.get_current_rendering_method())
	if arg.has("tour"): add_child(Tour.new(self, arg))
	elif arg.has("realm"): go_realm(arg.realm if arg.realm != "1" else "boom", "", arg.get("land", "vale"))

const JOLT := {Sim.Ev.BOOM: 0.55, Sim.Ev.SLAM: 0.45, Sim.Ev.SWEEP: 0.7, Sim.Ev.GATE: 1.0, Sim.Ev.DRUM: 0.2, Sim.Ev.ART: 1.3}
var herald: Herald; var expected := 0.0; var heard := 0.0; var falls := 0.0; var stir := 0.0; var uproar := 0.0; var tread := 0.0 ## how far the eye is on the enemy commander; seconds left of his fall, seen slowly
var replay_from := At.OVER; var jolt := 0.0; var over_age := 0.0 ## seconds since the battle was decided
var scenes := {}; var hides := 0
func _scene(kind: String) -> void: # built on first use, then kept
	if env and env.scene == kind: return
	if env: remove_child(env)
	if not scenes.has(kind): scenes[kind] = BattleEnv.new(kind)
	env = scenes[kind]; add_child(env)
	if cam: _frame()

func _frame() -> void:
	env.place(cam, get_viewport().get_visible_rect().size); env.grid.visible = low <= 0.0 and not env.attack # no board lines behind the menus
	if low > 0.0: # the title looks at the same field from lower down
		var f := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-33.0), deg_to_rad(8.0), 0)), Vector3(1.0, 4.7, 5.6)); cam.transform = cam.transform.interpolate_with(f, smoothstep(0.0, 1.0, low))

## The eye closes in on the place where it was decided. It only turns and narrows, never moves: the painted field is right from this one point.
func _close_in() -> void:
	_frame(); var broke := b.sim.gate_hp <= 0; var k := smoothstep(0.0, 1.7 if broke else 2.2, over_age); if hud: hud.modulate.a = clampf(1.0 - over_age * 3.0, 0.0, 1.0)
	var aim := DOOR + Vector3(0, 0.3, 0) if env.attack else Vector3(0, 0.4, 0.2 if broke else -1.4); _gaze(aim, k * (0.72 if broke else 0.45), lerpf(1.0, 0.62 if broke else 0.80, k))
## Turns and narrows the eye, but never past the edge of what it saw before: the field is painted only that far.
func _gaze(aim: Vector3, turn: float, narrow: float) -> void:
	var wide := cam.fov; cam.fov = wide * narrow; var to := cam.global_transform.basis.orthonormalized().inverse() * (aim - cam.global_position); var vs := get_viewport().get_visible_rect().size; var asp := vs.x / vs.y
	var up := atan2(to.y, Vector2(to.x, to.z).length()) * turn; var side := atan2(-to.x, -to.z) * turn; var spare := deg_to_rad(wide - cam.fov) * 0.5; var beside := atan(tan(deg_to_rad(wide) * 0.5) * asp) - atan(tan(deg_to_rad(cam.fov) * 0.5) * asp)
	cam.basis = cam.basis * Basis(Vector3.UP, clampf(side, -beside, beside)) * Basis(Vector3.RIGHT, clampf(up, -spare, spare))
## While the enemy commander is announced the eye turns to him, and comes back.
func _watch() -> void:
	if expected > 0.0 and at == At.BATTLE and b.sim.lord >= 0: # on a wide screen he is announced when he has walked into the picture
		var head := cam.unproject_position(Vector3(b.sim.x[b.sim.lord], 1.9, -b.sim.d[b.sim.lord])); if head.y > get_viewport().get_visible_rect().size.y * 0.02: expected = 0.0; herald.announce(b.lord_key()); sfx.play("roar"); fx.rage(Vector3(b.sim.x[b.sim.lord], 0, -b.sim.d[b.sim.lord]))
	var k := herald.shown() if at == At.BATTLE and herald.live() and b.sim.lord >= 0 and held < 0 and hud.sel < 0 else 0.0
	if k == heard: return
	heard = k; _frame(); hud.modulate.a = 1.0 - k
	if k > 0.0 and opt.shake: var i := b.sim.lord; _gaze(Vector3(b.sim.x[i], 0.5, -b.sim.d[i]), k * 0.9, lerpf(1.0, 0.42, k))
# ------------------------------------------------------------ screens
func open_war() -> void: # a save from before the campaign keeps every city its stages had won
	if not save.body.get("campaign") is Dictionary: save.body.campaign = Campaign.from_best(save.body.progress.best)
	war = Campaign.new(save.body.campaign)
	if not save.body.get("runs") is Dictionary: save.body.runs = {"tier": 1, "won": 0, "best": 0, "daily": ""}
	if save.body.get("run") is Dictionary: run = Expedition.new(save.body.run); if run.s.fight: stages[Expedition.ID] = run.stage()
func keep_war() -> void: if not arg.has("tour"): _store()
func may_enter(id: String) -> bool: return (war.s.held.size() >= Campaign.STAND_NEEDS if id[0] == "E" else war.open(id)) or arg.has("all") # ?all=1 is for tests
func _menu() -> void:
	if arena: arena.queue_free(); arena = null; crowd.mixed = false
	if field: remove_child(field); field.queue_free(); field = null; add_child(env); env.lie_down(null)
	get_viewport().disable_3d = false; at = At.MENU; held = -1; casting = false; laying = false; machines.aim(-1); _lit(-1)
	if hud: hud.queue_free(); hud = null
	_sides(false); _frame()
	if show_bot == null: _attract()
	sfx.muted = true; sfx.ear = Vector3.ZERO; sfx.song("menu"); scrim.visible = false
func _sides(attack: bool) -> void: env.sides(attack); crowd.sides(attack); machines.sides(attack); sfx.attack = attack
func _attract() -> void: # a quiet battle runs behind the menus
	var st: Dictionary = stages.B01.duplicate(true); st.gate = 999; st.seed = 7; st.start = [["archer", "R2"], ["archer", "R4"], ["guard", "F2"], ["guard", "F4"], ["catapult", "R3"]]; b = Battle.new(conf, "B01", st); show_bot = Bot.new("line", 1.2); machines.clear()
	for i in 90: b.step(); b.sim.events.clear(); b.events.clear()
# ---------------------------------------------------------------- the expedition
func today() -> String: return Time.get_date_string_from_system()
func go_run() -> void:
	_menu(); get_viewport().disable_3d = true
	if run == null: menus.run_start()
	elif run.s.end != "": menus.run_end(run)
	elif not run.s.choice.is_empty(): menus.run_choice(run)
	elif run.s.event != "": menus.run_event(run)
	elif run.s.fight: menus.run_fight(run)
	else: menus.run_map(run)
func new_run(school: String, tier: int) -> void: _set_out(Expedition.start(randi() & 0x3fffffff, school, tier, war.s.lead, war.s.lv))
func daily_run() -> void: # everyone meets the same map with the same army
	if run != null: go_run(); return
	var h := absi(hash(today())) & 0x3fffffff; var lv := {}; for k: String in Campaign.TROOPS: lv[k] = 3
	_set_out(Expedition.start(h, Expedition.SCHOOLS.keys()[h % 3], 3, Campaign.LEADS.keys()[(h / 3) % 3], lv, today()))
func _set_out(e: Expedition) -> void: run = e; keep_run(); go_run()
func keep_run() -> void:
	if run: save.body.run = run.s
	else: save.body.erase("run")
	_store()
func run_do(f: Callable) -> void:
	f.call(); if run.s.fight: stages[Expedition.ID] = run.stage()
	keep_run(); go_run()
func run_battle() -> void: stages[Expedition.ID] = run.stage(); start_stage(Expedition.ID)
func close_run() -> void: # paid once, when the page of the finished run is left
	war.s.gold = int(war.s.gold) + run.reward(); var R: Dictionary = save.body.runs; R.best = maxi(int(R.best), int(run.s.wins))
	if run.s.end == "won": R.won = int(R.won) + 1; if run.s.daily == "" and int(run.s.tier) == int(R.tier): R.tier = mini(Expedition.TIERS, int(R.tier) + 1)
	if run.s.daily != "": R.daily = run.s.daily
	run = null; keep_run(); go_road()
func go_title() -> void: _drop_stale(); _menu(); get_viewport().disable_3d = true; low = 1.0; _frame(); Merits.day(save.body, today()); menus.title(_saved_battle() != "")
func go_road() -> void: _menu(); get_viewport().disable_3d = true; menus.road()
func go_map() -> void: _menu(); get_viewport().disable_3d = true; menus.map() # the picture covers everything, so the field behind it rests
func go_camp(from := "") -> void: _menu(); get_viewport().disable_3d = true; menus.camp(from)
func go_preview(id: String) -> void: _menu(); get_viewport().disable_3d = true; menus.preview(id)
func go_settings(from_pause := false) -> void: menus.settings(from_pause)
func toggle(k: String) -> void:
	opt[k] = not opt[k]; save.body.settings = opt.duplicate(); _store(); sfx.options(opt.sound, opt.music); Platform.vibration = opt.vibrate; _calm()
	if hud: hud.reduce = opt.flash; hud.left_hand = opt.hand
func cheer_on(n: int) -> void: sfx.play("drum", [-5.0, -2.0, 1.0][n - 1], [1.15, 1.0, 0.85][n - 1]); jolt = maxf(jolt, 0.3 * n); Platform.vibrate(12 * n) # many foes down at once
func _calm() -> void: crowd.calm(opt.flash); fx.calm(opt.flash)
func _store() -> void: Platform.store_save(save.pack())

# ------------------------------------------------------------ the strategy mode has a scene of its own: view/arena.gd
var arena: Arena
func go_realms(land := "") -> void: _menu(); get_viewport().disable_3d = true; var R := _realm_conf(); var f := Wars.front(R, save.body); menus.realms(R, land if land != "" else Wars.land_of(f if f != "" else "G5"), String(save.body.get("realm", "")))
func go_war_page(id: String) -> void: _menu(); get_viewport().disable_3d = true; menus.war_page(_realm_conf(), id)
func go_war(id: String, steel := false) -> void: if Wars.open(_realm_conf(), save.body, id): _enter(Wars.raise(_realm_conf(), id, realm_creed(), randi() & 0x3fffffff, steel and Wars.won(save.body, id)))
# a reign: six wars in a row, see sim/reign.gd
func go_reign() -> void: _menu(); get_viewport().disable_3d = true; menus.reign(save.body.get("reign", {}), String(save.body.get("realm", "")))
func realm_creed() -> String: return String(save.body.get("realm_creed", "farm"))
func choose_creed(k: String, then: Callable) -> void: save.body.realm_creed = k; _store(); then.call()
func go_merits(tab := "day") -> void: _menu(); get_viewport().disable_3d = true; Merits.day(save.body, today()); menus.merits(tab)
func claim(id: String, tab: String) -> void: _reward(Merits.claim(save.body, id), tab)
func obey(i: int) -> void: _reward(Merits.obey(save.body, i), "day")
func _reward(g: int, tab: String) -> void:
	if g > 0: war.s.gold = int(war.s.gold) + g; sfx.muted = false; sfx.play("coin"); _store()
	menus.merits(tab)
func reign_begin() -> void: save.body.reign = Reign.begin(_realm_conf(), randi() & 0xffffff, realm_creed(), Reign.can_great(save.body)); _store(); go_reign()
func reign_take(i: int) -> void: Reign.take(save.body.reign, i); _store(); go_reign()
func reign_close() -> void: save.body.reigns = int(save.body.get("reigns", 0)) + int(save.body.reign.end == "won"); save.body.erase("reign"); _store(); go_realms()
func reign_fight() -> void: _enter(Reign.raise(_realm_conf(), save.body.reign, randi() & 0x3fffffff))
func reign_over(won: bool, secs: float) -> int: return Reign.over(_realm_conf(), save.body.reign, won, secs) if save.body.get("reign") is Dictionary else 0
## A war put together by hand: only for tests and the trailer; the player goes by go_war or go_reign.
func go_realm(foe := "boom", from := "", land := "vale", level := 1) -> void:
	var r: Realm = Realm.thaw(from, _realm_conf()) if from != "" else Realm.new(_realm_conf(), randi() & 0x3fffffff, foe, land, level)
	if r == null: save.body.erase("realm"); _store(); go_title(); return # a war begun under older rules cannot go on
	if from == "": r.follow(0, realm_creed()); r.follow(1, Realm.foe_creed(r.R, foe, randi() & 0xffff))
	if from == "" and not save.body.get("realm_seen", false): r.brain.next = 25.0 # in the first war of all the other side starts late, so that there is time to look round
	_enter(r)
# ------------------------------------------------------------ the free camp: sim/camp.gd, view/camp_war.gd (PG-REQ-356 to 360)
var field: CampWar
static func _free_conf() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
func go_free() -> void: _menu(); get_viewport().disable_3d = true; menus.free_setup(_free_conf(), String(save.body.get("free", "")))
func go_free_war(setup: Dictionary, from := "") -> void:
	var c: Camp = Camp.thaw(from, _realm_conf(), _free_conf()) if from != "" else Saga.new(_realm_conf(), _free_conf(), setup.merged({"saga": Saga.FREE}))
	if c == null: save.body.erase("free"); _store(); go_free(); return # begun under older rules
	_menu(); show_bot = null; low = 0.0; menus.close(); remove_child(env); field = FreeWar.new(self, c as Saga) if c is Saga else CampWar.new(self, c); add_child(field)
var free_news := [] ## what the last victory added
func free_won(c: Camp, won: bool) -> void: ## what is remembered of it
	Merits.field(save.body, "camp", won, c.kills); var o: Dictionary = save.body.get("free_won", {}); var k := "%s_%d" % [c.players[0].faction, int(c.setup.players[1].level)] + ("" if c.players.size() == 2 else "_%d" % c.players.size()); o["n"] = int(o.get("n", 0)) + 1; free_news = Merits.news(o, k, c.clock()) if won else []; if won: o[k] = minf(float(o.get(k, 99999.0)), c.clock())
	save.body.free_won = o; _store()
# ------------------------------------------------------------ the grand map: sim/grand.gd, view/grand_war.gd (PG-REQ-399 to 401)
func go_grand(pick := "") -> void: _menu(); get_viewport().disable_3d = true; menus.grand_page(Grand.data(), save.body.get("grand", {}), String(save.body.get("grand_on", "")), pick)
func grand_begin(me: String) -> void: save.body.erase("grand_on"); save.body.grand = Grand.begin(Grand.data(), me, randi()); _store(); go_grand()
func grand_rest() -> void: Grand.rest(Grand.data(), save.body.grand); _store(); go_grand()
func grand_plan(what: String, c := "") -> void:
	if Grand.plan(Grand.data(), save.body.grand, what, c): sfx.play("place"); _store()
	go_grand()
func grand_drop() -> void: save.body.erase("grand"); save.body.erase("grand_on"); _store(); go_grand()
func go_grand_war(city: String, from := "") -> void:
	var c: Saga = Camp.thaw(from, _realm_conf(), _free_conf()) as Saga if from != "" else Saga.new(_realm_conf(), _free_conf(), Grand.battle(Grand.data(), save.body.grand, city))
	if c == null: save.body.erase("grand_on"); _store(); go_grand(); return
	_menu(); show_bot = null; low = 0.0; menus.close(); remove_child(env); field = GrandWar.new(self, c); add_child(field)
func grand_told(c: Camp, won: bool) -> void: ## written down at once, so that closing the page does not undo a defeat
	Merits.field(save.body, "camp", won, c.kills); save.body.erase("grand_on"); var st: Dictionary = save.body.grand; Grand.settle(Grand.data(), st, c.setup.grand, won); if Grand.end(st) == "win": save.body.grand_won = mini(int(save.body.get("grand_won", 9999)), int(st.season))
	_store()
# ------------------------------------------------------------ the march: sim/route.gd, sim/march.gd, view/march_war.gd (PG-REQ-407 to 412)
func go_march(pick := 0) -> void: _menu(); get_viewport().disable_3d = true; menus.march_page(March.stops(), save.body.get("march", {}), String(save.body.get("march_on", "")), pick)
func march_tops() -> Callable: var D := March.stops(); var C := _free_conf(); var O: Dictionary = Saga.data().officers; return func(u: String) -> int: return Route.full(D, C, O, u)
func march_begin(lord: String, tier: int, gear: Array) -> void:
	var tops := march_tops(); save.body.erase("march_on"); var D := March.stops(); var st := Route.begin(D, lord, tier, randi()); war.s.gold = int(war.s.gold) - Route.equip(D, st, gear, int(war.s.gold)); for a: Dictionary in st.army: a.n = mini(int(a.n), int(tops.call(a.u)))
	save.body.march = st; _store(); go_march()
func march_drop() -> void: save.body.erase("march"); save.body.erase("march_on"); _store(); go_march()
func march_take(k: int) -> void: Route.take(March.stops(), save.body.march, k, march_tops()); _store(); go_march()
func go_march_war(col: int, from := "") -> void:
	var D := March.stops(); var st: Dictionary = save.body.march; var c: March = Camp.thaw(from, _realm_conf(), _free_conf()) as March if from != "" else null
	if from != "" and c == null: save.body.erase("march_on"); _store(); go_march(); return # begun under older rules: the stop is fought anew
	if c == null: var node: Dictionary = st.road[int(st.row)][col]; c = March.start(_realm_conf(), _free_conf(), node.id, st.army, Route.hard(D, st, node), 1, {"col": col, "relics": st.relics})
	_menu(); show_bot = null; low = 0.0; menus.close(); remove_child(env); field = MarchWar.new(self, c); add_child(field)
func march_told(c: March, won: bool) -> void: ## written down at once, so that closing the page undoes no loss
	Merits.field(save.body, "march", won, c.kills); save.body.erase("march_on"); var st: Dictionary = save.body.march; Route.settle(March.stops(), st, c.tally(), won, int(c.setup.col), march_tops(), c.kills); var b: Dictionary = save.body.get("march_best", {}); b["rows"] = maxi(int(b.get("rows", 0)), int(st.row))
	if st.phase == "win": b["wins"] = int(b.get("wins", 0)) + 1; b["tier"] = maxi(int(b.get("tier", 1)), mini(6, int(st.tier) + 1)); b["by"] = b.get("by", {}); b.by[st.lord] = maxi(int(b.by.get(st.lord, 0)), int(st.tier))
	save.body.march_best = b; _store()
# ------------------------------------------------------------ the campaign of the Three Kingdoms: sim/saga.gd, view/saga_war.gd (PG-REQ-371 to 375)
func go_saga(id := "") -> void:
	var D := Saga.data(); if id == "": id = D.chapters.keys().back(); for c: String in D.chapters: if not save.body.get("saga", {}).has(c): id = c; break
	_menu(); get_viewport().disable_3d = true; menus.saga_page(D, String(save.body.get("saga_on", "")), id)
func go_saga_war(id: String, from := "") -> void:
	var c: Saga = Camp.thaw(from, _realm_conf(), _free_conf()) as Saga if from != "" else Saga.begin(_realm_conf(), _free_conf(), id)
	if c == null: save.body.erase("saga_on"); _store(); go_saga(); return
	_menu(); show_bot = null; low = 0.0; menus.close(); remove_child(env); field = SagaWar.new(self, c); add_child(field)
func saga_mark(id: String) -> Dictionary: var m: Dictionary = save.body.get("saga_mark", {}); return m if m.get("id", "") == id else {}
func go_saga_mark(id: String) -> void: ## from the last scene he reached (PG-REQ-382)
	var c := Camp.thaw(String(saga_mark(id).get("text", "")), _realm_conf(), _free_conf()) as Saga
	if c == null: save.body.erase("saga_mark"); go_saga_war(id); return
	c.rested(); go_saga_war(id, c.freeze())
func saga_told(c: Saga, won: bool) -> void: ## the best of what was done in each chapter
	Merits.field(save.body, "camp", won, c.kills); save.body.erase("saga_on"); var o: Dictionary = save.body.get("saga", {})
	if won: save.body.erase("saga_mark")
	if won: var was: Dictionary = o.get(c.chap, {}); o[c.chap] = {"feats": _merged(was.get("feats", []), c), "best": minf(float(was.get("best", 99999.0)), c.clock())}
	save.body.saga = o; _store()
func _merged(had: Array, c: Saga) -> Array: return (c.S.chapters[c.chap].feats as Array).filter(func(f: String) -> bool: return f in had or c.feats.has(f))
func _enter(r: Realm) -> void: _menu(); show_bot = null; low = 0.0; menus.close(); arena = TaleField.new(self, r) if r is Tale else Arena.new(self, r); add_child(arena)
# ------------------------------------------------------------ the hero story: sim/tale.gd, view/tale_field.gd
func go_tales(hero := "") -> void: _menu(); get_viewport().disable_3d = true; var T := Tale.conf(); var f := Tale.front(T, save.body); menus.tales(T, hero if hero != "" else String(Tale.war_of(T, f if f != "" else "P4").hero))
func go_tale_page(id: String) -> void: _menu(); get_viewport().disable_3d = true; menus.tale_page(Tale.conf(), id)
func go_tale(id: String, again := false) -> void: var T := Tale.conf(); if Tale.open(T, save.body, id): _enter(Tale.new(_realm_conf(), T, id, randi() & 0x3fffffff, again and Tale.won(save.body, id)))
# the road of beacons: six battles in a row, see sim/trek.gd
func go_trek() -> void: _menu(); get_viewport().disable_3d = true; menus.trek(Tale.conf(), save.body.get("trek", {}))
func trek_begin() -> void: save.body.trek = Trek.begin(Tale.conf(), randi() & 0xffffff); _store(); go_trek()
func trek_take(i: int) -> void: Trek.take(save.body.trek, i); _store(); go_trek()
func trek_call() -> void: Trek.call_(Tale.conf(), save.body.trek, save.body); _store(); go_trek()
func trek_close() -> void: save.body.treks = int(save.body.get("treks", 0)) + int(save.body.trek.end == "won"); save.body.erase("trek"); _store(); go_tales()
func trek_fight() -> void: _enter(Trek.raise(_realm_conf(), Tale.conf(), save.body.trek, randi() & 0x3fffffff))
func wake_tale() -> void:
	var r := Tale.wake(String(save.body.get("tale_war", "")), _realm_conf(), Tale.conf()) if save.body.get("tale_war", "") != "" else null
	if r == null: save.body.erase("tale_war"); _store(); go_tales(); return # begun under older rules
	_enter(r)
static func _realm_conf() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json"))
# ------------------------------------------------------------ battle
func _open(nb: Battle, counting: bool) -> void:
	paces.clear(); fine = get_viewport().scaling_3d_scale; get_viewport().disable_3d = false; casting = false; gain = {}; b = nb; stage_id = b.id; show_bot = null; low = 0.0; _scene(b.stage.get("scene", "forest")); _sides(b.stage.mode == "C"); env.weather("mist" if b.army.get("trait", "") == "fog" else BattleEnv.hour(b.id, int(b.stage.get("seed", 0)))); crowd.lift(BattleEnv.LIFT[env.mood]); sfx.weather(env.mood, env.scene); _frame(); menus.close(); machines.clear(); fx.P.clear(); fx.segs.clear(); fx.falls.clear(); fx.spikes.clear(); fx.shards.clear(); fx.lamps.clear(); litter.clear(); litter.ground(env.noise); litter.attack = env.attack; acc = 0.0; held = -1; snap = 0.0; speed = clampi(int(opt.speed), 1, 3); over_t = 0.0; scrim.visible = true; sfx.muted = false
	if hud: hud.queue_free()
	hud = Hud.new(b, cam); hud.reduce = opt.flash; hud.left_hand = opt.hand; hud.teach = not save.body.get("sallied", false); hud.pause.connect(pause_battle); hud.faster.connect(faster); hud.show_speed(speed); layer.add_child(hud); hud.streak.calm = opt.flash; hud.streak.rank.connect(cheer_on); herald.stop(); expected = 0.0; heard = 0.0; falls = 0.0; layer.move_child(herald, -1); layer.move_child(menus, -1); sfx.song(_air()); sfx.coming = load("res://assets/audio/music_boss.wav") if b.stage.has("boss") else null; at = At.COUNT if counting else At.PAUSE; count = 3.0; counted = 4
func start_stage(id: String) -> void:
	if arg.has("ally"): bot = Bot.new(({"E": "control", "B": "siege", "C": "plan"}[run.s.school]) if id == Expedition.ID else "siege", 0.6) # ?ally=1 is for tests
	replay_i = -1; partial = false; _open(Siege.make(conf, id, stages[id], HardStage.loadout(war, id) if id != Expedition.ID else run.loadout()), true)
func start_hard(id: String) -> void: if war.held(id): start_stage(id + "x")
func restart() -> void: start_stage(stage_id)
func start_replay() -> void: play_log(stage_id, b.log.duplicate() if replay_i < 0 else replay, b.army)
func play_log(id: String, l: Array, army := {}) -> void: replay_from = At.OVER if at == At.OVER else At.MENU; _open(Siege.make(conf, id, stages[id], army), false); partial = false; replay = l; replay_i = 0; speed = maxi(2, speed); hud.show_speed(speed); at = At.BATTLE; hud.say(Tx.t("replaying"), 3.0)
func resume_saved() -> void:
	var o := Battle.thaw(_saved_battle(), conf, stages); save.body.erase("battle")
	if o == null: _store(); go_title(); return
	replay_i = -1; partial = true; _open(o, true)
func _saved_battle() -> String: return String(save.body.get("battle", ""))
func _drop_stale() -> void: # never offer a battle that cannot be opened
	if _saved_battle() != "" and Battle.thaw(_saved_battle(), conf, stages) == null: save.body.erase("battle"); _store()
func pause_battle() -> void:
	if at != At.BATTLE and at != At.COUNT: return
	_let_go(); at = At.PAUSE; _snapshot(); paused_menu()
func paused_menu() -> void: menus.paused()
func unpause() -> void: menus.close(); at = At.COUNT if replay_i < 0 else At.BATTLE; count = 1.6; counted = 0
func faster() -> void: # 1, 2, 3 and round again; kept for the next battle
	speed = speed % 3 + 1; opt.speed = speed; save.body.settings = opt.duplicate(); _store(); hud.show_speed(speed); sfx.play("tap")
## The music of the moment: a march for the attack, another piece while a warlord stands on the field.
func _air() -> String: return "boss" if b.sim.lord >= 0 and expected <= 0.0 else ("siege" if b.attack() else "battle")
## The chosen speed, but never while a finger is aiming or a warlord's blow is on its way: those need a person's reaction time.
func pace_now() -> int:
	if at != At.BATTLE: return 1
	if arg.has("tour") or replay_i >= 0: return speed
	return 1 if held >= 0 or casting or laying or hud.sel >= 0 or not b.boss.is_empty() and not b.boss.cells.is_empty() else speed
func quit_battle() -> void:
	if stage_id == Expedition.ID and replay_i < 0 and run: run.s.hp = maxi(1, int(run.s.hp) - 1); stages[Expedition.ID] = run.stage(); save.body.erase("battle"); show_bot = null; keep_run(); go_run(); return # falling back costs a little of the gate
	save.body.erase("battle"); _store(); show_bot = null; low = 1.0; _frame(); go_map()
func take_boon(i: int) -> void: sfx.play("enchant"); b.pick(i); menus.close()
func _snapshot() -> void:
	if replay_i >= 0 or b.out != Battle.Out.RUN or arg.has("tour"): return
	snap = 0.0; save.body.battle = b.freeze(); _store()
func partial_tour() -> bool: return arg.has("tour")
func _finish() -> void:
	at = At.OVER; over_age = 0.0; over_t = 3.2 if b.sim.gate_hp <= 0 else 2.4; _let_go(); hud.banner_t = 0.0; hud.hint_t = 0.0; sfx.song(""); sfx.play("win" if b.out == Battle.Out.WIN else "lose"); sfx.play("cheer" if b.out == Battle.Out.WIN else "fall"); fresh = false
	if replay_i >= 0: return
	save.body.erase("battle")
	if not partial_tour(): Merits.battle(save.body, b.stage.mode, b.out == Battle.Out.WIN, b.sim.kills, b.id == Expedition.ID)
	if b.id == Expedition.ID: run.settle(b.out == Battle.Out.WIN, b.sim.gate_hp, b.sim.kills); if run.s.fight: stages[Expedition.ID] = run.stage()
	if b.id == Expedition.ID: keep_run(); return
	if not partial: _keep_replay()
	if b.stage.has("endless"): fresh = b.score() > save.best_kills(b.id); save.set_best_kills(b.id, b.score()); gain = {"gold": war.stand(b.score()), "taken": false, "lost": false, "raid": "", "lead": "", "fell": ""}
	elif HardStage.is_hard(b.id): gain = HardStage.settle(war, save.body, b.id, b.out == Battle.Out.WIN, b.stars()); fresh = gain.hard
	elif b.out == Battle.Out.WIN: fresh = b.score() > save.best_kills(b.id); save.set_best_kills(b.id, b.score()); if not b.id in save.body.progress.unlocked: save.body.progress.unlocked.append(b.id)
	if not b.stage.has("endless") and not HardStage.is_hard(b.id): gain = war.settle(b.id, b.out == Battle.Out.WIN, b.stars())
	if not arg.has("tour"): _store()
func rules_sum(id: String) -> String: return (JSON.stringify(stages.get(id, {})) + JSON.stringify(conf) + RULES).md5_text()
const RULES := "3" ## raise when battle code changes in a way that would alter an old replay
var paces := PackedFloat32Array(); var fine := 1.0 ## drawn frames in each second of this battle, and the fewest pixels it fell back to
func mean_pace() -> float:
	var sum := 0.0; for v in paces: sum += v
	return snappedf(sum / maxi(1, paces.size()), 0.1)
func _keep_replay() -> void: # the last ten finished battles: rules, seed (in the stage), commands and the final state
	var l: Array = save.body.get("replays", []); l.push_front({"id": b.id, "won": b.out == Battle.Out.WIN, "stars": b.stars(), "secs": int(b.clock()), "kills": b.sim.kills, "fps": mean_pace(), "px": snappedf(fine, 0.01), "sum": rules_sum(b.id), "army": b.army.duplicate(true), "end": str(b.state_hash()), "log": Marshalls.raw_to_base64(var_to_bytes(b.log).compress(FileAccess.COMPRESSION_DEFLATE))}); save.body.replays = l.slice(0, 10)
func can_replay(r: Dictionary) -> bool: return stages.has(r.id) and r.sum == rules_sum(r.id)
func watch(r: Dictionary) -> void:
	var l: Variant = bytes_to_var(Marshalls.base64_to_raw(r.log).decompress_dynamic(8 << 20, FileAccess.COMPRESSION_DEFLATE))
	if l is Array: play_log(r.id, l, r.get("army", {}))
func go_replays() -> void: _menu(); get_viewport().disable_3d = true; menus.replays()
func _results() -> void:
	if replay_i >= 0 and replay_from == At.MENU: go_replays(); return
	if b.id == Expedition.ID: go_run(); return
	if hud: hud.visible = false # the hand would show through between the buttons
	menus.result(b, fresh, not partial, gain)

func _exit_tree() -> void:
	for k: String in scenes: if scenes[k] != env: scenes[k].free()

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_WINDOW_FOCUS_OUT or w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if arena: arena.pause()
		if field: field.pause()
		if hud and not arg.has("tour"): pause_battle()
	elif w == NOTIFICATION_WM_GO_BACK_REQUEST and menus and menus.back.is_valid(): menus.back.call()

func _process(dt: float) -> void:
	if b == null: return
	_pace(dt)
	if arena:
		if arg.has("probe"): Platform.probe(JSON.stringify(_probe_realm()))
		return
	if field:
		if arg.has("probe"): Platform.probe(JSON.stringify(_probe_free()))
		return
	if arg.has("probe"): Platform.probe(JSON.stringify(_probe()))
	var hd := Platform.hides()
	if (dt > 1.0 and at == At.BATTLE or hd != hides) and not arg.has("tour"): pause_battle() # the page was asleep or hidden
	hides = hd
	dt = minf(dt, 0.1); var run := at == At.BATTLE or at == At.OVER or at == At.MENU; var n := 0
	if at == At.COUNT:
		count -= dt; var c := ceili(count)
		if c != counted and c > 0 and counted != 0: sfx.play("count"); hud.say(str(c), 1.0)
		if counted != 0 or c <= 0: counted = c
		if count <= 0.0: at = At.BATTLE; sfx.play("start"); hud.say(Tx.t("countdown_go"), 1.1)
	stir -= dt
	if stir <= 0.0: # a few times a second is enough
		stir = 0.2; var men := 0; tread = 0.0
		if at == At.BATTLE: for i in b.sim.n: if b.sim.alive[i] and (b.sim.st[i] == Sim.St.MOVE or b.sim.st[i] == Sim.St.CHARGE): tread += Sfx.step_of(b.sim.d[i] if not env.attack else 10.2 - b.sim.d[i]) * (3.0 if b.sim.kind[i] == Sim.Kind.GIANT else 1.0)
		tread = minf(sqrt(tread), 1.0)
		if at == At.BATTLE: for i in b.sim.n: if b.sim.alive[i] and (b.sim.st[i] == Sim.St.ATTACK or b.sim.st[i] == Sim.St.HIT or b.sim.st[i] == Sim.St.BLOCK or b.sim.st[i] == Sim.St.CHARGE): men += 1
		uproar = Sfx.heat(men)
	sfx.rumble(uproar, dt); sfx.tramp(tread, dt)
	if at == At.BATTLE and b.out == Battle.Out.RUN: sfx.song(_air())
	var rate := pace_now() * (0.35 if at == At.OVER and b.sim.gate_hp <= 0 and over_age < 0.9 or herald.live() and at == At.BATTLE else 1.0) * (0.4 if falls > 0.0 and at == At.BATTLE else 1.0) # the blow that decides it is seen slowly
	if run:
		acc += dt * rate
		while acc >= Sim.DT and n < 4 * speed: acc -= Sim.DT; n += 1; _step()
		if n >= 4 * speed: acc = 0.0
	var a := acc / Sim.DT if run else 1.0; var vdt := dt * rate if run else 0.0; crowd.an.cheer = at == At.OVER and b.sim.gate_hp > 0; crowd.stand_on(env.lit); crowd.refresh(b.sim, a, vdt); fx.refresh(b.sim, a, vdt); litter.refresh(b.sim, vdt); fx.breathe(env, vdt); machines.prize(b.spoil, float(b.sim.cfg.spoil.pass if b is Siege else b.sim.cfg.spoil.hold), vdt); fx.shine(crowd.mats + [env.field, env.masonry], lamps_for(get_viewport().scaling_3d_scale / maxf(0.01, float(arg.scale)))); machines.danger(b.boss.get("cells", []), b.sim, clampf(1.0 - float(b.boss.get("t", 0.0)) / Battle.WARN, 0.0, 1.0)); machines.refresh(b.sim, a, vdt)
	if env.attack and env.gate_tick(clampf(float(b.sim.gate_hp) / maxf(1.0, float(b.stage.gate)), 0.0, 1.0), vdt): # the gate gives way
		fx.breach(DOOR); sfx.play("breach"); jolt = 1.0
	if env.sky_tick(vdt, opt.flash) and not sfx.muted: sfx.play("thunder", randf_range(-3.0, 1.0), randf_range(0.85, 1.1))
	falls = maxf(0.0, falls - dt); _watch(); _ties()
	jolt = maxf(0.0, jolt - dt * 3.2); var j := jolt * jolt * 0.055 if opt.shake and held < 0 and hud and hud.sel < 0 else 0.0 # still while anything is being dragged
	var jt := Time.get_ticks_msec() * 0.001; cam.h_offset = j * sin(jt * 61.0); cam.v_offset = j * sin(jt * 73.0 + 1.0)
	var want := 1.0 if held >= 0 or hud and hud.sel >= 0 else 0.0
	if grid_on != want: grid_on = move_toward(grid_on, want, dt * 6.0); env.grid_mat.set_shader_parameter("shown", grid_on)
	if at == At.BATTLE:
		if not b.offer.is_empty() and replay_i < 0 and bot == null and menus.get_child_count() == 0: _let_go(); menus.offer(b)
		snap += dt
		if snap > 5.0: _snapshot()
	elif at == At.OVER and over_t > 0.0:
		over_t -= dt; over_age += dt; _close_in()
		if over_t <= 0.0: _results()
	if at == At.BATTLE:
		var row := tele.frame(step_us, n, crowd.us_anim, crowd.us_write, get_viewport()); step_us = 0.0
		if not row.is_empty(): row.live = b.sim.live_foe + b.sim.live_friend; row.clock = snappedf(b.clock(), 0.1); paces.append(row.fps); fine = minf(fine, row.scale); _adapt(1000.0 / maxf(1.0, row.p50) if row.fps > 5.0 else 60.0, absf(row.p50 - 33.3) < 0.9 and row.p95 < 37.0); Platform.tick(JSON.stringify(row))
	elif tele.last > 0: tele.last = 0; tele.ms.clear()

## Still screens draw less often, so the phone is cool when the battle starts. A touch brings back full speed at once. Battles are never slowed.
var awake := 3.0; var fast := false ## fast: a screen above 60 Hz, where drawing every refresh only makes heat
func _pace(dt: float) -> void:
	awake = maxf(0.0, awake - dt); var cap := 62 if fast else 0
	if arena:
		if arena.at == Arena.At.PAUSE and awake <= 0.0: cap = 15
	elif field:
		if field.at == CampWar.At.PAUSE and awake <= 0.0: cap = 15
	elif awake <= 0.0 and not arg.has("tour"):
		if at == At.PAUSE: cap = 15
		elif at == At.MENU or at == At.OVER and over_t <= 0.0: cap = 30
	if Engine.max_fps != cap: Engine.max_fps = cap
func _input(_e: InputEvent) -> void: awake = 2.0
var slow := 0; var smooth_ := 0
var held30 := false ## the system allows 30 a second (low power mode): fewer pixels would only blur the picture
static func lamps_for(share: float) -> int: return 8 if share > 0.93 else (4 if share > 0.75 else 2) ## a phone that has had to give up pixels carries fewer lamps too
func _adapt(fps: float, even30 := false) -> void:
	## fps is the usual frame of the last second, so one hitch changes nothing. After a change the next second is not judged (slow = -1).
	## A phone that has throttled keeps its frame rate by drawing the 3D view at fewer pixels. The interface stays sharp.
	if fps > 75.0 and Platform.web(): fast = true
	var vp := get_viewport(); slow = slow + 1 if fps < 54.0 else 0; smooth_ = smooth_ + 1 if fps > 58.0 else 0
	if even30 and held30: slow = 0; return
	if (slow >= 2 or slow == 1 and fps < 42.0) and vp.scaling_3d_scale > 0.61: vp.scaling_3d_scale = maxf(0.6, vp.scaling_3d_scale - (0.14 if fps > 48.0 else (0.26 if fps > 36.0 else 0.4))); slow = -1 # far too slow: go down at once, not a step every two seconds
	elif slow >= 2 and fps < 50.0: # the 3D view is at its lowest and it is still slow: the full-size page is the cost, so shrink that and give the 3D view its pixels back
		slow = -1
		if even30: held30 = true; vp.scaling_3d_scale = float(arg.scale); Platform.finest(); return # a third of the pixels and still exactly two refreshes a frame: it is a limit, not a load
		var by := Platform.coarser()
		if by > 0.0: vp.scaling_3d_scale = minf(float(arg.scale), vp.scaling_3d_scale * by)
	elif smooth_ >= 25 and vp.scaling_3d_scale < float(arg.scale) - 0.01: vp.scaling_3d_scale = minf(float(arg.scale), vp.scaling_3d_scale + 0.07); smooth_ = 0

func _step() -> void:
	if show_bot: show_bot.step(b)
	elif bot and at == At.BATTLE: bot.step(b)
	if replay_i >= 0: while replay_i < replay.size() and int(replay[replay_i][0]) <= b.sim.tick: b.apply(replay[replay_i]); replay_i += 1
	var t0 := Time.get_ticks_usec(); var out := b.out
	if out == Battle.Out.RUN: b.step()
	else: Ending.step(b.sim, over_age, env.attack)
	step_us += Time.get_ticks_usec() - t0
	for e: Array in b.sim.events:
		fx.event(e); litter.event(e); machines.event(e); sfx.event(e)
		if e[0] == Sim.Ev.GATE and env.attack: fx.chips(DOOR, 7)
		if e[0] == Sim.Ev.DEATH and hud and at == At.BATTLE and int(e[4]) != int(env.attack): hud.streak.fell(hud.to_screen(e[1], e[2], 0.5))
		if at != At.MENU: jolt = maxf(jolt, (0.35 if e[0] == Sim.Ev.ART and e[3] != "yue" else JOLT.get(int(e[0]), 0.0)) * (0.45 if e[0] == Sim.Ev.GATE and env.attack else 1.0))
	b.sim.events.clear()
	if hud:
		for e: Dictionary in b.events:
			if e.type == "card": sfx.play("card")
			elif e.type == "refill": pass
			elif e.type == "boss":
				sfx.play("horn", 3.0, 0.7); jolt = 1.0
				if b.sim.lord >= 0:
					if b.boss.phase == 0: expected = 1.0
					else: sfx.play("roar", -2.0); fx.rage(Vector3(b.sim.x[b.sim.lord], 0, -b.sim.d[b.sim.lord]))
			elif e.type == "say" and e.key == "boss_down": falls = 0.9; jolt = 1.0; sfx.play("slam", 2.0, 0.6)
			elif e.type == "danger":
				for c: int in b.boss.cells: fx.lamp(Vector3(b.sim.cell_x(c), 0.7, -b.sim.cell_d(c)), Color(1.0, 0.12, 0.04), 1.0, 5.0, Battle.WARN * 1.3, 0.55)
				sfx.play("horn", -4.0, 1.3); hud.complain(Tx.t("boss_danger" if b.style() == "stone" else "boss_danger_horn"))
			elif e.type == "mend":
				fx.ring(Vector3(b.sim.x[b.boss.i], 0, -b.sim.d[b.boss.i]), Color(1.0, 0.35, 0.22, 0.9), 2.2, 0.5); sfx.play("cheer", -8.0); hud.complain(Tx.t("boss_mend"))
			elif e.type == "spoil": sfx.play("pick", 4.0); hud.say(Tx.t("sally_how") if hud.teach and not b is Siege else Tx.t(("own_" if b is Siege else "") + "spoil_" + e.kind), 4.0 if hud.teach else 2.6)
			elif e.type == "seized": sfx.play("deny", 3.0); hud.complain(Tx.t("spoil_lost"))
			elif e.type == "taken": sfx.play("merge", 1.0); Platform.vibrate(25); hud.say(Tx.t(("own_" if b is Siege else "") + "taken_" + e.kind), 1.8)
			elif e.type == "sortie": sfx.play("horn"); machines.warn_column(e.col)
			elif e.type == "say" and e.key == "tip_general": sfx.play("horn")
			hud.event(e)
		for uid: int in hud.cards.keys(): if b.find(uid) < 0 and not b.queue.any(func(h: Dictionary) -> bool: return h.uid == uid): hud.drop_card(uid)
	b.events.clear()
	if out == Battle.Out.RUN and b.out != Battle.Out.RUN: if hud: _finish()
	if show_bot and b.out != Battle.Out.RUN: _attract()

# ------------------------------------------------------------ one finger: cards from the hand, squads on the field at any time
func ground(p: Vector2) -> Vector2:
	var o := cam.global_position; var vs := get_viewport().get_visible_rect().size; var f := cam.get_camera_projection().inverse() * Vector4(p.x / vs.x * 2.0 - 1.0, 1.0 - p.y / vs.y * 2.0, 0.5, 1.0); var r := (cam.global_transform.basis * Vector3(f.x, f.y, f.z) / f.w).normalized(); # the engine's own ray forgets that the picture is cut out beside the middle
	var q := o + r * (-o.y / minf(r.y, -0.01))
	if Land.now: # the eye meets the first height that stands in its way
		var a := o + r * ((Land.now.peak - o.y) / minf(r.y, -0.01)); var b := o + r * ((-0.7 - o.y) / minf(r.y, -0.01))
		var m := int(40.0 * maxf(1.0, Land.now.peak / 1.6)); for i in m + 1: q = a.lerp(b, float(i) / m); if q.y <= Land.up(q.x, q.z): break
	return Vector2(q.x, -q.z)
## The lights between squads that stand well together (PG-REQ-143), and what a cell is good for while something is carried over it
var tied := ""; var told := -1
func _ties() -> void:
	var s := b.sim; var side := PackedFloat32Array(); side.resize(10); var back := PackedFloat32Array(); back.resize(5)
	if s.bonded:
		var at: Array = range(10).map(func(c: int) -> Dictionary: var q := s.squad_at(c); return s.squads[q] if q >= 0 else {})
		for c in 10:
			if at[c].is_empty(): continue
			if c % 5 < 4 and not at[c + 1].is_empty(): side[c] = 1.0 if int(at[c].get("bond", 0)) & 1 and int(at[c + 1].get("bond", 0)) & 1 else (2.0 if int(at[c].get("bond", 0)) & 4 and int(at[c + 1].get("bond", 0)) & 4 and at[c].el != at[c + 1].el else 0.0)
			if c >= 5 and int(at[c].get("bond", 0)) & 2: back[c - 5] = 1.0
	var k := str(side, back); if k != tied: tied = k; env.grid_mat.set_shader_parameter("side", side); env.grid_mat.set_shader_parameter("back", back)
func _tell(c: int) -> void:
	if c == told: return
	told = c; if c >= 0 and b.sim.bonded and b.sim.soil[c] > 0: hud.complain(Tx.t("soil_" + Battle.SOIL[b.sim.soil[c]]))
func _lit(c: int, state := 0.0) -> void: env.grid_mat.set_shader_parameter("lit", Vector4(c % 5, c / 5, state, 0) if c >= 0 else Vector4(-1, -1, 0, 0))
func _let_go() -> void:
	machines.sally(Vector2.ZERO, false, false)
	if held >= 0: var o: int = b.sim.squads[held].origin; b.drop(held, b.sim.cell_x(o), b.sim.cell_d(o)); held = -1
	casting = false; laying = false; machines.plan(0, -1, false)
	if hud: hud.sel = -1; hud.hover = -1; hud.hold = 0.0
	machines.aim(-1); _lit(-1)
var finger := -1 # browsers may number every new touch differently, so the first finger down is the one that plays
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and finger < 0: finger = e.index
		elif e.index != finger: return
		elif not e.pressed: finger = -1
	elif e is InputEventScreenDrag and e.index != finger: return
	if at == At.OVER and over_t > 0.0 and over_age > 0.9 and e is InputEventScreenTouch and e.pressed: over_t = 0.001 # a touch goes straight to the result
	if herald.live() and e is InputEventScreenTouch and e.pressed: herald.stop(); _watch() # a hand on the field: he can wait
	if hud == null or replay_i >= 0 and at == At.BATTLE or not (at == At.BATTLE or at == At.COUNT): return
	if e is InputEventScreenTouch:
		if e.pressed:
			if hud.skill_box().has_point(e.position) and not b.army.is_empty():
				if at != At.BATTLE: return
				if b.charge < 1.0: sfx.play("deny"); hud.complain(Tx.t("skill_wait")); return
				casting = true; sfx.play("pick"); return
			var way := hud.way_at(e.position)
			if way >= 0 and at == At.BATTLE: hud.complain(Tx.t("way_" + hud.WAYS[(0 if b.sim.squads[hud.ripe].kind == Sim.Kind.ARCHER else 2) + way] + "_d")); b.promote(hud.ripe, way == 1); hud.ripe = -1; Platform.vibrate(15); return
			if hud.rally_box().has_point(e.position):
				if at == At.BATTLE: var go: bool = b.sim.line > 0.0; b.rally(not go); sfx.play("horn", -2.0 if go else -6.0, 1.1 if go else 0.85); hud.complain(Tx.t("charge_d" if go else "rally_d")); Platform.vibrate(25)
				if at == At.BATTLE and b.sim.line == 0.0: sfx.play("cheer", -4.0)
				return
			if hud.works_box().has_point(e.position): laying = true; grab = e.position; sfx.play("pick"); return
			var u := hud.card_at(e.position)
			if u >= 0: hud.sel = u; hud.hold = 0.0; hud.sel_at = e.position; grab = e.position; sfx.play("pick"); return
			var g := ground(e.position); var q := b.sim.friend_squad_near(g.x, g.y)
			var o := _outside(g, q); if at == At.BATTLE and o >= 0 and b.recall(o): sfx.play("tap"); hud.complain(Tx.t("sally_back")); return
			if at == At.BATTLE and q >= 0 and b.lift(q): held = q; sfx.play("pick"); _hover_squad(g)
		elif laying: _lay(e.position)
		elif casting: casting = false; machines.aim(-1); cast(_aim_lane(e.position))
		elif hud.sel >= 0: _play_card(e.position)
		elif held >= 0:
			var g := ground(e.position); var no := b.sim.why_not_sally(held, g.x, g.y); var r := b.drop(held, g.x, g.y); held = -1; _lit(-1); machines.sally(g, false, false)
			if r == 0 and b.sim.cell_at(g.x, g.y) < 0: sfx.play("deny"); hud.complain(Tx.t("why_" + no))
			elif r == 4:
				if hud.teach: hud.teach = false; save.body.sallied = true; _store()
				Platform.vibrate(25); hud.complain(Tx.t("sally_go"))
	elif e is InputEventScreenDrag:
		if laying: _plan(e.position)
		elif casting: machines.aim(_aim_lane(e.position))
		elif hud.sel >= 0: hud.sel_at = e.position; _hover_card(e.position)
		elif held >= 0: var g := ground(e.position); b.drag(held, g.x, g.y + 0.15); _hover_squad(g)
func _site(p: Vector2) -> int: var g := ground(p + Vector2(0, -70)); return Sim.road_at(g.x, g.y) # a little above the finger
func _plan(p: Vector2) -> void: var q := _site(p) if p.distance_to(grab) >= 40.0 else -1; machines.plan(hud.work, q, b.why_not_build(q) == "")
func _lay(p: Vector2) -> void: # a touch on the medal changes the work; a drag to the road builds it
	laying = false; machines.plan(0, -1, false)
	if p.distance_to(grab) < 40.0: hud.choose(hud.work + 1); sfx.play("tap"); hud.complain(Tx.t("work_" + Battle.WORKS[hud.work] + "_d")); return
	if at != At.BATTLE or hud.works_box().has_point(p): return
	var r := b.build(hud.work, _site(p))
	if r != "": sfx.play("deny"); hud.complain(Tx.t("why_" + r))
	else: Platform.vibrate(20)
func _aim_lane(p: Vector2) -> int: return _target(p).y if b.army.lead == "su" and not hud.skill_box().has_point(p) else -1 # only the arrow storm is aimed
func cast(col: int) -> void: if b.cast(col): hud.say(Tx.t("skill_" + b.army.lead), 1.6); Platform.vibrate(30)
func _hover_squad(g: Vector2) -> void:
	var c := b.sim.cell_at(g.x, g.y); var st := 0.0
	if c >= 0: var o := b.sim.squad_at(c, held); st = 1.0 if o >= 0 and b.sim.squads[o].kind == b.sim.squads[held].kind and b.sim.squads[o].tier == 1 and b.sim.squads[held].tier == 1 and b.sim.squads[o].kind in [Sim.Kind.ARCHER, Sim.Kind.GUARD] else 0.0
	_lit(c, st); _tell(c); machines.sally(g, b.sim.why_not_sally(held, g.x, g.y) == "", c < 0 and g.y > 2.0)
func _outside(g: Vector2, q: int) -> int: # a touch on the squad that is out, or on its empty cell, calls it home
	var o := b.sim.sallied(); if o < 0 or o == q: return o
	for i: int in b.sim.squads[o].m: if b.sim.alive[i] and absf(b.sim.x[i] - g.x) < 0.45 and absf(b.sim.d[i] - g.y - 0.2) < 0.6: return o
	return -1
func _target(p: Vector2) -> Vector2i: # cell and column under the card; the column cards reach the whole field
	var g := ground(p + Vector2(0, -40)); return Vector2i(b.sim.cell_at(g.x, g.y), clampi(int(floor(g.x + 2.5)), 0, 4) if absf(g.x) < 2.9 and g.y > -0.3 else -1)
func _hover_card(p: Vector2) -> void:
	var i := b.find(hud.sel); if i < 0: return
	var card: String = b.hand[i].card; var t := _target(p); var wide := card in Battle.LANE; hud.hover = -1 if wide else t.x; hud.bad = b.why_not(card, t.x, t.y); _tell(-1 if wide else t.x); machines.aim(t.y if wide else -1)
func _play_card(p: Vector2) -> void:
	var u := hud.sel; var t := _target(p); var i := b.find(u); var toss := hud.tossing(p); hud.sel = -1; hud.hover = -1; hud.hold = 0.0; machines.aim(-1)
	if i < 0: return
	if toss: b.discard(u); sfx.play("tap")
	elif p.distance_to(grab) < 40.0 or hud.card_at(p) >= 0: hud.complain(Tx.t(("own_" if b is Siege else "") + b.hand[i].card + "_d")); return # a tap explains the card
	elif at != At.BATTLE: return
	else:
		var r := b.play(u, t.x, t.y)
		if r != "": sfx.play("deny"); hud.complain(Tx.t("why_" + r)); return
		Platform.vibrate(15)
	hud.drop_card(u)

func _probe_realm() -> Dictionary: # the strategy mode, for the browser test
	var vs := get_viewport().get_visible_rect().size; var f := func(p: Vector2) -> Array: return [p.x / vs.x, p.y / vs.y]
	var r := arena.r; var h := arena.hud
	var o := {"screen": "REALM_" + Arena.At.keys()[arena.at], "sky": [r.air, r.air_next, snappedf(r.air_t, 0.1), env.mood], "said": h.line.text if h.line_t > 0.0 else "", "alight": r.ash.values().filter(func(v: float) -> bool: return v < float(r.R.blaze.secs)).size(), "clock": snappedf(r.clock(), 0.01), "stock": r.side[0].stock, "age": r.side[0].age, "marks": r.side[0].marks, "army": r.count(0), "waiting": r.waiting(0), "sites": r.sites.map(func(z: Dictionary) -> int: return z.own), "lesson": h.taught, "held": arena.held, "arts": r.side[0].arts, "art_at": range(2).map(func(i: int) -> Array: return f.call(h.art(i).get_center())), "forts": r.sites.map(func(z: Dictionary) -> float: return z.fort), "plans": range(r.sites.size()).map(func(i: int) -> Array: return f.call(h.plan(i))), "choosing": h.choosing, "news": [r.news, snappedf(r.news_t, 0.1), r.news_n, h.reading] + r.news_took, "post": f.call(h.post().get_center()), "answers": range(2).map(func(i: int) -> Array: return [r.why_not_news(0, i)] + f.call(h.choice(i).get_center())), "forge": r.crafts(0), "steel": r.steel, "walls": [r.side[0].hp, r.side[1].hp, r.worn()], "mending": r.menders(0), "tents": r.tents.map(func(z: Dictionary) -> Array: return [r.hiring(z), z.take, r.hireling(z)] + f.call(h.on_map(Vector2(z.x, z.d)))), "duty": [r.duty.k, r.duty.got, r.duty.need, snappedf(r.duty.t, 0.1)] if not r.duty.is_empty() else [], "duty_won": r.duty_won, "looted": r.looted, "lord": f.call(h.on_map(Vector2(r.x[r.chiefs[1]], r.d[r.chiefs[1]]))) + [r.hp[r.chiefs[1]]] if r.lie and r.chiefs[1] >= 0 else [], "murk": arena.murk.size(), "dim": r.squads.filter(func(q: Dictionary) -> bool: return not q.dead and q.side == 0 and q.get("dim", false) and q.get("hid", false)).size(), "robbed": r.nodes.filter(func(z: Dictionary) -> bool: return z.side == 0 and z.get("rob", -1) == 1).map(func(z: Dictionary) -> Array: return f.call(h.on_map(Vector2(z.x, z.d)))) if r.lie else [], "prey": r.nodes.filter(func(z: Dictionary) -> bool: return z.side == 1).map(func(z: Dictionary) -> Array: return f.call(h.on_map(Vector2(z.x, z.d))) + [r.lie.open(Vector2(z.x, z.d)).distance_to(r.keep_at(1))]) if r.lie else [], "pales": r.pales.map(func(z: Dictionary) -> Array: return [z.s, z.t, z.hp]), "fence_at": _fence_spot(r, h, f), "aiming": arena.aim(arena.goal(arena.finger)) if arena.held >= 0 else "", "duty_map": f.call(h.on_map(r.duty_at())) if r.lie and not r.duty.is_empty() and r.duty_at() != Vector2.INF else [], "cart_map": f.call(h.on_map(Vector2(r.cart.x, r.cart.d))) if r.lie and not r.cart.is_empty() else [], "on_map": (r.sites.map(func(z: Dictionary) -> Array: return f.call(h.on_map(Vector2(z.x, z.d)))) + [f.call(h.on_map(r.keep_at(1))), f.call(h.on_map(r.keep_at(0)))]) if r.lie else [], "ranks": r.squads.filter(func(q: Dictionary) -> bool: return not q.dead and q.side == 0 and q.kind != Sim.Kind.PEASANT).map(func(q: Dictionary) -> Array: return [r.grade(q), q.m.filter(func(i: int) -> bool: return r.alive[i] == 1).size(), q.size]), "troops": range(r.squads.size()).filter(func(i: int) -> bool: return not r.squads[i].dead and r.squads[i].side == 0 and r.squads[i].kind != Sim.Kind.PEASANT).map(func(i: int) -> Array: var c := r.centre(i); return f.call(h.spot(c.x, c.y))), "home": f.call(h.spot(r.keep_at(0).x, r.keep_at(0).y) + Vector2(0, 60)), "hands": r.squads.filter(func(q: Dictionary) -> bool: return not q.dead and q.side == 0 and q.kind == Sim.Kind.PEASANT and not q.has("mend")).map(func(q: Dictionary) -> Array: var c := r.centre(r.squads.find(q)); return f.call(h.spot(c.x, c.y))), "bells": h.woe.map(func(i: int) -> Array: return f.call(h.bell(i))), "hidden": r.squads.filter(func(q: Dictionary) -> bool: return not q.dead and q.side == 0 and q.has("safe")).size(), "buttons": {}}
	o.cards = range(8).map(func(i: int) -> Array: return f.call(h.card(i).get_center())); o.rise = f.call(h.medal(false).get_center()); o.horn = f.call(h.medal(true).get_center()); o.pause = f.call(h.btn.get_global_rect().get_center()); o.rings = r.sites.map(func(z: Dictionary) -> Array: return f.call(h.spot(z.x, z.d))); if r.goal.type == "boats": o.boats = r.boats.map(func(b: Dictionary) -> Array: return [b.x, b.hp, b.held]); o.hauled = r.hauled
	o.raids = r.raids; o.tally = r.tally
	if r.goal.type == "scorch": o.scorched = r.scorched; o.grass = range(r.bush.size()).map(func(i: int) -> Array: return f.call(h.spot(r.bush[i][0], r.bush[i][1])) + [int(r.ash.has(i)), int(r.squads.any(func(g: Dictionary) -> bool: return g.get("hid", false) and g.side == 1 and Vector2(g.gx, g.gd).distance_to(Vector2(r.bush[i][0], r.bush[i][1])) < 0.5))])
	if not r.cart.is_empty(): o.cart = {"own": r.cart.own, "take": r.cart.take, "at": f.call(h.spot(r.cart.x, r.cart.d))}
	o.men = {}
	for i in r.squads.size(): if not r.squads[i].dead and r.squads[i].side == 0: var c: Vector2 = r.centre(i); o.men[str(i)] = [Realm.kind_name(r.squads[i].kind)] + f.call(h.spot(c.x, c.y))
	if arena is TaleField:
		var q: Tale = arena.t; var y: TaleHud = h; o.talk = arena.talk.size(); o.staves = range(q.staves.size()).map(func(s: int) -> Array: return f.call(h.spot(q.staves[s].x, q.staves[s].d)) + [int(q.bearer(s) >= 0), int(q.stave_home(s))]); o.brought = q.brought; o.stolen = q.stolen; o.gate = f.call(h.spot(q.keep_at(0).x, q.keep_at(0).y + 2.0)); o.has_it = q.bears(q.me); o.level = q.level; o.hero = f.call(h.spot(q.at_me().x, q.at_me().y)); o.on_hero = f.call(h.on_map(q.at_me())) if q.lie else []; o.up = q.alive_me(); o.hp = q.hp[q.me] / q.max_hp(0, q.hero_kind()) if q.alive_me() else 0.0; o.skills = range(4).map(func(i: int) -> Array: return [q.why_not(i)] + f.call(y.disc(i))); o.perks = range(q.offer.size() if y.settle >= TaleHud.CALM else 0).map(func(i: int) -> Array: return f.call(y.perk(i).get_center())); o.felled = q.felled; o.lead = q.who; o.mates = y.others().map(func(j: int) -> Array: return [q.his(j, "who")] + f.call(y.mate(y.others().find(j)))); o.gather = f.call(y.mate(maxi(0, q.team.size() - 1))); o.close = q.close; o.joint = q.joined; o.oath = q.oath; o.rounds = q.back_n; o.silver = int(q.silver); o.gear = q.gear; o.shop = y.shop; o.purse = f.call(y.purse().get_center()); o.wares = range(6).map(func(i: int) -> Array: return f.call(y.ware(i).get_center())); o.shut = f.call(y.shut_at().get_center()); o.fallen = q.fallen; o.home = f.call(y.face()); o.kills = q.kills
	for n: Ui.Btn in menus.find_children("*", "BaseButton", true, false): if not (n is WarUi.Boon and n.disabled): o.buttons[n.t] = f.call(n.get_global_rect().get_center())
	return o
func _probe() -> Dictionary: # positions are fractions of the screen; tests touch what a person would touch
	var vs := get_viewport().get_visible_rect().size; var f := func(p: Vector2) -> Array: return [p.x / vs.x, p.y / vs.y]
	var o := {"screen": At.keys()[at], "clock": snappedf(b.clock(), 0.01), "kills": b.sim.kills, "gate": b.sim.gate_hp, "out": Battle.Out.keys()[b.out], "grab": held >= 0 or hud != null and hud.sel >= 0, "charge": snappedf(b.charge, 0.01), "labour": snappedf(b.labour, 0.01), "works": b.sim.works.size(), "offer": b.offer, "boss": b.boss, "boons": b.boons, "gold": int(war.s.gold), "held_cities": war.s.held.keys(), "lead": war.s.lead, "skill": f.call(hud.skill_box().get_center()) if hud else [0, 0], "hand": b.hand.map(func(h: Dictionary) -> String: return h.card), "squads": {}, "cells": [], "buttons": {}, "power": snappedf((b as Siege).power, 0.1) if b is Siege else 0.0, "lanes": range(5).map(func(c: int) -> Array: return f.call(cam.unproject_position(Vector3(c - 2.0, 0, -6.0)))) if b is Siege else []}
	for q: int in b.sim.mine:
		var s: Dictionary = b.sim.squads[q]
		if not s.dead and s.cell >= 0: o.squads[s.cell] = Sim.NAMES[s.kind] + str(s.tier)
	for c in 10: o.cells.append(f.call(cam.unproject_position(Vector3(b.sim.cell_x(c), 0, -b.sim.cell_d(c)))))
	if run: o.run = run.s.duplicate(); o.run.erase("map")
	o.runs = save.body.runs; o.speed = speed; o.pace = pace_now()
	if hud: o.faster = f.call(hud.quick.get_global_rect().get_center()); o.shown = hud.cards.size(); o.pause = f.call(hud.btn.get_global_rect().get_center()); o.slots = [f.call(hud.slot(0)), f.call(hud.slot(1)), f.call(hud.slot(2))]
	for n: Ui.Btn in menus.find_children("*", "BaseButton", true, false):
		if n is WarUi.Boon and n.disabled: continue
		var nm: String = n.t if n.t != "" else String(n.name); if o.buttons.has(nm): o.buttons["1 " + nm] = o.buttons[nm] # the first of two that say the same
		o.buttons[nm] = f.call(n.get_global_rect().get_center())
	for m: Menus.GrandMap in menus.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Menus.GrandMap): o.cities = {}; for c: String in m.D.cities: o.cities[c] = f.call(m.get_global_rect().position + m.at(c) * m.get_global_rect().size / m.size) + [m.st.own[c], int(m.fn.is_valid() and Grand.may_march(m.D, m.st, c)), int(Grand.dug(m.st, c))]
	o.cut = menus.find_children("*", "BaseButton", true, false).filter(func(n: Control) -> bool: return n.get_parent().get("room") == null and not Rect2(Vector2.ZERO, vs).grow(1.0).encloses(n.get_global_rect())).map(func(n: Ui.Btn) -> String: return n.t if n.t != "" else String(n.name))
	return o
func _probe_free() -> Dictionary: ## for the browser tests: where everything is that a finger may want
	var c := field.r; var h := field.hud; var vs := get_viewport().get_visible_rect().size; var f := func(p: Vector2) -> Array: return [snappedf(p.x / vs.x, 0.001), snappedf(p.y / vs.y, 0.001)]
	var bt := {}; for n: Ui.Btn in menus.find_children("*", "BaseButton", true, false): bt[n.t] = f.call(n.get_global_rect().get_center())
	if not field.has_meta("den"): field.set_meta("den", c.map.thicket(c.map.starts[0]))
	var den: Vector2 = field.get_meta("den")
	var prey := -1; for p in range(1, field.r.players.size()): if prey < 0 and not field.r.players[p].out and not field.r.ally(p, 0): prey = p
	return {"posts": c.posts.map(func(o: Dictionary) -> Array: return [o.k, o.own, snappedf(o.t, 0.01)] + f.call(field.spot(Vector2(o.x, o.d)))), "buttons": bt, "screen": "FREE_" + CampWar.At.keys()[field.at], "clock": snappedf(c.clock(), 0.1), "out": c.out, "stock": c.players[0].stock.map(func(v: float) -> int: return int(v)), "age": c.players[0].age, "up": c.players[0].up, "heads": c.heads(0), "cap": c.cap(0), "foe": [c.players[1].age, c.squads_of(1).size(), c.squads_of(1, false).size(), c.halls_of(1).size()], "idle": field.idle().size(), "sel": field.sel.size(), "laying": field.laying, "fits": field.laying != "" and c.can_place(0, field.laying, field.lay_at), "tall": field.tall, "fps": Engine.get_frames_per_second(), "scale": get_viewport().scaling_3d_scale, "hint": h.hint,
		"keys": h.keys.map(func(k: CampHud.Act) -> Array: return [k.id, k.ok] + f.call(k.position + k.size * 0.5)), "pause": f.call(h.btn.position + h.btn.size * h.btn.scale * 0.5), "arms": h.arms.values().map(func(q: CampHud.Arm) -> Array: return [q.u, q.n, q.due] + f.call(q.position + q.size * 0.5)), "foe_id": prey, "saga": field.probe() if field is SagaWar else {}, "manned": c.squads_of(0).filter(func(i: int) -> bool: return c.squads[i].get("on", false) and c.squads[i].m.all(func(j: int) -> bool: return c.high[j] >= 1.0)), "hid": c.squads_of(0).filter(func(i: int) -> bool: return c.squads[i].get("hid", false)).size(), "grass": f.call(h.small.position + h.small.at(den)) + f.call(field.spot(den)) if den != Vector2.INF else [], "foe_at": f.call(h.small.position + h.small.at(field.r.map.starts[maxi(0, prey)])), "pace": f.call(h.quick.position + h.quick.size * h.quick.scale * 0.5), "purse": h.purse.map(func(q: Button) -> Array: return f.call(q.position + q.size * 0.5)), "work": range(3).map(func(i: int) -> int: return field.workers(i)), "away": f.call(h.away.position + h.away.size * 0.5) if h.away else null, "panel": f.call(h.panel().position), "small": f.call(h.small.position) + f.call(h.small.size), "halls": c.halls.map(func(o: Dictionary) -> Array: return [o.k, o.own, snappedf(o.built, 0.01), snappedf(o.hp / o.full, 0.01)] + f.call(field.spot(Vector2(o.x, o.d), 0.3)) + [o.line.size()]),
		"squads": range(c.squads.size()).filter(func(i: int) -> bool: return not c.squads[i].dead and c.centre(c.squads[i]) != Vector2.INF).map(func(i: int) -> Array: return [i, c.squads[i].u, c.squads[i].own, c.squads[i].node, c.squads[i].m.size()] + f.call(field.spot(c.centre(c.squads[i]), 0.4))), "nodes": c.map.nodes.map(func(z: Dictionary) -> Array: return [z.what, int(z.left)] + f.call(field.spot(Vector2(z.x, z.d))))}
