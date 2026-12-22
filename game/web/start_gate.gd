extends Node
## Pausiert das Spiel im Handy-Browser, bis Vollbild und Querformat stimmen.
## Die Anzeige und die Prüfung stecken in gate.js.

const SCRIPT_PATH := "res://web/gate.js"

# Muss gehalten werden, sonst verfällt der Callback.
var _callback: JavaScriptObject


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_callback = JavaScriptBridge.create_callback(_on_gate_changed)
	JavaScriptBridge.get_interface("window").gateChanged = _callback
	JavaScriptBridge.eval(FileAccess.get_file_as_string(SCRIPT_PATH), true)


func _on_gate_changed(args: Array) -> void:
	# Im Koop spielen die anderen weiter. Vor dem Beitreten wartet das Spiel aber.
	if args[0] or Coop.session == null or Coop.session.role == Coop.Role.SEARCHING:
		get_tree().paused = not args[0]
