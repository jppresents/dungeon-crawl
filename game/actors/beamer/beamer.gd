class_name Beamer
extends Enemy
## Strahler: steht fest und dreht einen Dauerstrahl langsam dem Spieler nach.
## Säulen halten den Strahl auf.

const BEAM_WIDTH := 4.0
const MAX_LENGTH := 600.0

@export var sight := 260.0
## Bogenmaß pro Sekunde. Wer läuft, ist schneller.
@export var turn_speed := 0.55

var _has_hit := false


## Vom Strahlenden bis zur nächsten Wand. Auch der Laser der Bosse nutzt das.
static func length_from(actor: Actor) -> float:
	var ray := PhysicsRayQueryParameters2D.create(actor.global_position,
		actor.global_position + actor.attack.direction * MAX_LENGTH, Projectile.WALL_MASK)
	var wall := actor.get_world_2d().direct_space_state.intersect_ray(ray)
	return actor.global_position.distance_to(wall.position) if wall else MAX_LENGTH


## Trifft alle Ziele im Strahl. Gibt zurück, ob einer dabei war.
static func strike_along(actor: Actor, half_width: float) -> bool:
	var has_hit := false
	var tip := actor.global_position + actor.attack.direction * length_from(actor)
	for target in actor.living_targets():
		var nearest := Geometry2D.get_closest_point_to_segment(
			target.global_position, actor.global_position, tip)
		if nearest.distance_to(target.global_position) <= half_width + target.radius \
				and target.receive_hit(actor.attack.data, nearest - actor.attack.direction):
			has_hit = true
	return has_hit


## Dreht den Strahl dem Ziel nach.
static func follow(actor: Actor, target: Actor, wanted_speed: float) -> void:
	var wanted := actor.global_position.direction_to(target.global_position).angle()
	actor.attack.direction = Vector2.from_angle(rotate_toward(actor.attack.direction.angle(), wanted,
		wanted_speed * actor.get_physics_process_delta_time()))
	actor.facing = actor.attack.direction


func _physics_process(delta: float) -> void:
	super(delta)
	if attack.phase == AttackRunner.Phase.ACTIVE and not _has_hit:
		_has_hit = strike_along(self, BEAM_WIDTH)


func _decide(target: Actor) -> Vector2:
	if _cooldown_left <= 0.0 and has_clear_line(target.global_position) \
			and global_position.distance_to(target.global_position) <= sight:
		_has_hit = false
		start_attack(facing)
	return Vector2.ZERO


func _while_attacking(target: Actor) -> void:
	if attack.phase != AttackRunner.Phase.RECOVERY:
		follow(self, target, turn_speed)


## Der Strahl trifft selbst, es fliegt nichts los.
func _launch_projectile() -> void:
	pass
