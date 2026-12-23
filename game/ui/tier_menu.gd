class_name TierMenu
extends Control
## Auswahl am Portal im Hub: laufenden Dungeon fortsetzen oder ein freies Tier beginnen.
## Solange sie offen ist, steht das Spiel still.

signal chosen(tier: int)
signal resumed(run: DungeonRun)

const TIER_BUTTON_SIZE := Vector2(40, 40)
const LOCKED := Color(0.5, 0.5, 0.56, 0.55)

var _run: DungeonRun


func _ready() -> void:
	for tier in range(1, Dungeon.CONFIG.tiers.size() + 1):
		var button := Button.new()
		button.text = str(tier)
		button.custom_minimum_size = TIER_BUTTON_SIZE
		# Gesperrte sehen aus wie die anderen, nur grau.
		button.add_theme_stylebox_override("disabled", get_theme_stylebox("normal", "Button"))
		button.pressed.connect(func() -> void:
			close()
			chosen.emit(tier))
		%Grid.add_child(button)
	%Resume.pressed.connect(func() -> void:
		close()
		resumed.emit(_run))
	%Back.pressed.connect(close)


func _process(_delta: float) -> void:
	# Im Browser beendet das Drehen des Handys jede Pause, siehe StartGate.
	if visible and not get_tree().paused:
		get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()


func open() -> void:
	_run = SaveGame.load_run()
	%Running.visible = _run != null
	if _run:
		%Resume.text = "Weiter in Tier %d" % _run.layout.tier
		%Hint.text = "Waffe: %s. Ein neuer Dungeon beendet diesen." % _run.weapon.title
	for tier in range(1, %Grid.get_child_count() + 1):
		var button := tier_button(tier)
		button.disabled = not SaveGame.progress.is_tier_open(tier)
		button.focus_mode = FOCUS_NONE if button.disabled else FOCUS_ALL
		button.modulate = LOCKED if button.disabled else Color.WHITE
	show()
	get_tree().paused = true
	(%Resume if _run else tier_button(SaveGame.progress.highest_open_tier())).grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


func tier_button(tier: int) -> Button:
	return %Grid.get_child(tier - 1)
