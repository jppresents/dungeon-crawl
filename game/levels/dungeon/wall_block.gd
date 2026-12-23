class_name WallBlock
extends Node2D
## Eine Wand oder Brüstung im Raum, auf der Ebene der Figuren. Man sieht ihre Oberseite
## und nach Süden ihre Front. Liest nur [member box], gezeichnet wird relativ zur Raummitte.

const TOP := preload("res://assets/inner_top.png")
const FRONT := preload("res://assets/inner_front.png")
const FRONT_VARIANTS := 4
const LOW_TOP := preload("res://assets/low_top.png")
const LOW_FRONT := preload("res://assets/low_front.png")
const RUNE := preload("res://assets/wall_rune.png")
const RUNE_VARIANTS := 3
## Ab dieser Breite trägt eine Wand ein Zeichen.
const RUNE_WIDTH := 64.0
const RUNE_ALPHA := 0.75
const EDGE := Color("93a2b8")

## Standfläche.
var box: Rect2
var is_low := false
## Alle Wände derselben Art. Berühren sie sich, verschwindet die Kante dazwischen.
var others: Array[Rect2] = []
## Fläche des Raums. Eine Wand am Südrand hat keine Front.
var area: Rect2

var _center: Vector2


func _init(wanted_box: Rect2, center: Vector2) -> void:
	box = wanted_box
	_center = center
	# Wer südlich der Standfläche steht, ist davor.
	position = center + Vector2(box.position.x, box.end.y)
	light_mask = Glow.OBJECT_LAYER


func _ready() -> void:
	if not is_low and box.size.x >= RUNE_WIDTH and not _is_at_south_edge():
		add_child(Glow.layer(_draw_rune))


## So hoch ist die Front im Bild.
func height() -> float:
	return (LOW_FRONT if is_low else FRONT).get_height()


func _is_at_south_edge() -> bool:
	return box.end.y >= area.end.y


func _draw() -> void:
	draw_set_transform(_center - position)
	var top := Rect2(box.position - Vector2(0, height()), box.size)
	if _is_at_south_edge():
		top.size.y += height()
	var texture := LOW_TOP if is_low else TOP
	draw_rect(top.merge(box), Masonry.OUTLINE)
	_draw_top(texture, top.grow(-1))
	draw_rect(Rect2(top.position + Vector2.ONE, Vector2(top.size.x - 2, 1)), EDGE)
	draw_rect(Rect2(top.position + Vector2.ONE, Vector2(1, top.size.y - 2)), Color(EDGE, 0.5))
	for other in others:
		if other.end.y == box.position.y:
			var left := maxf(other.position.x, box.position.x) + 1
			var right := minf(other.end.x, box.end.x) - 1
			if right > left:
				_draw_top(texture, Rect2(left, top.position.y, right - left, 2))
	if not _is_at_south_edge():
		_draw_front(Rect2(top.position.x + 1, top.end.y, top.size.x - 2, height()))


## Das Muster richtet sich nach dem Raum, damit es über verbundene Wände durchläuft.
func _draw_top(texture: Texture2D, part: Rect2) -> void:
	var tile := texture.get_size()
	var start := (part.position / tile).floor() * tile
	Masonry.tile(Rect2(start, part.end - start), tile, func(cell: Rect2, cut: Rect2) -> void:
		var shown := cell.intersection(part)
		if shown.has_area():
			draw_texture_rect_region(texture, shown,
				Rect2(cut.position + shown.position - cell.position, shown.size)))


func _draw_front(part: Rect2) -> void:
	var texture := LOW_FRONT if is_low else FRONT
	var variants := 1 if is_low else FRONT_VARIANTS
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([position, "front"])
	Masonry.tile(part, Vector2(32, height()), func(cell: Rect2, cut: Rect2) -> void:
		cut.position.x += rng.randi_range(0, variants - 1) * 32
		draw_texture_rect_region(texture, cell, cut))


func _draw_rune(canvas: Node2D) -> void:
	PixelArt.draw_cell(canvas, RUNE, RUNE_VARIANTS, absi(hash(position)) % RUNE_VARIANTS,
		Vector2(box.size.x / 2.0, -height() / 2.0 + 1), Color(Glow.RUNE, RUNE_ALPHA))
