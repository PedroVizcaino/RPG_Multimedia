class_name DoorTrigger
extends Area2D

signal interaction_requested(target_scene: String, spawn_offset: Vector2, is_exit: bool)

@export var target_scene: String = ""
@export var spawn_offset: Vector2 = Vector2.ZERO
@export var is_exit: bool = false
@export var is_map_portal: bool = false
@export var portal_spawn: Vector2 = Vector2.ZERO
@export var prompt_text: String = "Entrar"

@onready var prompt_label: Label = $PromptLabel

var _player_in_range: bool = false
var _interaction_locked: bool = false


func _ready() -> void:
	add_to_group("door_triggers")
	prompt_label.text = "[Enter] %s" % prompt_text
	prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func set_interaction_locked(locked: bool) -> void:
	_interaction_locked = locked
	prompt_label.visible = _player_in_range and not _interaction_locked


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _interaction_locked:
		return
	if not event.is_action_pressed(&"ui_accept") or event.is_echo():
		return
	if not SceneManager.can_use_doors():
		return

	get_viewport().set_input_as_handled()
	interaction_requested.emit(target_scene, spawn_offset, is_exit)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		prompt_label.visible = not _interaction_locked


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		prompt_label.visible = false
