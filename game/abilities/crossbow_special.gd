class_name CrossbowSpecial
extends Special
## Stufe 1, Sprengbolzen: explodiert beim Aufprall.
## Stufe 2, Querschläger: geht durch Gegner hindurch und prallt von Wänden ab.

@export var bolt: AttackData
@export var blast: AttackData
@export var ricochet: AttackData
@export var bounces := 6

var _shot := false


func begin() -> void:
	player.strike(player.scaled(bolt if stage == 1 else ricochet), player.aim(player.weapon.aim_range))


func tick(_delta: float) -> void:
	if _shot or not _is_striking():
		return
	_shot = true
	if stage == 1:
		var explosive := BlastBolt.new()
		explosive.blast = player.scaled(blast)
		player.shoot(explosive, player.attack.data, player.attack.direction)
	else:
		var bouncing := RicochetBolt.new()
		bouncing.bounces = bounces
		player.shoot(bouncing, player.attack.data, player.attack.direction)
