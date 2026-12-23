class_name Enemy
extends Actor
## Gemeinsames aller Gegner: Erscheinen, Stocken bei Treffern, Schlagpause, Schutz,
## Betäubung, Zerfall. Unterklassen entscheiden in [method _decide] über Bewegung und Angriff.

## Ein Treffer ist abgeprallt.
signal blocked
## Ist gegen etwas gerannt und benommen.
signal stunned
## Bringt einen weiteren Gegner in den Raum, der mit besiegt werden muss.
signal spawned(enemy: Enemy)

const ACTOR_LAYERS := 0b110
const WARD_TIME := 0.12
## So weit schaut [method steer] nach Hindernissen.
const FEELER := 20.0
## So oft sucht [method approach] einen neuen Weg.
const PATH_TIME := 0.2
const STEER_ANGLES: Array[float] = [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1]

## Höchste Lebens- und Schadensstufe.
const MAX_TIER := 3
## So viel schneller greift er je Schadensstufe an.
const TIER_PACE := 0.1
## So viel mehr Schaden macht er je Schadensstufe.
const TIER_DAMAGE := 10
## So viel mehr Leben hat er je Lebensstufe, als Anteil von Stufe 0.
const TIER_HEALTH := 0.5

@export var attack_cooldown := 0.5
@export var stagger_time := 0.22
@export var spawn_delay := 0.7
@export var corpse_time := 0.4

## Härteres Material: je Stufe halb so viel Leben mehr.
## Beide Stufen müssen feststehen, bevor der Gegner in den Raum kommt.
@export_range(0, MAX_TIER) var health_tier := 0
## Dornen und Hörner: je Stufe mehr Schaden und etwas schnellere Angriffe.
@export_range(0, MAX_TIER) var damage_tier := 0

## Fläche des Raums. Wer springt, landet darin. Leer heißt unbegrenzt.
var arena := Rect2()
## Hindernisse des Raums. Ohne sie weicht der Gegner nur aus, was direkt vor ihm steht.
var nav: RoomNav

var _cooldown_left := 0.0
var _stagger_left := 0.0
var _corpse_left := 0.0
var _stun_left := 0.0
var _ward_left := 0.0
## Drehsinn beim Umkreisen.
var _side := 1.0
## Nächste Ecke auf dem Weg um Hindernisse herum.
var _corner := Vector2.ZERO
var _path_left := 0.0


func _ready() -> void:
	max_health = ceili(max_health * (1.0 + TIER_HEALTH * health_tier))
	attack_data = sharpened(attack_data)
	attack_cooldown /= pace()
	super()
	_stagger_left = spawn_delay
	_corpse_left = corpse_time


## Angriffstempo dieser Schadensstufe, 1 ist normal.
func pace() -> float:
	return 1.0 + TIER_PACE * damage_tier


## Der Angriff mit Schaden und Tempo dieser Stufe. Was keinen Schaden macht, bleibt
## harmlos. Die Trefferphase bleibt gleich lang, an ihr hängt, wie weit ein Ansturm reicht.
func sharpened(data: AttackData) -> AttackData:
	if data == null or damage_tier == 0:
		return data
	var result: AttackData = data.duplicate()
	if data.damage:
		result.damage += TIER_DAMAGE * damage_tier
	result.windup /= pace()
	result.recovery /= pace()
	return result


## Rest der Zerfallszeit von 1 bis 0, für die Darstellung.
func corpse_ratio() -> float:
	return _corpse_left / corpse_time


func is_stunned() -> bool:
	return _stun_left > 0.0


## Bricht den Angriff ab und macht für [param time] Sekunden wehrlos.
func stun(time: float) -> void:
	attack.cancel()
	_stun_left = time
	stunned.emit()


## Schützt vor allem Schaden. Muss ständig erneuert werden.
func ward() -> void:
	_ward_left = WARD_TIME


func is_warded() -> bool:
	return _ward_left > 0.0


func is_invulnerable() -> bool:
	return is_hidden() or is_warded()


func stops_projectiles() -> bool:
	return not is_dead() and not is_hidden()


func receive_hit(data: AttackData, from: Vector2) -> bool:
	if not is_dead() and not is_hidden() and (is_invulnerable() or _blocks(from)):
		blocked.emit()
		return false
	return super(data, from)


## Zerfällt sofort, ohne Rücksicht auf Schutz.
func shatter() -> void:
	if is_dead():
		return
	health = 0
	attack.cancel()
	_on_hurt()
	hurt.emit()
	died.emit()


