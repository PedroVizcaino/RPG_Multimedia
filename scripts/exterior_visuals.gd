class_name ExteriorVisuals
extends Node2D

## Construye el aspecto de los cinco mapas exteriores a partir de
## Serene_Village_48x48.png: césped con variaciones, caminos con bordes de
## transición, costa, bosque en los límites, vegetación y rocas repartidas sin
## tapar caminos ni puntos de interés, y orden de profundidad con el jugador.
## Todo se dibuja a escala 1:1 para que el pixel art se vea nítido.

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
const VISUAL_SOURCE: int = 0
const TILE_WATER_COLLISION_SOURCE: int = 1

const GRASS_TILES: Array[Vector2i] = [
	Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(4, 1), Vector2i(4, 2), Vector2i(7, 2), Vector2i(8, 2),
]
const TILE_GRASS: Vector2i = Vector2i(4, 1)
const TILE_DIRT: Vector2i = Vector2i(10, 2)
const TILE_SAND: Vector2i = Vector2i(17, 4)
const TILE_SAND_GRASS_EDGE: Vector2i = Vector2i(16, 4)
const TILE_SHORE: Vector2i = Vector2i(17, 6)
const TILE_WATER: Vector2i = Vector2i(9, 5)
const TILE_WATER_COLLISION: Vector2i = Vector2i(5, 3)
const TILE_STONE: Vector2i = Vector2i(0, 4)
const TILE_FENCE: Vector2i = Vector2i(4, 15)
const TILE_SIGN: Vector2i = Vector2i(7, 14)
const STONE_TILES: Array[Vector2i] = [
	Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3),
	Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4),
]

# Bordes de camino: se pintan en las celdas de césped que rodean la tierra.
const EDGE_PATH_SOUTH: Vector2i = Vector2i(7, 3)
const EDGE_PATH_NORTH: Vector2i = Vector2i(7, 1)
const EDGE_PATH_EAST: Vector2i = Vector2i(9, 2)
const EDGE_PATH_WEST: Vector2i = Vector2i(6, 2)
const EDGE_PATH_SOUTH_EAST: Vector2i = Vector2i(9, 3)
const EDGE_PATH_SOUTH_WEST: Vector2i = Vector2i(6, 3)
const EDGE_PATH_NORTH_EAST: Vector2i = Vector2i(9, 1)
const EDGE_PATH_NORTH_WEST: Vector2i = Vector2i(6, 1)
const CORNER_PATH_SOUTH_EAST: Vector2i = Vector2i(5, 2)
const CORNER_PATH_SOUTH_WEST: Vector2i = Vector2i(3, 2)
const CORNER_PATH_NORTH_EAST: Vector2i = Vector2i(5, 1)
const CORNER_PATH_NORTH_WEST: Vector2i = Vector2i(3, 1)

# Árboles individuales de 96×144 (base del tronco en la parte inferior).
const TREE_YELLOW: Rect2 = Rect2(432, 576, 96, 144)
const TREE_GREEN: Rect2 = Rect2(528, 576, 96, 144)
const TREE_BLUE: Rect2 = Rect2(624, 576, 96, 144)
const TREE_TEAL: Rect2 = Rect2(720, 576, 96, 144)
const TREE_SMALL: Rect2 = Rect2(816, 624, 96, 96)

const DECOR_REGIONS: Dictionary = {
	"bush_red": Rect2(96, 576, 48, 48),
	"bush_blue": Rect2(144, 576, 48, 48),
	"bush_yellow": Rect2(192, 576, 48, 48),
	"bush_white": Rect2(240, 576, 48, 48),
	"bush_round": Rect2(336, 576, 48, 48),
	"flower_small": Rect2(96, 624, 48, 48),
	"flowers": Rect2(96, 672, 48, 48),
	"rock_moss": Rect2(0, 720, 48, 48),
	"rock_small": Rect2(48, 720, 48, 48),
	"rock_small2": Rect2(96, 720, 48, 48),
	"rock_tall": Rect2(144, 672, 48, 96),
	"rocks_pair": Rect2(0, 768, 96, 96),
	"rocks_pair2": Rect2(96, 768, 96, 96),
	"boulder": Rect2(0, 864, 96, 96),
	"boulder2": Rect2(96, 864, 96, 96),
	"pebble": Rect2(0, 960, 48, 48),
	"pebble2": Rect2(48, 960, 48, 48),
	"flowerbox_blue": Rect2(192, 864, 48, 48),
	"flowerbox_yellow": Rect2(240, 864, 48, 48),
	"flowerbox_white": Rect2(288, 864, 48, 48),
	"mailbox": Rect2(336, 760, 48, 56),
	"mushrooms_red": Rect2(728, 1408, 72, 40),
	"mushrooms_brown": Rect2(728, 1452, 72, 40),
	"mushroom_white": Rect2(824, 1470, 36, 32),
	"mushroom_white2": Rect2(868, 1470, 32, 34),
	"log": Rect2(780, 1596, 32, 58),
	"log2": Rect2(868, 1596, 34, 58),
	"woodpile": Rect2(814, 1600, 52, 36),
}

