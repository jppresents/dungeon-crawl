class_name Actor
extends CharacterBody2D
## Gemeinsame Basis für Spieler und Gegner: Leben, Rückstoß, Angriff.
## Kennt keine Grafik. Die Darstellung liest nur den Zustand aus.

signal hurt
signal died
signal landed_hit(target: Actor)
signal attack_started
## Das Ausholen ist vorbei, jetzt trifft der Angriff.
signal attack_struck

const KNOCKBACK_FADE := 900.0
## Brüstungen: Niemand läuft darüber, Schüsse und Blicke schon.
const LOW_OBSTACLES := 1 << 4

@export var max_health := 30
@export var radius := 7.0
@export var speed := 100.0
@export var attack_data: AttackData
## Gruppe, die dieser Actor angreift.
@export var target_group := &""

var health := 0
var facing := Vector2.RIGHT
var attack := AttackRunner.new()
var knockback := Vector2.ZERO


func _ready() -> void:
	health = max_health
	collision_mask |= LOW_OBSTACLES
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	# Sonst bleibt man bei frontalem Anlaufen an runden Säulen hängen.
	wall_min_slide_angle = 0.0


func is_dead() -> bool:
	return health <= 0


func is_invulnerable() -> bool:
	return false


## Gerade nicht zu treffen und auch kein Ziel, etwa unter der Erde oder in der Luft.
func is_hidden() -> bool:
	return false


## Hält Geschosse auf, auch wenn sie keinen Schaden machen.
func stops_projectiles() -> bool:
	return false


## Der einzige Weg für Schaden. Gibt zurück, ob der Treffer gezählt hat.
func receive_hit(data: AttackData, from: Vector2) -> bool:
	if is_dead() or is_invulnerable():
		return false
	health = maxi(0, health - data.damage)
	knockback = from.direction_to(global_position) * data.knockback
	_on_hurt()
	hurt.emit()
	if is_dead():
		attack.cancel()
		died.emit()
	return true


func living_targets() -> Array[Actor]:
	var result: Array[Actor] = []
	for node in get_tree().get_nodes_in_group(target_group):
		var actor := node as Actor
		if actor and not actor.is_dead() and not actor.is_hidden():
			result.append(actor)
	return result


func start_attack(direction: Vector2) -> void:
	facing = direction
	attack.start(attack_data, direction)
	attack_started.emit()


## Bewegt mit [param wanted] plus Rückstoß und wertet den Angriff aus.
func advance(wanted: Vector2, delta: float) -> void:
	velocity = wanted + knockback
	knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_FADE * delta)
	move_and_slide()
	var was_winding_up := attack.phase == AttackRunner.Phase.WINDUP
	attack.tick(delta)
	if was_winding_up and attack.phase == AttackRunner.Phase.ACTIVE:
		attack_struck.emit()
		if attack.data.is_ranged():
			_launch_projectile()
	if attack.phase != AttackRunner.Phase.ACTIVE:
		return
	for target in attack.strike(global_position, living_targets().filter(can_reach)):
		confirm_hit(target, attack.data)


## Ein Treffer dieses Actors mit [param _data] hat gezählt.
func confirm_hit(target: Actor, _data: AttackData) -> void:
	landed_hit.emit(target)


## Ist zwischen hier und [param point] keine Wand?
func has_clear_line(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position, point, Projectile.WALL_MASK)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Steht keine Wand zwischen hier und [param target]? Ein Stück von ihm genügt, sonst
## wäre an einer Mauerecke unverwundbar, wer noch halb zu sehen ist.
func can_reach(target: Actor) -> bool:
	var side := global_position.direction_to(target.global_position).orthogonal() * target.radius * 0.7
	for offset: Vector2 in [Vector2.ZERO, side, -side]:
		if has_clear_line(target.global_position + offset):
			return true
	return false


func _launch_projectile() -> void:
	shoot(Projectile.new(), attack.data, attack.direction)


func shoot(projectile: Projectile, data: AttackData, direction: Vector2) -> void:
	projectile.data = data
	projectile.shooter = self
	projectile.direction = direction
	projectile.target_group = target_group
	projectile.position = position + direction * radius
	get_parent().add_child(projectile)


func _on_hurt() -> void:
	pass
