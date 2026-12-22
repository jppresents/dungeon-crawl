class_name Glow
## Farben und Lichter der Ruine. Farbe hat feste Bedeutung:
## Gold gehört zum Spieler, Rot ist gefährlich, Türkis ist die Ruine selbst.

const GOLD := Color("ffc24d")
const GOLD_BRIGHT := Color("fff0b8")
const DANGER := Color("ff4d4d")
const DANGER_BRIGHT := Color("ffd9c4")
const RUNE := Color("4fe0d0")
const AMBIENT := Color(0.36, 0.38, 0.56)

## Boden und Mauern empfangen Schatten. Figuren und Säulen nicht, damit Gegner
## hinter einer Säule erkennbar bleiben.
const GROUND_LAYER := 1
const OBJECT_LAYER := 2
## Zeichenhöhe von Schatten und Warnflächen: über dem Boden, unter allen Figuren.
const GROUND_Z := -1

const LARGE := preload("res://assets/light_large.png")
const SMALL := preload("res://assets/light_small.png")

static var _unshaded: CanvasItemMaterial


## Grundhelligkeit eines Levels.
static func darkness() -> CanvasModulate:
	var result := CanvasModulate.new()
	result.color = AMBIENT
	return result


static func light(texture: Texture2D, color: Color, energy: float,
		layers := GROUND_LAYER | OBJECT_LAYER) -> PointLight2D:
	var result := PointLight2D.new()
	result.texture = texture
	result.color = color
	result.energy = energy
	result.range_item_cull_mask = layers
	return result


static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## Ebene, die unabhängig vom Licht leuchtet. [param draw] zeichnet darauf.
## Mit [param on_ground] liegt sie unter allen Figuren, nicht nur der eigenen.
static func layer(draw: Callable, on_ground := false) -> Node2D:
	var result := Node2D.new()
	result.material = unshaded()
	if on_ground:
		result.z_index = GROUND_Z
	result.draw.connect(draw.bind(result))
	return result
