class_name BossRoster
## Alle Bosse unter ihrem Namen. Zwischenboss: boss/<Körper>. Endboss:
## boss/<Körper>/<Kopf>, mit /both am Ende bringt der Kopf beide Fähigkeiten mit.

const PREFIX := "boss/"
const BOTH := "both"
const PARTS: Dictionary[StringName, BossData] = {
	&"colossus": preload("res://actors/bosses/data/colossus.tres"),
	&"thunder": preload("res://actors/bosses/data/thunder.tres"),
	&"leaper": preload("res://actors/bosses/data/leaper.tres"),
	&"priest": preload("res://actors/bosses/data/priest.tres"),
	&"bombard": preload("res://actors/bosses/data/bombard.tres"),
	&"drill": preload("res://actors/bosses/data/drill.tres"),
	&"geode": preload("res://actors/bosses/data/geode.tres"),
}
## Verlangen dieselbe Reaktion und kommen deshalb nicht zusammen vor.
const TOO_SIMILAR: Array[Array] = [
	[&"charge", &"dash"], [&"jump", &"burrow"], [&"beam", &"shot"]]


static func has(name: StringName) -> bool:
	return name.begins_with(PREFIX)


static func mini(body: StringName) -> StringName:
	return StringName(PREFIX + body)


static func final(body: StringName, head: StringName, both := false) -> StringName:
	return StringName(PREFIX + "/".join([body, head] + ([BOTH] if both else [])))


static func bodies() -> Array[StringName]:
	return PARTS.keys().filter(func(id: StringName) -> bool: return PARTS[id].body_skill != null)


## Köpfe, die etwas Neues zu diesem Körper bringen. Mit [param both] nur solche, die
## wirklich zwei Fähigkeiten mitbringen.
static func heads_for(body: StringName, both := false) -> Array[StringName]:
	return PARTS.keys().filter(func(id: StringName) -> bool:
		return id != body and (PARTS[id].body_skill != null or not both) and [PARTS[id].head_skill.id, PARTS[body].head_skill.id] not in TOO_SIMILAR \
			and [PARTS[body].head_skill.id, PARTS[id].head_skill.id] not in TOO_SIMILAR)


static func head_of(name: StringName) -> StringName:
	var parts := name.split("/")
	return StringName(parts[2] if parts.size() > 2 else parts[1])


static func create(name: StringName) -> Boss:
	var body := PARTS[StringName(name.split("/")[1])]
	var head := PARTS[head_of(name)]
	return Boss.build(body, head, _skills(name), head != body)


## Für die Anzeige im Testraum.
static func describe(name: StringName) -> String:
	return "%s: %s" % [PARTS[StringName(name.split("/")[1])].title,
		", ".join(_skills(name).map(func(skill: BossSkill) -> String: return skill.title))]


## Erst die des Körpers, dann die neuen.
static func _skills(name: StringName) -> Array[BossSkill]:
	var body := PARTS[StringName(name.split("/")[1])]
	var head := PARTS[head_of(name)]
	var result: Array[BossSkill] = [body.body_skill, body.head_skill]
	if head != body:
		if name.ends_with("/" + BOTH) and head.body_skill:
			result.append(head.body_skill)
		result.append(head.head_skill)
	return result
