class_name Tx
## Every word on screen comes from data/text.json. Another language is one more table there; missing entries fall back to Chinese.
static var lang := "zh"; static var table: Dictionary
static func t(k: String, a: Variant = null) -> String:
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	var s: String = table.get(lang, {}).get(k, table.zh.get(k, k)); return s if a == null else s % a
static func clock(s: int) -> String: return "%d:%02d" % [s / 60, s % 60]
