class_name AimAssist
## Lenkt Angriffe auf den nächsten Gegner grob in Laufrichtung.

const RANGE := 64.0
const CONE_DEGREES := 150.0


## Steht der Spieler still ([param move] ist null), zählen Gegner in jeder Richtung.
## Ohne passenden Gegner geht der Angriff in Lauf- oder Blickrichtung.
static func pick_direction(
		origin: Vector2, move: Vector2, facing: Vector2, targets: Array[Actor]) -> Vector2:
	var best := move.normalized() if move else facing
	var best_distance := RANGE
	for target in targets:
		var offset := target.global_position - origin
		var distance := offset.length() - target.radius
		if distance >= best_distance or offset.is_zero_approx():
			continue
		if move and absf(move.angle_to(offset)) > deg_to_rad(CONE_DEGREES) / 2.0:
			continue
		best = offset.normalized()
		best_distance = distance
	return best
