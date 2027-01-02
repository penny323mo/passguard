extends SceneTree
## The whole app without a window: play a stage, keep it as a record, watch it again, and walk every screen in a test language.
var fails := 0; var total := 0
func ok(id: String, c: bool, note := "") -> void: total += 1; fails += int(not c); print("PASS " if c else "FAIL ", id, "  " + note if note else "")
func texts(n: Node, out: Array) -> void:
	if (n is Label or n is Button) and n.text != "": out.append(n.text)
	for c in n.get_children(): if not c.is_queued_for_deletion(): texts(c, out)
func finish(app: Node) -> void:
	app.at = app.At.BATTLE; var n := 0
	while app.b.out == Battle.Out.RUN and n < 60 * 240: app._step(); n += 1
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var app: Node = load("res://main.tscn").instantiate(); root.add_child(app); await process_frame; app.set_process(false)
	app.arg["tour"] = "none"; app.save = SaveData.new(); app.open_war() # never touch the real save
	app.start_stage("A01"); app.bot = Bot.new("control"); finish(app); app.bot = null; var r: Array = app.save.body.get("replays", []); ok("REC-kept", r.size() == 1 and r[0].id == "A01" and r[0].won, "" if r.is_empty() else "%d bytes" % String(r[0].log).length())
	var back := SaveData.load_from(app.save.envelope()); var rr: Dictionary = back.body.replays[0]; ok("REC-survives-save", app.can_replay(rr))
	app.go_replays(); app.watch(rr); finish(app); ok("REC-same-battle", str(app.b.state_hash()) == rr.end, "%s s" % snappedf(app.b.clock(), 0.1)); app._results(); ok("REC-returns-to-list", app.at == app.At.MENU and app.save.body.replays.size() == 1)
	for i in 14: app.start_stage("A01"); app._keep_replay()
	ok("REC-last-ten", app.save.body.replays.size() == 10); var o: Dictionary = rr.duplicate(); o.sum = "x"; ok("REC-other-rules-refused", not app.can_replay(o))
	# a second language: nothing on any screen may be left in Chinese
	Tx.t("title"); var q := {}
	for k: String in Tx.table.zh: q[k] = String(Tx.table.zh[k]); var re := RegEx.create_from_string("[^\\x00-\\x7f]+"); q[k] = re.sub(q[k], "x", true)
	Tx.table["qa"] = q; Tx.lang = "qa"; var cjk := RegEx.create_from_string("[\\x{3000}-\\x{9fff}\\x{ff00}-\\x{ffef}]"); var left := []; var seen := 0; app.save.body.progress.unlocked = app.stages.order.A + app.stages.order.B
	for f: Callable in [app.go_title, app.go_road, app.go_march, app.go_map, app.go_camp, app.go_preview.bind("C04"), app.go_preview.bind("A03"), app.go_preview.bind("B06"), app.go_settings, app.go_replays, app.menus.book.bind(false), app.start_stage.bind("B01"), app.pause_battle, app.paused_menu, app.menus.book.bind(true), app._results]:
		f.call(); await process_frame; var t := []; texts(app, t); seen += t.size()
		for x: String in t: if cjk.search(x): left.append(x)
	ok("T15-second-language", left.is_empty() and seen > 60, "%d texts, left: %s" % [seen, left.slice(0, 5)]); Tx.lang = "zh"
	var was: bool = app.opt.flash; var seen_calm := []
	for i in 2: app.toggle("flash"); seen_calm.append([app.opt.flash, app.crowd.mats.all(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter("calm") == (1.0 if app.opt.flash else 0.0)), app.fx.mt.get_shader_parameter("calm") == (1.0 if app.opt.flash else 0.0)])
	ok("FX-03-setting-reaches-battle", app.opt.flash == was and seen_calm[0][0] != was and seen_calm.all(func(c: Array) -> bool: return c[1] and c[2]) and app.crowd.mats.size() > 10, str(seen_calm))
	var vp: Viewport = app.get_viewport(); var keep := vp.scaling_3d_scale; var path := []; app.slow = 0; app.smooth_ = 0; vp.scaling_3d_scale = 1.0
	for f: float in [60.0, 52.0, 60.0, 60.0]: app._adapt(f)
	path.append(vp.scaling_3d_scale); app._adapt(20.0); path.append(vp.scaling_3d_scale); app._adapt(20.0); path.append(vp.scaling_3d_scale)
	for i in 30: app._adapt(60.0)
	path.append(vp.scaling_3d_scale); ok("P-slow-phone-steps", is_equal_approx(path[0], 1.0) and is_equal_approx(path[1], 0.6) and is_equal_approx(path[2], 0.6) and path[3] > 0.65, "one slow second, 20 fps, the second after, half a minute smooth: %s" % [path]); app.slow = 0; vp.scaling_3d_scale = 1.0
	for i in 12: app._adapt(30.0, true)
	ok("P-low-power-keeps-picture", app.held30 and is_equal_approx(vp.scaling_3d_scale, 1.0), "a steady 30 that nothing improves: scale %.2f" % vp.scaling_3d_scale); vp.scaling_3d_scale = keep; app.slow = 0; app.held30 = false
	var gone := {}; var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	for lang: String in words: for w: String in words[lang].values(): for ch in w: if ch != "\n" and not (Ui.serif.has_char(ch.unicode_at(0)) and Ui.sans.has_char(ch.unicode_at(0))): gone[ch] = true
	var blank := []; var names := ["home", "war_map"]
	for k: String in Expedition.RELICS: names.append_array([Expedition.RELICS[k][1]] if Expedition.RELICS[k][1] != "lead" else ["lead_huo", "lead_su", "lead_yue"])
	for k: String in Expedition.SCHOOLS: names.append("card_" + Expedition.SCHOOLS[k][0])
	for k: String in Campaign.TROOPS: names.append(WarUi.TROOP_ART.get(k, "card_" + k))
	names.append_array(RunUi.PIC.values())
	for k: String in names: if Ui.art(k) == null: blank.append(k)
	ok("REQ-117-every-picture-exists", blank.is_empty(), "missing: %s of %d" % [blank, names.size()])
	ok("REQ-013-every-letter-has-a-shape", gone.is_empty(), "missing: %s" % "".join(gone.keys()))
	var views := []; for sc: String in ["forest", "fort"]: for sd: String in ["def", "att"]: for vw: String in ["tall", "wide"]: var vn := "%s_%s_%s" % [sc, sd, vw]; if not BattleEnv.VIEWS.data.has(vn) or not FileAccess.file_exists("res://assets/field/%s.webp" % vn) or not FileAccess.file_exists("res://assets/field/%s_s.webp" % vn): views.append(vn)
	ok("REQ-123-every-battlefield-is-drawn", views.is_empty(), str(views))
	var fld := BattleEnv.new("forest"); var cm := Camera3D.new(); var short_ := []
	for vs: Vector2 in [Vector2(402, 874), Vector2(375, 667), Vector2(820, 1180), Vector2(700, 1000), Vector2(1000, 700), Vector2(874, 402)]:
		fld.place(cm, vs); var look := -cm.transform.basis.z
		for z in [1.0, -8.0, -18.0]:
			var deep := (Vector3(0, 0.6, z) - cm.position).dot(look)
			if deep > fld.sun.directional_shadow_max_distance * fld.sun.directional_shadow_fade_start or deep < cm.near + 1.0: short_.append([vs, z, deep])
	ok("REQ-126-every-soldier-has-a-shadow", short_.is_empty(), str(short_)); cm.free(); fld.free()
	var bare: Array[String] = []
	for pg: Array in [["title", app.go_title], ["road", app.go_road], ["march", app.go_march], ["preview", app.go_preview.bind("A02")], ["camp", app.go_camp], ["settings", app.go_settings], ["replays", app.go_replays], ["book", app.menus.book.bind(false)], ["run", app.go_run]]: # no page may show the unlit end of the field
		pg[1].call(); if not root.disable_3d or not app.menus.get_children().any(func(c: Node) -> bool: return c is Menus.Backdrop or c is Menus.Vista): bare.append(pg[0])
	app.go_title(); ok("REQ-129-pages-have-a-picture", bare.is_empty(), str(bare))
	var hazy: Array[String] = []
	for we: WorldEnvironment in app.find_children("*", "WorldEnvironment", true, false): if we.environment.fog_enabled: hazy.append(str(we.name))
	ok("REQ-128-no-haze-on-soldiers", app.find_children("*", "WorldEnvironment", true, false).size() == 1 and hazy.is_empty(), str(hazy))
	var fxl := Fx.new(); var fcam := Camera3D.new(); root.add_child(fcam); fxl.cam = fcam; root.add_child(fxl); var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/field.gdshader"); var calm_field := Sim.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))); var most := 0; var dark: Array[String] = []
	for ev: Array in [[Sim.Ev.ICE, 0.0, 3.0, 1], [Sim.Ev.ZAP, 0.0, 3.0, 0.0, 3.0, 1], [Sim.Ev.FIRE, 0.0, 3.0, 2], [Sim.Ev.ARCANE, 0.0, 3.0, 0], [Sim.Ev.ENCHANT, 0.0, 3.0, 0, 2, 0], [Sim.Ev.MEND, 0.0, 3.0, 0], [Sim.Ev.DREAD, 0.0, 3.0, 0], [Sim.Ev.BOOM, 0.0, 3.0, 0]]:
		fxl.event(ev); fxl.shine([fm]); if int(fm.get_shader_parameter("lamps")) < 1: dark.append(str(ev[0]))
	for _r in 20: fxl.event([Sim.Ev.FIRE, 0.0, 3.0, 1])
	fxl.shine([fm]); most = int(fm.get_shader_parameter("lamps")); fxl.shine([fm], app.lamps_for(0.7)); most += 100 * int(fm.get_shader_parameter("lamps")); fxl.shine([fm]); var full: Vector4 = fm.get_shader_parameter("lamp_col")[0]; fxl.calm(true); fxl.shine([fm]); var soft: Vector4 = fm.get_shader_parameter("lamp_col")[0]
	for _r in 200: fxl.refresh(calm_field, 0.0, 1.0 / 60.0)
	fxl.shine([fm]); ok("REQ-127-effects-throw-light", dark.is_empty() and most == 208 and app.lamps_for(1.0) == 8 and soft.length() < full.length() * 0.5 and int(fm.get_shader_parameter("lamps")) == 0, "dark %s, lamps slow/full %d, less flashing %.2f of %.2f" % [dark, most, soft.length(), full.length()]); fxl.free(); fcam.free()
	var grave := Sim.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))); grave.add_foes(Sim.Kind.LIGHT, 0.0, 5.0, 1, 1); var dead_q := -1
	for gq in grave.n: if grave.alive[gq] and grave.foe[gq]: dead_q = gq
	grave.hurt(dead_q, 9999.0, 0.0, 0.0, 0); var tomb := Fx.new(); var tcam := Camera3D.new(); root.add_child(tcam); tomb.cam = tcam; root.add_child(tomb); var tall_then := 0.0; var tall_last := 9.0; var puffs := 0; var gk := grave.kind[dead_q]
	for gq in int((Sim.CORPSE + 0.55) * 60):
		grave.step(); grave.events.clear(); app.crowd.refresh(grave, 1.0, Sim.DT); var gwas := tomb.P.size(); tomb.refresh(grave, 1.0, Sim.DT); puffs += maxi(0, tomb.P.size() - gwas)
		if grave.used[dead_q] and grave.st[dead_q] == Sim.St.DEAD: tall_last = app.crowd.buf[gk][5]; tall_then = tall_last if gq == 90 else tall_then
	ok("REQ-131-the-fallen-leave-no-shards", dead_q >= 0 and tall_then > 0.5 and tall_last < 0.12 and puffs == 2, "height %.2f then %.2f, puffs %d" % [tall_then, tall_last, puffs]); ok("REQ-131-arrows-are-arrows", tomb.ar.mesh.get_faces().size() / 3 > 60 and tomb.ar.mesh.get_aabb().size.x < 0.06); tomb.free(); tcam.free()
	var still := BattleEnv.new("forest"); ok("REQ-123-only-one-gate-stands", still.castle_parts.all(func(n: MeshInstance3D) -> bool: return n.position.x != 0.0 or n.get_aabb().size.x > 2.1 or n.get_aabb().position.y > 1.2), "a wall part is as narrow as the gate"); still.free()
	var fx: Fx = app.fx; var shown := {}; var E := Sim.Ev
	for e: Array in [[E.ICE, 0.0, 5.0, 7001], [E.ZAP, 0.0, 5.0, 0.0, 5.0, 1], [E.FIRE, 0.0, 5.0, 1], [E.ARCANE, 0.0, 5.0, 0], [E.ENCHANT, 0.0, 5.0, 0, 1, 0], [E.MEND, 0.0, 5.0, 0], [E.DREAD, 0.0, 5.0, 0], [E.BOOM, 0.0, 5.0, 0], [E.DRUM, 0.0, 5.0, 0], [E.SWEEP, 0.0, 5.0, 0.0]]: fx.P.clear(); fx.event(e); shown[e[0]] = fx.P.filter(func(p: Array) -> bool: return p[7] >= Fx.BOOM and maxf(p[4], p[5]) >= 1.2).size()
	ok("REQ-121-every-element-and-skill-is-seen", shown.values().all(func(n: int) -> bool: return n > 0), str(shown)); ok("REQ-121-ice-stands-on-the-field", fx.spikes.size() >= 8); fx.P.clear(); fx.spikes.clear()
	for k in 400: fx.event([E.BOOM, 0.0, 5.0, 0]); fx.event([E.ICE, 0.0, 5.0, 8000 + k])
	ok("REQ-121-effects-never-overflow", fx.P.size() <= Fx.N and fx.spikes.size() <= 160, "%d %d" % [fx.P.size(), fx.spikes.size()]); ok("REQ-132-a-stone-lands-without-fire", fx.shards.size() == 96 and not fx.P.any(func(q: Array) -> bool: return q[7] == Fx.BOOM or q[7] == Fx.FLAME), "%d pieces" % fx.shards.size())
	for k in 180: fx._tumble(1.0 / 60.0)
	ok("REQ-132-broken-stone-clears-away", fx.shards.is_empty() and fx.rubble.visible_instance_count == 0); fx.P.clear(); fx.spikes.clear()
	for e: Array in [[E.ICE, 0.0, 5.0, 9001], [E.ZAP, 0.0, 5.0, 0.0, 5.0, 1], [E.ARCANE, 0.0, 5.0, 0], [E.BOOM, 0.0, 5.0, 0]]:
		fx.P.clear(); fx.event(e); ok("REQ-217-magic-%d-throws-up-smoke" % e[0], fx.P.filter(func(q: Array) -> bool: return q[7] == Fx.SMOKE).size() >= 5)
	for k in 90: for z in 12: fx.event([[E.FIRE, 0.0, 5.0, 2], [E.ZAP, 0.0, 5.0, 0.0, 5.0, 1]][z % 2])
	ok("REQ-217-a-storm-of-magic-stays-bounded", fx.P.size() <= Fx.N and fx.lamps.size() <= 40); fx.P.clear(); fx.spikes.clear(); fx.lamps.clear()
	for wave in 20: fx.event([Sim.Ev.RAIN, 0.0, 0.0, 1])
	ok("REQ-235-a-storm-of-real-arrows", fx.falls.size() >= 34 and fx.falls.size() <= 150 and fx.falls[0][1].y < -0.8 and fx.falls[0][1].z < 0.0, str(fx.falls.size())); fx.falls.clear(); fx.P.clear()
	ok("REQ-228-a-tired-phone-gets-less-dust", Fx.dust_for(1.0, 0) == 1.0 and Fx.dust_for(0.86, 0) < 0.7 and Fx.dust_for(0.6, 0) < 0.4 and Fx.dust_for(1.0, 280) == 0.0)
	fx.airy = 0.0; fx.dust(Vector3.ZERO, 9); var none := fx.P.size(); fx.spark(Vector3.ZERO, Vector3.UP, 4, Color.WHITE); ok("REQ-228-only-dust-is-thinned", none == 0 and fx.P.size() == 5, "%d %d" % [none, fx.P.size()]); fx.airy = 1.0; fx.P.clear()
	ok("REQ-122-every-sound-has-a-recording", Sfx.VOL.keys().all(func(k: String) -> bool: return not app.sfx.bank[k].is_empty()) and Sfx.VOL.has("mend") and Sfx.VOL.has("dread"))
	var sx: Sfx = app.sfx; var one_shot := ["slam", "sweep", "zap", "fire", "ice", "arcane"]; ok("REQ-165-skills-have-three-recordings", one_shot.all(func(k: String) -> bool: return sx.bank[k].size() >= 3))
	var was_ear := sx.ear; sx.ear = Vector3(0, 40, 21); ok("REQ-423-loud-where-he-looks", is_zero_approx(sx.far([Sim.Ev.HIT, 0.0, 40.0, 0]) + 0.25) and sx.far([Sim.Ev.HIT, 0.0, 60.0, 0]) < -7.0, str(sx.far([Sim.Ev.HIT, 0.0, 40.0, 0]))); sx.ear = was_ear
	ok("REQ-423-left-and-right", sx.cam == app.cam and sx._side([Sim.Ev.HIT, -1.5, 5.0, 0]) < sx._side([Sim.Ev.HIT, 1.5, 5.0, 0]) and is_nan(sx._side([Sim.Ev.GATE, 1.0, 1.0, 0])) and sx.placed.size() == 20)
	var drags := []; for k: String in Sfx.GAP: for w: AudioStream in sx.bank.get(k, []): if w.get_length() > 5.0: drags.append(k)
	ok("REQ-165-no-blow-holds-a-voice-for-long", drags.is_empty(), str(drags))
	sx.weather("night"); var crickets: AudioStream = sx.breeze.stream; sx.weather("rain"); var wetted := sx.raining and sx.breeze.stream == null; sx.weather("day"); ok("REQ-165-every-hour-has-its-air", wetted and crickets != null and sx.breeze.stream != null and sx.breeze.stream != crickets)
	app.start_stage("C01"); var ev: BattleEnv = app.env; var whole: bool = ev.gate_worn == 0.0 and ev.gate_fall == 0.0 and ev.gatehouse.size() == 4 and ev.gatehouse.all(func(n: Node3D) -> bool: return n.visible); var falls := 0
	for part: float in [0.7, 0.7, 0.3, 0.0, 0.0]: for beat in 60: falls += int(ev.gate_tick(part, 1.0 / 60.0))
	ok("REQ-119-gate-shows-its-damage", whole and falls == 1 and ev.gate_worn == 1.0 and ev.gate_fall == 1.0, "whole %s, fell %d times" % [whole, falls])
	app.b.sim.gate_hp -= 1; app.hud._process(0.016); ok("REQ-119-hitting-the-enemy-is-not-a-wound", app.hud.red == 0.0)
	var knock := [Sim.Ev.GATE, 0.0, 0.0, 1]; app.sfx.muted = false; app.sfx.last.clear(); app.sfx.event(knock); ok("REQ-119-enemy-gate-sounds-like-wood", app.sfx.last.has("ram") and not app.sfx.last.has("gate") and app.sfx.bank.ram.size() == 3 and app.sfx.bank.breach.size() == 1)
	app.hud._skill(); app.hud._power(); ok("REQ-116-medal-and-orders-follow-the-battle", app.hud.medal.material.get_shader_parameter("charge") == app.b.charge and app.hud.orders.material.get_shader_parameter("have") == app.b.power and app.hud.skill_box().grow(16).encloses(Rect2(app.hud.medal.position, app.hud.medal.size)))
	app.start_stage("A01"); var clean: bool = app.paces.is_empty(); app.paces.append_array([60.0, 58.0, 50.0]); app._keep_replay(); app.go_replays(); var said := []; texts(app.menus, said); ok("REQ-120-record-shows-frame-rate", clean and app.save.body.replays[0].fps == 56.0 and "\n".join(said).contains(Tx.t("record_pace", 56)), str(app.save.body.replays[0].fps))
	app.start_stage("C01"); ok("REQ-119-next-battle-has-a-whole-gate", app.env.gate_worn == 0.0 and app.env.gate_fall == 0.0)
	app.start_stage("A01"); ok("REQ-119-defender-sees-no-gatehouse", app.env.gatehouse.all(func(n: Node3D) -> bool: return not n.visible)); app.b.sim.gate_hp -= 1; app.hud._process(0.016); ok("REQ-119-own-gate-hit-flashes", app.hud.red > 0.0); app.sfx.muted = false; app.sfx.last.clear(); app.sfx.event(knock); ok("REQ-119-own-gate-rings-the-alarm", app.sfx.last.has("gate") and not app.sfx.last.has("ram"))
	var roof := true; var under := ""
	for sid: String in ["A01", "A06", "C01"]:
		app.start_stage(sid); app.hud._place()
		for key: String in Tx.table[Tx.lang].keys():
			if not key.begins_with("tip_"): continue
			app.hud.say(Tx.t(key)); var bw: float = app.hud.wide(); var br := Rect2(app.hud.banner.position.x + app.hud.size.x * 0.5 - bw * 0.5, app.hud.banner.position.y - 4, bw, 96); under += " "
			if br.intersects(Rect2(app.hud.quick.position, app.hud.quick.size * app.hud.quick.scale)) or br.intersects(Rect2(app.hud.btn.position, app.hud.btn.size * app.hud.btn.scale)): roof = false; under += key
	ok("REQ-133-banner-leaves-the-buttons-free", roof and under.length() > 2, under.strip_edges())
	app.start_stage("C01"); app.hud.say("x"); app.b.out = Battle.Out.WIN; app._finish(); var hush: bool = app.hud.banner_t <= 0.0; var clinks := [0]; var row := Menus.Stars.new(2, 78.0); root.add_child(row); row.arrive(func() -> void: clinks[0] += 1)
	for k in 60: row._process(0.05)
	ok("REQ-133-stars-land-one-by-one", hush and clinks[0] == 2 and row.t == 9.0, "%d" % clinks[0]); row.queue_free(); ok("REQ-133-provisions-are-provisions", WarUi.Boon.ART.stock == "card_stores" and Ui.art("card_stores") != null)
	ok("REQ-134-every-event-has-its-scene", (Expedition.EVENTS.keys() + ["camp", "fight", "elite", "boss"]).all(func(k: String) -> bool: return ResourceLoader.exists("res://assets/ui/ev_%s.jpg" % k)))
	var film: Image = load("res://assets/fx_sheet.png").get_image(); if film.is_compressed(): film.decompress()
	var warm := func(px: int, py: int) -> bool: var dab := film.get_pixel(px, py); return dab.a > 0.5 and dab.r > dab.b + 0.2
	ok("REQ-135-every-fire-reads-the-right-picture", film.get_size() == Vector2i(2048, 2560) and warm.call(64, Fx.FLAME_ROW + 100) and warm.call(8 * 256 - 128, 256 - 128 + 20) and FileAccess.get_file_as_string("res://shaders/torch.gdshader").contains("vec2(0.0, %d.0)" % Fx.FLAME_ROW) and FileAccess.get_file_as_string("res://shaders/fx.gdshaderinc").contains("flame ? %d.0" % Fx.FLAME_ROW))
	_endings(app.conf); _commander(app); _uproar(app); _marks(app); _yard(app); _horn(app); _raid(app)
	print("TOTAL %d FAILED %d" % [total, fails]); app.queue_free(); await process_frame; quit(mini(fails, 100))
