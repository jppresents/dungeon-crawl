class_name SummonSkill
extends BossSkill
## Beschwören: ruft drei Splitterlinge auf einmal. Anders als beim Beschwörer
## unterbricht ein Treffer ihn nicht. Sie zerfallen mit dem Boss.

const MINION := preload("res://actors/mite/mite.tscn")
const COUNT := 3

@export var summon_distance := 34.0

var _minions: Array[Enemy] = []


## Erst wenn alle besiegt sind, auch die eines zweiten Bosses.
## Wer in anderen Räumen noch wartet, zählt nicht.
func is_usable(boss: Boss, target: Actor) -> bool:
	return super(boss, target) and not boss.get_tree().get_nodes_in_group(&"enemies").any(
		func(other: Node) -> bool: return other is Mite \
			and not (other as Mite).is_dead() and other.is_physics_processing())


## Hier erscheinen sie, relativ zum Boss.
func spots(boss: Boss) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for i in COUNT:
		var spot := boss.attack.direction.rotated(TAU * i / COUNT) * summon_distance
		# Hinter einer Wand oder in einer Säule wäre er gefangen.
		var beyond := boss.global_position + spot + spot.normalized() * 6.0
		result.append(spot if boss.has_clear_line(beyond) else Vector2.ZERO)
	return result


func launch(boss: Boss) -> void:
	_minions.clear()
	for spot in spots(boss):
		_minions.append(boss.spawn(MINION, boss.global_position + spot))


func on_death(_boss: Boss) -> void:
	for minion: Variant in _minions:
		if is_instance_valid(minion):
			minion.shatter()
