class_name Summoner
extends RangedEnemy
## Beschwörer: ruft Splitterlinge, solange er lebt. Ein Treffer unterbricht ihn, und
## mit ihm zerfallen alle, die er gerufen hat.

const MINION := preload("res://actors/mite/mite.tscn")

@export var max_minions := 3
@export var summon_distance := 22.0

var _minions: Array[Enemy] = []


## Muss niemanden sehen, um zu rufen.
func has_clear_line(_point: Vector2) -> bool:
	return true


## Hier erscheint der nächste Splitterling, relativ zum Beschwörer.
func summon_offset() -> Vector2:
	return attack.direction * summon_distance


func _decide(target: Actor) -> Vector2:
	_minions = _minions.filter(func(minion: Variant) -> bool:
		return is_instance_valid(minion) and not minion.is_dead())
	if _minions.size() >= max_minions:
		_cooldown_left = maxf(_cooldown_left, 0.4)
	return super(target)


func _launch_projectile() -> void:
	var at := global_position + summon_offset()
	# Hinter einer Wand oder in einer Säule wäre er gefangen.
	if not super.has_clear_line(global_position + attack.direction * (summon_distance + 6.0)):
		at = global_position
	_minions.append(spawn(MINION, at))


func _on_hurt() -> void:
	if attack.phase == AttackRunner.Phase.WINDUP:
		attack.cancel()
		_cooldown_left = attack_cooldown * 0.6
	super()
	if is_dead():
		for minion: Variant in _minions:
			if is_instance_valid(minion):
				minion.shatter()
