class_name ExteriorVisuals
extends Node2D

enum ZoneStyle {
	CENTRAL_VALLEY,
	NORTH,
	EAST,
	WEST,
	NORTHEAST,
}

const TILE_SIZE: int = 48
const EXTERIOR_TILESET: TileSet = preload("res://resources/exterior_tileset.tres")
const ATLAS_TEXTURE: Texture2D = preload("res://assets/Serene_Village_48x48.png")
const TILE_GRASS: Vector2i = Vector2i(3, 0)
const TILE_GRASS_VARIANT_1: Vector2i = Vector2i(4, 0)
const TILE_GRASS_VARIANT_2: Vector2i = Vector2i(5, 0)
const TILE_DIRT: Vector2i = Vector2i(10, 2)
const TILE_SAND: Vector2i = Vector2i(17, 2)
const TILE_WATER: Vector2i = Vector2i(5, 3)
const TILE_STONE: Vector2i = Vector2i(0, 4)
const TILE_CLIFF: Vector2i = Vector2i(0, 3)
const TILE_TREE: Vector2i = Vector2i(14, 14)
const TILE_ROCK: Vector2i = Vector2i(0, 16)
const TILE_FLOWER: Vector2i = Vector2i(2, 14)
const TILE_FENCE: Vector2i = Vector2i(4, 15)
const TILE_SIGN: Vector2i = Vector2i(7, 14)
const TILE_WATER_COLLISION_SOURCE: int = 1
const TREE_REGION: Rect2 = Rect2(432.0, 576.0, 96.0, 144.0)

@export var zone_style: ZoneStyle = ZoneStyle.CENTRAL_VALLEY
@export var map_size: Vector2i = Vector2i(2400, 1800)

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var paths_layer: TileMapLayer = $PathsLayer
@onready var decor_layer: TileMapLayer = $DecorLayer
@onready var collision_layer: TileMapLayer = $CollisionLayer


func _ready() -> void:
	ground_layer.tile_set = EXTERIOR_TILESET
	paths_layer.tile_set = EXTERIOR_TILESET
	decor_layer.tile_set = EXTERIOR_TILESET
	collision_layer.tile_set = EXTERIOR_TILESET
	ground_layer.z_index = -20
	paths_layer.z_index = -19
	collision_layer.z_index = -18
	decor_layer.z_index = -10
	ground_layer.modulate = _get_ground_tint()
	paths_layer.modulate = _get_path_tint()
	_hide_placeholder_visuals()
	_hide_door_trigger_placeholders(get_parent())
	_build_ground()
	_build_paths()
	_connect_map_portals()
	_build_collision_features()
	_build_decoration()
	_build_house_facades()


func _get_ground_tint() -> Color:
	match zone_style:
		ZoneStyle.NORTH:
			return Color(0.82, 1.0, 0.84, 1.0)
		ZoneStyle.EAST:
			return Color(0.84, 0.96, 1.0, 1.0)
		ZoneStyle.WEST:
			return Color(0.78, 0.82, 0.90, 1.0)
		ZoneStyle.NORTHEAST:
			return Color(0.76, 0.79, 0.92, 1.0)
		_:
			return Color.WHITE


func _get_path_tint() -> Color:
	match zone_style:
		ZoneStyle.WEST:
			return Color(0.84, 0.84, 0.88, 1.0)
		ZoneStyle.NORTHEAST:
			return Color(0.88, 0.84, 0.98, 1.0)
		_:
			return Color.WHITE


func _build_ground() -> void:
	var columns: int = ceili(float(map_size.x) / TILE_SIZE)
	var rows: int = ceili(float(map_size.y) / TILE_SIZE)
	var grass_tiles: Array[Vector2i] = [
		TILE_GRASS,
		TILE_GRASS_VARIANT_1,
		TILE_GRASS_VARIANT_2,
	]
	for y: int in range(rows):
		for x: int in range(columns):
			var variant_index: int = posmod(x * 7 + y * 13, grass_tiles.size())
			ground_layer.set_cell(Vector2i(x, y), 0, grass_tiles[variant_index])


