class_name SaveSystem
extends RefCounted

const SAVE_PATH: String = "user://savegame.save"
const SAVE_VERSION: int = 7


static func save_game(
	player_position: Vector2,
	player_hp: int,
	player_stats: Dictionary,
	inventory: Array[ItemData],
	scene_path: String,
	zone_name: String,
	return_position: Vector2,
	defeated_enemies: Array[String],
	opened_chests: Array[String],
	last_exterior_scene: String,
	party: Array[Dictionary],
	companion_joined: bool,
	talked_to_guide: bool,
	main_mission_completed: bool
) -> bool:
	var inventory_data: Array[Dictionary] = []
	for item: ItemData in inventory:
		if item != null:
			inventory_data.append(_item_to_dict(item))

	var save_data: Dictionary = {
		"version": SAVE_VERSION,
		"scene_path": scene_path,
		"zone_name": zone_name,
		"last_exterior_scene": last_exterior_scene,
		"return_position": {
			"x": return_position.x,
			"y": return_position.y,
		},
		"player": {
			"position": {
				"x": player_position.x,
				"y": player_position.y,
			},
			"hp": player_hp,
			"level": int(player_stats.get("level", 1)),
			"current_exp": int(player_stats.get("current_exp", 0)),
			"exp_to_next_level": int(player_stats.get("exp_to_next_level", 50)),
			"max_hp": int(player_stats.get("max_hp", 100)),
			"attack": int(player_stats.get("attack", 16)),
			"defense": int(player_stats.get("defense", 10)),
		},
		"inventory": inventory_data,
		"defeated_enemies": defeated_enemies.duplicate(),
		"opened_chests": opened_chests.duplicate(),
		"party": party.duplicate(true),
		"companion_joined": companion_joined,
		"talked_to_guide": talked_to_guide,
		"main_mission_completed": main_mission_completed,
	}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo abrir el archivo de guardado: %s" % SAVE_PATH)
		return false

	file.store_string(JSON.stringify(save_data, "\t"))
	file.close()
	return true


static func load_game() -> Dictionary:
	if not has_save():
		return {}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("No se pudo abrir el archivo de guardado: %s" % SAVE_PATH)
		return {}

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_warning("El archivo de guardado no contiene un objeto JSON válido.")
		return {}

	var data: Dictionary = parsed as Dictionary
	var version: int = int(data.get("version", 0))
	if version > SAVE_VERSION:
		push_warning("La partida guardada usa una versión más reciente (%d)." % version)
		return {}

	var player_block: Variant = data.get("player", {})
	if not (player_block is Dictionary):
		push_warning("El archivo de guardado no tiene datos del jugador.")
		return {}

	var position_block: Variant = (player_block as Dictionary).get("position", {})
	if not (position_block is Dictionary):
		push_warning("El archivo de guardado no tiene una posición válida.")
		return {}

	var inventory_block: Variant = data.get("inventory", [])
	if not (inventory_block is Array):
		push_warning("El archivo de guardado no tiene un inventario válido.")
		return {}

	var party_block: Variant = data.get("party", [])
	if data.has("party") and not (party_block is Array):
		push_warning("El archivo de guardado no tiene una lista de equipo válida.")
		return {}

	var companion_block: Variant = data.get("companion_joined", false)
	if data.has("companion_joined") and not (companion_block is bool):
		push_warning("El archivo de guardado no tiene un estado de acompañante válido.")
		return {}

	var guide_block: Variant = data.get("talked_to_guide", false)
	if data.has("talked_to_guide") and not (guide_block is bool):
		push_warning("El archivo de guardado no tiene un estado válido del Guía.")
		return {}

	var chests_block: Variant = data.get("opened_chests", [])
	if data.has("opened_chests") and not (chests_block is Array):
		push_warning("El archivo de guardado no tiene una lista de cofres válida.")
		return {}

	var exterior_block: Variant = data.get("last_exterior_scene", "")
	if data.has("last_exterior_scene") and not (exterior_block is String):
		push_warning("El archivo de guardado no tiene un exterior válido.")
		return {}

	return data


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func has_valid_save() -> bool:
	return not load_game().is_empty()


static func delete_save() -> bool:
	if not has_save():
		return true
	var absolute_path: String = ProjectSettings.globalize_path(SAVE_PATH)
	return DirAccess.remove_absolute(absolute_path) == OK


static func item_from_dict(data: Dictionary) -> ItemData:
	if data.is_empty():
		return null

	var quantity: int = int(data.get("quantity", 0))
	if quantity <= 0:
		return null

	var item: ItemData = ItemData.new()
	item.item_id = str(data.get("item_id", ""))
	item.item_name = str(data.get("item_name", ""))
	item.description = str(data.get("description", ""))
	item.quantity = quantity
	item.heal_amount = maxi(0, int(data.get("heal_amount", 0)))
	return item


static func _item_to_dict(item: ItemData) -> Dictionary:
	return {
		"item_id": item.item_id,
		"item_name": item.item_name,
		"description": item.description,
		"quantity": item.quantity,
		"heal_amount": item.heal_amount,
	}
