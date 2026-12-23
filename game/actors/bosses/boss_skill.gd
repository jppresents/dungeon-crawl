class_name BossSkill
extends Resource
## Eine Fähigkeit eines Bosses. Diese Grundform ist ein Schlag nach [member data],
## Unterklassen in skills/ ändern Bewegung, Ziel und Treffer.
## Werte gelten für Zwischenbosse, bei Endbossen reicht alles weiter.

@export var id := &""
@export var title := ""
## Leer: wirkt von selbst und ist kein Angriff.
@export var data: AttackData
## Pause, bis dieselbe Fähigkeit wieder drankommt.
@export var cooldown := 1.0
## Aus dieser Entfernung wird sie eingesetzt.
@export var distance := 40.0
## Der Boss muss erst hinschauen. Zählt nur, wenn er sich langsam dreht.
@export var needs_aim := false
## Wände im Weg verhindern sie.
@export var needs_sight := false
## Auch Schächte und Brüstungen im Weg verhindern sie, weil der Boss dorthin rennt.
@export var needs_path := false

var wait := 0.0


## Eigene Kopie für einen Boss, denn sie merkt sich ihren Zustand.
func copy(reach_scale: float) -> BossSkill:
	var result: BossSkill = duplicate()
	result.distance *= reach_scale
	if data:
		result.data = data.duplicate()
		result.data.reach *= reach_scale
	return result


func is_usable(boss: Boss, target: Actor) -> bool:
	return data != null and wait <= 0.0 \
		and boss.global_position.distance_to(target.global_position) <= distance \
		and (not needs_aim or boss.is_facing(target)) \
		and (not needs_sight or boss.has_clear_line(target.global_position)) \
		and (not needs_path or boss.has_clear_path(target.global_position))


func begin(_boss: Boss, _target: Actor) -> void:
	pass


func while_attacking(_boss: Boss, _target: Actor) -> void:
	pass


func velocity(_boss: Boss) -> Vector2:
	return Vector2.ZERO


## Beim Treffer-Start, wenn [member data] ein Fernangriff ist.
func launch(_boss: Boss) -> void:
	pass


## In jedem Tick des Angriffs, nachdem der Boss sich bewegt hat.
func after_move(_boss: Boss) -> void:
	pass


func hides(_boss: Boss) -> bool:
	return false


## Womit der Boss zusammenstößt, solange er sich versteckt.
func hidden_mask(walking_mask: int) -> int:
	return walking_mask


func blocks(_boss: Boss, _from: Vector2) -> bool:
	return false


func on_death(_boss: Boss) -> void:
	pass
