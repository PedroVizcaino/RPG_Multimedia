class_name ControlsScreen
extends Control

## Pantalla de controles que aparece al empezar una partida nueva, antes de
## cargar el mundo. Al continuar una partida guardada no se muestra.

const CONTROLS_SCENE_PATH: String = "res://scenes/controls_screen.tscn"
const CONTROLS: Array[Dictionary] = [
	{
		"keys": ["W", "A", "S", "D"],
		"title": "Moverse y navegar",
		"text": "Camina por el mundo y elige opciones en los menús y ataques en combate.",
	},
	{
		"keys": ["Enter", "Espacio"],
		"title": "Interactuar y confirmar",
		"text": "Habla, abre cofres, entra y sal de casas, viaja por portales y confirma acciones.",
	},
	{
		"keys": ["Esc"],
		"title": "Menú de pausa / cancelar",
		"text": "Abre o cierra el menú (Mapa, Misión, Equipo, Inventario, Guardar) o cancela.",
	},
]
const ELEMENT_CHAIN: Array[int] = [
	ElementTypes.Type.FUEGO,
	ElementTypes.Type.PLANTA,
	ElementTypes.Type.AGUA,
	ElementTypes.Type.FUEGO,
]

@onready var _cards_container: VBoxContainer = %CardsContainer
@onready var _advantage_row: HBoxContainer = %AdvantageRow
@onready var _electric_row: HBoxContainer = %ElectricRow
@onready var _start_button: Button = %StartButton

var _starting: bool = false


func _ready() -> void:
	get_tree().paused = false
	SceneManager.notify_scene_ready(CONTROLS_SCENE_PATH)
	_build_control_cards()
	_build_advantage_rows()
	_start_button.pressed.connect(_on_start_pressed)
	_start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_on_start_pressed()


func _build_control_cards() -> void:
	for entry: Dictionary in CONTROLS:
		var card: PanelContainer = PanelContainer.new()
		card.theme_type_variation = &"InnerPanel"
		_cards_container.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		card.add_child(row)

		var keys_box: HBoxContainer = HBoxContainer.new()
		keys_box.custom_minimum_size = Vector2(250.0, 0.0)
		keys_box.add_theme_constant_override("separation", 6)
		keys_box.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(keys_box)
		var keys: Array = entry["keys"]
		for index: int in keys.size():
			if index > 0 and keys.size() == 2:
				var slash: Label = Label.new()
				slash.text = "/"
				slash.theme_type_variation = &"SubtleLabel"
				keys_box.add_child(slash)
			keys_box.add_child(_make_keycap(String(keys[index])))

		var text_box: VBoxContainer = VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		row.add_child(text_box)

		var title: Label = Label.new()
		title.text = String(entry["title"])
		title.add_theme_color_override("font_color", UIStyle.GOLD_LIGHT)
		title.add_theme_font_size_override("font_size", 19)
		text_box.add_child(title)

		var description: Label = Label.new()
		description.text = String(entry["text"])
		description.theme_type_variation = &"SubtleLabel"
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_box.add_child(description)


func _make_keycap(key_text: String) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.theme_type_variation = &"KeyCap"
	cap.custom_minimum_size = Vector2(44.0, 44.0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label: Label = Label.new()
	label.text = key_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color.WHITE)
	cap.add_child(label)
	return cap


func _build_advantage_rows() -> void:
	for index: int in ELEMENT_CHAIN.size():
		if index > 0:
			_advantage_row.add_child(_make_arrow())
		_advantage_row.add_child(UIStyle.make_element_badge(ELEMENT_CHAIN[index], 14))
	_electric_row.add_child(UIStyle.make_element_badge(ElementTypes.Type.ELECTRICO, 14))
	_electric_row.add_child(_make_arrow())
	_electric_row.add_child(UIStyle.make_element_badge(ElementTypes.Type.AGUA, 14))


func _make_arrow() -> Label:
	var arrow: Label = Label.new()
	arrow.text = ">"
	arrow.add_theme_color_override("font_color", UIStyle.GOLD)
	arrow.add_theme_font_size_override("font_size", 20)
	return arrow


func _on_start_pressed() -> void:
	if _starting:
		return
	var state: GameStateData = get_node_or_null("/root/GameState") as GameStateData
	if state == null:
		return
	_starting = true
	_start_button.disabled = true
	state.start_new_game()
