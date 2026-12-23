class_name DungeonConfig
extends Resource
## Stellschrauben der Generierung, die für alle Tiers gelten. Was sich je Tier
## unterscheidet, steht in [DungeonTier].

@export var max_wave_size := 3
## Weiter liegen Lebens- und Schadensstufe eines Dungeons nie auseinander.
@export var max_upgrade_gap := 2
## So oft liegt jeder Gegner im Beutel, aus dem alle Gruppen gezogen werden. Erst wenn
## er leer ist, wiederholt sich etwas. So kommt in jedem Level viel Verschiedenes vor.
## Ab wann ein Gegner überhaupt dabei ist, bestimmen die Tiers.
@export var enemy_counts: Dictionary[StringName, int] = {
	&"melee": 3, &"ranged": 2, &"charger": 1, &"jumper": 1, &"burrower": 1, &"orbiter": 1,
	&"mortar": 1, &"beamer": 1, &"stomper": 1, &"shield_bearer": 1, &"sleeper": 1,
	&"splitter": 1, &"swarm": 1, &"warden": 1, &"summoner": 1, &"bomber": 1,
}
@export var templates: Array[RoomTemplate] = []
@export var tiers: Array[DungeonTier] = []


## Alle Gegner bis einschließlich [param tier].
func enemies_until(tier: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for one in tiers.slice(0, tier):
		result.append_array(one.new_enemies)
	return result
