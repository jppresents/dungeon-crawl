class_name PixelScreen
extends SubViewportContainer
## Zeigt die Spielwelt in echter Pixel-Auflösung (ein Weltpixel ist ein Bildpixel)
## und vergrößert sie danach. Das hält das Pixelraster sauber und macht Licht
## billig. Die Bedienelemente liegen darüber in voller Auflösung.

## Rand, damit beim Verschieben um Pixelbruchteile keine Lücke entsteht.
const MARGIN := 2

@onready var _world: SubViewport = get_child(0)


func _ready() -> void:
	# Nach der Kamera laufen, die ihre Position im selben Bild setzt.
	process_priority = 100
	_world.snap_2d_transforms_to_pixel = true
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	_world.size = Vector2i(get_viewport_rect().size.ceil()) + Vector2i.ONE * MARGIN


func _process(_delta: float) -> void:
	# Die Welt rastet auf ganze Pixel ein, der Rest verschiebt das fertige Bild.
	# So gleitet die Kamera trotz grober Pixel weich.
	var wanted := _world.canvas_transform
	var snapped_origin := wanted.origin.round()
	position = (get_viewport_rect().size - Vector2(_world.size)) / 2.0 \
		+ wanted.origin - snapped_origin
	wanted.origin = snapped_origin
	_world.canvas_transform = wanted
