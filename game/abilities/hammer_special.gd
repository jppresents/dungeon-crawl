class_name HammerSpecial
extends Special
## Stufe 1: Der Hammer fliegt geradeaus und kommt zurück, an der Wand sofort.
## Stufe 2: Er kreist in einer Spirale um den Spieler nach außen. Jeder Gegner bekommt
## einmal Schaden. Bis der Hammer wieder da ist, kann man laufen und rollen.

## Vom Stielende bis zum Kopf, siehe weapons() in tools/make_sprites.py.
const LENGTH := 35.0

@export var throwing: AttackData
@export var straight: AttackData
## In Hammerlängen.
@export var straight_lengths := 3.0
@export var spiral: AttackData
## Durchmesser der ganzen Spirale in Hammerlängen.
@export var spiral_lengths := 6.0
@export var spiral_turns := 3.0
@export var spiral_time := 1.2

var _hammer: ThrownHammer
var _thrown := false


func begin() -> void:
	player.strike(throwing, player.aim(straight_lengths * LENGTH))


func tick(_delta: float) -> void:
	if _thrown or not _is_striking():
		return
	_thrown = true
	_hammer = ThrownHammer.new()
	_hammer.player = player
	_hammer.direction = player.attack.direction
	_hammer.sprite = player.weapon
	if stage == 1:
		_hammer.data = player.scaled(straight)
		_hammer.reach = straight_lengths * LENGTH
	else:
		_hammer.data = player.scaled(spiral)
		_hammer.reach = spiral_lengths * LENGTH / 2.0
		_hammer.turns = spiral_turns
		_hammer.spiral_time = spiral_time
	_hammer.position = player.position + _hammer.direction * player.radius
	player.add_sibling(_hammer)


func is_over() -> bool:
	return _thrown and not is_weapon_away() or super() and not _thrown


func end() -> void:
	if is_weapon_away():
		_hammer.queue_free()


func is_weapon_away() -> bool:
	return is_instance_valid(_hammer) and not _hammer.is_queued_for_deletion()