func _build_paths() -> void:
	match zone_style:
		ZoneStyle.CENTRAL_VALLEY:
			_paint_rect(paths_layer, Rect2(180, 860, 1840, 80), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(760, 320, 80, 580), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(1910, 900, 80, 560), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(680, 240, 240, 200), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(1780, 1300, 340, 260), TILE_GRASS_VARIANT_1)
		ZoneStyle.NORTH:
			_paint_rect(paths_layer, Rect2(0, 0, map_size.x, 180), TILE_STONE)
			_paint_rect(paths_layer, Rect2(0, 180, map_size.x, 50), TILE_CLIFF)
			_paint_rect(paths_layer, Rect2(870, 200, 60, 1100), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(1240, 680, 240, 240), TILE_GRASS_VARIANT_1)
		ZoneStyle.EAST:
			_paint_rect(paths_layer, Rect2(1720, 220, 120, 1020), TILE_SAND)
			_paint_rect(paths_layer, Rect2(120, 660, 1620, 80), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(460, 480, 80, 220), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(1460, 840, 280, 240), TILE_GRASS_VARIANT_1)
		ZoneStyle.WEST:
			_paint_rect(paths_layer, Rect2(280, 250, 1200, 930), TILE_STONE)
			_paint_rect(paths_layer, Rect2(120, 660, 1560, 80), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(620, 430, 50, 190), TILE_CLIFF)
			_paint_rect(paths_layer, Rect2(1120, 780, 50, 200), TILE_CLIFF)
		ZoneStyle.NORTHEAST:
			_paint_rect(paths_layer, Rect2(120, 170, 1560, 120), TILE_STONE)
			_paint_rect(paths_layer, Rect2(280, 560, 1240, 80), TILE_CLIFF)
			_paint_rect(paths_layer, Rect2(860, 240, 80, 1000), TILE_DIRT)
			_paint_rect(paths_layer, Rect2(1190, 790, 320, 280), TILE_GRASS_VARIANT_1)


func _build_collision_features() -> void:
	if zone_style == ZoneStyle.EAST:
		var columns: int = ceili(float(map_size.x) / TILE_SIZE)
		var rows: int = ceili(float(map_size.y) / TILE_SIZE)
		var coast_start: int = floori(1840.0 / TILE_SIZE)
		for y: int in range(rows):
			for x: int in range(coast_start, columns):
				collision_layer.set_cell(
					Vector2i(x, y),
					TILE_WATER_COLLISION_SOURCE,
					TILE_WATER
				)

	var walls: Node = get_parent().get_node_or_null("Walls")
	if walls == null:
		return
	for obstacle: Node in walls.get_children():
		if not obstacle is StaticBody2D or obstacle.name.ends_with("Wall"):
			continue
		var obstacle_name: String = str(obstacle.name)
		var atlas_coords: Vector2i = TILE_ROCK
		if obstacle_name.contains("Tree"):
			atlas_coords = TILE_TREE
			_add_tree_sprite(obstacle as StaticBody2D)
		elif obstacle_name.contains("Column"):
			atlas_coords = TILE_CLIFF
		collision_layer.set_cell(
			collision_layer.local_to_map(collision_layer.to_local(obstacle.global_position)),
			TILE_WATER_COLLISION_SOURCE,
			atlas_coords
		)


func _add_tree_sprite(obstacle: StaticBody2D) -> void:
	var tree_atlas: AtlasTexture = AtlasTexture.new()
	tree_atlas.atlas = ATLAS_TEXTURE
	tree_atlas.region = TREE_REGION
	var tree_sprite: Sprite2D = Sprite2D.new()
	tree_sprite.name = "TreeAtlasSprite"
	tree_sprite.texture = tree_atlas
	tree_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tree_sprite.position = Vector2.ZERO
	tree_sprite.z_index = 0
	tree_sprite.z_as_relative = false
	obstacle.add_child(tree_sprite)


func _build_decoration() -> void:
	var decorative_positions: Array[Vector2] = []
	match zone_style:
		ZoneStyle.CENTRAL_VALLEY:
			decorative_positions = [
				Vector2(420, 560), Vector2(1320, 480), Vector2(620, 1280),
				Vector2(1440, 1160), Vector2(1800, 360), Vector2(1020, 1480),
			]
		ZoneStyle.NORTH:
			decorative_positions = [
				Vector2(360, 600), Vector2(1320, 1000), Vector2(1540, 480),
				Vector2(620, 1160), Vector2(1120, 360),
			]
		ZoneStyle.EAST:
			decorative_positions = [
				Vector2(300, 900), Vector2(1260, 500), Vector2(800, 1160),
				Vector2(1540, 1140), Vector2(660, 360),
			]
		ZoneStyle.WEST:
			decorative_positions = [
				Vector2(420, 480), Vector2(1420, 480), Vector2(980, 1180),
				Vector2(1540, 1020), Vector2(340, 980),
			]
		ZoneStyle.NORTHEAST:
			decorative_positions = [
				Vector2(340, 500), Vector2(1450, 480), Vector2(1160, 1160),
				Vector2(1540, 1080), Vector2(360, 1120),
			]
	for index: int in range(decorative_positions.size()):
		if index % 2 == 0:
			_add_tile(decor_layer, decorative_positions[index], TILE_FLOWER)

	_add_fences_near_houses()


