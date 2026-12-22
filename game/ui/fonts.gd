class_name Fonts
## Pixelschriften für selbst gezeichnete Texte, Knöpfe bekommen sie aus theme.tres.
## Jede Schrift hat nur eine Größe, sonst wären die Pixel ungleich groß.

const SMALL := preload("res://assets/font_meissel.fnt")
const TITLE := preload("res://assets/font_title.fnt")
const DEFEAT := preload("res://assets/font_defeat.fnt")

const STONE := Color("f3e4c0")


## [param at] ist der Anfang der Grundlinie. Titel sind fertig gefärbt und bleiben weiß.
static func draw(canvas: CanvasItem, font: FontFile, at: Vector2, text: String,
		tint := Color.WHITE) -> void:
	canvas.draw_string(font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font.fixed_size, tint)


## Mittig um [param at] auf der Grundlinie.
static func draw_centered(canvas: CanvasItem, font: FontFile, at: Vector2, text: String,
		tint := Color.WHITE) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font.fixed_size).x
	draw(canvas, font, at - Vector2(width / 2.0, 0), text, tint)
