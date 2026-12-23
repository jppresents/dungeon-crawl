class_name Bomber
extends Enemy
## Kernsprenger: rennt heran und zündet. Die Explosion trifft auch andere Gegner.
## Ein Schlag zündet ihn sofort und stößt ihn weit weg.

const KICK := 2.2

@export var ignite_distance := 32.0
## Trifft andere Gegner. Der Spieler bekommt den Schaden aus attack_data.
@export var blast: AttackData

var has_exploded := false


func _physics_process(delta: float) -> void:
	super(delta)
	if attack.phase == AttackRunner.Phase.ACTIVE and not has_exploded:
		_explode()


func _decide(target: Actor) -> Vector2:
	if global_position.distance_to(target.global_position) <= ignite_distance and can_reach(target):
		start_attack(facing)
		return Vector2.ZERO
	return approach(target.global_position) * speed


func _on_hurt() -> void:
	knockback *= KICK
	if not is_dead() and not attack.is_running():
		start_attack(facing)


func _explode() -> void:
	has_exploded = true
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != self and enemy.visible and not enemy.is_dead() \
				and blast.covers(global_position, Vector2.RIGHT, enemy.global_position, enemy.radius) \
				and can_reach(enemy):
			enemy.receive_hit(blast, global_position)
	shatter()
