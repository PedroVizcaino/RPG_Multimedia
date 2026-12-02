class_name ExteriorScene
extends Node2D

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle_scene.tscn")
const EDGE_MARGIN: float = 24.0

@export var player_battler_data: BattlerData
@export var zone_name: String = "Exterior"
@export var scene_path: String = ""
@export var default_spawn: Vector2 = Vector2(260.0, 900.0)

@onready var ground: ColorRect = $Ground
@onready var player: Player = $Player
@onready var dialog_ui: DialogUI = $DialogUI
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var _game_state: GameStateData = get_node_or_null("/root/GameState") as GameStateData

var _scene_path: String = ""
var _map_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(2400.0, 1800.0))
var _current_enemy: EnemyOverworld = null
var _active_battle: BattleScene = null
var _npcs: Array[NPC] = []
var _enemies: Array[EnemyOverworld] = []
var _doors: Array[DoorTrigger] = []
var _props: Array[InteractableProp] = []


func _ready() -> void:
	_scene_path = scene_path if not scene_path.is_empty() else scene_file_path
	var map_rect_int: Rect2i = Rect2i(Vector2i(ground.position), Vector2i(ground.size))
	player.set_camera_limits(map_rect_int)
	_map_rect = Rect2(Vector2(map_rect_int.position), Vector2(map_rect_int.size))

	if _game_state != null:
		_game_state.setup(player_battler_data, zone_name, _map_rect)
		_game_state.set_scene_context(_scene_path, zone_name, _map_rect, false)

	var spawn_position: Vector2 = SceneManager.consume_pending_spawn(default_spawn)
	player.global_position = _clamp_to_map(spawn_position)

	if _game_state != null and not _game_state.session_started:
		_game_state.session_started = true
		if _try_restore_session():
			return

	_remove_defeated_enemies()
	_collect_entities()
	_setup_pause_menu()
	_connect_signals()
	SceneManager.notify_scene_ready(_scene_path)


func _try_restore_session() -> bool:
	if not SaveSystem.has_save() or _game_state == null:
		return false

	var data: Dictionary = SaveSystem.load_game()
	if data.is_empty():
		return false
	if not _game_state.apply_save_data(data):
		return false

	var saved_scene: String = _game_state.current_scene_path
	var saved_position: Vector2 = _game_state.saved_scene_position if _game_state.has_saved_scene_position else player.global_position
	var saved_return: Vector2 = _game_state.saved_return_position

	if saved_scene != _scene_path:
		if ResourceLoader.exists(saved_scene):
			if _game_state.has_saved_return_position:
				SceneManager.set_return_position(saved_return, true)
			SceneManager.restore_saved_scene(
				saved_scene,
				saved_position,
				saved_return,
				_game_state.has_saved_return_position
			)
			return true

		# La escena guardada ya no existe: se continúa en este exterior.
		_game_state.set_scene_context(_scene_path, zone_name, _map_rect, false)

	if _game_state.has_saved_return_position:
		SceneManager.set_return_position(saved_return, true)

	if _game_state.has_saved_scene_position:
		player.global_position = _clamp_to_map(saved_position)

	return false


func _remove_defeated_enemies() -> void:
	if _game_state == null:
		return
	_remove_defeated_enemies_recursive(self)


func _remove_defeated_enemies_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is EnemyOverworld:
			var enemy: EnemyOverworld = child as EnemyOverworld
			if _game_state.is_enemy_defeated(enemy.enemy_id):
				enemy.queue_free()
		else:
			_remove_defeated_enemies_recursive(child)


func _collect_entities() -> void:
	_collect_entities_recursive(self)


func _collect_entities_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is NPC:
			_npcs.append(child as NPC)
		elif child is EnemyOverworld:
			_enemies.append(child as EnemyOverworld)
		elif child is DoorTrigger:
			_doors.append(child as DoorTrigger)
		elif child is InteractableProp:
			_props.append(child as InteractableProp)
		else:
			_collect_entities_recursive(child)


func _setup_pause_menu() -> void:
	pause_menu.setup(player, Callable(self, "_can_open_pause_menu"))
	pause_menu.opened.connect(_on_pause_opened)
	pause_menu.closed.connect(_on_pause_closed)


