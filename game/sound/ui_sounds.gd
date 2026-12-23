class_name UiSounds
extends Node
## Klänge der Oberfläche. Läuft als Autoload, damit ein Knopf auch dann ausklingt, wenn er
## die Szene wechselt. Jeder Knopf klickt von selbst, außer er trägt [constant SILENT].

const SILENT := &"silent"

static var _pool: SoundPool


func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_pool = SoundPool.new()
	add_child(_pool)


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


static func play(sound: String) -> void:
	if _pool:
		_pool.play(sound)


## Menü oder Karte klappt auf oder zu.
static func fold(opens: bool) -> void:
	play("menu_open" if opens else "menu_close")


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button and not button.has_meta(SILENT):
		button.pressed.connect(play.bind("click"))
