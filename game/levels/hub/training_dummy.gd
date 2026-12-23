class_name TrainingDummy
extends Enemy
## Übungspuppe. Zählt als Gegner, damit Zielhilfe, Klänge und Trefferpause wie im Kampf
## sind, steht aber fest, greift nicht an und zerfällt nie.

## Ein Treffer mit so viel Schaden hat gezählt.
signal struck(damage: int)


func _ready() -> void:
	super()
	# Sie hat nichts zu tun, und so erklingt auch kein Erscheinen wie bei Gegnern.
	set_physics_process(false)


func receive_hit(data: AttackData, from: Vector2) -> bool:
	# Immer mehr Leben als Schaden, damit kein Treffer sie besiegt.
	health = data.damage + 1
	if not super(data, from):
		return false
	struck.emit(data.damage)
	return true


func _on_hurt() -> void:
	pass
