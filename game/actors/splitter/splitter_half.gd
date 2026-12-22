class_name SplitterHalf
extends MeleeEnemy
## Eine Hälfte des Spalters.

## -1: linke, 1: rechte Hälfte. Nur für die Darstellung.
var side := 1.0

var _forming_left := 0.0


func _ready() -> void:
	super()
	_forming_left = spawn_delay


## Solange sie sich zusammensetzt, ist sie nicht zu treffen. Sonst würde derselbe
## Schlag, der den Spalter fällt, auch gleich beide Hälften mitnehmen.
func is_hidden() -> bool:
	return _forming_left > 0.0 and not is_dead()


func _physics_process(delta: float) -> void:
	_forming_left = maxf(0.0, _forming_left - delta)
	super(delta)
