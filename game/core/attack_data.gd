class_name AttackData
extends Resource
## Beschreibt einen Angriff mit drei Phasen (Sekunden). Er trifft entweder einen
## Kreisausschnitt oder verschießt beim Treffer-Start ein Projektil.

@export var windup := 0.1
@export var active := 0.1
@export var recovery := 0.2
@export var damage := 10
@export var knockback := 150.0
@export var reach := 30.0
@export_range(0, 360) var arc_degrees := 90.0
## Geschwindigkeit nach vorn während Ausholen und Treffer.
@export var lunge := 0.0
## Größer als 0: Fernangriff. Reichweite und Winkel zählen dann nicht.
@export var projectile_speed := 0.0


func is_ranged() -> bool:
	return projectile_speed > 0.0


## Vom Ausholen bis zum nächsten möglichen Angriff.
func duration() -> float:
	return windup + active + recovery


## Trifft der Angriff einen Kreis mit [param radius] um [param target]?
func covers(origin: Vector2, direction: Vector2, target: Vector2, radius: float) -> bool:
	var offset := target - origin
	var distance := offset.length()
	if distance <= radius:
		return true
	if distance - radius > reach:
		return false
	var tolerance := deg_to_rad(arc_degrees) / 2.0 + asin(radius / distance)
	return absf(direction.angle_to(offset)) <= tolerance
