class_name SceneManagerData
extends Node

signal transition_started(from_scene: String, to_scene: String)
signal scene_changed(scene_path: String)
signal transition_finished(scene_path: String)

const WORLD_SCENE: String = "res://scenes/world.tscn"
const NORTH_ZONE_SCENE: String = "res://scenes/north_zone.tscn"
const EAST_ZONE_SCENE: String = "res://scenes/east_zone.tscn"
const WEST_ZONE_SCENE: String = "res://scenes/west_zone.tscn"
const NORTHEAST_ZONE_SCENE: String = "res://scenes/northeast_zone.tscn"
const TITLE_SCENE: String = "res://scenes/title_screen.tscn"
const GAME_OVER_SCENE: String = "res://scenes/game_over.tscn"
const EXTERIOR_SCENES: Array[String] = [
	WORLD_SCENE,
	NORTH_ZONE_SCENE,
	EAST_ZONE_SCENE,
	WEST_ZONE_SCENE,
	NORTHEAST_ZONE_SCENE,
]

const DEFAULT_WORLD_SPAWN: Vector2 = Vector2(260.0, 900.0)
const NORTH_ZONE_SPAWN: Vector2 = Vector2(900.0, 1200.0)
const EAST_ZONE_SPAWN: Vector2 = Vector2(200.0, 700.0)
const WEST_ZONE_SPAWN: Vector2 = Vector2(1620.0, 700.0)
const NORTHEAST_ZONE_SPAWN: Vector2 = Vector2(200.0, 700.0)
const DOOR_GUARD_MSEC: int = 300
const SCENE_FADE_DURATION: float = 0.15

var return_position: Vector2 = DEFAULT_WORLD_SPAWN
var has_return_position: bool = false
var current_scene_path: String = WORLD_SCENE
var last_exterior_scene: String = WORLD_SCENE
var pending_spawn: Vector2 = Vector2.ZERO
var has_pending_spawn: bool = false
var is_transitioning: bool = false

var _door_guard_until: int = 0
var _fade_rect: ColorRect
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return

	var fade_layer: CanvasLayer = CanvasLayer.new()
	fade_layer.name = "SceneFadeLayer"
	fade_layer.layer = 100
	fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeOverlay"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color.BLACK
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_layer.add_child(_fade_rect)


func enter_house(target_scene: String, return_position_value: Vector2, exterior_scene: String = "") -> bool:
	if is_transitioning or target_scene.is_empty():
		return false
	if not exterior_scene.is_empty() and is_exterior_scene(exterior_scene):
		last_exterior_scene = exterior_scene
	# La posición de aparición dentro de la casa la decide la propia escena interior.
	return start_transition(target_scene, Vector2.ZERO, false, return_position_value, true)


func exit_interior(target_scene: String = "") -> bool:
	var destination: String = target_scene if not target_scene.is_empty() else last_exterior_scene
	if destination.is_empty():
		destination = WORLD_SCENE
	var spawn_position: Vector2 = return_position if has_return_position else get_exterior_default_spawn(destination)
	return start_transition(destination, spawn_position, true, return_position, has_return_position)


func travel_to_exterior(target_scene: String, spawn_position: Vector2) -> bool:
	if target_scene.is_empty() or not is_exterior_scene(target_scene):
		push_error("SceneManager: '%s' no es un exterior registrado." % target_scene)
		return false
	last_exterior_scene = target_scene
	has_return_position = false
	return start_transition(target_scene, spawn_position, true)


func restore_saved_scene(
	target_scene: String,
	spawn_position: Vector2,
	saved_return_position: Vector2,
	has_saved_return: bool
) -> bool:
	if has_saved_return:
		return start_transition(target_scene, spawn_position, true, saved_return_position, true, true)
	return start_transition(target_scene, spawn_position, true, Vector2.ZERO, false, true)