func _connect_map_portals() -> void:
	var root: Node = get_parent()
	var original_path_cells: Array[Vector2i] = paths_layer.get_used_cells()
	var portals: Array[DoorTrigger] = []
	_collect_map_portals(root, portals)
	for portal: DoorTrigger in portals:
		var portal_cell: Vector2i = paths_layer.local_to_map(
			paths_layer.to_local(portal.global_position)
		)
		var inward: Vector2i = _get_portal_inward_direction(portal_cell)
		var nearest_path: Vector2i = _find_nearest_path_cell(portal_cell, original_path_cells)
		_draw_portal_path(portal_cell, nearest_path, inward)
		_add_portal_threshold(portal_cell, inward)
		_add_portal_gate(portal_cell, inward)


func _collect_map_portals(root: Node, portals: Array[DoorTrigger]) -> void:
	for child: Node in root.get_children():
		if child is DoorTrigger:
			var portal: DoorTrigger = child as DoorTrigger
			if portal.is_map_portal:
				portals.append(portal)
		_collect_map_portals(child, portals)


func _get_portal_inward_direction(portal_cell: Vector2i) -> Vector2i:
	var distances: Dictionary = {
		Vector2i.UP: portal_cell.y,
		Vector2i.DOWN: ceili(float(map_size.y) / TILE_SIZE) - 1 - portal_cell.y,
		Vector2i.LEFT: portal_cell.x,
		Vector2i.RIGHT: ceili(float(map_size.x) / TILE_SIZE) - 1 - portal_cell.x,
	}
	var nearest_direction: Vector2i = Vector2i.UP
	var nearest_distance: int = map_size.x + map_size.y
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var distance: int = int(distances[direction])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_direction = direction
	return -nearest_direction


func _find_nearest_path_cell(
	portal_cell: Vector2i,
	candidate_cells: Array[Vector2i]
) -> Vector2i:
	var nearest_cell: Vector2i = portal_cell
	var nearest_distance: int = map_size.x + map_size.y
	for cell: Vector2i in candidate_cells:
		var tile: Vector2i = paths_layer.get_cell_atlas_coords(cell)
		if tile != TILE_DIRT and tile != TILE_STONE:
			continue
		var distance: int = absi(cell.x - portal_cell.x) + absi(cell.y - portal_cell.y)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_cell = cell
	return nearest_cell


func _draw_portal_path(
	portal_cell: Vector2i,
	target_cell: Vector2i,
	inward: Vector2i
) -> void:
	paths_layer.set_cell(portal_cell, 0, TILE_DIRT)
	paths_layer.set_cell(portal_cell + inward, 0, TILE_DIRT)
	var current: Vector2i = portal_cell + inward * 2
	paths_layer.set_cell(current, 0, TILE_DIRT)
	var horizontal_first: bool = inward.x != 0
	if horizontal_first:
		while current.x != target_cell.x:
			paths_layer.set_cell(current, 0, TILE_DIRT)
			current.x += 1 if target_cell.x > current.x else -1
		while current.y != target_cell.y:
			paths_layer.set_cell(current, 0, TILE_DIRT)
			current.y += 1 if target_cell.y > current.y else -1
	else:
		while current.y != target_cell.y:
			paths_layer.set_cell(current, 0, TILE_DIRT)
			current.y += 1 if target_cell.y > current.y else -1
		while current.x != target_cell.x:
			paths_layer.set_cell(current, 0, TILE_DIRT)
			current.x += 1 if target_cell.x > current.x else -1
	paths_layer.set_cell(target_cell, 0, TILE_DIRT)


func _add_portal_threshold(portal_cell: Vector2i, inward: Vector2i) -> void:
	var side: Vector2i = Vector2i(-inward.y, inward.x)
	for side_offset: int in range(2):
		var cell: Vector2i = portal_cell + side * (side_offset - 1)
		paths_layer.set_cell(cell, 0, TILE_STONE)
		paths_layer.set_cell(cell + inward, 0, TILE_STONE)


