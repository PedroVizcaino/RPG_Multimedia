class_name GameStateData
extends Node

signal inventory_changed
signal player_stats_changed
signal mission_progress_changed

const ITEM_POCION: ItemData = preload("res://resources/item_pocion.tres")
const ITEM_SUPERPOCION: ItemData = preload("res://resources/item_superpocion.tres")
const PLAYER_BATTLER: BattlerData = preload("res://resources/player_battler.tres")
const COMPANION_LIA: BattlerData = preload("res://resources/companion_lia.tres")
const DEFAULT_ZONE_NAME: String = "Ruta Inicial"
const WORLD_SCENE_PATH: String = "res://scenes/world.tscn"
const DEFAULT_MAP_SIZE: Vector2 = Vector2(2400.0, 1800.0)

var player_data: BattlerData
var party: Array[BattlerData] = []
var companion_joined: bool = false
var talked_to_guide: bool = false
var main_mission_completed: bool = false
var inventory: Array[ItemData] = []
var zone_name: String = DEFAULT_ZONE_NAME
var map_rect: Rect2 = Rect2(Vector2.ZERO, DEFAULT_MAP_SIZE)
var is_interior: bool = false
var current_scene_path: String = WORLD_SCENE_PATH
var session_started: bool = false
var defeated_enemies: Dictionary = {}
var opened_chests: Dictionary = {}

var saved_scene_position: Vector2 = Vector2.ZERO
var has_saved_scene_position: bool = false
var saved_return_position: Vector2 = Vector2.ZERO
var has_saved_return_position: bool = false

var _initialized: bool = false
var _base_stats: Dictionary = {}


func _ready() -> void:
	_base_stats = _capture_base_stats(PLAYER_BATTLER)


func setup(p_player_data: BattlerData, p_zone_name: String, p_map_rect: Rect2) -> void:
	var previous_data: BattlerData = player_data

	if player_data == null:
		player_data = p_player_data

	if previous_data != null and previous_data != player_data and previous_data.stats_changed.is_connected(_on_player_stats_changed):
		previous_data.stats_changed.disconnect(_on_player_stats_changed)

	set_scene_context(current_scene_path, p_zone_name, p_map_rect, is_interior)

	if player_data != null:
		if not party.has(player_data):
			party.append(player_data)
		_connect_party_member(player_data)
	for member: BattlerData in party:
		_connect_party_member(member)

	if not _initialized:
		_initialize_starting_inventory()
		_initialized = true

	inventory_changed.emit()
	player_stats_changed.emit()


func set_scene_context(scene_path: String, p_zone_name: String, p_map_rect: Rect2, interior: bool = false) -> void:
	current_scene_path = scene_path if not scene_path.is_empty() else WORLD_SCENE_PATH
	zone_name = p_zone_name
	map_rect = p_map_rect
	is_interior = interior


func reset_for_new_game() -> void:
	for member: BattlerData in party:
		if member != null and member.stats_changed.is_connected(_on_player_stats_changed):
			member.stats_changed.disconnect(_on_player_stats_changed)

	if player_data == null:
		player_data = PLAYER_BATTLER

	if player_data != null:
		if player_data.stats_changed.is_connected(_on_player_stats_changed):
			player_data.stats_changed.disconnect(_on_player_stats_changed)
		_apply_base_stats(player_data)
		player_data.reset_hp()
		if not player_data.stats_changed.is_connected(_on_player_stats_changed):
			player_data.stats_changed.connect(_on_player_stats_changed)

	party.clear()
	if player_data != null:
		party.append(player_data)
	companion_joined = false
	talked_to_guide = false
	main_mission_completed = false

	_initialize_starting_inventory()
	_initialized = true

	zone_name = DEFAULT_ZONE_NAME
	map_rect = Rect2(Vector2.ZERO, DEFAULT_MAP_SIZE)
	is_interior = false
	current_scene_path = WORLD_SCENE_PATH
	session_started = true
	defeated_enemies.clear()
	opened_chests.clear()

	saved_scene_position = Vector2.ZERO
	has_saved_scene_position = false
	saved_return_position = Vector2.ZERO
	has_saved_return_position = false

	var manager: SceneManagerData = get_node_or_null("/root/SceneManager") as SceneManagerData
	if manager != null:
		manager.set_last_exterior_scene(WORLD_SCENE_PATH)

	inventory_changed.emit()
	player_stats_changed.emit()


