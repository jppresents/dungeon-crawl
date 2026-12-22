class_name Splitter
extends MeleeEnemy
## Spalter: zerbricht beim Tod in zwei kleinere, schnellere Hälften.

const HALF := preload("res://actors/splitter/splitter_half.tscn")
const GAP := 9.0


func _on_hurt() -> void:
	super()
	if not is_dead():
		return
	var across := knockback.normalized().orthogonal() if knockback else Vector2.RIGHT
	for side: float in [-1.0, 1.0]:
		var half := spawn(HALF, position + across * side * GAP) as SplitterHalf
		half.side = side
		half.knockback = across * side * 160.0
