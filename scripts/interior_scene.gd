class_name InteriorScene
extends Node2D

const EDGE_MARGIN: float = 36.0
const INTERIOR_TILESET: TileSet = preload("res://resources/interior_tileset.tres")
const TILE_SIZE: int = 48
const ROOM_BUILDER_SOURCE_ID: int = 1
const FURNITURE_SOURCE_ID: int = 0
const FLOOR_TILE: Vector2i = Vector2i(4, 11)
const FLOOR_REGION: Rect2 = Rect2(192, 528, 48, 48)
const WALL_REGION: Rect2 = Rect2(192, 336, 48, 48)
const RUG_REGION: Rect2 = Rect2(0, 2020, 144, 84)
const BED_REGION: Rect2 = Rect2(480, 864, 48, 96)
const TABLE_REGION: Rect2 = Rect2(96, 1728, 96, 96)
const EXIT_DOOR_REGION: Rect2 = Rect2(336, 384, 48, 48)
const PLANT_REGION: Rect2 = Rect2(624, 2088, 96, 120)

@export var player_battler_data: BattlerData
@export var zone_name: String = "Interior"
@export var entry_position: Vector2 = Vector2(320.0, 380.0)
@export var scene_path: String = ""

@onready var ground: ColorRect = $Ground
@onready var backdrop: ColorRect = $Backdrop
@onready var player: Player = $Player
@onready var dialog_ui: DialogUI = $DialogUI
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var exit_door: DoorTrigger = $ExitDoor

var _state: GameStateData
var _npcs: Array[NPC] = []
var _doors: Array[DoorTrigger] = []
var _props: Array[InteractableProp] = []


func _ready() -> void:
	_state = get_node_or_null("/root/GameState") as GameStateData
	var resolved_scene_path: String = scene_path if not scene_path.is_empty() else scene_file_path
	var room_rect: Rect2 = Rect2(ground.position, ground.size)
	_apply_interior_tiles(room_rect)

	player.set_camera_limits(Rect2i(Vector2i(room_rect.position), Vector2i(room_rect.size)))

	if _state != null:
		_state.setup(player_battler_data, zone_name, room_rect)
		_state.set_scene_context(resolved_scene_path, zone_name, room_rect, true)

	var spawn_position: Vector2 = SceneManager.consume_pending_spawn(entry_position)
	player.global_position = _clamp_inside_room(spawn_position, room_rect)

	_collect_interactables()
	_raise_characters_above_interior()
	_connect_signals()

	pause_menu.setup(player, Callable(self, "_can_open_pause_menu"))
	SceneManager.notify_scene_ready(resolved_scene_path)


func _apply_interior_tiles(room_rect: Rect2) -> void:
	backdrop.visible = true
	backdrop.z_index = -10
	backdrop.z_as_relative = false
	ground.visible = false
	var floor_layer: TileMapLayer = TileMapLayer.new()
	floor_layer.name = "InteriorFloorTiles"
	floor_layer.tile_set = INTERIOR_TILESET
	floor_layer.position = room_rect.position
	_set_interior_visual_order(floor_layer, -5)
	add_child(floor_layer)

	var tile_columns: int = ceili(room_rect.size.x / float(TILE_SIZE))
	var tile_rows: int = ceili(room_rect.size.y / float(TILE_SIZE))
	for y: int in range(tile_rows):
		for x: int in range(tile_columns):
			floor_layer.set_cell(
				Vector2i(x, y),
				ROOM_BUILDER_SOURCE_ID,
				FLOOR_TILE
			)

	_add_interior_plant(room_rect)
	_add_bed_visuals_recursive(self)
	for visual_group_name: String in ["FloorDetails", "Walls", "Furniture"]:
		var visual_group: Node = get_node_or_null(visual_group_name)
		if visual_group != null:
			_replace_color_rects_recursive(visual_group)
	_add_exit_door_visual()


