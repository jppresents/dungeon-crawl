class_name DungeonRun
extends RefCounted
## Was einen Tod im selben Dungeon übersteht. Alles andere setzen die Räume zurück.

var layout: DungeonLayout
var keys: Array[int] = []
var opened_locks: Array[int] = []
var visited: Array[int] = []
## Bleibt auch im nächsten Dungeon. Leer heißt: die Startwaffe.
var weapon: WeaponData
var miniboss_beaten := false
## Der Spieler kommt aus dem Ausgang des vorigen Dungeons. Gilt nur für den ersten Start.
var arrives_by_portal := false


func _init(new_layout: DungeonLayout) -> void:
	layout = new_layout


## Schlüssel, deren Schloss noch zu ist.
func unused_keys() -> Array[int]:
	return keys.filter(func(key: int) -> bool: return key not in opened_locks)


# --- Speichern ---

## Der Plan selbst wird nicht gespeichert, er entsteht wieder aus Tier und Seed.
func to_data() -> Dictionary:
	return {
		"tier": layout.tier,
		"seed": layout.level_seed,
		"layout": _checksum(layout),
		# Als String, wie nach dem Laden. So lässt sich der Lauf auch ohne Neustart fortsetzen.
		"weapon": String(WeaponRoster.id_of(weapon if weapon else WeaponRoster.first())),
		"keys": keys,
		"opened_locks": opened_locks,
		"visited": visited,
		"miniboss_beaten": miniboss_beaten,
	}


## Gibt null zurück, wenn die Daten kaputt sind oder der Generator inzwischen einen
## anderen Dungeon daraus baut.
static func from_data(data: Dictionary) -> DungeonRun:
	var config := Progress.CONFIG
	var tier: Variant = data.get("tier")
	var level_seed: Variant = data.get("seed")
	if not SaveGame.is_whole(tier) or tier < 1 or tier > config.tiers.size() \
			or not SaveGame.is_whole(level_seed) \
			or data.get("weapon") is not String \
			or not WeaponRoster.WEAPONS.has(data.weapon) \
			or data.get("miniboss_beaten") is not bool:
		return null
	for list: String in ["keys", "opened_locks", "visited"]:
		if not SaveGame.is_int_list(data.get(list)):
			return null
	var saved_layout := DungeonGenerator.generate(config, int(level_seed), int(tier))
	if saved_layout == null or _checksum(saved_layout) != data.get("layout"):
		return null
	var run := DungeonRun.new(saved_layout)
	run.weapon = WeaponRoster.WEAPONS[StringName(data.weapon)]
	run.keys.assign(data.keys)
	run.opened_locks.assign(data.opened_locks)
	run.visited.assign(data.visited)
	run.miniboss_beaten = data.miniboss_beaten
	return run


static func _checksum(of: DungeonLayout) -> String:
	return of.fingerprint().sha256_text()
