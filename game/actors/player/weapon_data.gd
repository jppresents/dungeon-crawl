class_name WeaponData
extends Resource
## Eine Hauptwaffe: ihr Angriff und wie der Spieler sie führt.

enum Style { SWING, THRUST, SHOT }

const STEPS := 32

@export var title := ""
@export var attack: AttackData
@export var special: Special
## So weit sucht die Zielhilfe nach Gegnern.
@export var aim_range := 64.0

@export_group("Darstellung")
@export var style := Style.SWING
## Alle 32 Richtungen nebeneinander, der Griff liegt in der Mitte jeder Zelle.
@export var sheet: Texture2D
## Am Boden sind alle Waffen ungefähr gleich groß, unabhängig von der Größe in der Hand.
@export var floor_sprite: Texture2D
## Nur der Umriss davon in Weiß, für den Platz im Hub, wenn die Waffe dort nicht liegt.
@export var outline_sprite: Texture2D
## Eine in jeder Hand, sie schlagen abwechselnd zu.
@export var paired := false
## Die Schneide zeigt nur in eine Richtung, deshalb kommt jeder Schlag von derselben Seite.
@export var one_sided := false

## Armbrust: Der Bolzen liegt schon auf, nachgeladen wird nach dem Schuss.
@export var preloaded := false

var _frames: Array[AtlasTexture] = []


## Bild, in dem die Waffe in Richtung [param angle] zeigt.
func frame(angle: float) -> Texture2D:
	if _frames.is_empty():
		var cell := sheet.get_height()
		for i in STEPS:
			var part := AtlasTexture.new()
			part.atlas = sheet
			part.region = Rect2(i * cell, 0, cell, cell)
			_frames.append(part)
	return _frames[posmod(roundi(angle / TAU * STEPS), STEPS)]
