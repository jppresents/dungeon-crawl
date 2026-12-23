class_name WeaponRoster
## Alle Waffen in der Reihenfolge, in der man sie freischaltet. Die erste hat man
## von Anfang an. Umsortieren ist jederzeit möglich, auch mit alten Spielständen.
## Die Namen stehen in den Spielständen und dürfen sich deshalb nicht ändern.

const WEAPONS: Dictionary[StringName, WeaponData] = {
	&"sword": preload("res://actors/player/weapons/sword.tres"),
	&"daggers": preload("res://actors/player/weapons/daggers.tres"),
	&"spear": preload("res://actors/player/weapons/spear.tres"),
	&"hammer": preload("res://actors/player/weapons/hammer.tres"),
	&"scythe": preload("res://actors/player/weapons/scythe.tres"),
	&"bow": preload("res://actors/player/weapons/bow.tres"),
	&"crossbow": preload("res://actors/player/weapons/crossbow.tres"),
}


static func first() -> WeaponData:
	return WEAPONS.values()[0]


## Kennt nur die Waffen aus der Liste selbst, keine Kopien davon.
static func id_of(weapon: WeaponData) -> StringName:
	for id in WEAPONS:
		if WEAPONS[id] == weapon:
			return id
	push_error("Waffe fehlt in WeaponRoster")
	return &""
