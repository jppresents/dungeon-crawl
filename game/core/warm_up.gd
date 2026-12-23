class_name WarmUp
extends Node2D
## Zeichnet beim Levelstart einmal unsichtbar, was sonst erst mitten im Kampf dazukommt.
## Godot übersetzt Shader im Browser beim ersten Zeichnen, und zwar einzeln je Material,
## je Zeichenbefehl und je nachdem, ob Licht darauf fällt. Das ruckelt auf Handys.
## Neue Shader oder Zeichenbefehle hier ergänzen.

const WARP_GLOW := preload("res://actors/player/warp_glow.gdshader")
const MachineView := preload("res://actors/melee/melee_enemy_view.gd")
## Durchsichtig, aber trotzdem gezeichnet.
const CLEAR := Color(1, 1, 1, 0)
const UNLIT := 0
const LIT := Glow.GROUND_LAYER | Glow.OBJECT_LAYER
const FRAMES := 5

## Bleiben geladen, sonst lädt sie jeder Gegner beim Erscheinen neu.
static var _sprites: Array[Texture2D] = []

var _frames_left := FRAMES


func _init() -> void:
	# Läuft auch hinter dem Ladebalken und im Menü des Test Modus.
	process_mode = PROCESS_MODE_ALWAYS


func _ready() -> void:
	if _sprites.is_empty():
		for part in MachineView.PARTS:
			_sprites.append(MachineView.sprite(part))
		_sprites.append_array(BossView.all_sprites())
		_sprites.append(Spikes.SHEET)
		_sprites.append_array([Effect.SMALL, Effect.MEDIUM, Effect.LARGE])
	var player_glow := ShaderMaterial.new()
	player_glow.shader = WARP_GLOW
	for mask: int in [UNLIT, LIT]:
		_add(null, mask, [_draw_sprites, _draw_line])
		_add(EnemyView.material_for(0), mask, [_draw_sprites])
		_add(Glow.unshaded(), mask, [_draw_sprites, _draw_line, _draw_area])
	# Augen und Schwertspur. Der Golem steht immer im eigenen Licht.
	_add(player_glow, LIT, [_draw_sprites, _draw_line])


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left <= 0:
		queue_free()


func _add(wanted: Material, mask: int, shapes: Array[Callable]) -> void:
	var node := Node2D.new()
	node.material = wanted
	node.light_mask = mask
	for shape in shapes:
		node.draw.connect(shape.bind(node))
	add_child(node)


func _draw_sprites(canvas: Node2D) -> void:
	for sprite in _sprites:
		canvas.draw_texture(sprite, Vector2.ZERO, CLEAR)


## Linien und draw_primitive nutzen dieselbe Shader-Variante.
func _draw_line(canvas: Node2D) -> void:
	canvas.draw_line(Vector2.ZERO, Vector2(8, 8), CLEAR, 2.0)


## Ebenso Flächen und draw_polyline.
func _draw_area(canvas: Node2D) -> void:
	canvas.draw_colored_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(8, 0), Vector2(0, 8)]), CLEAR)
