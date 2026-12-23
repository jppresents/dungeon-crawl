class_name EncounterMenu
extends HBoxContainer
## Menü des Test Modus: wählt, gegen wen gekämpft wird. Solange es offen ist, steht das
## Spiel still. Beim Kampf bleibt nur der Pfeil oben rechts, der es wieder öffnet.
## "Miniboss", "Boss" und "Gegner" zeigen je eine Liste. Beim Boss wählt man erst
## den Körper, der Kopf startet dann den Kampf. Über jeder Liste stehen die Stufen für
## Leben und Schaden, sie gelten ab dem nächsten Kampf.

signal chosen(encounter: CombatRoom.Encounter)

const BUTTON_SIZE := Vector2(58, 28)
const ARROW_SIZE := Vector2(34, 28)
const TO_MENU := preload("res://assets/arrow_left.png")
const TO_FIGHT := preload("res://assets/arrow_right.png")
const LIST_BUTTON_SIZE := Vector2(80, 28)
const LIST_COLUMNS := 4
const TIER_BUTTON_SIZE := Vector2(26, 28)
const TIER_LABEL_WIDTH := 41.0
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

var is_open := false

var _lists: Dictionary[CombatRoom.Encounter, Container] = {}
var _tier_rows: Array[Container] = []
var _choices: Array[Button] = []
var _arrow: Button

@onready var _shade: ColorRect = $"../Shade"


func _ready() -> void:
	theme = preload("res://ui/theme.tres")
	process_mode = PROCESS_MODE_ALWAYS
	for encounter in LABELS:
		var action := _show_list.bind(encounter)
		if encounter == CombatRoom.Encounter.WAVES:
			action = func() -> void: chosen.emit(encounter)
		_choices.append(_button(LABELS[encounter], BUTTON_SIZE, encounter == CombatRoom.encounter, 1.0, action))
		add_child(_choices.back())
	_arrow = _button("", ARROW_SIZE, false, IDLE_ALPHA, func() -> void:
		UiSounds.fold(not is_open)
		if is_open:
			close()
		else:
			open(true))
	_arrow.set_meta(UiSounds.SILENT, true)
	_arrow.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_arrow)
	_build_enemies()
	_build_minibosses()
	_build_bosses()


func _process(_delta: float) -> void:
	# Im Browser beendet das Drehen des Handys jede Pause, siehe StartGate.
	if is_open and not get_tree().paused:
		get_tree().paused = true


## Hält das Spiel an. Mit [param can_resume] führt der Pfeil zurück in den Kampf.
func open(can_resume: bool) -> void:
	_set_open(true)
	_arrow.visible = can_resume
	var has_list := CombatRoom.encounter in _lists
	_show_list(CombatRoom.encounter if has_list else CombatRoom.Encounter.SINGLE)


func close() -> void:
	_set_open(false)
	_arrow.visible = true
	for encounter in _lists:
		_lists[encounter].visible = false


func _set_open(wanted: bool) -> void:
	is_open = wanted
	get_tree().paused = wanted
	_shade.visible = wanted
	for choice in _choices:
		choice.visible = wanted
	_arrow.icon = TO_FIGHT if wanted else TO_MENU
	_arrow.modulate.a = 1.0 if wanted else IDLE_ALPHA


func _show_list(encounter: CombatRoom.Encounter) -> void:
	for other in _lists:
		_lists[other].visible = other == encounter


func _build_enemies() -> void:
	var list := _add_list(CombatRoom.Encounter.SINGLE)
	_add_tiers(list)
	var grid := _add_grid(list)
	for enemy in EnemyRoster.TITLES:
		var is_current := CombatRoom.encounter == CombatRoom.Encounter.SINGLE \
			and CombatRoom.single == enemy
		grid.add_child(_button(EnemyRoster.TITLES[enemy], LIST_BUTTON_SIZE, is_current, 1.0,
			func() -> void:
				CombatRoom.single = enemy
				chosen.emit(CombatRoom.Encounter.SINGLE)))


func _build_minibosses() -> void:
	var list := _add_list(CombatRoom.Encounter.MINIBOSS)
	_add_tiers(list)
	var grid := _add_grid(list)
	for body in BossRoster.bodies():
		var boss := BossRoster.mini(body)
		grid.add_child(_button(BossRoster.PARTS[body].title, LIST_BUTTON_SIZE, CombatRoom.boss == boss, 1.0,
			_fight.bind(CombatRoom.Encounter.MINIBOSS, boss)))


func _build_bosses() -> void:
	var list := _add_list(CombatRoom.Encounter.BOSS)
	_add_tiers(list)
	var parts := VBoxContainer.new()
	parts.add_theme_constant_override("separation", LIST_GAP)
	list.add_child(parts)
	_fill_bosses(parts)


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
	list.process_mode = PROCESS_MODE_ALWAYS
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


## Eine Zeile mit den Stufen für Leben und Schaden, gleich in allen Listen.
func _add_tiers(list: Container) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", LIST_GAP)
	list.add_child(row)
	_tier_rows.append(row)
	_fill_tiers(row)


func _fill_tiers(row: Container) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	_add_tier_buttons(row, "Leben", CombatRoom.health_tier,
		func(tier: int) -> void: CombatRoom.health_tier = tier)
	_add_tier_buttons(row, "Schaden", CombatRoom.damage_tier,
		func(tier: int) -> void: CombatRoom.damage_tier = tier)


func _add_tier_buttons(row: Container, title: String, current: int, choose: Callable) -> void:
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = TIER_LABEL_WIDTH
	label.add_theme_font_override("font", Fonts.SMALL)
	row.add_child(label)
	for tier in Enemy.MAX_TIER + 1:
		row.add_child(_button(str(tier), TIER_BUTTON_SIZE, tier == current, 1.0,
			func() -> void:
				choose.call(tier)
				_tier_rows.map(_fill_tiers)))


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
