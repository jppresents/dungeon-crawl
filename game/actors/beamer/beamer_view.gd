extends EnemyView
## Strahler: Obelisk mit einem Auge, das dem Spieler folgt.

const BODY := preload("res://assets/beamer_body.png")
const BASE := preload("res://assets/beamer_base.png")


func _draw_parts() -> void:
	draw_part(BASE, Vector2(0, 4))
	draw_part(BODY, Vector2(0, -12))


func _eye() -> Vector2:
	return (Vector2(0, -15) + actor.facing * Vector2(3, 2)).round()


func _draw_under(canvas: Node2D) -> void:
	draw_shadow(canvas, shadow_width)
	if not shows_face():
		_draw_beam(canvas)


## Nur nach oben verdeckt der Obelisk den Strahl, sonst liegt der Strahl vor ihm.
func _draw_over(canvas: Node2D) -> void:
	super(canvas)
	if shows_face():
		_draw_beam(canvas)


func _draw_beam(canvas: Node2D) -> void:
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: draw_warning(canvas)
		AttackRunner.Phase.ACTIVE: draw_strike(canvas)


func draw_warning(canvas: Node2D) -> void:
	draw_beam_warning(canvas, Beamer.length_from(actor), Beamer.BEAM_WIDTH)


func draw_strike(canvas: Node2D) -> void:
	draw_beam(canvas, Beamer.length_from(actor), Beamer.BEAM_WIDTH)


func draw_eyes(canvas: Node2D) -> void:
	PixelArt.draw_disc(canvas, _eye(), 2.0 if heat() < 0.6 else 4.0, eye_color())
