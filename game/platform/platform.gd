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
static func open_tests() -> void:
	if web(): JavaScriptBridge.get_interface("PG").tests()
static func report(json: String) -> void:
	if web(): JavaScriptBridge.get_interface("PG").report(json)
