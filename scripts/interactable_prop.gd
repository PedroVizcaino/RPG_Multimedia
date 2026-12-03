class_name InteractableProp
extends StaticBody2D

signal interaction_requested(prop: InteractableProp)

enum Mode {
	BED,
	CHEST,
}

const CHEST_BODY_COLOR: Color = Color(0.52, 0.34, 0.16, 1.0)
const CHEST_LID_COLOR: Color = Color(0.74, 0.55, 0.22, 1.0)
const CHEST_OPEN_BODY_COLOR: Color = Color(0.32, 0.24, 0.14, 1.0)
const CHEST_OPEN_LID_COLOR: Color = Color(0.42, 0.33, 0.18, 1.0)
const BED_BODY_COLOR: Color = Color(0.62, 0.48, 0.52, 1.0)
const BED_PILLOW_COLOR: Color = Color(0.86, 0.82, 0.74, 1.0)

@export var prop_mode: Mode = Mode.BED
@export var chest_id: String = ""
@export var chest_item: ItemData
@export var display_name: String = ""

@onready var _visual: ColorRect = $Visual
@onready var _accent: ColorRect = $Accent
@onready var _chest_sprite: Sprite2D = $ChestSprite
@onready var _bed_sprite: Sprite2D = $BedSprite
@onready var _name_label: Label = $NameLabel
@onready var _prompt_label: Label = $PromptLabel
@onready var _interaction_zone: Area2D = $InteractionZone

var _player_in_range: bool = false
var _interaction_locked: bool = false
var _state: GameStateData


func _ready() -> void:
	_state = get_node_or_null("/root/GameState") as GameStateData
	z_index = 0
	z_as_relative = false

	if display_name.is_empty():
		display_name = "Cama" if prop_mode == Mode.BED else "Cofre"

	_name_label.text = display_name
	_name_label.z_index = 1
	_prompt_label.z_index = 1
	_prompt_label.visible = false
	_interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
	_interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)
	_refresh_visual_state()


func set_interaction_locked(locked: bool) -> void:
	_interaction_locked = locked
	_update_prompt_visibility()


func interact(dialog_ui: DialogUI) -> void:
	if dialog_ui == null:
		return

	if prop_mode == Mode.BED:
		_interact_bed(dialog_ui)
	else:
		_interact_chest(dialog_ui)


func is_opened() -> bool:
	return prop_mode == Mode.CHEST and _state != null and _state.is_chest_opened(chest_id)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _interaction_locked:
		return
	if not event.is_action_pressed(&"ui_accept") or event.is_echo():
		return
	if SceneManager.is_transitioning:
		return

	get_viewport().set_input_as_handled()
	interaction_requested.emit(self)


func _interact_bed(dialog_ui: DialogUI) -> void:
	if _state != null and _state.player_data != null and _state.player_data.get_current_hp() >= _state.player_data.max_hp:
		dialog_ui.start_dialog(display_name, "Ya tienes toda tu energía. La cama puede esperar.", [])
		return

	var options: Array[DialogOption] = []

	var rest_option: DialogOption = DialogOption.new()
	rest_option.option_text = "Sí, descansar"
	rest_option.npc_response = "Descansas un rato y recuperas toda tu energía."
	options.append(rest_option)

	var cancel_option: DialogOption = DialogOption.new()
	cancel_option.option_text = "No, gracias"
	cancel_option.npc_response = "La cama seguirá aquí cuando la necesites."
	options.append(cancel_option)

	if dialog_ui.option_selected.is_connected(_on_bed_option_selected):
		dialog_ui.option_selected.disconnect(_on_bed_option_selected)
	dialog_ui.option_selected.connect(_on_bed_option_selected, CONNECT_ONE_SHOT)
	dialog_ui.start_dialog(display_name, "La cama parece cómoda. ¿Quieres descansar hasta recuperarte?", options)


func _on_bed_option_selected(option_index: int) -> void:
	if option_index != 0 or _state == null:
		return
	_state.heal_party_full()


func _interact_chest(dialog_ui: DialogUI) -> void:
	if is_opened():
		dialog_ui.start_dialog(display_name, "Este cofre ya está vacío.", [])
		return

	if chest_id.is_empty() or chest_item == null:
		push_warning("InteractableProp: el cofre '%s' no tiene chest_id o chest_item." % name)
		dialog_ui.start_dialog(display_name, "El cofre está atascado.", [])
		return

	if _state == null or not _state.give_item(chest_item):
		dialog_ui.start_dialog(display_name, "El cofre está atascado.", [])
		return

	_state.mark_chest_opened(chest_id)
	_refresh_visual_state()
	dialog_ui.start_dialog(display_name, "¡Has encontrado %s!" % chest_item.item_name, [])


func _refresh_visual_state() -> void:
	if prop_mode == Mode.CHEST:
		var opened: bool = is_opened()
		_visual.visible = false
		_accent.visible = false
		_chest_sprite.visible = true
		_bed_sprite.visible = false
		_chest_sprite.modulate = Color(0.68, 0.68, 0.68, 1.0) if opened else Color.WHITE
		_visual.color = CHEST_OPEN_BODY_COLOR if opened else CHEST_BODY_COLOR
		_accent.color = CHEST_OPEN_LID_COLOR if opened else CHEST_LID_COLOR
		_accent.offset_left = -32.0
		_accent.offset_top = -22.0
		_accent.offset_right = 32.0
		_accent.offset_bottom = -8.0
		_prompt_label.text = "[Enter] Vacío" if opened else "[Enter] Abrir"
	else:
		_visual.visible = false
		_accent.visible = false
		_chest_sprite.visible = false
		_bed_sprite.visible = true
		# Cama del atlas a tamaño nativo: se compensa la escala del nodo para
		# que los píxeles no se deformen ni se difuminen.
		_bed_sprite.rotation = 0.0
		_bed_sprite.scale = Vector2(1.0 / absf(scale.x), 1.0 / absf(scale.y))
		_visual.color = BED_BODY_COLOR
		_accent.color = BED_PILLOW_COLOR
		_accent.offset_left = -28.0
		_accent.offset_top = -18.0
		_accent.offset_right = -6.0
		_accent.offset_bottom = 12.0
		_prompt_label.text = "[Enter] Descansar"

	_update_prompt_visibility()


func _update_prompt_visibility() -> void:
	_prompt_label.visible = _player_in_range and not _interaction_locked


func _on_interaction_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		_update_prompt_visibility()


func _on_interaction_zone_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		_update_prompt_visibility()
