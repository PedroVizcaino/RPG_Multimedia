class_name TitleScreen
extends Control

enum ConfirmStep {
	NONE,
	WARNING,
	FINAL,
}

const TITLE_SCENE_PATH: String = "res://scenes/title_screen.tscn"
const CONTROLS_SCENE_PATH: String = "res://scenes/controls_screen.tscn"

@onready var _new_game_button: Button = %NewGameButton
@onready var _continue_button: Button = %ContinueButton
@onready var _quit_button: Button = %QuitButton
@onready var _status_label: Label = %StatusLabel
@onready var _confirm_layer: Control = %ConfirmLayer
@onready var _confirm_title: Label = %ConfirmTitle
@onready var _confirm_message: Label = %ConfirmMessage
@onready var _confirm_button: Button = %ConfirmButton
@onready var _cancel_button: Button = %CancelButton
@onready var _element_row: HBoxContainer = %ElementRow
@onready var _version_label: Label = %VersionLabel

var _state: GameStateData
var _step: ConfirmStep = ConfirmStep.NONE


func _ready() -> void:
	get_tree().paused = false
	_state = get_node_or_null("/root/GameState") as GameStateData
	SceneManager.notify_scene_ready(TITLE_SCENE_PATH)

	_new_game_button.pressed.connect(_on_new_game_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_cancel_button.pressed.connect(_close_confirmation)

	_confirm_layer.visible = false
	for element_type: int in [ElementTypes.Type.FUEGO, ElementTypes.Type.AGUA, ElementTypes.Type.PLANTA, ElementTypes.Type.ELECTRICO]:
		_element_row.add_child(UIStyle.make_element_badge(element_type, 13))
	_version_label.text = "Versión %s" % String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	_refresh_continue_button()
	_new_game_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _step == ConfirmStep.NONE:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_confirmation()


func _on_new_game_pressed() -> void:
	if SaveSystem.has_save():
		_show_confirmation(ConfirmStep.WARNING)
	else:
		_start_new_game()


func _on_continue_pressed() -> void:
	if _state == null:
		return
	if not _state.continue_game():
		_refresh_continue_button()
		_status_label.text = "No se pudo cargar la partida guardada."


func _on_quit_pressed() -> void:
	get_tree().quit()


func _start_new_game() -> void:
	if _state == null:
		_status_label.text = "No se pudo iniciar la partida: falta el estado global."
		return
	# Antes de cargar el mundo se muestra la pantalla de controles; ella inicia la partida.
	SceneManager.start_transition(CONTROLS_SCENE_PATH, Vector2.ZERO, false)


func _show_confirmation(step: ConfirmStep) -> void:
	_step = step
	_confirm_layer.visible = true

	if step == ConfirmStep.WARNING:
		_confirm_title.text = "Nueva partida"
		_confirm_message.text = "Ya existe una partida guardada. Si empiezas una nueva, se borrará de forma permanente. ¿Deseas borrar tu partida?"
		_confirm_button.text = "Sí, borrar partida"
		_cancel_button.text = "Cancelar"
	else:
		_confirm_title.text = "¿Estás seguro?"
		_confirm_message.text = "Esta acción eliminará tu progreso guardado y no se puede deshacer."
		_confirm_button.text = "Sí, estoy seguro"
		_cancel_button.text = "No, volver"

	_cancel_button.grab_focus()


func _on_confirm_pressed() -> void:
	if _step == ConfirmStep.WARNING:
		_show_confirmation(ConfirmStep.FINAL)
	elif _step == ConfirmStep.FINAL:
		_delete_save_and_start_new_game()


func _delete_save_and_start_new_game() -> void:
	if not SaveSystem.delete_save():
		_close_confirmation()
		_status_label.text = "No se pudo borrar la partida guardada. Inténtalo de nuevo."
		return

	_close_confirmation()
	_start_new_game()


func _close_confirmation() -> void:
	_step = ConfirmStep.NONE
	_confirm_layer.visible = false
	_refresh_continue_button()
	_new_game_button.grab_focus()


func _refresh_continue_button() -> void:
	var has_valid_save: bool = SaveSystem.has_valid_save()
	_continue_button.disabled = not has_valid_save

	if has_valid_save:
		_status_label.text = "Hay una partida guardada lista para continuar."
	elif SaveSystem.has_save():
		_status_label.text = "La partida guardada está dañada o es incompatible."
	else:
		_status_label.text = "No hay ninguna partida guardada."
