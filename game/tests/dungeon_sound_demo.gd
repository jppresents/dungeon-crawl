class_name DungeonSoundDemo
extends CanvasLayer
## Spielt zu den Ereignissen im Dungeon die gewählten Vorschläge und zeigt die Auswahl an.
## Jedes Ereignis hat seine eigene. Liest die Dateien direkt aus build/dungeon_sounds,
## sie gehören nicht zum Spiel.

const EVENTS: Dictionary[String, String] = {
	"swap": "Waffe tauschen", "gate_close": "Gitter zu", "gate_open": "Gitter auf",
	"unlock": "Schloss öffnen", "key": "Schlüssel", "heal": "Kern", "wave": "Neue Welle",
	"cleared": "Raum geschafft", "portal": "Portal erscheint", "teleport_out": "Teleport weg",
	"teleport_in": "Teleport da",
}
const TAKES := 3
## Damit das Gitter zuerst zu hören ist.
const CLEARED_DELAY := 0.35
const GAP_MSEC := 60
const START := Vector2i(0, 1)

var _folder := ProjectSettings.globalize_path("res://").path_join("../build/dungeon_sounds")
var _styles: Array = []
## Je Ereignis Art (x) und Stärke (y).
var _choices: Dictionary[String, Vector2i] = {}
var _event := 0
var _streams: Dictionary[String, AudioStream] = {}
var _last_played: Dictionary[String, int] = {}
var _pool := SoundPool.new()
var _dungeon: Dungeon
var _doors: Dictionary[Door, bool] = {}
var _warp := Player.Warp.NONE
var _panel := Node2D.new()


func load_index() -> bool:
	var path := _folder.path_join("index.json")
	if not FileAccess.file_exists(path):
		return false
	_styles = JSON.parse_string(FileAccess.get_file_as_string(path))
	for event in EVENTS:
		_choices[event] = START
	return true


func _ready() -> void:
	layer = 10
	add_child(_pool)
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	print("\nDeine Auswahl:\n", summary())


## Hängt sich an einen fertig aufgebauten Dungeon.
func follow(dungeon: Dungeon) -> void:
	_dungeon = dungeon
	_warp = Player.Warp.NONE
	_doors.clear()
	dungeon.player.weapon_changed.connect(play.bind("swap"))
	for door: Door in dungeon.find_children("*", "Door", true, false):
		_doors[door] = door.is_closed()
	for pickup: Pickup in dungeon.find_children("*", "Pickup", true, false):
		_follow_pickup(pickup)
	for room in dungeon.rooms:
		room.wave_started.connect(func() -> void:
			if room.wave > 1:
				play("wave"))
		room.cleared.connect(func() -> void:
			if room.plan.locks_in():
				get_tree().create_timer(CLEARED_DELAY).timeout.connect(play.bind("cleared")))


func play(event: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_played.get(event, -GAP_MSEC) < GAP_MSEC:
		return
	_last_played[event] = now
	var choice := _choices[event]
	var path := "%s/%d/%d/%s_%d.wav" % [_folder, choice.x + 1, choice.y + 1, event, randi_range(1, TAKES)]
	if not _streams.has(path):
		_streams[path] = AudioStreamWAV.load_from_file(path)
	_pool.play_stream(_streams[path], randf_range(0.98, 1.02))


## Die Auswahl als Text, etwa zum Weitergeben.
func summary() -> String:
	return "\n".join(EVENTS.keys().map(func(event: String) -> String:
		var choice := _choices[event]
		return "%s: %s, %s (F%d, %d)" % [EVENTS[event], _styles[choice.x].title,
			_styles[choice.x].variations[choice.y], choice.x + 1, choice.y + 1]))


func _on_node_added(node: Node) -> void:
	if not is_instance_valid(_dungeon) or not _dungeon.is_node_ready():
		return
	if node is Portal:
		play("portal")
	elif node is Pickup:
		_follow_pickup(node)


func _follow_pickup(pickup: Pickup) -> void:
	# Ob Schlüssel oder Kern, steht erst nach dem Hinzufügen fest.
	pickup.collected.connect(func() -> void: play("heal" if pickup.heal else "key"))


func _physics_process(_delta: float) -> void:
	_panel.queue_redraw()
	if not is_instance_valid(_dungeon):
		return
	for door in _doors:
		var is_closed := door.is_closed()
		if is_closed != _doors[door]:
			_doors[door] = is_closed
			play("gate_close" if is_closed else "gate_open" if door.lock == RoomPlan.NONE else "unlock")
	var warp := _dungeon.player._warp
	if warp != _warp:
		_warp = warp
		if warp == Player.Warp.VANISHING:
			play("teleport_out")
		elif warp == Player.Warp.APPEARING:
			play("teleport_in")


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var current: String = EVENTS.keys()[_event]
	if key.keycode >= KEY_F1 and key.keycode < KEY_F1 + _styles.size():
		_choices[current].x = key.keycode - KEY_F1
	elif key.physical_keycode >= KEY_1 and key.physical_keycode < KEY_1 + _styles[0].variations.size():
		_choices[current].y = key.physical_keycode - KEY_1
	elif key.keycode == KEY_Q:
		_event = posmod(_event - 1, EVENTS.size())
	elif key.keycode == KEY_E:
		_event = posmod(_event + 1, EVENTS.size())
	elif key.keycode == KEY_T:
		for other in EVENTS:
			_choices[other] = _choices[current]
	elif key.keycode != KEY_R:
		return
	_last_played.clear()
	play(EVENTS.keys()[_event])


func _draw_panel() -> void:
	var at := Vector2(12, 54)
	var current: String = EVENTS.keys()[_event]
	for event in EVENTS:
		var choice := _choices[event]
		_text(at, "F%d %d" % [choice.x + 1, choice.y + 1], event == current)
		_text(at + Vector2(30, 0), EVENTS[event], event == current)
		at.y += 12
	at.y += 6
	var style := _choices[current].x
	for i in _styles.size():
		at.x += _text(at, "F%d %s" % [i + 1, _styles[i].title], i == style) + 10.0
	at = Vector2(12, at.y + 12)
	var variations: Array = _styles[style].variations
	for i in variations.size():
		at.x += _text(at, "%d %s" % [i + 1, variations[i]], i == _choices[current].y) + 10.0
	_text(Vector2(12, at.y + 18), "Q/E Ereignis   R nochmal   T für alle", false)


func _text(at: Vector2, text: String, chosen: bool) -> float:
	Fonts.draw(_panel, Fonts.SMALL, at, text, Glow.GOLD if chosen else Color(Fonts.STONE, 0.7))
	return Fonts.SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL.fixed_size).x
