class_name Tour extends Node
## Automatic walk through the game for screenshots and films: --tour=A01 --plan=control --shots=dir. Uses the scripted player, never the save.
var app: Node; var o: Dictionary; var n := 0
func _init(a: Node, arg: Dictionary) -> void: app = a; o = arg
func shot(name_: String) -> void:
	if not o.has("shots"): return
	await RenderingServer.frame_post_draw; n += 1; get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [o.shots, n, name_])
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var id: String = o.tour; app.war = Campaign.new({"gold": 640, "held": {"A01": 3, "B01": 3, "C01": 2, "A02": 3, "C02": 3, "B02": 2, "A03": 3}, "lv": {"archer": 2, "guard": 3, "hero": 2, "light": 2}, "lead": o.get("lead", "su"), "raid": "B02", "raid_left": 2}); await wait(1.2); await shot("title")
	if o.get("menus", "1") == "1": app.go_map(); await wait(0.8); await shot("map"); app.go_camp(); await wait(0.5); await shot("camp"); app.go_settings(); await wait(0.4); await shot("settings"); app.go_preview(id); await wait(0.6); await shot("preview")
	app.bot = Bot.new(o.get("plan", "control"), 0.7); app.bot.works = true; app.start_stage(id); app.speed = int(o.get("speed", "1")); await wait(1.5); await shot("count"); var next := float(o.get("from", "6"))
	while app.at != app.At.OVER:
		await get_tree().process_frame
		if app.b.clock() > next: next += float(o.get("every", "8")); await shot("t%02d" % int(app.b.clock()))
		if app.b.clock() > float(o.get("until", "999")): get_tree().quit(); return
	while app.over_t > 0.0: await get_tree().process_frame # the closing scene comes first
	await wait(1.6); await shot("result"); await wait(2.5) # its sounds must have ended before the engine closes
	if o.get("again", "") == "": get_tree().quit(); return
	var L := String(o.again).split("."); var lap := 0 # --again=B06.A05 : keeps playing these stages, through the menus, until the page is closed
	while true:
		id = L[lap % L.size()]; lap += 1; app.go_title(); await wait(1.0); app.go_map(); await wait(0.8); app.go_preview(id); await wait(0.6)
		app.bot = Bot.new({"A": "control", "B": "siege", "C": "plan"}[id[0]], 0.7); app.bot.works = true; app.start_stage(id)
		while app.at != app.At.OVER: await get_tree().process_frame
		while app.over_t > 0.0: await get_tree().process_frame
		await wait(1.6)