func start_new_game() -> void:
	var manager: SceneManagerData = get_node_or_null("/root/SceneManager") as SceneManagerData
	if manager == null:
		return

	manager.reset_for_new_game()
	reset_for_new_game()
	session_started = true
	manager.start_transition(WORLD_SCENE_PATH, Vector2.ZERO, false)


func continue_game() -> bool:
	var manager: SceneManagerData = get_node_or_null("/root/SceneManager") as SceneManagerData
	if manager == null or not SaveSystem.has_valid_save():
		return false

	session_started = false
	return manager.start_transition(WORLD_SCENE_PATH, Vector2.ZERO, false)


func reload_last_save() -> bool:
	if continue_game():
		return true

	start_new_game()
	return false


func go_to_title() -> void:
	get_tree().paused = false
	var manager: SceneManagerData = get_node_or_null("/root/SceneManager") as SceneManagerData
	if manager != null:
		manager.go_to_title()


func heal_party_full() -> int:
	var total_healed: int = 0
	var healed_ids: Dictionary = {}

	for member: BattlerData in party:
		if member == null or healed_ids.has(member.get_instance_id()):
			continue
		healed_ids[member.get_instance_id()] = true
		total_healed += _heal_full(member)

	if player_data != null and not healed_ids.has(player_data.get_instance_id()):
		total_healed += _heal_full(player_data)

	if total_healed > 0:
		player_stats_changed.emit()
	return total_healed


func _heal_full(member: BattlerData) -> int:
	var hp_before: int = member.get_current_hp()
	member.reset_hp()
	return member.get_current_hp() - hp_before


func recruit_companion() -> void:
	if companion_joined or player_data == null:
		return

	var companion: BattlerData = COMPANION_LIA.duplicate(true) as BattlerData
	if companion == null:
		push_error("No se pudo crear una instancia de Lía.")
		return

	companion.reset_hp()
	party.append(companion)
	_connect_party_member(companion)
	companion_joined = true
	player_stats_changed.emit()
	mission_progress_changed.emit()


func get_defeated_enemies_count() -> int:
	var enemy_ids: Array[String] = [
		"slime_botanico_1",
		"north_enemy_1",
		"east_enemy_1",
		"west_enemy_1",
		"northeast_boss_1",
	]
	var defeated_count: int = 0
	for enemy_id: String in enemy_ids:
		if is_enemy_defeated(enemy_id):
			defeated_count += 1
	return defeated_count


func are_all_enemies_defeated() -> bool:
	return get_defeated_enemies_count() == 5


func get_mission_status() -> Dictionary:
	var defeated_count: int = get_defeated_enemies_count()
	var current_objective: String
	if not talked_to_guide and are_all_enemies_defeated():
		current_objective = "Habla con J.Ramón en el Valle Central para enfrentar su desafío."
	elif not talked_to_guide:
		current_objective = "Habla con el Guía del Valle en el Valle Central."
	elif not companion_joined and not are_all_enemies_defeated():
		current_objective = "Visita la Casa 3 del Valle Central y habla con Lía para pedirle que se una al equipo (opcional recomendado) o enfrenta a los guardianes."
	elif not are_all_enemies_defeated():
		current_objective = "Derrota a los guardianes elementales de las cinco zonas (%d/5)." % defeated_count
	elif not is_enemy_defeated("jramon_final_boss_1"):
		current_objective = "Vuelve al Valle Central y habla con J.Ramón para enfrentar su desafío."
	else:
		current_objective = "¡Has vencido a los cinco guardianes y a J.Ramón!"

	var steps: Array[Dictionary] = [
		{
			"text": "Habla con el Guía del Valle en el Valle Central.",
			"completed": talked_to_guide,
		},
		{
			"text": "Opcional recomendado: recluta a Lía en la Casa 3 del Valle Central.",
			"completed": companion_joined,
		},
		{
			"text": "Derrota al Guardián del Bosque — Valle Central.",
			"completed": is_enemy_defeated("slime_botanico_1"),
		},
		{
			"text": "Derrota al Piroguardia Ignis — Zona Norte.",
			"completed": is_enemy_defeated("north_enemy_1"),
		},
		{
			"text": "Derrota al Vigía de la Marea — Zona Este.",
			"completed": is_enemy_defeated("east_enemy_1"),
		},
		{
			"text": "Derrota al Centinela Voltaico — Zona Oeste.",
			"completed": is_enemy_defeated("west_enemy_1"),
		},
		{
			"text": "Derrota al Coloso Elemental — Zona Noreste.",
			"completed": is_enemy_defeated("northeast_boss_1"),
		},
		{
			"text": "Derrota a J.Ramón — desafío final del Valle Central.",
			"completed": is_enemy_defeated("jramon_final_boss_1"),
		},
	]
	return {
		"title": "La Paz de los Cinco Elementos",
		"current_objective": current_objective,
		"steps": steps,
	}