# Pesos de la vegetación dispersa por zona. "tree" son árboles con tronco
# sólido; el resto es decoración sin colisión.
const ZONE_SCATTER: Dictionary = {
	ZoneStyle.CENTRAL_VALLEY: {
		"trees": [TREE_GREEN, TREE_YELLOW, TREE_SMALL],
		"tree_chance": 0.09,
		"decor_chance": 0.16,
		"decor": ["flowers", "flower_small", "flower_small", "bush_red", "bush_yellow",
			"bush_white", "bush_round", "rock_small", "pebble", "mushroom_white"],
		"tint": Color(1.0, 1.0, 1.0, 1.0),
	},
	ZoneStyle.NORTH: {
		"trees": [TREE_TEAL, TREE_BLUE, TREE_GREEN],
		"tree_chance": 0.16,
		"decor_chance": 0.15,
		"decor": ["mushrooms_red", "mushrooms_brown", "mushroom_white", "mushroom_white2",
			"rock_moss", "rock_small", "log", "flower_small", "bush_round", "bush_blue"],
		"tint": Color(0.92, 1.0, 0.95, 1.0),
	},
	ZoneStyle.EAST: {
		"trees": [TREE_GREEN, TREE_SMALL, TREE_YELLOW],
		"tree_chance": 0.08,
		"decor_chance": 0.15,
		"decor": ["flowers", "flower_small", "bush_blue", "bush_white", "bush_round",
			"pebble", "pebble2", "rock_small2", "woodpile", "log2"],
		"tint": Color(0.97, 1.0, 1.0, 1.0),
	},
	ZoneStyle.WEST: {
		"trees": [TREE_YELLOW, TREE_SMALL],
		"tree_chance": 0.05,
		"decor_chance": 0.15,
		"decor": ["rock_small", "rock_small2", "rock_moss", "pebble", "pebble2",
			"rocks_pair", "flower_small", "bush_yellow", "log"],
		"tint": Color(0.95, 0.95, 0.9, 1.0),
	},
	ZoneStyle.NORTHEAST: {
		"trees": [TREE_BLUE, TREE_TEAL],
		"tree_chance": 0.10,
		"decor_chance": 0.15,
		"decor": ["rock_tall", "rocks_pair2", "rock_moss", "rock_small", "pebble",
			"mushrooms_brown", "mushroom_white2", "flower_small", "boulder2"],
		"tint": Color(0.92, 0.94, 1.0, 1.0),
	},
}

const TALL_DECOR: Array[String] = ["rock_tall", "rocks_pair", "rocks_pair2", "boulder", "boulder2"]
const BORDER_TREE_STEP: float = 64.0

@export var zone_style: ZoneStyle = ZoneStyle.CENTRAL_VALLEY
@export var map_size: Vector2i = Vector2i(2400, 1800)

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var paths_layer: TileMapLayer = $PathsLayer
@onready var decor_layer: TileMapLayer = $DecorLayer
@onready var collision_layer: TileMapLayer = $CollisionLayer

var _columns: int = 0
var _rows: int = 0
var _dirt_cells: Dictionary = {}
var _threshold_cells: Dictionary = {}
var _blocked_cells: Dictionary = {}
var _keep_out: Array[Rect2] = []
var _solid_points: Array[Vector2] = []
var _depth_sprites: Array[Sprite2D] = []
var _depth_base_y: Array[float] = []
var _scenery_root: Node2D
var _player: Node2D


func _ready() -> void:
	_columns = ceili(float(map_size.x) / TILE_SIZE)
	_rows = ceili(float(map_size.y) / TILE_SIZE)
	for layer: TileMapLayer in [ground_layer, paths_layer, decor_layer, collision_layer]:
		layer.tile_set = EXTERIOR_TILESET
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground_layer.z_index = -20
	paths_layer.z_index = -19
	collision_layer.z_index = -18
	decor_layer.z_index = -10
	# La capa física solo aporta colisiones: el aspecto lo dan las demás.
	collision_layer.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
	ground_layer.modulate = _get_zone_config().get("tint", Color.WHITE)

	_scenery_root = Node2D.new()
	_scenery_root.name = "Scenery"
	add_child(_scenery_root)
	_player = get_parent().get_node_or_null("Player") as Node2D

	_hide_placeholder_visuals()
	_hide_door_trigger_placeholders(get_parent())
	_build_ground()
	_build_paths()
	_connect_map_portals()
	_connect_house_doors()
	_finish_paths()
	_build_water()
	_collect_keep_out_areas()
	_build_house_facades()
	_build_obstacle_visuals()
	_build_border_forest()
	_build_pond()
	_scatter_scenery()
	_update_depth_sorting()