func _add_portal_gate(portal_cell: Vector2i, inward: Vector2i) -> void:
	var side: Vector2i = Vector2i(-inward.y, inward.x)
	for side_offset: int in [-2, 2]:
		var post_cell: Vector2i = portal_cell + side * side_offset + inward
		decor_layer.set_cell(post_cell, 0, TILE_FENCE)
		if side_offset == 2:
			decor_layer.set_cell(post_cell + side, 0, TILE_SIGN)


func _add_fences_near_houses() -> void:
	var houses: Node = get_parent().get_node_or_null("Houses")
	if houses == null:
		return
	for house: Node in houses.get_children():
		if house is StaticBody2D:
			var house_body: StaticBody2D = house as StaticBody2D
			_add_tile(decor_layer, house_body.position + Vector2(-72, 96), TILE_FENCE)
			_add_tile(decor_layer, house_body.position + Vector2(72, 96), TILE_FENCE)


func _build_house_facades() -> void:
	var houses: Node = get_parent().get_node_or_null("Houses")
	if houses == null:
		return
	var house_region: Rect2 = _get_house_region()
	for house: Node in houses.get_children():
		if not house is StaticBody2D:
			continue
		var house_body: StaticBody2D = house as StaticBody2D
		_hide_color_rects(house_body)
		var house_atlas: AtlasTexture = AtlasTexture.new()
		house_atlas.atlas = ATLAS_TEXTURE
		house_atlas.region = house_region
		var house_sprite: Sprite2D = Sprite2D.new()
		house_sprite.name = "HouseAtlasSprite"
		house_sprite.texture = house_atlas
		house_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		house_sprite.position = Vector2.ZERO
		house_sprite.z_index = -1
		house_body.add_child(house_sprite)
		house_body.move_child(house_sprite, 0)


func _get_house_region() -> Rect2:
	match zone_style:
		ZoneStyle.NORTH:
			return Rect2(0, 32 * TILE_SIZE, 5 * TILE_SIZE, 4 * TILE_SIZE)
		ZoneStyle.EAST:
			return Rect2(0, 40 * TILE_SIZE, 5 * TILE_SIZE, 4 * TILE_SIZE)
		ZoneStyle.NORTHEAST:
			return Rect2(0, 32 * TILE_SIZE, 5 * TILE_SIZE, 4 * TILE_SIZE)
		_:
			return Rect2(0, 24 * TILE_SIZE, 5 * TILE_SIZE, 4 * TILE_SIZE)


func _hide_placeholder_visuals() -> void:
	var world_root: Node = get_parent()
	var ground: CanvasItem = world_root.get_node_or_null("Ground") as CanvasItem
	if ground != null:
		ground.visible = false
	for branch_name: String in ["EnvironmentDetails", "Walls"]:
		var branch: Node = world_root.get_node_or_null(branch_name)
		if branch != null:
			_hide_color_rects(branch)


func _hide_color_rects(root: Node) -> void:
	for node: Node in root.find_children("*", "ColorRect", true, false):
		var placeholder: ColorRect = node as ColorRect
		placeholder.visible = false


func _hide_door_trigger_placeholders(root: Node) -> void:
	for child: Node in root.get_children():
		if child is DoorTrigger:
			var visual: ColorRect = child.get_node_or_null("Visual") as ColorRect
			if visual != null:
				visual.visible = false
		_hide_door_trigger_placeholders(child)


func _paint_rect(layer: TileMapLayer, rect: Rect2, atlas_coords: Vector2i) -> void:
	var start_x: int = maxi(0, floori(rect.position.x / TILE_SIZE))
	var start_y: int = maxi(0, floori(rect.position.y / TILE_SIZE))
	var end_x: int = mini(ceili(float(map_size.x) / TILE_SIZE), ceili(rect.end.x / TILE_SIZE))
	var end_y: int = mini(ceili(float(map_size.y) / TILE_SIZE), ceili(rect.end.y / TILE_SIZE))
	for y: int in range(start_y, end_y):
		for x: int in range(start_x, end_x):
			layer.set_cell(Vector2i(x, y), 0, atlas_coords)


func _add_tile(layer: TileMapLayer, world_position: Vector2, atlas_coords: Vector2i) -> void:
	var tile_coords: Vector2i = Vector2i(
		floori(world_position.x / TILE_SIZE),
		floori(world_position.y / TILE_SIZE)
	)
	layer.set_cell(tile_coords, 0, atlas_coords)
