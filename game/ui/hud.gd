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
## Neue HP, die schon zählen, aber noch auf dem Weg zum Balken sind, siehe RewardShow.
var pending_health := 0.0
## Dasselbe für die Füllung: neue und geheilte HP zusammen.
var pending_healing := 0.0
## Eben angekommene HP, die am Ende der Füllung noch weiß glühen.
var fresh_health := 0.0
## So hell leuchtet der Balken auf, von 0 bis 1.
var flash := 0.0

var _version := "dev"


func _ready() -> void:
	if OS.has_feature("web"):
		# Setzt tools/version_web.py beim Veröffentlichen.
		_version = str(JavaScriptBridge.eval("window.GAME_VERSION || 'dev'", true))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_health(player_bar())
	Fonts.draw(self, Fonts.SMALL, Vector2(12, 36), "%s   %d FPS   v%s" % [
		_status(), Engine.get_frames_per_second(), _version], Fonts.STONE)
	if message:
		Fonts.draw_centered(self, Fonts.DEFEAT if defeated else Fonts.TITLE,
			Vector2(get_viewport_rect().size.x / 2.0, 72), message)


## Fläche des Balkens samt Rahmen, wenn der Spieler höchstens [param max_health] hat.
static func health_bar(max_health: float) -> Rect2:
	return Rect2(BAR_CORNER, Vector2(roundf(BAR_BASE + max_health * BAR_PER_HEALTH), BAR_HEIGHT))


## So lang, wie der Balken gerade zu sehen ist.
func player_bar() -> Rect2:
	return health_bar(player.max_health - pending_health)


## Goldener Balken mit dunklem Rahmen, [param share] ist der gefüllte Anteil.
static func draw_bar(canvas: CanvasItem, frame: Rect2, share: float, glow := 0.0) -> void:
	canvas.draw_rect(frame, INK)
	var inner := frame.grow(-1)
	canvas.draw_rect(inner, BAR_EMPTY)
	if share <= 0.0:
		return
	# Aufgerundet: Wer noch lebt, sieht auch einen Rest.
	inner.size.x = ceilf(inner.size.x * share)
	canvas.draw_rect(inner, Glow.GOLD.lerp(Color.WHITE, glow))
	canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), Glow.GOLD_BRIGHT)
	canvas.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 2), Vector2(inner.size.x, 2)),
		BAR_SHADOW.lerp(Color.WHITE, glow))


func _draw_health(frame: Rect2) -> void:
	var most := roundi(player.max_health - pending_health)
	var health := clampi(roundi(player.health - pending_healing), 0, most)
	if flash > 0.0:
		draw_rect(frame.grow(2), Color(Glow.GOLD_BRIGHT, flash))
	var share := float(health) / most
	draw_bar(self, frame, share, flash * 0.35)
	var inner := frame.grow(-1)
	var fresh := roundf(inner.size.x * fresh_health / most)
	draw_rect(Rect2(inner.position + Vector2(ceilf(inner.size.x * share) - fresh, 0),
		Vector2(fresh, inner.size.y)), Color.WHITE)
	var text := "%d/%d" % [health, most]
	var at := Vector2(frame.get_center().x, frame.end.y - 3)
	# Dunkler Rand, damit die Zahl auf Gold und auf Leer lesbar ist.
	for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		Fonts.draw_centered(self, Fonts.SMALL, at + offset, text, INK)
	Fonts.draw_centered(self, Fonts.SMALL, at, text)


func _status() -> String:
	return "Welle %d" % wave if wave else title