func _add_interior_plant(room_rect: Rect2) -> void:
	var plant_texture: AtlasTexture = _make_atlas_texture(
		FURNITURE_SOURCE_ID,
		PLANT_REGION
	)
	if plant_texture == null:
		return

	var plant: Sprite2D = Sprite2D.new()
	plant.name = "InteriorPlant"
	plant.texture = plant_texture
	plant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plant.position = room_rect.position + Vector2(72.0, 120.0)
	plant.scale = Vector2(0.6, 0.6)
	_set_interior_visual_order(plant, 0)
	add_child(plant)


func _add_bed_visuals_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child is InteractableProp:
			continue
		if child.name == "Bed" and child is Node2D:
			_add_bed_visual(child as Node2D)
		else:
			_add_bed_visuals_recursive(child)


func _add_bed_visual(bed_node: Node2D) -> void:
	var bed_rect: ColorRect = bed_node.find_child(
		"Visual",
		true,
		false
	) as ColorRect
	if bed_rect == null:
		bed_rect = bed_node.find_child("ColorRect", true, false) as ColorRect
	if bed_rect == null:
		return

	var bed_rect_bounds: Rect2 = bed_rect.get_global_rect()
	var bed_texture: AtlasTexture = _make_atlas_texture(
		FURNITURE_SOURCE_ID,
		BED_REGION
	)
	if bed_texture == null:
		return

	var target_size: Vector2 = bed_rect_bounds.size
	var bed_sprite: Sprite2D = Sprite2D.new()
	bed_sprite.name = "TexturedBed"
	bed_sprite.texture = bed_texture
	bed_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bed_sprite.position = to_local(bed_rect_bounds.get_center())
	bed_sprite.rotation = _get_bed_rotation(bed_node)
	bed_sprite.scale = Vector2(
		target_size.y / BED_REGION.size.x,
		target_size.x / BED_REGION.size.y
	)
	_set_interior_visual_order(bed_sprite, 0)
	add_child(bed_sprite)

	for visual_node: Node in bed_node.find_children("*", "ColorRect", true, false):
		var bed_color_rect: ColorRect = visual_node as ColorRect
		bed_color_rect.visible = false


func _get_bed_rotation(bed_node: Node2D) -> float:
	var pillow: ColorRect = bed_node.find_child("Pillow", true, false) as ColorRect
	if pillow == null:
		return -PI / 2.0
	var pillow_is_on_right: bool = (
		pillow.get_global_rect().get_center().x > bed_node.global_position.x
	)
	return PI / 2.0 if pillow_is_on_right else -PI / 2.0


func _make_atlas_texture(source_id: int, region: Rect2) -> AtlasTexture:
	var atlas_source: TileSetAtlasSource = INTERIOR_TILESET.get_source(
		source_id
	) as TileSetAtlasSource
	if atlas_source == null:
		push_error("InteriorScene: falta la fuente de atlas %d." % source_id)
		return null

	var atlas_texture: AtlasTexture = AtlasTexture.new()
	atlas_texture.atlas = atlas_source.texture
	atlas_texture.region = region
	return atlas_texture


func _replace_color_rects_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child == ground or child.name == "Backdrop":
			continue
		if child is ColorRect:
			var color_rect: ColorRect = child as ColorRect
			if _is_inside_bed(color_rect) or color_rect.name == "RugStripe":
				color_rect.visible = false
			else:
				_replace_color_rect_with_atlas_sprite(color_rect)
		else:
			_replace_color_rects_recursive(child)


func _replace_color_rect_with_atlas_sprite(rect: ColorRect) -> void:
	var global_rect: Rect2 = rect.get_global_rect()
	if global_rect.size.x <= 0.0 or global_rect.size.y <= 0.0:
		return

	if str(rect.get_path()).contains("/Walls/"):
		_tile_wall_visual(rect, global_rect)
		return

	var atlas_texture: AtlasTexture = _get_color_rect_texture(rect)
	if atlas_texture == null:
		return

	var visual: Sprite2D = Sprite2D.new()
	visual.name = "%sTexturedVisual" % rect.name
	visual.texture = atlas_texture
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.position = to_local(global_rect.get_center())
	visual.scale = global_rect.size / atlas_texture.region.size
	_set_interior_visual_order(visual, 0)
	add_child(visual)
	rect.visible = false