func _endings(conf: Dictionary) -> void:
	for fell: bool in [true, false]:
		var field_end := Sim.new(conf, 5); field_end.add_friend(Sim.Kind.GUARD, 1); field_end.add_friend(Sim.Kind.ARCHER, 6); for man in 6: field_end.spawn(Sim.Kind.LIGHT, true, -1.0 + 0.4 * man, 4.0, -1, 0)
		field_end.gate_hp = 0 if fell else 5; var fallen_before := field_end.kills; var ours_up := 0; var still := 0
		for man in 330: Ending.step(field_end, man * Sim.DT, fell)
		for man in field_end.n: if field_end.used[man] and field_end.alive[man]: still += int(field_end.foe[man] == 1 and field_end.d[man] < 5.0); ours_up += int(field_end.foe[man] == 0)
		ok("REQ-137-the-field-shows-who-won-%s" % ("gate-fell" if fell else "gate-held"), still == 0 and (ours_up == 0) == fell and field_end.kills == fallen_before and field_end.gate_hp == (0 if fell else 5), "left %d ours %d" % [still, ours_up])
func _commander(app: Node) -> void:
	app.start_stage("B06"); app.at = app.At.BATTLE; app.b.sim.gate_hp = 99; app.b.sim.tick = int(94.2 / Sim.DT); app.b._boss(); app._step(); app.b.sim.d[app.b.sim.lord] = 5.0; app._frame(); app._watch(); var called: bool = app.herald.live() and app.herald.title == Tx.t("boss_name_B06") and app.b.sim.lord >= 0
	var plain: float = app.cam.fov; app.herald.age = 1.0; app._watch(); var near: bool = app.cam.fov < plain * 0.6 and app.hud.modulate.a < 0.1
	var touch := InputEventScreenTouch.new(); touch.pressed = true; touch.position = Vector2(5, app.hud.size.y * 0.5); app._unhandled_input(touch); touch.pressed = false; app._unhandled_input(touch)
	app._frame(); var half: float = deg_to_rad(app.cam.fov) * 0.5; var ahead: Vector3 = -app.cam.global_basis.z; app._gaze(Vector3(0, 0, -200), 1.0, 0.4); var over: float = ahead.angle_to(-app.cam.global_basis.z) + deg_to_rad(app.cam.fov) * 0.5; ok("REQ-138-the-eye-stays-inside-the-painted-field", over < half + 0.002, "%.3f of %.3f" % [over, half]); app._frame()
	ok("REQ-138-commander-is-announced", called and near, "called %s, near %s" % [called, near]); ok("REQ-138-a-touch-gives-the-field-back", not app.herald.live() and is_equal_approx(app.cam.fov, plain) and app.hud.modulate.a == 1.0)
	app.hud._place(); app.hud.turned = false; var bad := ""
	for key: String in Tx.table[Tx.lang].keys():
		if not key.begins_with("boss_") or key.begins_with("boss_name"): continue
		app.hud.say(Tx.t(key)); var box := Rect2(app.hud.banner.position.x + app.hud.size.x * 0.5 - app.hud.wide() * 0.5, app.hud.banner.position.y - 4, app.hud.wide(), 96)
		if box.intersects(app.hud.boss_box()): bad += key + " "
	ok("REQ-138-banner-leaves-the-commander-s-strength-in-sight", app.hud.boss_box().has_area() and bad == "", bad)
