class_name SwordSpecial
extends Special
## Stufe 1, Klingenwelle: ein Hieb schickt eine Welle durch alle Gegner nach vorn.
## Stufe 2, Riesenklinge: drei Hiebe mit dreimal so langer Klinge.

const GIANT_ROWS := 4

@export var wave_swing: AttackData
@export var wave: AttackData
@export var wave_range := 190.0
@export var giant_swing: AttackData
@export var giant_swings := 3
## Wie das Bild der Waffe, aber auf mehrere Zeilen verteilt: Handys erlauben oft nur
## 4096 Pixel Breite.
@export var giant_sheet: Texture2D

var _swings_left := 0
var _launched := false


func begin() -> void:
	if stage == 1:
		player.strike(player.scaled(wave_swing), player.aim(wave_range))
	else:
		_swings_left = giant_swings
		_swing()


func tick(_delta: float) -> void:
	if stage == 1 and _is_striking() and not _launched:
		_launched = true
		var flying := BladeWave.new()
		flying.player = player
		flying.data = player.scaled(wave)
		flying.direction = player.attack.direction
		flying.reach = wave_range
		flying.position = player.position + flying.direction * player.radius
		player.add_sibling(flying)
	elif _swings_left > 0 and not player.attack.is_running():
		_swing()


func is_over() -> bool:
	return super() and _swings_left == 0


func weapon_frame(angle: float) -> Texture2D:
	if stage == 1:
		return null
	@warning_ignore("integer_division")
	var columns := WeaponData.STEPS / GIANT_ROWS
	var cell := giant_sheet.get_height() / float(GIANT_ROWS)
	var step := posmod(roundi(angle / TAU * WeaponData.STEPS), WeaponData.STEPS)
	var frame := AtlasTexture.new()
	frame.atlas = giant_sheet
	@warning_ignore("integer_division")
	frame.region = Rect2(step % columns * cell, step / columns * cell, cell, cell)
	return frame


func _swing() -> void:
	_swings_left -= 1
	player.strike(player.scaled(giant_swing), player.aim(giant_swing.reach))
