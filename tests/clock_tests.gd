extends SceneTree
## The pages round the system clock on the upright cover of the foldable (PG-REQ-426): nothing behind it, and nothing pushed aside for it that does not stand beside it.
var bad := 0
func ok(id: String, c: bool, note := "") -> void: bad += int(not c); print(("PASS " if c else "FAIL ") + id + "  " + note)
func _initialize() -> void: run.call_deferred()
func rest(k: int) -> void: for z in k: await process_frame
func run() -> void:
	var sv := SubViewport.new(); sv.size = Vector2i(466, 678); sv.size_2d_override_stretch = true; var z := minf(466.0 / 1206.0, 678.0 / 2622.0); var vs := Vector2(466, 678) / z; sv.size_2d_override = Vector2i(vs); root.add_child(sv)
	Platform.edges = Vector4(0, 0, 82.0 / 466.0, 0.03); var app: Node = load("res://main.tscn").instantiate(); sv.add_child(app); await rest(3)
	app.arg["tour"] = "none"; app.save = SaveData.new(); app.open_war(); app.save.body.realm_seen = true; var clock := Rect2(Vector2(391, 85) / z, Vector2(54, 72) / z); var glass := Rect2(Vector2.ZERO, vs).grow(1.0)
	for p: Array in [["title", app.go_title], ["saga", app.go_saga], ["free", app.go_free], ["grand", app.go_grand], ["march", app.go_march], ["settings", app.go_settings], ["merits", app.go_merits], ["tales", app.go_tales], ["realms", app.go_realms], ["road", app.menus.road]]:
		p[1].call(); await rest(10); var hit := ""; var out := ""; var lo := vs.x; var hi := 0.0
		for c: Control in app.menus.find_children("*", "Control", true, false):
			if not c.is_visible_in_tree() or c is Container or not (c is Ui.Btn or c is Label): continue
			var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size); if c is Label: var w := minf(r.size.x, (c as Label).get_minimum_size().x * c.get_global_transform().get_scale().x); r = Rect2(r.get_center().x - w * 0.5, r.position.y, w, r.size.y)
			if r.intersects(clock): hit += str(c) + " "
			if not glass.encloses(r): out += str(c) + " "
			if c is Ui.Btn: lo = minf(lo, r.position.x); hi = maxf(hi, r.end.x)
		ok("REQ-426-clear-of-the-clock-" + p[0], hit == "" and out == "", hit + out)
		if p[0] in ["title", "merits", "march", "free", "grand", "road"]: ok("REQ-426-in-the-middle-" + p[0], absf((lo + hi) * 0.5 - vs.x * 0.5) < vs.x * 0.02, "%.0f..%.0f of %.0f" % [lo, hi, vs.x])
		if p[0] == "title": ok("REQ-426-from-side-to-side", hi - lo > vs.x * 0.94)
	app.save.body.tales = {}; for t: Dictionary in Tale.conf().wars: app.save.body.tales[t.id] = 5
	for f: Array in [["free", func() -> void: app.go_free_war({"size": "small", "seed": 12, "lie": "hills", "posts": true, "players": [{"faction": "iron", "team": 0, "level": -1}, {"faction": "wolf", "team": 1, "level": 0}]})], ["tale", app.go_tale.bind("Z3")], ["realm", func() -> void: app.go_war(Wars.front(app._realm_conf(), app.save.body))]] + ["S1", "S2", "S3", "S4", "S5", "S6"].map(func(c: String) -> Array: return [c, app.go_saga_war.bind(c)]):
		f[1].call(); await rest(25); var h: Control = app.field.hud if f[0] == "free" or f[0][0] == "S" else app.arena.hud; var fine := true; h.queue_redraw(); await rest(3)
		for c: Control in [h.btn, h.quick]: var r: Rect2 = Rect2(c.position, c.size * c.scale); fine = fine and glass.encloses(r) and not r.intersects(clock) and r.position.x >= h.end
		if h is SagaHud: fine = fine and not (h as SagaHud).talk.book().intersects(clock)
		ok("REQ-426-the-field-" + f[0], fine and h.btn.position.x + h.btn.size.x * h.btn.scale.x > vs.x * 0.97, str([h.btn.position, h.quick.position, h.end])); app.go_title(); await rest(4)
	print("CLOCK failed ", bad); quit(mini(bad, 1))