func _uproar(app: Node) -> void: # REQ-139: the field is heard as a whole
	app.start_stage("C01"); var siege: String = app.sfx.tune; app.start_stage("A01"); var guard: String = app.sfx.tune; app.expected = 0.0; app.b.sim.lord = 0; var hunt: String = app._air(); app.sfx.song(hunt); var heard_: String = app.sfx.music.stream.resource_path
	ok("REQ-149-each-battle-has-its-music", siege == "siege" and guard == "battle" and hunt == "boss" and heard_.ends_with("music_boss.wav") and app.sfx.music.stream.loop_mode != AudioStreamWAV.LOOP_DISABLED, "%s %s %s" % [siege, guard, hunt])
	app.sfx.options(true, true); var twice := 0; var had := -1
	for k in 60:
		app.sfx.last.clear(); app.sfx.pool.map(func(v: AudioStreamPlayer) -> void: v.stop()); app.sfx.play("clang"); twice += int(app.sfx.before.clang == had); had = app.sfx.before.clang
	ok("REQ-151-blows-vary", twice == 0 and ["bow", "hit", "clang", "fall"].all(func(k: String) -> bool: return app.sfx.bank[k].size() == 7), "%d repeats" % twice)
	app.sfx.options(true, false); var hush: bool = not app.sfx.music.playing and not app.sfx.leaving.playing; app.sfx.options(true, true); ok("REQ-149-music-off-is-silent", hush and app.sfx.music.playing); app.b.sim.lord = -1
	var s: Sfx = app.sfx; s.muted = false; var on := s.sound_on; s.sound_on = true; s.swell = 0.0
	ok("REQ-139-more-men-more-noise", Sfx.heat(0) == 0.0 and Sfx.heat(6) > 0.0 and Sfx.heat(30) > Sfx.heat(6) and Sfx.heat(500) == 1.0)
	for i in 90: s.rumble(1.0, 1.0 / 60)
	var full := s.swell; var loudest: float = s.din.volume_db
	for i in 180: s.rumble(0.0, 1.0 / 60)
	var hushed := s.swell; s.rumble(1.0, 1.0); s.sound_on = false; s.rumble(1.0, 0.1); ok("REQ-139-the-din-swells-and-dies", full == 1.0 and hushed == 0.0 and s.swell < 0.1 and loudest <= -10.0, "%.2f %.2f %.2f" % [full, hushed, s.swell])
	ok("REQ-139-the-din-is-a-loop", (s.din.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(s.din.stream.get_length() - 12.0) < 0.1)
	s.sound_on = on; s.swell = 0.0; s.din.stop()
func _marks(app: Node) -> void: # REQ-140: what is about to be hit is shown on the ground, and only then
	app.start_stage("B06"); app.at = app.At.BATTLE; var m: Machines = app.machines; m.danger([7, 2], app.b.sim, 0.5)
	var there := m.cells.filter(func(c: Node3D) -> bool: return c.visible); var right: bool = there.size() == 2 and is_equal_approx(there[0].position.x, app.b.sim.cell_x(7)) and is_equal_approx(there[1].position.z, -app.b.sim.cell_d(2))
	m.danger([], app.b.sim, 0.0); ok("REQ-140-cells-in-danger-glow-until-struck", right and m.cells.all(func(c: Node3D) -> bool: return not c.visible))
	app.fx.P.clear(); app.fx.event([Sim.Ev.SWEEP, 0.0, 5.0, 0.8]); var arcs: Array = app.fx.P.filter(func(p: Array) -> bool: return p[7] == Fx.SLASH); ok("REQ-140-the-arc-follows-the-blow", arcs.size() == 2 and is_equal_approx(arcs[0][11], fposmod(PI * 1.5 + 0.8, TAU)))
func _touch(app: Node, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.pressed = down; e.position = p; app._unhandled_input(e)
func _horn(app: Node) -> void: # REQ-171: one medal gathers the army and sends it in
	app.start_stage("C01"); app.at = app.At.BATTLE; app._frame(); var p: Vector2 = app.hud.rally_box().get_center(); _touch(app, p, true); _touch(app, p, false); var held: bool = app.b.sim.line > 0.0; _touch(app, p, true); _touch(app, p, false)
	var clear: bool = not app.hud.rally_box().intersects(app.hud.skill_box()); ok("REQ-171-one-medal-holds-and-sends", held and app.b.sim.line == 0.0 and clear)
	app.start_stage("B01"); ok("REQ-171-no-medal-for-defenders", not app.hud.rally_box().has_area())
func _raid(app: Node) -> void: # REQ-166, 167: a squad is dragged out of the gate, and called home with a touch
	app.save.body.erase("sallied"); app.start_stage("B01"); app.at = app.At.BATTLE; app._frame(); var taught: bool = app.hud.teach; var s: Sim = app.b.sim; var q: int = s.mine.filter(func(k: int) -> bool: return s.squads[k].kind != Sim.Kind.CATAPULT)[0]
	var from: Vector2 = app.cam.unproject_position(Vector3(s.cell_x(s.squads[q].cell), 0, -s.cell_d(s.squads[q].cell))); var to: Vector2 = app.cam.unproject_position(Vector3(0, 0, -4.6))
	_touch(app, from, true); var m := InputEventScreenDrag.new(); m.position = to; app._unhandled_input(m); var shown: bool = app.held == q and app.machines.spot.visible; _touch(app, to, false)
	ok("REQ-166-a-drag-sends-them-out", shown and s.sallied() == q and app.held < 0 and not app.machines.spot.visible and absf(s.squads[q].od - 4.6) < 0.2)
	_touch(app, from, true); _touch(app, from, false); ok("REQ-166-a-touch-calls-them-home", s.sallied() < 0 and app.held < 0)
	var over_: bool = not app.hud.teach; app.start_stage("B01"); ok("REQ-168-shown-until-done-once", taught and over_ and not app.hud.teach)
	var seen := true
	for k: String in ["grain", "chest", "flag"]: app.machines.prize({"kind": k, "x": 0.0, "d": 5.0, "left": 9.0, "held": 0.5, "met": false}, 1.6, 0.1); seen = seen and app.machines.prizes[k].visible and app.machines.prizes[k].get_child_count() >= 3 and app.machines.ring.visible
	app.machines.prize({}, 1.6, 0.1); ok("REQ-167-supplies-are-seen-then-gone", seen and not app.machines.ring.visible and app.machines.prizes.values().all(func(n: Node3D) -> bool: return not n.visible))
	app.start_stage("B01")
func _yard(app: Node) -> void: # REQ-141: the engineers' medal under a finger
	app.start_stage("B01"); app.at = app.At.BATTLE; app._frame(); var h: Hud = app.hud; h._place(); var c: Vector2 = h.works_box().get_center(); var was := h.work
	_touch(app, c, true); _touch(app, c, false); ok("REQ-141-a-touch-changes-the-work", h.work == (was + 1) % 3 and app.b.sim.works.is_empty() and not app.laying); h.choose(0)
	var to: Vector2 = app.cam.unproject_position(Vector3(0, 0, -5.5)) + Vector2(0, 70); _touch(app, c, true); var m := InputEventScreenDrag.new(); m.position = to; app._unhandled_input(m); var shown: bool = app.machines.spot.visible and app.machines.ghost != null; _touch(app, to, false)
	ok("REQ-141-a-drag-builds-there", shown and app.b.sim.works.size() == 1 and app.b.sim.works[0].x == 0.0 and app.b.sim.works[0].d == 5.5 and not app.machines.spot.visible, str(app.b.sim.works))
	app.machines._stand(app.b.sim.works); ok("REQ-141-the-work-is-seen", app.machines.built[0].size() == 1 and app.machines.built[0][0].visible)
	ok("REQ-141-medals-apart", not h.works_box().intersects(h.skill_box()) and not range(3).any(func(i: int) -> bool: return h.works_box().grow(-6).intersects(Rect2(h.slot(i) - Card.SIZE * h.cs * 0.5, Card.SIZE * h.cs))) and h.works_box().size.x >= 132.0)
	for z: Array in [[Vector2(1206, 2622), false], [Vector2(1206, 2622), true], [Vector2(1206, 1700), false], [Vector2(1966, 2622), false], [Vector2(3496, 2622), false], [Vector2(5700, 2622), false]]: # REQ-145: the bin keeps clear of the hand and the medals on every shape of screen
		var was_size: Vector2 = h.size; var hand: bool = h.left_hand; h.size = z[0]; h.left_hand = z[1]; h._place(); var r: Rect2 = h.bin(); ok("REQ-145-bin-apart-%dx%d%s" % [z[0].x, z[0].y, "-left" if z[1] else ""], Rect2(Vector2.ZERO, z[0]).encloses(r) and not r.intersects(h.skill_box()) and not r.intersects(h.works_box()) and range(3).all(func(k: int) -> bool: return not r.grow(-6).intersects(Rect2(h.slot(k) - Card.SIZE * h.cs * 0.5, Card.SIZE * h.cs))), str(r)); h.size = was_size; h.left_hand = hand; h._place()
	h.sel = app.b.hand[0].uid; h.over = 9.0; var kept := true
	for z in 10: var at: Vector2 = h.to_screen(app.b.sim.cell_x(z), app.b.sim.cell_d(z)) + Vector2(0, 40); kept = kept and h.on_board(at) and not h.tossing(at) and not h.bin().has_point(at)
	ok("REQ-145-no-cell-throws-a-card-away", kept); ok("REQ-145-the-bin-does", h.tossing(h.bin().get_center())); h.over = 0.1; ok("REQ-145-not-in-passing", not h.tossing(h.bin().get_center())); h.sel = -1; h.over = 0.0
	var q: int = app.b.sim.mine[0]; app.b.sim.squads[q].tier = 2; app.b.sim.cmd_reinforce(q); app.at = app.At.BATTLE; h.ripe = app.b.ripe(); ok("REQ-144-choices-apart", h.ripe == q and range(2).all(func(i: int) -> bool: return not h.way_box(i).intersects(h.works_box()) and not h.way_box(i).intersects(h.skill_box()) and range(3).all(func(k: int) -> bool: return not h.way_box(i).grow(-6).intersects(Rect2(h.slot(k) - Card.SIZE * h.cs * 0.5, Card.SIZE * h.cs)))))
	_touch(app, h.way_box(1).get_center(), true); _touch(app, h.way_box(1).get_center(), false); ok("REQ-144-a-touch-chooses", int(app.b.sim.squads[q].get("way", 0)) in [Sim.Way.SWIFT, Sim.Way.WALL] and app.held < 0)
	app.start_stage("B01"); app.menus.book(true); var said := []; texts(app.menus, said); var page := "\n".join(said); ok("REQ-146-the-book-tells-all", ["突擊", "物資", "收兵", "拒馬", "火油", "陷坑", "高台", "泉水", "碎石", "盾牆", "掩護", "共鳴", "火箭隊", "連弩隊", "陷陣隊", "鐵壁隊"].all(func(k: String) -> bool: return k in page)); app.menus.close()
	app.start_stage("C01"); ok("REQ-141-no-medal-when-attacking", app.hud.yard == null and not app.hud.works_box().has_area())
