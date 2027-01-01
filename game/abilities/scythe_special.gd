class_name ScytheSpecial
extends Special
## Stufe 1, Ernte: ein weiter Schwung zieht alle Getroffenen heran.
## Stufe 2, Seelenernte: ein großer Rundumschlag, der je Getroffenem heilt.

@export var pull: AttackData
## So nah kommen Herangezogene.
@export var pull_gap := 26.0
@export var reap: AttackData
## Anteil des vollen Lebens, den jeder Getroffene zurückgibt.
@export var heal_share := 0.08


func begin() -> void:
	player.strike(player.scaled(pull if stage == 1 else reap), player.aim(reap.reach))


func on_hit(target: Actor) -> void:
	if stage == 2:
		var soul := Soul.new()
		soul.player = player
		soul.heal = ceili(player.max_health * heal_share)
		soul.position = target.position
		player.add_sibling(soul)
	elif not target is Boss:
		var offset := player.global_position - target.global_position
		# Genau so viel Schwung, dass er am Ziel verbraucht ist.
		target.knockback = offset.normalized() \
			* sqrt(2.0 * Actor.KNOCKBACK_FADE * maxf(0.0, offset.length() - pull_gap))
