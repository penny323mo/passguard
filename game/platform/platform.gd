class_name Platform
## The only place that knows where the game runs. Battle, save format and assets never call the browser directly.
const FILE := "user://save.json"
static func web() -> bool: return OS.has_feature("web")
static func load_save() -> String:
	if web(): return String(JavaScriptBridge.get_interface("PG").saved)
	return FileAccess.get_file_as_string(FILE) if FileAccess.file_exists(FILE) else ""
static func store_save(s: String) -> void:
	if web(): JavaScriptBridge.get_interface("PG").save(s); return
	var f := FileAccess.open(FILE + ".tmp", FileAccess.WRITE)
	if f: f.store_string(s); f.close(); DirAccess.rename_absolute(FILE + ".tmp", FILE)
static func ready(version: String, renderer: String) -> void:
	if web(): JavaScriptBridge.get_interface("PG").ready(version, renderer)
## Performance line for the on-device diagnostic log. Nothing is uploaded.
## Draws the whole page at fewer pixels. Returns how many times fewer in each direction, or 0 when there is nothing left to give.
static func coarser() -> float: return float(JavaScriptBridge.get_interface("PG").coarser()) if web() else 0.0
static func finest() -> void:
	if web(): JavaScriptBridge.get_interface("PG").finest()
static func tick(json: String) -> void:
	if web(): JavaScriptBridge.get_interface("PG").tick(json)
static func open_tests() -> void:
	if web(): JavaScriptBridge.get_interface("PG").tests()
static func open_move() -> void: ## carry the save between Safari and the home-screen app
	if web(): JavaScriptBridge.get_interface("PG").move()
static func report(json: String) -> void:
	if web(): JavaScriptBridge.get_interface("PG").report(json)
static func vibrate(ms: int) -> void:
	if not vibration: return
	if web(): JavaScriptBridge.get_interface("PG").vibrate(ms)
	else: Input.vibrate_handheld(ms)
static func probe(json: String) -> void:
	if web(): JavaScriptBridge.get_interface("PG").state = json
## How many times the page has gone to the background.
static func hides() -> int: return int(JavaScriptBridge.get_interface("PG").hides) if web() else 0
static var vibration := true
static func can_vibrate() -> bool: return bool(JavaScriptBridge.get_interface("PG").canVibrate) if web() else OS.has_feature("mobile")
## Parts of the screen covered by the notch and the home bar, as fractions of the height: (top, bottom).
static var edges := Vector4.ZERO ## away from the browser only: the covered parts a layout test pretends to (left, top, right, bottom)
static var corner := Vector2.ZERO ## the same pretence for nook()
static func nook() -> Vector2: ## where the system writes in the right corner only: how far to the right the top line is free, and from what height; zero elsewhere
	if web(): var p: JavaScriptObject = JavaScriptBridge.get_interface("PG"); return Vector2(float(p.nookX), float(p.nookY))
	return corner
static func sides() -> Vector2: ## the same at the left and right edges, for a phone on its side
	if web(): var p: JavaScriptObject = JavaScriptBridge.get_interface("PG"); return Vector2(float(p.safeLeft), float(p.safeRight))
	return Vector2(edges.x, edges.z)
const HUNG := Vector3(0.11, 0.245, 0.815) ## on the upright cover of the foldable the clock hangs at the right edge: from and to, of the height; and how far to the right a thing beside it may go
static func hung(v: Vector2) -> float: ## the height under that clock, on a screen of this size; zero where there is none
	return HUNG.y * v.y if v.x < v.y and sides().y > 0.05 and nook().x <= 0.0 else 0.0
static func safe() -> Vector2:
	if web(): var p: JavaScriptObject = JavaScriptBridge.get_interface("PG"); return Vector2(float(p.safeTop), float(p.safeBottom))
	return Vector2(edges.y, edges.w)
