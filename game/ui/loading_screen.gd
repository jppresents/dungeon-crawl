class_name LoadingScreen
extends CanvasLayer
## Ladebalken vor Dungeon und Testraum. Lädt alles, was darin vorkommt, baut den Level
## dahinter auf und blendet erst von Schwarz auf, wenn auch die Shader übersetzt sind.
## Lädt in kleinen Schritten statt im Hintergrund: Im Browser gibt es keine Threads.

const FRAME := preload("res://assets/loading_bar.png")
const FOLDERS: Array[String] = ["res://assets", "res://actors", "res://levels"]
## Kommt nur in Godots eigenem Ladebildschirm vor.
const SPLASH := "splash.png"
const BAR_SIZE := Vector2(180, 14)
const FRAME_MARGIN := 4
## Abstand der Füllung vom Rand des Rahmens.
const INSET := 4.0
## So lange lädt er höchstens am Stück, bevor er wieder ein Bild zeigt.
const STEP_MSEC := 12
## Anteil des Balkens für die Dateien, der Rest gehört Aufbau und Shadern.
const FILES_SHARE := 0.85
## Füllt sich höchstens so schnell, sonst blitzt der Balken beim zweiten Mal nur auf.
const FILL_PER_SECOND := 3.0
const FADE_TIME := 0.5

## Bleiben geladen, damit es beim nächsten Mal schnell geht.
static var _kept: Dictionary[String, Resource] = {}
static var _current: LoadingScreen

var _scene_path := ""
var _progress := 0.0
var _shown := 0.0
var _black := ColorRect.new()
var _bar := Control.new()


## Verlässt die aktuelle Szene und öffnet [param scene_path].
static func open(tree: SceneTree, scene_path: String) -> void:
	if is_loading():
		return
	if is_instance_valid(_current):
		_current.free()  # Blendet noch auf.
	_current = LoadingScreen.new()
	_current._scene_path = scene_path
	var old := tree.current_scene
	if old:
		tree.root.remove_child(old)
		old.queue_free()
	tree.root.add_child(_current)
	_current._run()


## Falsch, sobald der Level läuft, auch wenn das Bild noch aufblendet.
static func is_loading() -> bool:
	return is_instance_valid(_current) and _current._black.mouse_filter == Control.MOUSE_FILTER_STOP


func _init() -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_black.add_child(_bar)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, _progress, FILL_PER_SECOND * delta)
	_bar.queue_redraw()


func _run() -> void:
	var tree := get_tree()
	# Erst den leeren Balken zeigen, dann arbeiten.
	await tree.process_frame
	await tree.process_frame
	await _load_files()
	tree.change_scene_to_packed(load(_scene_path))
	await tree.scene_changed
	var level := tree.current_scene
	# Der Level steht still, bis man ihn sieht. WarmUp läuft trotzdem.
	var mode := level.process_mode
	level.process_mode = PROCESS_MODE_DISABLED
	for i in WarmUp.FRAMES:
		_progress = lerpf(FILES_SHARE, 1.0, (i + 1.0) / WarmUp.FRAMES)
		await tree.process_frame
	while _shown < 1.0:
		await tree.process_frame
	level.process_mode = mode
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.hide()
	var fade := create_tween()
	fade.tween_property(_black, "color:a", 0.0, FADE_TIME)
	fade.tween_callback(queue_free)


func _load_files() -> void:
	var paths: Array[String] = []
	for folder in FOLDERS:
		_collect(folder, paths)
	var began := Time.get_ticks_msec()
	for i in paths.size():
		if paths[i] not in _kept:
			_kept[paths[i]] = load(paths[i])
		_progress = FILES_SHARE * (i + 1) / paths.size()
		if Time.get_ticks_msec() - began >= STEP_MSEC:
			await get_tree().process_frame
			began = Time.get_ticks_msec()


static func _collect(folder: String, into: Array[String]) -> void:
	var entries := ResourceLoader.list_directory(folder)
	for entry in entries:
		var path := folder.path_join(entry)
		if entry.ends_with("/"):
			_collect(path, into)
		# Bilder von Schriften stecken schon in deren .fnt.
		elif entry != SPLASH and entry.get_basename() + ".fnt" not in entries \
				or entry.ends_with(".fnt"):
			into.append(path)


func _draw_bar() -> void:
	var middle := (_bar.size / 2.0).round()
	Fonts.draw_centered(_bar, Fonts.SMALL, middle - Vector2(0, 14), "Lädt", Fonts.STONE)
	var area := Rect2(middle - BAR_SIZE / 2.0, BAR_SIZE)
	RenderingServer.canvas_item_add_nine_patch(_bar.get_canvas_item(), area,
		Rect2(Vector2.ZERO, FRAME.get_size()), FRAME.get_rid(),
		Vector2.ONE * FRAME_MARGIN, Vector2.ONE * FRAME_MARGIN)
	var fill := area.grow(-INSET)
	fill.size.x = roundf(fill.size.x * _shown)
	if fill.size.x < 1.0:
		return
	_bar.draw_rect(fill, Glow.GOLD)
	_bar.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)), Glow.GOLD_BRIGHT)