func _connect_signals() -> void:
	for npc: NPC in _npcs:
		npc.interaction_requested.connect(_on_npc_interaction_requested)
	for enemy: EnemyOverworld in _enemies:
		enemy.battle_triggered.connect(_on_enemy_battle_triggered)
	for door: DoorTrigger in _doors:
		door.interaction_requested.connect(_on_door_interaction_requested.bind(door))
	for prop: InteractableProp in _props:
		prop.interaction_requested.connect(_on_prop_interaction_requested)

	dialog_ui.dialog_started.connect(_on_dialog_started)
	dialog_ui.dialog_finished.connect(_on_dialog_finished)


func _can_open_pause_menu() -> bool:
	return _active_battle == null and not dialog_ui.is_open and not pause_menu.is_open and not SceneManager.is_transitioning


func _on_door_interaction_requested(
	target_scene: String,
	spawn_offset: Vector2,
	is_exit: bool,
	door: DoorTrigger
) -> void:
	if is_exit or _active_battle != null or dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return
	if door.is_map_portal:
		SceneManager.travel_to_exterior(target_scene, door.portal_spawn)
		return
	SceneManager.enter_house(target_scene, door.global_position + spawn_offset, _scene_path)


func _on_pause_opened() -> void:
	player.set_movement_enabled(false)
	_set_interactables_locked(true)


func _on_pause_closed() -> void:
	player.set_movement_enabled(true)
	_set_interactables_locked(false)


func _on_npc_interaction_requested(
	npc_name_value: String,
	greeting: String,
	options: Array[DialogOption],
	portrait: Texture2D
) -> void:
	if _active_battle != null or dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return
	dialog_ui.start_dialog(npc_name_value, greeting, options, portrait)


func _on_prop_interaction_requested(prop: InteractableProp) -> void:
	if _active_battle != null or dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return
	prop.interact(dialog_ui)


func _on_dialog_started() -> void:
	player.set_movement_enabled(false)
	_set_interactables_locked(true)


func _on_dialog_finished() -> void:
	player.set_movement_enabled(true)
	_set_interactables_locked(false)

func _on_enemy_battle_triggered(enemy_node: EnemyOverworld, battler_data: BattlerData) -> void:
	_start_battle(battler_data, enemy_node)


func _start_battle(battler_data: BattlerData, enemy_node: EnemyOverworld = null) -> void:
	if _active_battle != null or dialog_ui.is_open or pause_menu.is_open:
		return

	player.set_movement_enabled(false)
	_set_interactables_locked(true)
	_current_enemy = enemy_node

	var battle: BattleScene = BATTLE_SCENE.instantiate() as BattleScene
	var battle_party: Array[BattlerData] = []
	if _game_state != null:
		battle_party = _game_state.party
	elif player_battler_data != null:
		battle_party.append(player_battler_data)
	battle.setup(battle_party, battler_data)
	battle.battle_ended.connect(_on_battle_ended)
	_active_battle = battle
	add_child(battle)


func _on_battle_ended(player_won: bool) -> void:
	if _active_battle != null:
		_active_battle.queue_free()
		_active_battle = null

	if not player_won:
		_current_enemy = null
		SceneManager.go_to_game_over()
		return

	if is_instance_valid(_current_enemy):
		if _game_state != null:
			_game_state.mark_enemy_defeated(_current_enemy.enemy_id)
		_current_enemy.queue_free()

	_current_enemy = null
	player.set_movement_enabled(true)
	_set_interactables_locked(false)


func _set_interactables_locked(locked: bool) -> void:
	for npc: NPC in _npcs:
		npc.set_interaction_locked(locked)
	for door: DoorTrigger in _doors:
		door.set_interaction_locked(locked)
	for prop: InteractableProp in _props:
		prop.set_interaction_locked(locked)


func _clamp_to_map(position_value: Vector2) -> Vector2:
	return Vector2(
		clampf(position_value.x, _map_rect.position.x + EDGE_MARGIN, _map_rect.end.x - EDGE_MARGIN),
		clampf(position_value.y, _map_rect.position.y + EDGE_MARGIN, _map_rect.end.y - EDGE_MARGIN)
	)
