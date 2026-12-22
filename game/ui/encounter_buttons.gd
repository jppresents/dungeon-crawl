extends HBoxContainer
## Wählt im Testraum, gegen wen gekämpft wird. Antippen startet den Kampf neu.

signal chosen(encounter: CombatRoom.Encounter)

const LABELS: Dictionary[CombatRoom.Encounter, String] = {
	CombatRoom.Encounter.WAVES: "Wellen",
	CombatRoom.Encounter.MINIBOSS: "Miniboss",
	CombatRoom.Encounter.BOSS: "Boss",
}
const BUTTON_SIZE := Vector2(58, 28)
const IDLE_ALPHA := 0.55


func _ready() -> void:
	theme = preload("res://ui/theme.tres")
	for encounter in LABELS:
		var button := Button.new()
		button.text = LABELS[encounter]
		button.custom_minimum_size = BUTTON_SIZE
		button.add_theme_font_size_override("font_size", 10)
		# Sonst löst die Leertaste nach dem Antippen den Knopf statt den Angriff aus.
		button.focus_mode = Control.FOCUS_NONE
		if encounter == CombatRoom.encounter:
			button.add_theme_color_override("font_color", Glow.GOLD)
		else:
			button.modulate.a = IDLE_ALPHA
		button.pressed.connect(func() -> void: chosen.emit(encounter))
		add_child(button)