func start_transition(
	target_scene: String,
	spawn_position: Vector2,
	spawn_valid: bool,
	new_return_position: Vector2 = Vector2.ZERO,
	has_new_return: bool = false,
	force: bool = false
) -> bool:
	if is_transitioning and not force:
		return false
	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_error("SceneManager: no existe la escena destino '%s'." % target_scene)
		return false

	if has_new_return:
		return_position = new_return_position
		has_return_position = true

	pending_spawn = spawn_position
	has_pending_spawn = spawn_valid
	is_transitioning = true
	_door_guard_until = Time.get_ticks_msec() + DOOR_GUARD_MSEC
	transition_started.emit(current_scene_path, target_scene)
	if _fade_rect == null:
		get_tree().call_deferred("change_scene_to_file", target_scene)
	else:
		call_deferred("_fade_and_change_scene", target_scene)
	return true


func _fade_and_change_scene(target_scene: String) -> void:
	if not is_instance_valid(_fade_rect):
		get_tree().call_deferred("change_scene_to_file", target_scene)
		return
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "modulate:a", 1.0, SCENE_FADE_DURATION)
	await _fade_tween.finished
	get_tree().call_deferred("change_scene_to_file", target_scene)


func consume_pending_spawn(fallback: Vector2) -> Vector2:
	if not has_pending_spawn:
		return fallback
	has_pending_spawn = false
	return pending_spawn


func notify_scene_ready(scene_path: String) -> void:
	current_scene_path = scene_path
	if is_exterior_scene(scene_path):
		last_exterior_scene = scene_path
	is_transitioning = false
	has_pending_spawn = false
	_door_guard_until = Time.get_ticks_msec() + DOOR_GUARD_MSEC
	if is_instance_valid(_fade_rect):
		if _fade_tween != null and _fade_tween.is_running():
			_fade_tween.kill()
		_fade_tween = create_tween()
		_fade_tween.tween_property(_fade_rect, "modulate:a", 0.0, SCENE_FADE_DURATION)
	scene_changed.emit(scene_path)
	transition_finished.emit(scene_path)


func can_use_doors() -> bool:
	return not is_transitioning and Time.get_ticks_msec() >= _door_guard_until


func set_return_position(position_value: Vector2, valid: bool = true) -> void:
	return_position = position_value
	has_return_position = valid


func get_return_position() -> Vector2:
	return return_position if has_return_position else DEFAULT_WORLD_SPAWN


func get_last_exterior_scene() -> String:
	return last_exterior_scene


func set_last_exterior_scene(scene_path: String) -> void:
	if is_exterior_scene(scene_path):
		last_exterior_scene = scene_path


func is_exterior_scene(scene_path: String) -> bool:
	return EXTERIOR_SCENES.has(scene_path)


func get_exterior_default_spawn(scene_path: String) -> Vector2:
	match scene_path:
		NORTH_ZONE_SCENE:
			return NORTH_ZONE_SPAWN
		EAST_ZONE_SCENE:
			return EAST_ZONE_SPAWN
		WEST_ZONE_SCENE:
			return WEST_ZONE_SPAWN
		NORTHEAST_ZONE_SCENE:
			return NORTHEAST_ZONE_SPAWN
		_:
			return DEFAULT_WORLD_SPAWN


func reset_for_new_game() -> void:
	return_position = DEFAULT_WORLD_SPAWN
	has_return_position = false
	current_scene_path = WORLD_SCENE
	last_exterior_scene = WORLD_SCENE
	pending_spawn = Vector2.ZERO
	has_pending_spawn = false
	is_transitioning = false
	_door_guard_until = Time.get_ticks_msec() + DOOR_GUARD_MSEC


func go_to_title() -> bool:
	get_tree().paused = false
	return start_transition(TITLE_SCENE, Vector2.ZERO, false)


func go_to_game_over() -> bool:
	return start_transition(GAME_OVER_SCENE, Vector2.ZERO, false)
