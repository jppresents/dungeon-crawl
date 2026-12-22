class_name WaveSkill
extends BossSkill
## Ringwelle: läuft über den Boden, durchrollen hilft. Wie der Stampfer.


func launch(boss: Boss) -> void:
	var wave := Shockwave.new()
	wave.data = data
	wave.target_group = boss.target_group
	wave.position = boss.position
	boss.get_parent().add_child(wave)