func _tile_wall_visual(rect: ColorRect, global_rect: Rect2) -> void:
	var atlas_texture: AtlasTexture = _make_atlas_texture(
		ROOM_BUILDER_SOURCE_ID,
		WALL_REGION
	)
	if atlas_texture == null:
		return

	var is_horizontal: bool = global_rect.size.x >= global_rect.size.y
	var run_length: float = global_rect.size.x if is_horizontal else global_rect.size.y
	var segment_count: int = ceili(run_length / TILE_SIZE)
	var segment_length: float = run_length / float(segment_count)
	for index: int in range(segment_count):
		var wall_tile: Sprite2D = Sprite2D.new()
		wall_tile.name = "WallTextureTile_%s_%02d" % [rect.get_parent().name, index]
		wall_tile.texture = atlas_texture
		wall_tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if is_horizontal:
			wall_tile.position = to_local(Vector2(
				global_rect.position.x + (float(index) + 0.5) * segment_length,
				global_rect.get_center().y
			))
			wall_tile.scale = Vector2(
				segment_length / TILE_SIZE,
				global_rect.size.y / TILE_SIZE
			)
		else:
			wall_tile.position = to_local(Vector2(
				global_rect.get_center().x,
				global_rect.position.y + (float(index) + 0.5) * segment_length
			))
			wall_tile.rotation = PI / 2.0
			wall_tile.scale = Vector2(
				segment_length / TILE_SIZE,
				global_rect.size.x / TILE_SIZE
			)
		_set_interior_visual_order(wall_tile, 0)
		add_child(wall_tile)
	rect.visible = false


func _set_interior_visual_order(item: CanvasItem, layer: int) -> void:
	item.visible = true
	item.modulate = Color.WHITE
	item.z_as_relative = false
	item.z_index = layer


func _get_color_rect_texture(rect: ColorRect) -> AtlasTexture:
	if rect.name == "Rug":
		return _make_atlas_texture(FURNITURE_SOURCE_ID, RUG_REGION)
	if _is_table_visual(rect):
		return _make_atlas_texture(FURNITURE_SOURCE_ID, TABLE_REGION)
	return _make_atlas_texture(ROOM_BUILDER_SOURCE_ID, FLOOR_REGION)


func _is_table_visual(rect: ColorRect) -> bool:
	var ancestor: Node = rect.get_parent()
	while ancestor != null and ancestor != self:
		var node_name: String = str(ancestor.name).to_lower()
		if node_name.contains("table"):
			return true
		ancestor = ancestor.get_parent()
	return false


func _add_exit_door_visual() -> void:
	var door_texture: AtlasTexture = _make_atlas_texture(
		FURNITURE_SOURCE_ID,
		EXIT_DOOR_REGION
	)
	if door_texture == null:
		return

	var placeholder: ColorRect = exit_door.get_node_or_null("Visual") as ColorRect
	if placeholder != null:
		placeholder.visible = false

	var door_sprite: Sprite2D = Sprite2D.new()
	door_sprite.name = "ExitDoorSprite"
	door_sprite.texture = door_texture
	door_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	door_sprite.position = exit_door.position
	_set_interior_visual_order(door_sprite, 0)
	add_child(door_sprite)


func _is_inside_bed(rect: ColorRect) -> bool:
	var ancestor: Node = rect.get_parent()
	while ancestor != null and ancestor != self:
		if ancestor.name == "Bed":
			return true
		ancestor = ancestor.get_parent()
	return false


func _can_open_pause_menu() -> bool:
	return not dialog_ui.is_open and not pause_menu.is_open and not SceneManager.is_transitioning


func _collect_interactables() -> void:
	_collect_interactables_recursive(self)


func _collect_interactables_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child is NPC:
			_npcs.append(child as NPC)
		elif child is DoorTrigger:
			_doors.append(child as DoorTrigger)
		elif child is InteractableProp:
			_props.append(child as InteractableProp)
		else:
			_collect_interactables_recursive(child)


