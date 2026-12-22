class_name PixelArt
## Zeichnet Sprites auf ganze Pixel. Weiße Sprites bekommen ihre Farbe erst hier.

const DISCS := preload("res://assets/discs.png")
const SHADOWS := preload("res://assets/shadows.png")
const SHADOW_TINT := Color(0, 0, 0.05, 0.45)


## Mittig um [param center]. Bei ungerader Größe liegt das mittlere Pixel darauf.
static func draw(canvas: CanvasItem, texture: Texture2D, center := Vector2.ZERO,
		tint := Color.WHITE) -> void:
	canvas.draw_texture(texture, center.round() - (texture.get_size() / 2.0).floor(), tint)


## Zelle [param index] aus einem Bild mit [param count] Zellen nebeneinander.
static func draw_cell(canvas: CanvasItem, sheet: Texture2D, count: int, index: int,
		center := Vector2.ZERO, tint := Color.WHITE) -> void:
	var cell := Vector2(sheet.get_width() / float(count), sheet.get_height())
	canvas.draw_texture_rect_region(sheet,
		Rect2(center.round() - (cell / 2.0).floor(), cell), Rect2(Vector2(cell.x * index, 0), cell), tint)


## Zelle, die zu einer Drehung um [param angle] gehört.
static func draw_turned(canvas: CanvasItem, sheet: Texture2D, count: int, angle: float,
		tint := Color.WHITE) -> void:
	draw_cell(canvas, sheet, count, posmod(roundi(angle / TAU * count), count), Vector2.ZERO, tint)


static func draw_disc(canvas: CanvasItem, center: Vector2, radius: float, tint: Color) -> void:
	_draw_sized(canvas, DISCS, center, radius, tint)


static func draw_shadow(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	_draw_sized(canvas, SHADOWS, center, radius, SHADOW_TINT)


## Zellen sind doppelt so breit wie der größte Radius.
static func _draw_sized(canvas: CanvasItem, sheet: Texture2D, center: Vector2, radius: float,
		tint: Color) -> void:
	var count := roundi(sqrt(sheet.get_width() / 2.0))
	draw_cell(canvas, sheet, count, clampi(roundi(radius), 1, count) - 1, center, tint)
