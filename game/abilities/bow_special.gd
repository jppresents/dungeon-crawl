class_name BowSpecial
extends Special
## Stufe 1: mehrere Pfeile auf einmal, sie streuen.
## Stufe 2: Der Spieler dreht sich einmal schnell und schießt Pfeile in alle Richtungen.

## Nur jeder so vielte Pfeil leuchtet.
const LIT_EVERY := 4

@export var volley: AttackData
@export var volley_arrows := 4
## Weiter weichen sie zu keiner Seite ab.
@export_range(0, 90) var spread_degrees := 18.0
## Die Drehung dauert so lange wie die Trefferphase.
@export var circle: AttackData
@export var circle_arrows := 16

var _shot := 0
var _start := Vector2.RIGHT


func begin() -> void:
	_start = player.aim(player.weapon.aim_range)
	player.strike(player.scaled(volley if stage == 1 else circle), _start)


func tick(_delta: float) -> void:
	if player.attack.phase < AttackRunner.Phase.ACTIVE:
		return
	if stage == 1:
		while _shot < volley_arrows:
			# Jeder hat seinen eigenen Abschnitt, sonst fliegen manchmal alle gleich.
			var share := (_shot + randf()) / volley_arrows
			_shoot(_start.rotated(deg_to_rad(lerpf(-spread_degrees, spread_degrees, share))))
		return
	var turned := player.attack.progress() if _is_striking() else 1.0
	while _shot < circle_arrows and _shot <= turned * circle_arrows:
		var way := _start.rotated(TAU * _shot / circle_arrows)
		player.facing = way
		player.attack.direction = way
		_shoot(way)
	if _shot == circle_arrows and not _is_striking():
		player.facing = _start
		player.attack.direction = _start


func _shoot(way: Vector2) -> void:
	var arrow := Projectile.new()
	arrow.has_light = _shot % LIT_EVERY == 0
	_shot += 1
	player.shoot(arrow, player.attack.data, way)