func _physics_process(delta: float) -> void:
	if is_dead():
		collision_layer = 0
		_corpse_left -= delta
		advance(Vector2.ZERO, delta)
		if _corpse_left <= 0.0:
			queue_free()
		return
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_stagger_left = maxf(0.0, _stagger_left - delta)
	_stun_left = maxf(0.0, _stun_left - delta)
	_ward_left = maxf(0.0, _ward_left - delta)
	_path_left = maxf(0.0, _path_left - delta)
	var was_attacking := attack.is_running()
	advance(_wanted_velocity(), delta)
	if was_attacking and not attack.is_running():
		_cooldown_left = attack_cooldown


func _wanted_velocity() -> Vector2:
	var targets := living_targets()
	if attack.is_running():
		if targets:
			_while_attacking(targets[0])
		return _attack_velocity()
	if _stagger_left > 0.0 or is_stunned() or targets.is_empty():
		return Vector2.ZERO
	_look_at(targets[0])
	return _decide(targets[0])


## Startet einen Angriff oder gibt die gewünschte Geschwindigkeit zurück.
func _decide(_target: Actor) -> Vector2:
	return Vector2.ZERO


func _while_attacking(_target: Actor) -> void:
	pass


## Bewegung während eines Angriffs.
func _attack_velocity() -> Vector2:
	var recovering := attack.phase == AttackRunner.Phase.RECOVERY
	return Vector2.ZERO if recovering else attack.direction * attack.data.lunge


func _look_at(target: Actor) -> void:
	facing = global_position.direction_to(target.global_position)


## Prallt ein Treffer aus dieser Richtung ab?
func _blocks(_from: Vector2) -> bool:
	return false


## Richtung zu [param point], um alle Hindernisse des Raums herum.
func approach(point: Vector2) -> Vector2:
	if nav == null:
		return steer(point - global_position)
	if nav.is_straight_free(global_position, point, radius):
		_path_left = 0.0
		return global_position.direction_to(point)
	if _path_left <= 0.0 or global_position.distance_to(_corner) < 3.0:
		_path_left = PATH_TIME
		_corner = nav.next_corner(global_position, point, radius)
	return global_position.direction_to(_corner)


## Lässt sich [param point] geradeaus anlaufen? Anders als bei
## [method Actor.has_clear_line] zählen auch Brüstungen.
func has_clear_path(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(
		global_position, point, Projectile.WALL_MASK | LOW_OBSTACLES)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Weicht Wänden und Säulen aus, die [param direction] im Weg stehen.
func steer(direction: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	for angle in STEER_ANGLES:
		var turned := direction.normalized().rotated(angle)
		var ray := PhysicsRayQueryParameters2D.create(
			global_position, global_position + turned * (radius + FEELER),
			collision_mask & ~ACTOR_LAYERS)
		if space.intersect_ray(ray).is_empty():
			return turned
	return direction.normalized()


## Richtung einer Bahn um [param target] im Abstand [param orbit]. Kehrt an Wänden um
## und kommt erst heran, wenn etwas dazwischen steht.
func circle_around(target: Actor, orbit: float) -> Vector2:
	if not has_clear_path(target.global_position):
		return approach(target.global_position)
	var distance := global_position.distance_to(target.global_position)
	var around := facing.orthogonal() * _side + facing * clampf((distance - orbit) / 20.0, -1.5, 1.5)
	var way := steer(around)
	if absf(way.angle_to(around)) > 1.0:
		_side = -_side
	return way


## Nächster Punkt, der im Raum liegt. Hindernisse zählen nicht.
func inside(point: Vector2) -> Vector2:
	if not arena.has_area():
		return point
	var room := arena.grow(-radius)
	return point.clamp(room.position, room.end)


## Nächster Punkt, an dem dieser Gegner stehen kann, auch neben Hindernissen.
func standing_spot(point: Vector2) -> Vector2:
	return nav.free_spot(inside(point), radius) if nav else inside(point)


func spawn(scene: PackedScene, at: Vector2) -> Enemy:
	return bring(scene.instantiate(), at)


## Setzt einen fertigen Gegner in den Raum. Er erbt die Stufen.
func bring(enemy: Enemy, at: Vector2) -> Enemy:
	enemy.arena = arena
	enemy.nav = nav
	enemy.position = enemy.standing_spot(at)
	enemy.health_tier = health_tier
	enemy.damage_tier = damage_tier
	enemy.collision_mask |= collision_mask & ~ACTOR_LAYERS
	spawned.emit(enemy)
	get_parent().add_child(enemy)
	return enemy


func _on_hurt() -> void:
	# Ein begonnener Angriff läuft weiter, sonst wäre Dauerangriff zu stark.
	if attack.is_running():
		knockback *= 0.3
	else:
		_stagger_left = maxf(_stagger_left, stagger_time)
