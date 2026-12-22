class_name Hud
extends Node2D
## Leben oben links, Welle und Bildrate daneben, große Meldungen in der Mitte.

const LIFE_FULL := preload("res://assets/life_full.png")
const LIFE_EMPTY := preload("res://assets/life_empty.png")

var player: Player
var wave := 0
var message := ""

var _version := "dev"


func _ready() -> void:
	if OS.has_feature("web"):
		# Setzt tools/version_web.py beim Veröffentlichen.
		_version = str(JavaScriptBridge.eval("window.GAME_VERSION || 'dev'", true))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in player.max_health:
		draw_texture(LIFE_FULL if i < player.health else LIFE_EMPTY, Vector2(11 + i * 14, 11))
	draw_string(font, Vector2(12, 36), "%s   %d FPS   v%s" % [
			_status(), Engine.get_frames_per_second(), _version],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.6))
	if message:
		draw_string(font, Vector2(0, 70), message, HORIZONTAL_ALIGNMENT_CENTER,
			get_viewport_rect().size.x, 24)


func _status() -> String:
	return "Welle %d" % wave if wave else "Bosstest"
