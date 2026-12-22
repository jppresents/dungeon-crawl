extends EnemyView
## Steinwächter mit großen Fäusten, die er zum Schlag über den Kopf hebt.

## Breite des Kopfs bei einfacher Größe.
const HEAD_WIDTH := 12.0
const PARTS: Array[String] = ["head_front", "head_back", "body", "fist", "foot"]

## Namensanfang der Sprites in assets/. Miniboss und Boss haben eigene.
@export var sprites := "guardian"

@onready var _head_front := sprite(sprites, "head_front")
@onready var _head_back := sprite(sprites, "head_back")
@onready var _torso := sprite(sprites, "body")
@onready var _fist_sprite := sprite(sprites, "fist")
@onready var _foot := sprite(sprites, "foot")


static func sprite(machine: String, part: String) -> Texture2D:
	return load("res://assets/%s_%s.png" % [machine, part])


func _draw_parts() -> void:
	draw_part(_foot, Vector2(-5, 4) * size + step(-1))
	draw_part(_foot, Vector2(5, 4) * size + step(1))
	var fists: Array[Vector2] = [_fist(-1), _fist(1)]
	var raised := actor.attack.phase == AttackRunner.Phase.WINDUP
	for fist in fists:
		if fist.y < 0 and not raised:
			draw_part(_fist_sprite, fist)
	if not shows_face():
		draw_part(_head_back, _head())
	draw_part(_torso, Vector2(0, -4 * size + bob()))
	if shows_face():
		draw_part(_head_front, _head())
	for fist in fists:
		if fist.y >= 0 or raised:
			draw_part(_fist_sprite, fist)


func _head() -> Vector2:
	return Vector2(roundf(actor.facing.x * 2.0 * size), -12 * size + bob())


func _fist(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 12.0 * size) + Vector2(0, bob())
	var raised := Vector2(side * 8.0, -19) * size
	var down := attack.direction * (attack.data.reach - 8.0 * size - 4.0 if attack.data else 0.0) \
		+ attack.direction.rotated(PI / 2.0) * side * 6.0 * size
	match attack.phase:
		AttackRunner.Phase.WINDUP: return rest.lerp(raised, ease(attack.progress(), 0.4))
		AttackRunner.Phase.ACTIVE: return raised.lerp(down, minf(1.0, attack.progress() * 2.0))
		AttackRunner.Phase.RECOVERY: return down.lerp(rest, ease(attack.progress(), 2.0))
	return rest


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		_draw_slit(canvas, _head() + Vector2(roundf(actor.facing.x), 0), size, eye_color())
		if size > 1.0:
			# Glühender Kern in der Brust, nur bei den Bossen.
			var core := Vector2(-1.5, -5.5) * size + Vector2(0, bob())
			canvas.draw_rect(Rect2(core.round(), Vector2.ONE * roundf(3 * size)), eye_color())


## Kopf von vorn um den Ursprung, für die Karte. Wer zeichnet, muss [param head]
## behalten, sonst ist die Textur beim Anzeigen schon wieder freigegeben.
static func draw_portrait(canvas: CanvasItem, head: Texture2D, eyes: Color, alpha: float) -> void:
	canvas.draw_texture(head, (-head.get_size() / 2.0).round(), Color(1, 1, 1, alpha))
	_draw_slit(canvas, Vector2.ZERO, head.get_width() / HEAD_WIDTH, Color(eyes, alpha))


static func _draw_slit(canvas: CanvasItem, head: Vector2, scaling: float, color: Color) -> void:
	canvas.draw_rect(Rect2((head + Vector2(-3 * scaling, 0)).round(), Vector2(6, 2) * scaling), color)
