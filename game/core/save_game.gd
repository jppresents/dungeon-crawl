class_name SaveGame
## Der Spielstand auf dem Gerät: dauerhafter Fortschritt und laufender Dungeon.
## Im Browser liegt user:// in der IndexedDB und übersteht ein Neuladen der Seite.

## Erhöhen, wenn ältere Versionen des Spiels den Stand nicht mehr lesen könnten.
const VERSION := 1

## Lädt beim ersten Zugriff. Nach Änderungen [method store] aufrufen.
static var progress: Progress:
	get:
		_ensure_loaded()
		return progress

static var _path := ""
static var _is_loaded := false
static var _is_writable := false
## Der laufende Dungeon, wie er in der Datei steht. Leer heißt: keiner.
static var _run := {}


## Verbucht einen Sieg. Der laufende Dungeon endet im selben Schritt, damit ein
## Neuladen nicht noch einmal belohnt.
static func win(tier: int, weapon: WeaponData) -> Progress.Reward:
	var reward := progress.win(tier, weapon)
	_run = {}
	store()
	return reward


## Der gespeicherte Dungeon zum Fortsetzen, oder null.
static func load_run() -> DungeonRun:
	_ensure_loaded()
	if _run.is_empty():
		return null
	var run := DungeonRun.from_data(_run)
	if run == null:
		_run = {}
	return run


static func store_run(run: DungeonRun) -> void:
	_ensure_loaded()
	_run = run.to_data()
	store()


static func clear_run() -> void:
	_ensure_loaded()
	_run = {}
	store()


static func store() -> void:
	var data := {"version": VERSION, "progress": progress.to_data(), "run": _run}
	if not _is_writable:
		return
	# Erst daneben schreiben. Ein Abbruch mittendrin lässt den alten Stand heil.
	var draft := _path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(data, "\t")):
		push_warning("Spielstand nicht gespeichert: %s" % error_string(FileAccess.get_open_error()))
		return
	file.close()
	var error := DirAccess.rename_absolute(draft, _path)
	if error:
		push_warning("Spielstand nicht gespeichert: %s" % error_string(error))


## Wechselt zu einer anderen Datei, für Tests.
static func use_file(path: String) -> void:
	_path = path
	_is_loaded = false


## Alle Vorschauen und main liegen auf derselben Adresse und teilen sich user://.
static func file_for_page(url_path: String) -> String:
	var preview := RegEx.create_from_string("/vorschau/([A-Za-z0-9._-]+)/").search(url_path)
	return "user://save-%s.json" % preview.get_string(1) if preview else "user://save.json"


static func _ensure_loaded() -> void:
	if not _is_loaded:
		_is_loaded = true
		_load()


static func _load() -> void:
	progress = Progress.new()
	_run = {}
	_is_writable = true
	if _path.is_empty():
		# Tests und Vorschau-Skripte sollen den echten Spielstand nicht anfassen.
		if Engine.get_main_loop().get_script():
			_is_writable = false
			return
		_path = file_for_page(_from_page("location.pathname"))
		if _from_page("new URLSearchParams(location.search).get('unlock') || ''") == "1":
			_is_writable = false
			progress = Progress.everything_unlocked()
			return
	if FileAccess.file_exists(_path):
		_read()


static func _read() -> void:
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		push_warning("Spielstand nicht lesbar: %s" % error_string(FileAccess.get_open_error()))
		_is_writable = false
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var data: Variant = json.data if json.parse(text) == OK else null
	var version: Variant = data.get("version") if data is Dictionary else null
	if is_whole(version) and version > VERSION:
		_set_aside("neuer")
		return
	var loaded := Progress.from_data(data.get("progress")) if is_whole(version) else null
	if loaded == null:
		_set_aside("defekt")
		return
	progress = loaded
	# Ein kaputter Dungeon kostet nur sich selbst, nicht den Fortschritt.
	if data.get("run") is Dictionary:
		_run = data.run


## Benennt die Datei um, damit der nächste Spielstand sie nicht überschreibt.
static func _set_aside(reason: String) -> void:
	var number := 1
	var target := ""
	while target.is_empty() or FileAccess.file_exists(target):
		target = "%s-%s-%d.json" % [_path.get_basename(), reason, number]
		number += 1
	push_warning("Spielstand beiseitegelegt: %s" % target)
	if DirAccess.rename_absolute(_path, target):
		_is_writable = false


## Wert eines JavaScript-Ausdrucks, außerhalb des Browsers leer.
static func _from_page(expression: String) -> String:
	return str(JavaScriptBridge.eval(expression, true)) if OS.has_feature("web") else ""


# --- Prüfen von JSON, das nur Kommazahlen kennt ---

static func is_whole(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value) and value == floorf(value)


static func is_int_list(value: Variant) -> bool:
	return value is Array and value.all(is_whole)
