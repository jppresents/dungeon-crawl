class_name SplitSkill
extends BossSkill
## Spalten: Der Endboss zerfällt in zwei Zwischenbosse, die alles können, was er
## konnte, außer sich noch einmal zu spalten.

## Der Kampf hat zwei Abschnitte, deshalb hat jeder weniger Leben.
@export var whole_health := 116
@export var half_health := 57
@export var forming_time := 0.9
## Damit nicht beide gleichzeitig angreifen.
@export var stagger := 0.9


func on_death(boss: Boss) -> void:
	var across := boss.knockback.normalized().orthogonal() if boss.knockback else Vector2.RIGHT
	for i in 2:
		var half := Boss.build(boss.body, boss.body, boss.inherited, false)
		half.max_health = half_health
		half.form(forming_time)
		boss.bring(half, boss.position + across * (i * 2 - 1) * (Boss.MINI_RADIUS + 4.0))
		half.knockback = across * (i * 2 - 1) * 220.0
		half.delay(i * stagger, i)
