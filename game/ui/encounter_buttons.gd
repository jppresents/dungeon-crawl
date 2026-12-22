extends HBoxContainer
## Wählt im Testraum, gegen wen gekämpft wird. Antippen startet den Kampf neu.
## "Miniboss", "Boss" und "Gegner" klappen je eine Liste auf. Beim Boss wählt man erst
## den Körper, der Kopf startet dann den Kampf.

signal chosen(encounter: CombatRoom.Encounter)

const BUTTON_SIZE := Vector2(58, 28)
const LIST_BUTTON_SIZE := Vector2(80, 28)
const LIST_COLUMNS := 4
const LIST_GAP := 5
const IDLE_ALPHA := 0.55
const LABELS: Dictionary[CombatRoom.Encounter, String] = {
	CombatRoom.Encounter.WAVES: "Wellen",
	CombatRoom.Encounter.MINIBOSS: "Miniboss",
	CombatRoom.Encounter.BOSS: "Boss",
	CombatRoom.Encounter.SINGLE: "Gegner",
}

## Überleben den Neustart des Raums wie die Auswahl selbst.
static var _body := &"colossus"
static var _both := false

var _lists: Dictionary[CombatRoom.Encounter, Container] = {}


func _ready() -> void:
	theme = preload("res://ui/theme.tres")
	for encounter in LABELS:
		var action := _toggle.bind(encounter)
		if encounter == CombatRoom.Encounter.WAVES:
			action = func() -> void: chosen.emit(encounter)
		add_child(_button(LABELS[encounter], BUTTON_SIZE, encounter == CombatRoom.encounter, IDLE_ALPHA, action))
	_build_enemies()
	_build_minibosses()
	_build_bosses()


func open_list() -> void:
	_toggle(CombatRoom.Encounter.SINGLE)


func _toggle(encounter: CombatRoom.Encounter) -> void:
	for other in _lists:
		_lists[other].visible = other == encounter and not _lists[other].visible


func _build_enemies() -> void:
	var grid := _add_grid(_add_list(CombatRoom.Encounter.SINGLE))
	for enemy in EnemyRoster.TITLES:
		var is_current := CombatRoom.encounter == CombatRoom.Encounter.SINGLE \
			and CombatRoom.single == enemy
		grid.add_child(_button(EnemyRoster.TITLES[enemy], LIST_BUTTON_SIZE, is_current, 1.0,
			func() -> void:
				CombatRoom.single = enemy
				chosen.emit(CombatRoom.Encounter.SINGLE)))


func _build_minibosses() -> void:
	var grid := _add_grid(_add_list(CombatRoom.Encounter.MINIBOSS))
	for body in BossRoster.bodies():
		var boss := BossRoster.mini(body)
		grid.add_child(_button(BossRoster.PARTS[body].title, LIST_BUTTON_SIZE, CombatRoom.boss == boss, 1.0,
			_fight.bind(CombatRoom.Encounter.MINIBOSS, boss)))


func _build_bosses() -> void:
	var list := _add_list(CombatRoom.Encounter.BOSS)
	_fill_bosses(list)


func _fill_bosses(list: Container) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var bodies := _add_grid(list, "Körper")
	for body in BossRoster.bodies():
		bodies.add_child(_button(BossRoster.PARTS[body].title, LIST_BUTTON_SIZE, body == _body, 1.0,
			func() -> void:
				_body = body
				_fill_bosses(list)))
	var heads := _add_grid(list, "Kopf (startet den Kampf)")
	for head in BossRoster.PARTS:
		var part := BossRoster.PARTS[head]
		var boss := BossRoster.final(_body, head, _both and part.body_skill != null)
		var button := _button(part.head_skill.title, LIST_BUTTON_SIZE, CombatRoom.boss == boss, 1.0,
			_fight.bind(CombatRoom.Encounter.BOSS, boss))
		button.disabled = head not in BossRoster.heads_for(_body)
		heads.add_child(button)
	heads.add_child(_button("4 Skills: %s" % ("an" if _both else "aus"), LIST_BUTTON_SIZE, _both, 1.0,
		func() -> void:
			_both = not _both
			_fill_bosses(list)))


func _fight(encounter: CombatRoom.Encounter, boss: StringName) -> void:
	CombatRoom.boss = boss
	chosen.emit(encounter)


func _add_list(encounter: CombatRoom.Encounter) -> Container:
	var list := VBoxContainer.new()
	list.name = LABELS[encounter]
	list.theme = theme
	list.visible = false
	list.add_theme_constant_override("separation", LIST_GAP)
	list.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	list.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	list.offset_left = offset_right
	list.offset_right = offset_right
	list.offset_top = offset_top + BUTTON_SIZE.y + LIST_GAP
	_lists[encounter] = list
	add_sibling.call_deferred(list)
	return list


func _add_grid(list: Container, title := "") -> GridContainer:
	if title:
		var label := Label.new()
		label.text = title
		label.add_theme_font_override("font", Fonts.SMALL)
		list.add_child(label)
	var grid := GridContainer.new()
	grid.columns = LIST_COLUMNS
	grid.add_theme_constant_override("h_separation", LIST_GAP)
	grid.add_theme_constant_override("v_separation", LIST_GAP)
	list.add_child(grid)
	return grid


func _button(label: String, wanted_size: Vector2, is_current: bool, idle_alpha: float,
		action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = wanted_size
	button.add_theme_font_override("font", Fonts.SMALL)
	# Sonst löst die Leertaste nach dem Antippen den Knopf statt den Angriff aus.
	button.focus_mode = Control.FOCUS_NONE
	if is_current:
		button.add_theme_color_override("font_color", Glow.GOLD)
	else:
		button.modulate.a = idle_alpha
	button.pressed.connect(action)
	return button
