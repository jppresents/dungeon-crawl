class_name Hud
extends Node2D
## Leben oben links, Welle und Bildrate daneben, große Meldungen in der Mitte.

const LIFE_FULL := preload("res://assets/life_full.png")
const LIFE_EMPTY := preload("res://assets/life_empty.png")

var player: Player
var wave := 0
## Steht ohne Wellen an ihrer Stelle.
var title := "Test Modus"
var message := ""
var defeated := false

var _version := "dev"


func _ready() -> void:
	if OS.has_feature("web"):
		# Setzt tools/version_web.py beim Veröffentlichen.
		_version = str(JavaScriptBridge.eval("window.GAME_VERSION || 'dev'", true))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for i in player.max_health:
		draw_texture(LIFE_FULL if i < player.health else LIFE_EMPTY, Vector2(11 + i * 14, 11))
	Fonts.draw(self, Fonts.SMALL, Vector2(12, 36), "%s   %d FPS   v%s" % [
		_status(), Engine.get_frames_per_second(), _version], Fonts.STONE)
	if message:
		Fonts.draw_centered(self, Fonts.DEFEAT if defeated else Fonts.TITLE,
			Vector2(get_viewport_rect().size.x / 2.0, 72), message)


func _status() -> String:
	return "Welle %d" % wave if wave else title
