class_name ShieldSkill
extends BossSkill
## Schild und Stoß: von vorn prallt alles ab, dafür dreht sich der Boss langsam.
## Nach jedem Angriff hängt der Schild herunter.

## Bogenmaß pro Sekunde.
@export var turn_speed := 1.9
@export_range(0, 360) var shield_degrees := 150.0


func is_up(boss: Boss) -> bool:
	return boss.attack.phase != AttackRunner.Phase.RECOVERY and not boss.is_stunned() \
		and not boss.is_dead()


func blocks(boss: Boss, from: Vector2) -> bool:
	return is_up(boss) and absf(boss.facing.angle_to(from - boss.global_position)) \
		<= deg_to_rad(shield_degrees) / 2.0
