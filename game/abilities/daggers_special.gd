class_name DaggersSpecial
extends Special
## Stufe 1, Schattenschritt: unverwundbar durch alle Gegner hindurch.
## Stufe 2, Schattentanz: springt von Gegner zu Gegner und sticht jedes Mal zu.

## Seiten des Gegners, an denen man landen kann: am liebsten in seinem Rücken.
const SIDES: Array[float] = [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]
const GAP := 4.0

@export var dash: AttackData
@export var stab: AttackData
@export var max_stabs := 6
## So weit ist der nächste Gegner höchstens weg.
@export var jump_range := 150.0

var _stabs_left := 0
var _from := Vector2.ZERO
var _spot := Vector2.ZERO
var _last: Actor


func can_start() -> bool:
	return stage == 1 or _next_target() != null


func begin() -> void:
	if stage == 1:
		player.strike(player.scaled(dash), player.move_input.normalized() if player.move_input
			else player.aim(jump_range))
	else:
		_stabs_left = max_stabs
		_jump()


func tick(_delta: float) -> void:
	if stage == 1:
		return
	if player.attack.phase == AttackRunner.Phase.WINDUP:
		player.global_position = _from.lerp(_spot, player.attack.progress())
	elif player.attack.is_running():
		player.global_position = _spot
	elif _stabs_left > 0:
		_jump()


func is_over() -> bool:
	return super() and _stabs_left <= 0


func is_rushing() -> bool:
	return stage == 2 or player.attack.phase != AttackRunner.Phase.RECOVERY


func _jump() -> void:
	var target := _next_target()
	if target == null:
		_stabs_left = 0
		return
	_stabs_left -= 1
	_last = target
	_from = player.global_position
	_spot = _landing(target)
	player.strike(player.scaled(stab), _spot.direction_to(target.global_position))


## Der nächste Gegner, aber möglichst nicht zweimal derselbe nacheinander.
func _next_target() -> Actor:
	var best: Actor
	var best_distance := INF
	for target in player.reachable_targets():
		var distance := player.global_position.distance_to(target.global_position)
		if distance > jump_range or target.is_invulnerable() or _landing(target) == Vector2.INF:
			continue
		if is_instance_valid(_last) and target == _last:
			distance += jump_range
		if distance < best_distance:
			best = target
			best_distance = distance
	return best


## Freie Stelle neben [param target] oder INF.
func _landing(target: Actor) -> Vector2:
	var away := player.global_position.direction_to(target.global_position)
	if away == Vector2.ZERO:
		away = player.facing
	for side in SIDES:
		var spot := target.global_position \
			+ away.rotated(side) * (target.radius + player.radius + GAP)
		if player.fits_at(spot) and not player.is_wall_between(target.global_position, spot):
			return spot
	return Vector2.INF