func _raise_characters_above_interior() -> void:
	player.z_index = 2
	player.z_as_relative = false
	for npc: NPC in _npcs:
		npc.z_index = 2
		npc.z_as_relative = false


func _connect_signals() -> void:
	for npc: NPC in _npcs:
		npc.interaction_requested.connect(_on_npc_interaction_requested)
	for door: DoorTrigger in _doors:
		door.interaction_requested.connect(_on_door_interaction_requested.bind(door))
	for prop: InteractableProp in _props:
		prop.interaction_requested.connect(_on_prop_interaction_requested)

	dialog_ui.dialog_started.connect(_on_dialog_started)
	dialog_ui.dialog_finished.connect(_on_dialog_finished)
	pause_menu.opened.connect(_on_pause_opened)
	pause_menu.closed.connect(_on_pause_closed)


func _on_npc_interaction_requested(
	npc_name_value: String,
	greeting: String,
	options: Array[DialogOption],
	portrait: Texture2D
) -> void:
	if dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return

	if npc_name_value == "Lía" and _state != null:
		var lia_options: Array[DialogOption] = []
		if _state.companion_joined:
			greeting = "¡Hola! La aventura va tomando forma. Me alegra estar recorriendo este mundo contigo."
			var travel_option: DialogOption = DialogOption.new()
			travel_option.option_text = "¿Cómo va la aventura?"
			travel_option.npc_response = "Cada camino nos enseña algo nuevo. Sigamos adelante juntos."
			lia_options.append(travel_option)
		else:
			greeting = "Hola, viajero. Quiero conocer el mundo más allá del valle. ¿Me dejarías acompañarte?"
			var accept_option: DialogOption = DialogOption.new()
			accept_option.option_text = "¡Me encantaría acompañarte!"
			accept_option.npc_response = "¡Gracias! Haré todo lo posible para ayudarte en la aventura."
			lia_options.append(accept_option)
			var later_option: DialogOption = DialogOption.new()
			later_option.option_text = "Quizá más adelante."
			later_option.npc_response = "Lo entiendo. Aquí estaré si cambias de opinión."
			lia_options.append(later_option)
			dialog_ui.option_selected.connect(_on_lia_option_selected, CONNECT_ONE_SHOT)
		options = lia_options
	dialog_ui.start_dialog(npc_name_value, greeting, options, portrait)


func _on_lia_option_selected(option_index: int) -> void:
	if option_index == 0 and _state != null:
		_state.recruit_companion()


func _on_prop_interaction_requested(prop: InteractableProp) -> void:
	if dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return
	prop.interact(dialog_ui)


func _on_door_interaction_requested(
	_target_scene: String,
	_spawn_offset: Vector2,
	is_exit: bool,
	_door: DoorTrigger
) -> void:
	if dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return

	if is_exit:
		SceneManager.exit_interior()


func _on_dialog_started() -> void:
	player.set_movement_enabled(false)
	_set_interactables_locked(true)


func _on_dialog_finished() -> void:
	player.set_movement_enabled(true)
	_set_interactables_locked(false)


func _on_pause_opened() -> void:
	player.set_movement_enabled(false)
	_set_interactables_locked(true)


func _on_pause_closed() -> void:
	player.set_movement_enabled(true)
	_set_interactables_locked(false)


func _set_interactables_locked(locked: bool) -> void:
	for npc: NPC in _npcs:
		npc.set_interaction_locked(locked)
	for door: DoorTrigger in _doors:
		door.set_interaction_locked(locked)
	for prop: InteractableProp in _props:
		prop.set_interaction_locked(locked)


func _clamp_inside_room(position_value: Vector2, room_rect: Rect2) -> Vector2:
	return Vector2(
		clampf(position_value.x, room_rect.position.x + EDGE_MARGIN, room_rect.end.x - EDGE_MARGIN),
		clampf(position_value.y, room_rect.position.y + EDGE_MARGIN, room_rect.end.y - EDGE_MARGIN)
	)