func give_item(item: ItemData) -> bool:
	if item == null or item.item_id.is_empty():
		return false

	var quantity: int = maxi(1, item.quantity)
	for existing: ItemData in inventory:
		if existing != null and existing.item_id == item.item_id:
			existing.quantity += quantity
			inventory_changed.emit()
			return true

	var copy: ItemData = item.duplicate(true) as ItemData
	if copy == null:
		return false
	copy.quantity = quantity
	inventory.append(copy)
	inventory_changed.emit()
	return true


func use_item(item: ItemData, target: BattlerData = null) -> int:
	var target_member: BattlerData = target if target != null else player_data
	if target_member == null or item == null or item.quantity <= 0:
		return 0
	if not party.has(target_member):
		return 0

	var hp_before: int = target_member.get_current_hp()
	if hp_before >= target_member.max_hp:
		return 0

	target_member.set_current_hp(hp_before + item.heal_amount)
	var healed: int = target_member.get_current_hp() - hp_before
	if healed <= 0:
		return 0

	item.quantity -= 1
	if item.quantity <= 0:
		inventory.erase(item)
	inventory_changed.emit()
	return healed


func save_game(player_position: Vector2) -> bool:
	if player_data == null:
		return false

	var manager: SceneManagerData = get_node_or_null("/root/SceneManager") as SceneManagerData
	var return_position: Vector2 = manager.get_return_position() if manager != null else SceneManagerData.DEFAULT_WORLD_SPAWN
	var last_exterior: String = manager.last_exterior_scene if manager != null else SceneManagerData.WORLD_SCENE
	var player_stats: Dictionary = {
		"level": player_data.level,
		"current_exp": player_data.current_exp,
		"exp_to_next_level": player_data.exp_to_next_level,
		"max_hp": player_data.max_hp,
		"attack": player_data.attack,
		"defense": player_data.defense,
	}
	var party_data: Array[Dictionary] = []
	for member: BattlerData in party:
		if member == null:
			continue
		party_data.append({
			"id": _get_member_id(member),
			"name": member.battler_name,
			"hp": member.get_current_hp(),
			"max_hp": member.max_hp,
			"attack": member.attack,
			"defense": member.defense,
			"level": member.level,
			"current_exp": member.current_exp,
			"exp_to_next_level": member.exp_to_next_level,
		})

	return SaveSystem.save_game(
		player_position,
		player_data.get_current_hp(),
		player_stats,
		inventory,
		current_scene_path,
		zone_name,
		return_position,
		get_defeated_enemy_ids(),
		get_opened_chest_ids(),
		last_exterior,
		party_data,
		companion_joined,
		talked_to_guide,
		main_mission_completed
	)


