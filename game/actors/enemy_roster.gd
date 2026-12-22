class_name EnemyRoster
## Alle Gegner unter ihrem Namen, die Bosse stehen in BossRoster. Räume und Raumpläne kennen nur die Namen.

const SCENES: Dictionary[StringName, PackedScene] = {
	&"melee": preload("res://actors/melee/melee_enemy.tscn"),
	&"ranged": preload("res://actors/ranged/ranged_enemy.tscn"),
	&"charger": preload("res://actors/charger/charger.tscn"),
	&"jumper": preload("res://actors/jumper/jumper.tscn"),
	&"burrower": preload("res://actors/burrower/burrower.tscn"),
	&"orbiter": preload("res://actors/orbiter/orbiter.tscn"),
	&"mortar": preload("res://actors/mortar/mortar.tscn"),
	&"beamer": preload("res://actors/beamer/beamer.tscn"),
	&"stomper": preload("res://actors/stomper/stomper.tscn"),
	&"shield_bearer": preload("res://actors/shield_bearer/shield_bearer.tscn"),
	&"sleeper": preload("res://actors/sleeper/sleeper.tscn"),
	&"splitter": preload("res://actors/splitter/splitter.tscn"),
	&"swarm": preload("res://actors/mite/mite.tscn"),
	&"warden": preload("res://actors/warden/warden.tscn"),
	&"summoner": preload("res://actors/summoner/summoner.tscn"),
	&"bomber": preload("res://actors/bomber/bomber.tscn"),
}
const TITLES: Dictionary[StringName, String] = {
	&"melee": "Steinwächter",
	&"ranged": "Geschütz",
	&"charger": "Rammbock",
	&"jumper": "Springer",
	&"burrower": "Wühler",
	&"orbiter": "Umkreiser",
	&"mortar": "Mörser",
	&"beamer": "Strahler",
	&"stomper": "Stampfer",
	&"shield_bearer": "Schildträger",
	&"sleeper": "Schläfer",
	&"splitter": "Spalter",
	&"swarm": "Schwarm",
	&"warden": "Wächterstein",
	&"summoner": "Beschwörer",
	&"bomber": "Kernsprenger",
}
## Bedrängen aus der Ferne. Mehr als zwei davon lassen keinen sicheren Platz.
const FROM_AFAR: Array[StringName] = [&"ranged", &"mortar", &"beamer", &"summoner"]
const MAX_FROM_AFAR := 2
## Dürfen in einer Gruppe mehrfach vorkommen.
const COMMON: Array[StringName] = [&"melee", &"ranged"]
const SWARM_SIZE := 4
const SWARM_SPREAD := 9.0


## Name für die Anzeige.
static func title(name: StringName) -> String:
	return BossRoster.describe(name) if BossRoster.has(name) else TITLES[name]


## Die Gegner hinter einem Namen, um [param at] herum. Meist einer, beim Schwarm mehrere.
static func create(name: StringName, at: Vector2, health_tier := 0, damage_tier := 0) -> Array[Enemy]:
	var result := _create(name, at)
	for enemy in result:
		enemy.health_tier = health_tier
		enemy.damage_tier = damage_tier
	return result


static func _create(name: StringName, at: Vector2) -> Array[Enemy]:
	var result: Array[Enemy] = []
	if BossRoster.has(name):
		result.append(BossRoster.create(name))
		result[0].position = at
		return result
	var count := SWARM_SIZE if name == &"swarm" else 1
	for i in count:
		var enemy: Enemy = SCENES[name].instantiate()
		enemy.position = at
		if count > 1:
			enemy.position += Vector2.from_angle(TAU * i / count) * SWARM_SPREAD
		result.append(enemy)
	return result


## Passt [param name] noch in eine Gruppe, die [param size] Gegner haben soll?
static func fits(name: StringName, group: Array[StringName], size: int) -> bool:
	if name in group and name not in COMMON:
		return false
	# Ein Wächterstein allein hätte niemanden zu schützen.
	if name == &"warden" and size < 2:
		return false
	var afar := group.filter(func(other: StringName) -> bool: return other in FROM_AFAR).size()
	return name not in FROM_AFAR or afar < MAX_FROM_AFAR
