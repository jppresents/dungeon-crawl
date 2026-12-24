extends Node
## Pausiert das Spiel im Handy-Browser, bis Vollbild und Querformat stimmen.
## Die Anzeige und die Prüfung stecken in gate.js.

const SCRIPT_PATH := "res://web/gate.js"
const IMAGES: Array[String] = [
	"gate_rotate", "gate_ready", "gate_hint", "gate_button", "gate_button_pressed",
	"gate_browser", "gate_browser_pressed"]

# Muss gehalten werden, sonst verfällt der Callback.
var _callback: JavaScriptObject


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_callback = JavaScriptBridge.create_callback(_on_gate_changed)
	JavaScriptBridge.get_interface("window").gateChanged = _callback
	var images := {}
	for image in IMAGES:
		var texture: Texture2D = load("res://web/%s.png" % image)
		images[image] = Marshalls.raw_to_base64(texture.get_image().save_png_to_buffer())
	JavaScriptBridge.eval("window.gateImages = " + JSON.stringify(images), true)
	JavaScriptBridge.eval(FileAccess.get_file_as_string(SCRIPT_PATH), true)


func _on_gate_changed(args: Array) -> void:
	get_tree().paused = not args[0]
