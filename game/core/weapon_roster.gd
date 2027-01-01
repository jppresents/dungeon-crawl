class_name WeaponRoster
## Alle Waffen in der Reihenfolge, in der man sie freischaltet. Die erste hat man
## von Anfang an. Umsortieren ist jederzeit möglich, auch mit alten Spielständen.
## Die Namen stehen in den Spielständen und dürfen sich deshalb nicht ändern.

const ORDER: Array[StringName] = [
	&"sword",
	&"daggers",
	&"spear",
	&"hammer",
	&"scythe",
	&"bow",
	&"crossbow",
]
const FOLDER := "res://actors/player/weapons/"

## Erst beim ersten Zugriff geladen. Mit preload hinge die Liste an den Skripten der
## Spezialfähigkeiten und damit im Kreis wieder an sich selbst.
static var weapons: Dictionary[StringName, WeaponData] = {}:
	get:
		if weapons.is_empty():
			for id in ORDER:
				weapons[id] = load(FOLDER + id + ".tres")
			weapons.make_read_only()
		return weapons


static func first() -> WeaponData:
	return weapons.values()[0]


## Kennt nur die Waffen aus der Liste selbst, keine Kopien davon.
static func id_of(weapon: WeaponData) -> StringName:
	for id in weapons:
		if weapons[id] == weapon:
			return id
	push_error("Waffe fehlt in WeaponRoster")
	return &""