func apply_save_data(data: Dictionary) -> bool:
	if data.is_empty():
		return false

	var manager: SceneManagerData = get_node_or_null("/root/SceneManager") as SceneManagerData
	var player_block: Dictionary = _get_dictionary(data, "player")
	if player_data != null and not player_block.is_empty():
		var saved_level: int = int(player_block.get("level", _base_stats.get("level", 1)))
		var saved_max_hp: int = maxi(1, int(player_block.get("max_hp", _base_stats.get("max_hp", 100))))
		var saved_attack: int = maxi(0, int(player_block.get("attack", _base_stats.get("attack", 16))))
		var saved_defense: int = maxi(0, int(player_block.get("defense", _base_stats.get("defense", 10))))
		var saved_exp_to_next: int = maxi(1, int(player_block.get("exp_to_next_level", _base_stats.get("exp_to_next_level", 50))))
		var saved_exp: int = maxi(0, int(player_block.get("current_exp", _base_stats.get("current_exp", 0))))

		player_data.level = maxi(1, saved_level)
		player_data.max_hp = saved_max_hp
		player_data.attack = saved_attack
		player_data.defense = saved_defense
		player_data.exp_to_next_level = saved_exp_to_next
		player_data.current_exp = saved_exp

		var saved_hp: int = int(player_block.get("hp", player_data.get_current_hp()))
		# Evita cargar una partida con 0 HP hasta que exista un game over real.
		player_data.set_current_hp(maxi(1, saved_hp))

		var position_block: Dictionary = _get_dictionary(player_block, "position")
		if not position_block.is_empty():
			saved_scene_position = _read_vector(position_block, Vector2.ZERO)
			has_saved_scene_position = true

	for member: BattlerData in party:
		if member != null and member.stats_changed.is_connected(_on_player_stats_changed):
			member.stats_changed.disconnect(_on_player_stats_changed)
	party.clear()
	if player_data != null:
		party.append(player_data)

	var saved_party: Variant = data.get("party", null)
	companion_joined = bool(data.get("companion_joined", false))
	talked_to_guide = bool(data.get("talked_to_guide", false))
	main_mission_completed = bool(data.get("main_mission_completed", false))
	if saved_party is Array:
		var companion_stats: Dictionary = {}
		for entry: Variant in saved_party as Array:
			if not (entry is Dictionary):
				continue
			var member_entry: Dictionary = entry as Dictionary
			if str(member_entry.get("id", "")) == "lia":
				companion_stats = member_entry
				break

		if companion_joined and not companion_stats.is_empty():
			var companion: BattlerData = COMPANION_LIA.duplicate(true) as BattlerData
			if companion != null:
				_apply_saved_member_stats(companion, companion_stats)
				party.append(companion)
		elif companion_joined:
			companion_joined = false
	else:
		companion_joined = false

	for member: BattlerData in party:
		_connect_party_member(member)

	var saved_zone: Variant = data.get("zone_name", zone_name)
	if saved_zone is String:
		zone_name = saved_zone as String

	var saved_scene: Variant = data.get("scene_path", current_scene_path)
	if saved_scene is String:
		var scene_path_value: String = (saved_scene as String).strip_edges()
		if not scene_path_value.is_empty():
			current_scene_path = scene_path_value
			if manager != null:
				is_interior = not manager.is_exterior_scene(current_scene_path)
			else:
				is_interior = current_scene_path != WORLD_SCENE_PATH

	var saved_exterior: Variant = data.get("last_exterior_scene", "")
	if manager != null:
		var exterior_path: String = ""
		if saved_exterior is String:
			exterior_path = (saved_exterior as String).strip_edges()
		if manager.is_exterior_scene(exterior_path):
			manager.set_last_exterior_scene(exterior_path)
		elif manager.is_exterior_scene(current_scene_path):
			manager.set_last_exterior_scene(current_scene_path)
		else:
			manager.set_last_exterior_scene(WORLD_SCENE_PATH)

	var return_block: Variant = data.get("return_position", {})
	if return_block is Dictionary and not (return_block as Dictionary).is_empty():
		saved_return_position = _read_vector(return_block as Dictionary, Vector2.ZERO)
		has_saved_return_position = true

	var inventory_block: Variant = data.get("inventory", [])
	if data.has("inventory") and inventory_block is Array:
		var loaded_inventory: Array[ItemData] = []
		for entry: Variant in inventory_block as Array:
			if entry is Dictionary:
				var item: ItemData = SaveSystem.item_from_dict(entry as Dictionary)
				if item != null:
					loaded_inventory.append(item)
		inventory = loaded_inventory

	var defeated_block: Variant = data.get("defeated_enemies", [])
	if defeated_block is Array:
		defeated_enemies.clear()
		for entry: Variant in defeated_block as Array:
			var enemy_id: String = str(entry)
			if not enemy_id.is_empty():
				defeated_enemies[enemy_id] = true

	var chests_block: Variant = data.get("opened_chests", [])
	if chests_block is Array:
		opened_chests.clear()
		for entry: Variant in chests_block as Array:
			var chest_id: String = str(entry)
			if not chest_id.is_empty():
				opened_chests[chest_id] = true

	inventory_changed.emit()
	player_stats_changed.emit()
	return true


