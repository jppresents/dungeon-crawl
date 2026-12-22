class_name Portal
extends Node2D
## Löst beim Betreten aus. Wer beim Erscheinen schon darauf steht, muss erst
## heruntertreten. Wer hier ankommt, muss es erst ganz verlassen.

signal entered

const DISC := preload("res://assets/portal_disc.png")
const RING := preload("res://assets/portal_ring.png")
const SWIRL := preload("res://assets/portal_swirl.png")
const CORE := preload("res://assets/portal_core.png")
const STEPS := 24
const REACH := 14.0
## Erst ab hier gilt das Portal nach der Ankunft als verlassen: Figur und Scheibe
## berühren sich nicht mehr, dazu etwas Luft.
const LEAVE_DISTANCE := 32.0

## Wer es auslösen kann.
var players: Array[Player] = []
## Löst für jeden Spieler aus, auch für Mitspieler. Das entscheidet nur der Host.
var for_everyone := false
var color := Color("9b8cff")

var _armed := false
var _arm_distance := REACH
var _time := 0.0
var _glow: Node2D
var _light: PointLight2D


func _ready() -> void:
	_glow = Glow.layer(_draw_glow)
	add_child(_glow)
	_light = Glow.light(Glow.SMALL, color, 1.1)
	add_child(_light)


func _physics_process(_delta: float) -> void:
	if for_everyone and Coop.is_guest():
		return
	var distance := _nearest_distance()
	if distance > _arm_distance:
		_armed = true
	elif _armed and distance <= REACH:
		_armed = false
		entered.emit()


func _nearest_distance() -> float:
	var nearest := INF
	for player in Player.all(get_tree()) if for_everyone else players:
		if not player.is_dead():
			nearest = minf(nearest, global_position.distance_to(player.global_position))
	return nearest


## Für die Ankunft: löst erst wieder aus, wenn der Spieler ganz weg war.
func disarm() -> void:
	_armed = false
	_arm_distance = LEAVE_DISTANCE


func _process(delta: float) -> void:
	_time += delta
	_light.color = color
	_glow.queue_redraw()


func _draw_glow(canvas: Node2D) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.5)
	PixelArt.draw(canvas, DISC, Vector2.ZERO, Color(color, 0.25 + 0.1 * pulse))
	PixelArt.draw(canvas, RING, Vector2.ZERO, color)
	PixelArt.draw_turned(canvas, SWIRL, STEPS, _time * 2.0, color)
	PixelArt.draw_turned(canvas, CORE, STEPS, -_time * 3.0)
	for i in 6:
		# Funken, die in den Strudel gezogen werden
		var age := fposmod(_time * 0.6 + i / 6.0, 1.0)
		var spark := Vector2.from_angle(TAU * i / 6.0 + age * 2.0) * lerpf(24.0, 4.0, age)
		canvas.draw_rect(Rect2(spark.round(), Vector2.ONE * 2), Color(color, age))