func _process(_delta: float) -> void:
	_update_depth_sorting()


# --- Utilidades -------------------------------------------------------------

func _get_zone_config() -> Dictionary:
	return ZONE_SCATTER.get(zone_style, ZONE_SCATTER[ZoneStyle.CENTRAL_VALLEY])


## Ruido determinista (mismo mapa en cada visita) en [0, 1).
func _hash01(x: int, y: int, salt: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + salt * 2147483647 + int(zone_style) * 1013904223
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65536.0


func _cell_of(world_position: Vector2) -> Vector2i:
	return Vector2i(floori(world_position.x / TILE_SIZE), floori(world_position.y / TILE_SIZE))


func _in_map(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < _columns and cell.y < _rows


func _make_sprite(region: Rect2) -> Sprite2D:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = ATLAS_TEXTURE
	atlas.region = region
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


## Sprite apoyado en `base` (centro inferior). Si `tall`, se ordena en
## profundidad con el jugador; si no, queda siempre bajo los personajes.
func _add_scenery(region: Rect2, base: Vector2, tall: bool) -> Sprite2D:
	var sprite: Sprite2D = _make_sprite(region)
	# Esquina en píxel entero: evita medios píxeles en sprites de ancho impar.
	sprite.centered = false
	sprite.position = (base - Vector2(region.size.x / 2.0, region.size.y)).round()
	sprite.z_as_relative = false
	if tall:
		sprite.z_index = 0
		_depth_sprites.append(sprite)
		_depth_base_y.append(base.y)
	else:
		sprite.z_index = -9
	_scenery_root.add_child(sprite)
	return sprite


func _add_solid(base: Vector2, size: Vector2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "SceneryCollision"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = size
	shape.shape = box
	body.position = base - Vector2(0.0, size.y / 2.0)
	body.add_child(shape)
	_scenery_root.add_child(body)
	_solid_points.append(base)


## El jugador pasa por detrás de árboles, rocas y casas cuando sus pies
## quedan por encima de la base del objeto.
func _update_depth_sorting() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var feet_y: float = _player.global_position.y + 24.0
	for index: int in range(_depth_sprites.size()):
		var sprite: Sprite2D = _depth_sprites[index]
		if is_instance_valid(sprite):
			sprite.z_index = 1 if feet_y < _depth_base_y[index] else 0


# --- Suelo y caminos --------------------------------------------------------

func _build_ground() -> void:
	for y: int in range(_rows):
		for x: int in range(_columns):
			var noise: float = _hash01(x, y, 1)
			var tile: Vector2i = TILE_GRASS
			if noise > 0.55:
				tile = GRASS_TILES[floori(_hash01(x, y, 2) * GRASS_TILES.size())]
			ground_layer.set_cell(Vector2i(x, y), VISUAL_SOURCE, tile)


func _build_paths() -> void:
	match zone_style:
		ZoneStyle.CENTRAL_VALLEY:
			_mark_dirt_rect(Rect2(180, 860, 1840, 80))
			_mark_dirt_rect(Rect2(760, 320, 80, 580))
			_mark_dirt_rect(Rect2(1910, 900, 80, 560))
			_mark_dirt_rect(Rect2(680, 240, 240, 200))
		ZoneStyle.NORTH:
			_mark_dirt_rect(Rect2(870, 200, 60, 1100))
		ZoneStyle.EAST:
			_paint_sand_beach()
			_mark_dirt_rect(Rect2(120, 660, 1560, 80))
			_mark_dirt_rect(Rect2(460, 480, 80, 220))
		ZoneStyle.WEST:
			_paint_stone_rect(Rect2(280, 250, 1200, 930))
			_mark_dirt_rect(Rect2(120, 660, 1560, 80))
		ZoneStyle.NORTHEAST:
			_paint_stone_rect(Rect2(120, 170, 1560, 120))
			_paint_stone_rect(Rect2(280, 560, 1240, 80))
			_mark_dirt_rect(Rect2(860, 240, 80, 1000))


func _rect_cells(rect: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var start_x: int = maxi(0, floori(rect.position.x / TILE_SIZE))
	var start_y: int = maxi(0, floori(rect.position.y / TILE_SIZE))
	var end_x: int = mini(_columns, ceili(rect.end.x / TILE_SIZE))
	var end_y: int = mini(_rows, ceili(rect.end.y / TILE_SIZE))
	for y: int in range(start_y, end_y):
		for x: int in range(start_x, end_x):
			cells.append(Vector2i(x, y))
	return cells


func _mark_dirt_rect(rect: Rect2) -> void:
	for cell: Vector2i in _rect_cells(rect):
		_dirt_cells[cell] = true


func _mark_dirt(cell: Vector2i) -> void:
	if _in_map(cell):
		_dirt_cells[cell] = true


func _paint_stone_rect(rect: Rect2) -> void:
	for cell: Vector2i in _rect_cells(rect):
		var tile: Vector2i = STONE_TILES[floori(_hash01(cell.x, cell.y, 3) * STONE_TILES.size())]
		paths_layer.set_cell(cell, VISUAL_SOURCE, tile)


func _paint_sand_beach() -> void:
	var beach_start: int = floori(1704.0 / TILE_SIZE)
	var coast_start: int = floori(1840.0 / TILE_SIZE)
	for y: int in range(_rows):
		paths_layer.set_cell(Vector2i(beach_start, y), VISUAL_SOURCE, TILE_SAND_GRASS_EDGE)
		_blocked_cells[Vector2i(beach_start, y)] = true
		for x: int in range(beach_start + 1, coast_start):
			paths_layer.set_cell(Vector2i(x, y), VISUAL_SOURCE, TILE_SAND)
			_blocked_cells[Vector2i(x, y)] = true


## Pinta la tierra y, alrededor, las piezas de transición tierra-césped.
func _finish_paths() -> void:
	# Las celdas atrapadas entre dos tramos de tierra pasan a ser tierra.
	for _iteration: int in range(3):
		var to_fill: Array[Vector2i] = []
		for cell: Vector2i in _get_edge_candidates():
			var north: bool = _dirt_cells.has(cell + Vector2i.UP)
			var south: bool = _dirt_cells.has(cell + Vector2i.DOWN)
			var east: bool = _dirt_cells.has(cell + Vector2i.RIGHT)
			var west: bool = _dirt_cells.has(cell + Vector2i.LEFT)
			if ((north and south) or (east and west)) and not _threshold_cells.has(cell):
				to_fill.append(cell)
		if to_fill.is_empty():
			break
		for cell: Vector2i in to_fill:
			_dirt_cells[cell] = true

	for cell: Vector2i in _dirt_cells.keys():
		if _threshold_cells.has(cell):
			continue
		paths_layer.set_cell(cell, VISUAL_SOURCE, TILE_DIRT)
		_blocked_cells[cell] = true

	for cell: Vector2i in _get_edge_candidates():
		if paths_layer.get_cell_source_id(cell) != -1:
			continue
		var edge_tile: Vector2i = _get_path_edge_tile(cell)
		if edge_tile != Vector2i(-1, -1):
			paths_layer.set_cell(cell, VISUAL_SOURCE, edge_tile)
			_blocked_cells[cell] = true


func _get_edge_candidates() -> Array[Vector2i]:
	var candidates: Dictionary = {}
	for cell: Vector2i in _dirt_cells.keys():
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var neighbor: Vector2i = cell + Vector2i(dx, dy)
				if _in_map(neighbor) and not _dirt_cells.has(neighbor):
					candidates[neighbor] = true
	var result: Array[Vector2i] = []
	for cell: Vector2i in candidates.keys():
		result.append(cell)
	return result


func _get_path_edge_tile(cell: Vector2i) -> Vector2i:
	var north: bool = _dirt_cells.has(cell + Vector2i.UP)
	var south: bool = _dirt_cells.has(cell + Vector2i.DOWN)
	var east: bool = _dirt_cells.has(cell + Vector2i.RIGHT)
	var west: bool = _dirt_cells.has(cell + Vector2i.LEFT)
	if south and east:
		return EDGE_PATH_SOUTH_EAST
	if south and west:
		return EDGE_PATH_SOUTH_WEST
	if north and east:
		return EDGE_PATH_NORTH_EAST
	if north and west:
		return EDGE_PATH_NORTH_WEST
	if south:
		return EDGE_PATH_SOUTH
	if north:
		return EDGE_PATH_NORTH
	if east:
		return EDGE_PATH_EAST
	if west:
		return EDGE_PATH_WEST
	if _dirt_cells.has(cell + Vector2i(1, 1)):
		return CORNER_PATH_SOUTH_EAST
	if _dirt_cells.has(cell + Vector2i(-1, 1)):
		return CORNER_PATH_SOUTH_WEST
	if _dirt_cells.has(cell + Vector2i(1, -1)):
		return CORNER_PATH_NORTH_EAST
	if _dirt_cells.has(cell + Vector2i(-1, -1)):
		return CORNER_PATH_NORTH_WEST
	return Vector2i(-1, -1)


func _connect_map_portals() -> void:
	var portals: Array[DoorTrigger] = []
	_collect_doors(get_parent(), portals, true)
	for portal: DoorTrigger in portals:
		var portal_cell: Vector2i = _cell_of(portal.global_position)
		var inward: Vector2i = _get_portal_inward_direction(portal_cell)
		_draw_path_between(portal_cell, _find_nearest_dirt(portal_cell), inward)
		_add_portal_threshold(portal_cell, inward)
		_add_portal_gate(portal_cell, inward)


## Une la puerta de cada casa con el camino más cercano.
func _connect_house_doors() -> void:
	var doors: Array[DoorTrigger] = []
	_collect_doors(get_parent(), doors, false)
	for door: DoorTrigger in doors:
		if door.is_map_portal:
			continue
		# Celdas centradas bajo la puerta (el camino mide dos celdas).
		var door_cell: Vector2i = _cell_of(door.global_position + Vector2(-24.0, 24.0))
		_draw_path_between(door_cell, _find_nearest_dirt(door_cell, door_cell.y - 1), Vector2i.DOWN)


func _collect_doors(root: Node, doors: Array[DoorTrigger], portals_only: bool) -> void:
	for child: Node in root.get_children():
		if child is DoorTrigger:
			var door: DoorTrigger = child as DoorTrigger
			if door.is_map_portal or not portals_only:
				doors.append(door)
		if child != self:
			_collect_doors(child, doors, portals_only)


func _get_portal_inward_direction(portal_cell: Vector2i) -> Vector2i:
	var distances: Dictionary = {
		Vector2i.UP: portal_cell.y,
		Vector2i.DOWN: _rows - 1 - portal_cell.y,
		Vector2i.LEFT: portal_cell.x,
		Vector2i.RIGHT: _columns - 1 - portal_cell.x,
	}
	var nearest_direction: Vector2i = Vector2i.UP
	var nearest_distance: int = map_size.x + map_size.y
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var distance: int = int(distances[direction])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_direction = direction
	return -nearest_direction


## Tierra más cercana; con `min_row` >= 0 se prefieren celdas a partir de
## esa fila (para que el camino de una casa no la atraviese).
func _find_nearest_dirt(from_cell: Vector2i, min_row: int = -1) -> Vector2i:
	var nearest_cell: Vector2i = from_cell
	var nearest_distance: int = map_size.x + map_size.y
	var has_preferred: bool = false
	if min_row >= 0:
		for cell: Vector2i in _dirt_cells.keys():
			if cell.y >= min_row:
				has_preferred = true
				break
	for cell: Vector2i in _dirt_cells.keys():
		if has_preferred and cell.y < min_row:
			continue
		var distance: int = absi(cell.x - from_cell.x) + absi(cell.y - from_cell.y)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_cell = cell
	return nearest_cell


## Camino de dos celdas de ancho: primero avanza en `first_direction` y luego
## gira hacia el destino.
func _draw_path_between(from_cell: Vector2i, target_cell: Vector2i, first_direction: Vector2i) -> void:
	var side: Vector2i = Vector2i(absi(first_direction.y), absi(first_direction.x))
	var current: Vector2i = from_cell
	for _step: int in range(2):
		_mark_dirt(current)
		_mark_dirt(current + side)
		current += first_direction
	var horizontal_first: bool = first_direction.x != 0
	var guard: int = 0
	while current != target_cell and guard < 400:
		guard += 1
		_mark_dirt(current)
		var step: Vector2i = Vector2i.ZERO
		if horizontal_first and current.x != target_cell.x:
			step = Vector2i(signi(target_cell.x - current.x), 0)
		elif current.y != target_cell.y:
			step = Vector2i(0, signi(target_cell.y - current.y))
		else:
			step = Vector2i(signi(target_cell.x - current.x), 0)
		_mark_dirt(current + Vector2i(absi(step.y), absi(step.x)))
		current += step
	_mark_dirt(target_cell)


func _add_portal_threshold(portal_cell: Vector2i, inward: Vector2i) -> void:
	var side: Vector2i = Vector2i(-inward.y, inward.x)
	for side_offset: int in range(-1, 2):
		for depth: int in range(2):
			var cell: Vector2i = portal_cell + side * side_offset + inward * depth
			if _in_map(cell):
				_dirt_cells.erase(cell)
				_threshold_cells[cell] = true
				paths_layer.set_cell(cell, VISUAL_SOURCE, STONE_TILES[floori(_hash01(cell.x, cell.y, 4) * STONE_TILES.size())])
				ground_layer.set_cell(cell, VISUAL_SOURCE, TILE_DIRT)
				_blocked_cells[cell] = true


func _add_portal_gate(portal_cell: Vector2i, inward: Vector2i) -> void:
	var side: Vector2i = Vector2i(-inward.y, inward.x)
	for side_offset: int in [-2, 2]:
		var post_cell: Vector2i = portal_cell + side * side_offset + inward
		decor_layer.set_cell(post_cell, VISUAL_SOURCE, TILE_FENCE)
		_blocked_cells[post_cell] = true
		if side_offset == 2:
			decor_layer.set_cell(post_cell + side, VISUAL_SOURCE, TILE_SIGN)
			_blocked_cells[post_cell + side] = true


# --- Agua ------------------------------------------------------------------

func _build_water() -> void:
	if zone_style != ZoneStyle.EAST:
		return
	var coast_start: int = floori(1840.0 / TILE_SIZE)
	var transpose: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE
	for y: int in range(_rows):
		for x: int in range(coast_start, _columns):
			var cell: Vector2i = Vector2i(x, y)
			if x == coast_start:
				paths_layer.set_cell(cell, VISUAL_SOURCE, TILE_SHORE, transpose)
			else:
				paths_layer.set_cell(cell, VISUAL_SOURCE, TILE_WATER)
			collision_layer.set_cell(cell, TILE_WATER_COLLISION_SOURCE, TILE_WATER_COLLISION)
			_blocked_cells[cell] = true


## Estanque decorativo (con colisión) en el primer hueco libre cercano al
## punto preferido de la zona.
func _build_pond() -> void:
	var preferred: Vector2 = Vector2(-1.0, -1.0)
	match zone_style:
		ZoneStyle.CENTRAL_VALLEY:
			preferred = Vector2(1500.0, 1450.0)
		ZoneStyle.NORTH:
			preferred = Vector2(1250.0, 1100.0)
		_:
			return
	var origin: Vector2i = _cell_of(preferred)
	for radius: int in range(0, 8):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var top_left: Vector2i = origin + Vector2i(dx, dy)
				if _area_is_free(top_left - Vector2i.ONE, Vector2i(5, 5)):
					_place_pond(top_left)
					return


func _area_is_free(top_left: Vector2i, size: Vector2i) -> bool:
	for y: int in range(size.y):
		for x: int in range(size.x):
			var cell: Vector2i = top_left + Vector2i(x, y)
			if not _in_map(cell) or not _cell_is_free(cell):
				return false
	return true


func _place_pond(top_left: Vector2i) -> void:
	for y: int in range(3):
		for x: int in range(3):
			var cell: Vector2i = top_left + Vector2i(x, y)
			paths_layer.set_cell(cell, VISUAL_SOURCE, Vector2i(11 + x, y))
			_blocked_cells[cell] = true
	for x: int in range(-1, 4):
		for y: int in range(-1, 4):
			_blocked_cells[top_left + Vector2i(x, y)] = true
	var pond_center: Vector2 = (Vector2(top_left) + Vector2(1.5, 1.5)) * TILE_SIZE
	_add_solid(pond_center + Vector2(0.0, 56.0), Vector2(120.0, 112.0))
	_add_scenery(DECOR_REGIONS["flowers"], pond_center + Vector2(-96.0, 70.0), false)
	_add_scenery(DECOR_REGIONS["rock_moss"], pond_center + Vector2(92.0, -30.0), false)


# --- Zonas reservadas ------------------------------------------------------

## Áreas donde no se coloca vegetación: casas, puertas, portales, cofres,
## NPCs, enemigos, obstáculos existentes y el punto de aparición.
func _collect_keep_out_areas() -> void:
	var root: Node = get_parent()
	var houses: Node = root.get_node_or_null("Houses")
	if houses != null:
		for house: Node in houses.get_children():
			if house is StaticBody2D:
				var position_value: Vector2 = (house as Node2D).global_position
				_keep_out.append(Rect2(position_value - Vector2(170.0, 140.0), Vector2(340.0, 300.0)))
	for node: Node in root.find_children("*", "", true, false):
		if _scenery_root.is_ancestor_of(node) or node == _scenery_root:
			continue
		if node is DoorTrigger:
			var door: DoorTrigger = node as DoorTrigger
			var radius: float = 230.0 if door.is_map_portal else 110.0
			_keep_out.append(_square(door.global_position, radius))
		elif node is InteractableProp:
			_keep_out.append(_square((node as Node2D).global_position, 120.0))
		elif node is NPC:
			_keep_out.append(_square((node as Node2D).global_position, 140.0))
		elif node is EnemyOverworld:
			_keep_out.append(_square((node as Node2D).global_position, 170.0))
	var walls: Node = root.get_node_or_null("Walls")
	if walls != null:
		for obstacle: Node in walls.get_children():
			if obstacle is StaticBody2D and not str(obstacle.name).ends_with("Wall"):
				_keep_out.append(_square((obstacle as Node2D).global_position, 110.0))
	var spawn_value: Variant = root.get("default_spawn")
	if spawn_value is Vector2:
		_keep_out.append(_square(spawn_value as Vector2, 150.0))


func _square(center: Vector2, half_size: float) -> Rect2:
	return Rect2(center - Vector2(half_size, half_size), Vector2(half_size, half_size) * 2.0)


func _cell_is_free(cell: Vector2i) -> bool:
	if _blocked_cells.has(cell):
		return false
	var cell_rect: Rect2 = Rect2(Vector2(cell) * TILE_SIZE, Vector2(TILE_SIZE, TILE_SIZE))
	for area: Rect2 in _keep_out:
		if area.intersects(cell_rect):
			return false
	return true


func _far_from_solids(point: Vector2, distance: float) -> bool:
	for other: Vector2 in _solid_points:
		if other.distance_to(point) < distance:
			return false
	return true


# --- Casas y obstáculos existentes -----------------------------------------

func _build_house_facades() -> void:
	var houses: Node = get_parent().get_node_or_null("Houses")
	if houses == null:
		return
	var index: int = 0
	for house: Node in houses.get_children():
		if not house is StaticBody2D:
			continue
		var house_body: StaticBody2D = house as StaticBody2D
		_hide_color_rects(house_body)
		for label_node: Node in house_body.find_children("*", "Label", true, false):
			(label_node as CanvasItem).z_index = 3
		var base: Vector2 = house_body.global_position + Vector2(0.0, 92.0)
		var facade: Sprite2D = _add_scenery(_get_house_region(index), base, true)
		facade.name = "HouseAtlasSprite_%s" % house_body.name
		_depth_base_y[_depth_base_y.size() - 1] = house_body.global_position.y + 80.0
		_decorate_house(house_body.global_position, index)
		index += 1


func _decorate_house(center: Vector2, index: int) -> void:
	var boxes: Array[String] = ["flowerbox_blue", "flowerbox_yellow", "flowerbox_white"]
	var bushes: Array[String] = ["bush_red", "bush_yellow", "bush_white", "bush_blue"]
	_add_scenery(DECOR_REGIONS[boxes[index % boxes.size()]], center + Vector2(-100.0, 118.0), false)
	_add_scenery(DECOR_REGIONS[boxes[(index + 1) % boxes.size()]], center + Vector2(100.0, 118.0), false)
	_add_scenery(DECOR_REGIONS["mailbox"], center + Vector2(140.0, 128.0), true)
	_add_scenery(DECOR_REGIONS[bushes[index % bushes.size()]], center + Vector2(-140.0, 100.0), false)
	_add_scenery(DECOR_REGIONS[bushes[(index + 2) % bushes.size()]], center + Vector2(146.0, 70.0), false)
	_add_scenery(DECOR_REGIONS["bush_round"], center + Vector2(-142.0, 30.0), false)
	var fence_y: float = center.y + 150.0
	for offset_x: float in [-168.0, -120.0, 120.0, 168.0]:
		_add_tile(decor_layer, Vector2(center.x + offset_x, fence_y), TILE_FENCE)


## Casas anchas del atlas (201×162) con la puerta centrada, dos variantes
## por color. Se apoyan sobre la colisión de 240×160 de cada casa.
func _get_house_region(index: int) -> Rect2:
	var column_x: float = 21.0 if index % 2 == 0 else 261.0
	match zone_style:
		ZoneStyle.NORTH, ZoneStyle.NORTHEAST:
			return Rect2(column_x, 1599, 201, 162)
		ZoneStyle.EAST:
			return Rect2(column_x, 1983, 201, 162)
		ZoneStyle.WEST:
			return Rect2(261.0 - (column_x - 21.0), 1215, 201, 162)
		_:
			return Rect2(column_x, 1215, 201, 162)


## Sustituye los obstáculos de marcador por árboles y rocas del atlas, a
## tamaño nativo y apoyados sobre su colisión original.
func _build_obstacle_visuals() -> void:
	var walls: Node = get_parent().get_node_or_null("Walls")
	if walls == null:
		return
	var trees: Array = _get_zone_config()["trees"]
	var index: int = 0
	for obstacle: Node in walls.get_children():
		if not obstacle is StaticBody2D or str(obstacle.name).ends_with("Wall"):
			continue
		var body: StaticBody2D = obstacle as StaticBody2D
		var half_height: float = _get_shape_half_height(body)
		var base: Vector2 = body.global_position + Vector2(0.0, half_height)
		var obstacle_name: String = str(body.name)
		if obstacle_name.contains("Tree"):
			_add_scenery(trees[index % trees.size()], base + Vector2(0.0, 8.0), true)
		elif obstacle_name.contains("Column"):
			_add_scenery(DECOR_REGIONS["rock_tall"], base, true)
			_add_scenery(DECOR_REGIONS["rock_tall"], base + Vector2(0.0, -52.0), true)
			_depth_base_y[_depth_base_y.size() - 1] = base.y
		elif obstacle_name.contains("Rubble"):
			_add_scenery(DECOR_REGIONS["rocks_pair"], base + Vector2(0.0, 4.0), true)
		else:
			var boulder: String = "boulder" if index % 2 == 0 else "boulder2"
			_add_scenery(DECOR_REGIONS[boulder], base + Vector2(0.0, 6.0), true)
			_add_scenery(DECOR_REGIONS["pebble"], base + Vector2(-60.0, 10.0), false)
		_solid_points.append(base)
		index += 1


func _get_shape_half_height(body: StaticBody2D) -> float:
	for child: Node in body.get_children():
		if child is CollisionShape2D:
			var rect_shape: RectangleShape2D = (child as CollisionShape2D).shape as RectangleShape2D
			if rect_shape != null:
				return rect_shape.size.y / 2.0
	return 40.0


# --- Bosque perimetral y vegetación dispersa -------------------------------

## Hilera de árboles a lo largo de los bordes del mapa; se interrumpe en los
## portales para que el paso siga a la vista.
func _build_border_forest() -> void:
	var trees: Array = _get_zone_config()["trees"]
	var portals: Array[DoorTrigger] = []
	_collect_doors(get_parent(), portals, true)
	var placements: Array[Vector2] = []
	var x: float = 24.0
	var index: int = 0
	while x < map_size.x:
		placements.append(Vector2(x, 70.0 + _hash01(index, 0, 5) * 16.0))
		placements.append(Vector2(x + 32.0, map_size.y + 46.0 + _hash01(index, 1, 5) * 12.0))
		x += BORDER_TREE_STEP
		index += 1
	var y: float = 150.0
	index = 0
	while y < map_size.y + 40.0:
		placements.append(Vector2(14.0 + _hash01(index, 2, 5) * 12.0, y))
		placements.append(Vector2(map_size.x - 14.0 - _hash01(index, 3, 5) * 12.0, y))
		y += BORDER_TREE_STEP + 8.0
		index += 1
	placements.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for placement: Vector2 in placements:
		if zone_style == ZoneStyle.EAST and placement.x > 1700.0:
			continue
		var near_portal: bool = false
		for portal: DoorTrigger in portals:
			if portal.global_position.distance_to(placement) < 190.0:
				near_portal = true
				break
		if near_portal or _point_in_keep_out(placement, 40.0):
			continue
		var cell: Vector2i = _cell_of(placement)
		var tree_region: Rect2 = trees[floori(_hash01(cell.x, cell.y, 6) * trees.size())]
		_add_scenery(tree_region, placement, true)


func _point_in_keep_out(point: Vector2, margin: float) -> bool:
	for area: Rect2 in _keep_out:
		if area.grow(margin).has_point(point):
			return true
	return false


func _scatter_scenery() -> void:
	var config: Dictionary = _get_zone_config()
	var trees: Array = config["trees"]
	var decor: Array = config["decor"]
	var tree_chance: float = float(config["tree_chance"])
	var decor_chance: float = float(config["decor_chance"])
	# Primero los árboles (necesitan más hueco) y después la decoración.
	# Se deja libre la franja de los bordes, ya ocupada por el bosque.
	for y: int in range(3, _rows - 2):
		for x: int in range(2, _columns - 2):
			var cell: Vector2i = Vector2i(x, y)
			var base: Vector2 = _scatter_base(cell)
			if _hash01(x, y, 7) < tree_chance and _cell_is_free(cell) and _can_place_tree(cell, base):
				var tree_region: Rect2 = trees[floori(_hash01(x, y, 10) * trees.size())]
				_add_scenery(tree_region, base, true)
				_add_solid(base, Vector2(40.0, 22.0))
				_blocked_cells[cell] = true
	for y: int in range(3, _rows - 2):
		for x: int in range(2, _columns - 2):
			var cell: Vector2i = Vector2i(x, y)
			if not _cell_is_free(cell) or _hash01(x, y, 12) >= decor_chance:
				continue
			var base: Vector2 = _scatter_base(cell)
			var decor_name: String = str(decor[floori(_hash01(x, y, 11) * decor.size())])
			var is_tall: bool = TALL_DECOR.has(decor_name)
			if is_tall and not _can_place_tree(cell, base):
				continue
			_add_scenery(DECOR_REGIONS[decor_name], base, is_tall)
			if is_tall:
				_add_solid(base, Vector2(64.0, 24.0))
			_blocked_cells[cell] = true


func _scatter_base(cell: Vector2i) -> Vector2:
	var jitter: Vector2 = Vector2(
		(_hash01(cell.x, cell.y, 8) - 0.5) * 24.0,
		(_hash01(cell.x, cell.y, 9) - 0.5) * 16.0
	)
	return Vector2(cell) * TILE_SIZE + Vector2(24.0, 40.0) + jitter


## Los sólidos nuevos mantienen distancia entre sí y con caminos y zonas
## reservadas, así que siempre queda paso para el jugador.
func _can_place_tree(cell: Vector2i, base: Vector2) -> bool:
	for dy: int in range(-2, 1):
		for dx: int in range(-1, 2):
			var neighbor: Vector2i = cell + Vector2i(dx, dy)
			if not _in_map(neighbor) or not _cell_is_free(neighbor):
				return false
	if not _cell_is_free(cell + Vector2i.DOWN):
		return false
	return _far_from_solids(base, 132.0)


# --- Limpieza de marcadores ------------------------------------------------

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


func _add_tile(layer: TileMapLayer, world_position: Vector2, atlas_coords: Vector2i) -> void:
	layer.set_cell(_cell_of(world_position), VISUAL_SOURCE, atlas_coords)
