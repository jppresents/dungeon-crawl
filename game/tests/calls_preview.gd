extends SceneTree
## Aufruf: ./start.sh ouch
## Vergleicht die Ausrufe bei Schaden aus tools/make_sounds.py, ohne Kampf. F1 bis F6 wählt
## die Art, 1 bis 4 die Stimme, die Pfeile schalten der Reihe nach durch, Leertaste spielt
## nochmal. Beim Beenden steht die Auswahl im Terminal.

const TAKES := 3

var _folder := ProjectSettings.globalize_path("res://").path_join("../build/calls")
var _calls: Array = []
var _voices: Array = []
var _call := 0
var _voice := 0
var _take := 0
var _pool := SoundPool.new()
var _panel := Node2D.new()


func _initialize() -> void:
	var path := _folder.path_join("index.json")
	if not FileAccess.file_exists(path):
		printerr("Keine Ausrufe gefunden. Erst python3 tools/make_sounds.py ouch aufrufen.")
		quit(1)
		return
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_calls = index.calls
	_voices = index.voices
	RenderingServer.set_default_clear_color(Color("14162b"))
	root.add_child.call_deferred(_pool)
	root.add_child.call_deferred(_panel)
	_panel.draw.connect(_draw_panel)
	root.window_input.connect(_on_input)


func _finalize() -> void:
	if _calls:
		print("\nDeine Auswahl: %s, %s (F%d, %d)" % [_calls[_call], _voices[_voice], _call + 1, _voice + 1])


func _on_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var step := 0
	if key.keycode >= KEY_F1 and key.keycode < KEY_F1 + _calls.size():
		_call = key.keycode - KEY_F1
	elif key.physical_keycode >= KEY_1 and key.physical_keycode < KEY_1 + _voices.size():
		_voice = key.physical_keycode - KEY_1
	elif key.keycode == KEY_RIGHT or key.keycode == KEY_DOWN:
		step = 1
	elif key.keycode == KEY_LEFT or key.keycode == KEY_UP:
		step = -1
	elif key.keycode != KEY_SPACE:
		return
	if step:
		var number := posmod(_call * _voices.size() + _voice + step, _calls.size() * _voices.size())
		_call = floori(number / float(_voices.size()))
		_voice = number % _voices.size()
	play()


func play() -> void:
	_take = _take % TAKES + 1
	var path := "%s/%d/%d/%d.wav" % [_folder, _call + 1, _voice + 1, _take]
	_pool.play_stream(AudioStreamWAV.load_from_file(path))
	_panel.queue_redraw()


func _draw_panel() -> void:
	_text(Vector2(40, 40), "Autsch! Welcher Ruf passt?", true)
	for i in _calls.size():
		_text(Vector2(40, 72 + i * 16), "F%d  %s" % [i + 1, _calls[i]], i == _call)
	for i in _voices.size():
		_text(Vector2(180, 72 + i * 16), "%d  %s" % [i + 1, _voices[i]], i == _voice)
	_text(Vector2(40, 190), "Pfeile: der Reihe nach   Leertaste: nochmal", false)


func _text(at: Vector2, text: String, chosen: bool) -> void:
	Fonts.draw(_panel, Fonts.SMALL, at, text, Glow.GOLD if chosen else Color(Fonts.STONE, 0.7))