func mark_enemy_defeated(enemy_id: String) -> void:
	if enemy_id.is_empty():
		return
	var was_defeated: bool = is_enemy_defeated(enemy_id)
	defeated_enemies[enemy_id] = true
	if not was_defeated:
		mission_progress_changed.emit()


func is_enemy_defeated(enemy_id: String) -> bool:
	return not enemy_id.is_empty() and defeated_enemies.has(enemy_id)


func get_defeated_enemy_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in defeated_enemies.keys():
		ids.append(str(key))
	return ids


func mark_chest_opened(chest_id: String) -> void:
	if chest_id.is_empty():
		return
	opened_chests[chest_id] = true
	mission_progress_changed.emit()


func is_chest_opened(chest_id: String) -> bool:
	return not chest_id.is_empty() and opened_chests.has(chest_id)


func get_opened_chest_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in opened_chests.keys():
		ids.append(str(key))
	return ids


func _initialize_starting_inventory() -> void:
	inventory.clear()
	var potion: ItemData = ITEM_POCION.duplicate(true) as ItemData
	var super_potion: ItemData = ITEM_SUPERPOCION.duplicate(true) as ItemData
	if potion != null:
		inventory.append(potion)
	if super_potion != null:
		inventory.append(super_potion)


func _on_player_stats_changed() -> void:
	player_stats_changed.emit()


func _connect_party_member(member: BattlerData) -> void:
	if member != null and not member.stats_changed.is_connected(_on_player_stats_changed):
		member.stats_changed.connect(_on_player_stats_changed)


func _get_member_id(member: BattlerData) -> String:
	if member == player_data:
		return "hero"
	if member.battler_name == COMPANION_LIA.battler_name:
		return "lia"
	return member.battler_name.to_lower().replace(" ", "_")


func _apply_saved_member_stats(member: BattlerData, saved: Dictionary) -> void:
	member.level = maxi(1, int(saved.get("level", member.level)))
	member.current_exp = maxi(0, int(saved.get("current_exp", member.current_exp)))
	member.exp_to_next_level = maxi(1, int(saved.get("exp_to_next_level", member.exp_to_next_level)))
	member.max_hp = maxi(1, int(saved.get("max_hp", member.max_hp)))
	member.attack = maxi(0, int(saved.get("attack", member.attack)))
	member.defense = maxi(0, int(saved.get("defense", member.defense)))
	member.current_hp = clampi(int(saved.get("hp", member.get_current_hp())), 0, member.max_hp)


func _get_dictionary(source: Dictionary, key: String) -> Dictionary:
	var value: Variant = source.get(key, {})
	if value is Dictionary:
		return value as Dictionary
	return {}


func _read_vector(source: Dictionary, fallback: Vector2) -> Vector2:
	return Vector2(
		float(source.get("x", fallback.x)),
		float(source.get("y", fallback.y))
	)


func _capture_base_stats(source: BattlerData) -> Dictionary:
	return {
		"level": 1,
		"current_exp": 0,
		"exp_to_next_level": maxi(1, source.exp_to_next_level) if source != null else 50,
		"max_hp": maxi(1, source.max_hp) if source != null else 100,
		"attack": maxi(0, source.attack) if source != null else 16,
		"defense": maxi(0, source.defense) if source != null else 10,
	}


func _apply_base_stats(member: BattlerData) -> void:
	if member == null:
		return

	member.level = maxi(1, int(_base_stats.get("level", 1)))
	member.current_exp = maxi(0, int(_base_stats.get("current_exp", 0)))
	member.exp_to_next_level = maxi(1, int(_base_stats.get("exp_to_next_level", 50)))
	member.max_hp = maxi(1, int(_base_stats.get("max_hp", 100)))
	member.attack = maxi(0, int(_base_stats.get("attack", 16)))
	member.defense = maxi(0, int(_base_stats.get("defense", 10)))
