class_name WeaponStand
extends Node2D
## Platz einer Waffe im Waffenraum. Freie nimmt man durch Drüberlaufen, ihr Platz zeigt
## dann einen goldenen Umriss. Fehlende sind nur ein grauer Umriss und reagieren nicht.
## Darunter stehen Level und Fortschritt bis zum nächsten.

const PLINTH := preload("res://assets/weapon_plinth.png")
const REACH := 14.0
## Ab hier stehen Name und XP darunter.
const NAME_DISTANCE := 34.0
const MISSING := Color("a9adba")
const MISSING_PLINTH := Color(0.55, 0.55, 0.6)
const BAR := Rect2(-18, 33, 36, 6)

var weapon: WeaponData
var player: Player

var _time := 0.0
var _icon: Node2D
var _label: Node2D
var _light: PointLight2D


func _ready() -> void:
	light_mask = Glow.GROUND_LAYER
	_icon = Glow.layer(_draw_icon)
	add_child(_icon)
	add_child(Glow.layer(_draw_level))
	_label = Glow.layer(_draw_name)
	add_child(_label)
	_light = Glow.light(Glow.SMALL, Glow.GOLD, 0.7)
	add_child(_light)
	player.weapon_changed.connect(_update)
	_update()


func is_unlocked() -> bool:
	return SaveGame.progress.has_weapon(weapon)


## Liegt hier gerade eine Waffe zum Mitnehmen?
func is_available() -> bool:
	return is_unlocked() and player.weapon != weapon


func _physics_process(_delta: float) -> void:
	var distance := global_position.distance_to(player.global_position)
	_label.visible = distance <= NAME_DISTANCE
	if is_available() and distance <= REACH and player.can_swap_weapon():
		player.weapon = weapon


func _process(delta: float) -> void:
	_time += delta
	# Nur was man nehmen kann, schwebt.
	_icon.position.y = roundf(sin(_time * 3.0) * 1.5) - 4.0 if is_available() else 0.0


func _update() -> void:
	_light.enabled = is_available()
	_icon.queue_redraw()


func _draw() -> void:
	PixelArt.draw(self, PLINTH, Vector2(0, 3), Color.WHITE if is_unlocked() else MISSING_PLINTH)


func _draw_icon(canvas: Node2D) -> void:
	if is_available():
		PixelArt.draw(canvas, weapon.floor_sprite)
	else:
		PixelArt.draw(canvas, weapon.outline_sprite, Vector2.ZERO,
			Glow.GOLD if is_unlocked() else MISSING)


func _draw_level(canvas: Node2D) -> void:
	if not is_unlocked():
		return
	var level := SaveGame.progress.level_of(weapon)
	Fonts.draw_centered(canvas, Fonts.SMALL, Vector2(0, 29), "Level %d" % level, Fonts.STONE)
	Hud.draw_bar(canvas, BAR, _level_share())


func _draw_name(canvas: Node2D) -> void:
	var tint := Fonts.STONE if is_unlocked() else MISSING
	var top := BAR.end.y + 11 if is_unlocked() else 31.0
	Fonts.draw_centered(canvas, Fonts.SMALL, Vector2(0, top), weapon.title, tint)
	Fonts.draw_centered(canvas, Fonts.SMALL, Vector2(0, top + 11), _status(), tint)


func _status() -> String:
	if not is_unlocked():
		return "Fehlt noch"
	var level := SaveGame.progress.level_of(weapon)
	if level == Progress.MAX_LEVEL:
		return "Höchstes Level"
	return "%d/%d XP" % [_xp_in_level(), Progress.level_cost(level + 1)]


## XP seit dem letzten Level.
func _xp_in_level() -> int:
	return SaveGame.progress.xp_of(weapon) \
		- Progress.xp_for_level(SaveGame.progress.level_of(weapon))


## Fortschritt bis zum nächsten Level von 0 bis 1.
func _level_share() -> float:
	var level := SaveGame.progress.level_of(weapon)
	return 1.0 if level == Progress.MAX_LEVEL \
		else float(_xp_in_level()) / Progress.level_cost(level + 1)
