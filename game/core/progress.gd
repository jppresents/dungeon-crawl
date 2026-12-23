class_name Progress
extends RefCounted
## Der dauerhafte Fortschritt. Enthält nur, was der Spieler geschafft hat. Leben,
## Waffenlevel und offene Tiers werden daraus berechnet. Gespeichert wird er von [SaveGame].

const CONFIG := preload("res://levels/dungeon/dungeon_config.tres")
const START_HEALTH := 50
const HEALTH_PER_TIER := 10
const MAX_LEVEL := 20
const DAMAGE_PER_LEVEL := 0.1

## Mindestens einmal geschaffte Tiers, zählen ab 1.
var cleared_tiers: Array[int] = []
## Die im Hub gewählte Waffe.
var weapon := WeaponRoster.first()

var _unlocked: Array[StringName] = [WeaponRoster.id_of(WeaponRoster.first())]
var _xp: Dictionary[StringName, int] = {}


## Was ein Sieg gebracht hat, für die Anzeige.
class Reward:
	## Zusätzliche maximale HP, 0 beim Wiederholen eines Tiers.
	var health := 0
	var weapon: WeaponData
	var xp := 0
	var xp_before := 0
	var level_before := 0
	var level := 0
	## Leer, wenn man schon alle hat.
	var new_weapon: WeaponData
	## 0, wenn kein Tier dazukam.
	var new_tier := 0


## Alles frei, zum Testen. Tier 20 ist offen, aber noch nicht geschafft, und jede
## Waffe hat die XP aus den Tiers davor. So lässt sich auch der letzte Sieg ausprobieren.
static func everything_unlocked() -> Progress:
	var progress := Progress.new()
	progress._unlocked.assign(WeaponRoster.WEAPONS.keys())
	var xp := 0
	for tier in range(1, CONFIG.tiers.size()):
		progress.cleared_tiers.append(tier)
		xp += tier
	for id in WeaponRoster.WEAPONS:
		progress._xp[id] = xp
	return progress


## Der einzige Weg, stärker zu werden. Im Spiel über [method SaveGame.win] aufrufen,
## damit der Sieg auch gespeichert wird.
func win(tier: int, used: WeaponData) -> Reward:
	var reward := Reward.new()
	var health_before := max_health()
	var open_before := highest_open_tier()
	if tier not in cleared_tiers:
		cleared_tiers.append(tier)
	reward.health = max_health() - health_before
	if highest_open_tier() > open_before:
		reward.new_tier = highest_open_tier()

	reward.weapon = used
	reward.xp_before = xp_of(used)
	reward.level_before = level_of(used)
	_xp[WeaponRoster.id_of(used)] = mini(reward.xp_before + tier, xp_for_level(MAX_LEVEL))
	reward.xp = xp_of(used) - reward.xp_before
	reward.level = level_of(used)

	for id in WeaponRoster.WEAPONS:
		if id not in _unlocked:
			_unlocked.append(id)
			reward.new_weapon = WeaponRoster.WEAPONS[id]
			break
	return reward


func max_health() -> int:
	return START_HEALTH + HEALTH_PER_TIER * cleared_tiers.size()


func is_tier_open(tier: int) -> bool:
	return tier == 1 or tier in cleared_tiers or tier - 1 in cleared_tiers


func highest_open_tier() -> int:
	var highest := 1
	for tier in range(1, CONFIG.tiers.size() + 1):
		if is_tier_open(tier):
			highest = tier
	return highest


func has_weapon(which: WeaponData) -> bool:
	return WeaponRoster.id_of(which) in _unlocked


# --- Waffenlevel ---

func xp_of(which: WeaponData) -> int:
	return _xp.get(WeaponRoster.id_of(which), 0)


func level_of(which: WeaponData) -> int:
	return level_at(xp_of(which))


## Faktor für den Grundschaden der Waffe.
func damage_factor(which: WeaponData) -> float:
	return 1.0 + DAMAGE_PER_LEVEL * level_of(which)


static func level_at(xp: int) -> int:
	var level := 0
	while level < MAX_LEVEL and xp >= xp_for_level(level + 1):
		level += 1
	return level


## XP, die man insgesamt für [param level] braucht.
static func xp_for_level(level: int) -> int:
	var xp := 0
	for step in range(1, level + 1):
		xp += level_cost(step)
	return xp


## XP vom vorigen Level bis zu [param level]. Zusammen kosten alle Level genau so
## viel, wie man bekommt, wenn man jedes Tier einmal schafft.
static func level_cost(level: int) -> int:
	return clampi(level, 2, MAX_LEVEL - 1)


# --- Speichern ---

func to_data() -> Dictionary:
	return {
		"cleared_tiers": cleared_tiers,
		"weapon": WeaponRoster.id_of(weapon),
		"weapons": _unlocked,
		"weapon_xp": _xp,
	}


## Gibt null zurück, wenn die Daten kaputt sind. Unbekannte Waffen fallen weg.
static func from_data(data: Variant) -> Progress:
	if data is not Dictionary:
		return null
	var tiers: Variant = data.get("cleared_tiers")
	var weapons: Variant = data.get("weapons")
	var xp: Variant = data.get("weapon_xp")
	if not SaveGame.is_int_list(tiers) or weapons is not Array or xp is not Dictionary \
			or data.get("weapon") is not String:
		return null
	var progress := Progress.new()
	for tier: int in tiers:
		if tier < 1 or tier > CONFIG.tiers.size():
			return null
		if tier not in progress.cleared_tiers:
			progress.cleared_tiers.append(tier)
	for id: Variant in weapons:
		if id is not String:
			return null
		if WeaponRoster.WEAPONS.has(id) and StringName(id) not in progress._unlocked:
			progress._unlocked.append(StringName(id))
	for id: Variant in xp:
		if not SaveGame.is_whole(xp[id]) or xp[id] < 0:
			return null
		if WeaponRoster.WEAPONS.has(id):
			progress._xp[StringName(id)] = mini(int(xp[id]), xp_for_level(MAX_LEVEL))
	var chosen := StringName(data.weapon)
	if chosen in progress._unlocked:
		progress.weapon = WeaponRoster.WEAPONS[chosen]
	return progress
