class_name Hud
extends Node2D
## Leben oben links, Welle und Bildrate daneben, große Meldungen in der Mitte.

const BAR_CORNER := Vector2(11, 11)
const BAR_HEIGHT := 13.0
## Breite ohne Leben, dazu kommt ein Stück je Lebenspunkt. Mehr Leben heißt so
## auch längerer Balken.
const BAR_BASE := 45.0
const BAR_PER_HEALTH := 0.5
const INK := Color("14131f")
const BAR_EMPTY := Color("2b2a3d")
const BAR_SHADOW := Color("a8702f")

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
	_draw_health(health_bar(player.max_health))
	Fonts.draw(self, Fonts.SMALL, Vector2(12, 36), "%s   %d FPS   v%s" % [
		_status(), Engine.get_frames_per_second(), _version], Fonts.STONE)
	if message:
		Fonts.draw_centered(self, Fonts.DEFEAT if defeated else Fonts.TITLE,
			Vector2(get_viewport_rect().size.x / 2.0, 72), message)


## Fläche des Balkens samt Rahmen, wenn der Spieler höchstens [param max_health] hat.
static func health_bar(max_health: float) -> Rect2:
	return Rect2(BAR_CORNER, Vector2(roundf(BAR_BASE + max_health * BAR_PER_HEALTH), BAR_HEIGHT))


func _draw_health(frame: Rect2) -> void:
	draw_rect(frame, INK)
	var inner := frame.grow(-1)
	draw_rect(inner, BAR_EMPTY)
	# Aufgerundet: Wer noch lebt, sieht auch einen Rest.
	inner.size.x = ceilf(inner.size.x * player.health / player.max_health)
	if player.health > 0:
		draw_rect(inner, Glow.GOLD)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), Glow.GOLD_BRIGHT)
		draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 2), Vector2(inner.size.x, 2)), BAR_SHADOW)
	var text := "%d/%d" % [player.health, player.max_health]
	var at := Vector2(frame.get_center().x, frame.end.y - 3)
	# Dunkler Rand, damit die Zahl auf Gold und auf Leer lesbar ist.
	for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		Fonts.draw_centered(self, Fonts.SMALL, at + offset, text, INK)
	Fonts.draw_centered(self, Fonts.SMALL, at, text)


func _status() -> String:
	return "Welle %d" % wave if wave else title
