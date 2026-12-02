class_name GameOverScreen
extends Control

const GAME_OVER_SCENE_PATH: String = "res://scenes/game_over.tscn"

@onready var _load_button: Button = %LoadButton
@onready var _title_button: Button = %TitleButton
@onready var _message_label: Label = %MessageLabel

var _state: GameStateData


func _ready() -> void:
	get_tree().paused = false
	_state = get_node_or_null("/root/GameState") as GameStateData
	SceneManager.notify_scene_ready(GAME_OVER_SCENE_PATH)

	_load_button.pressed.connect(_on_load_pressed)
	_title_button.pressed.connect(_on_title_pressed)

	_refresh()
	_load_button.grab_focus()


func _refresh() -> void:
	var has_valid_save: bool = SaveSystem.has_valid_save()
	_load_button.text = "Cargar último guardado" if has_valid_save else "Empezar de nuevo"

	if has_valid_save:
		_message_label.text = "Tu aventura termina aquí... pero el último guardado aún puede salvarte."
	else:
		_message_label.text = "Tu aventura termina aquí... y no hay ninguna partida guardada. Empezarás de nuevo."


func _on_load_pressed() -> void:
	if _state == null:
		return
	_state.reload_last_save()


func _on_title_pressed() -> void:
	if _state == null:
		return
	_state.go_to_title()
