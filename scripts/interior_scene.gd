class_name InteriorScene
extends Node2D

const EDGE_MARGIN: float = 36.0
const INTERIOR_TILESET: TileSet = preload("res://resources/interior_tileset.tres")
const TILE_SIZE: int = 48
const ROOM_BUILDER_SOURCE_ID: int = 1
const FURNITURE_SOURCE_ID: int = 0
const EXIT_DOOR_REGION: Rect2 = Rect2(339, 417, 42, 63)
const BED_REGION: Rect2 = Rect2(384, 864, 96, 78)
const WALL_FACE_TOP: float = -64.0
const WALL_TOP_COLOR: Color = Color(0.16, 0.13, 0.18, 1.0)
const WALL_EDGE_COLOR: Color = Color(0.36, 0.29, 0.33, 1.0)
const WALL_THICKNESS: float = 32.0

## Recortes verificados de Interiors_free_48x48.png (fuente 0), a tamaño nativo.
const FURNITURE_REGIONS: Dictionary = {
	"shelf_books": Rect2(240, 672, 96, 96),
	"shelf_books2": Rect2(240, 768, 96, 96),
	"shelf_white": Rect2(96, 888, 96, 96),
	"shelf_small": Rect2(304, 888, 66, 96),
	"window_red": Rect2(342, 1170, 80, 64),
	"window_gray": Rect2(438, 1170, 80, 64),
	"frame_gold": Rect2(480, 1275, 36, 48),
	"frame_gold2": Rect2(540, 1275, 36, 48),
	"painting_1": Rect2(6, 3390, 39, 45),
	"painting_2": Rect2(54, 3390, 39, 45),
	"painting_3": Rect2(102, 3390, 39, 45),
	"painting_4": Rect2(6, 3486, 39, 45),
	"painting_5": Rect2(6, 3582, 39, 45),
	"world_map": Rect2(480, 3195, 96, 57),
	"plant_tall": Rect2(500, 2138, 56, 96),
	"plant_small": Rect2(578, 2164, 44, 72),
	"lamp_red": Rect2(678, 2481, 36, 51),
	"lamp_red2": Rect2(726, 2475, 36, 57),
	"floor_lamp": Rect2(528, 2661, 45, 75),
	"floor_lamp_blue": Rect2(624, 2712, 45, 99),
	"rug_blue": Rect2(636, 534, 120, 180),
	"rug_red": Rect2(342, 732, 180, 120),
	"rug_small": Rect2(543, 762, 72, 54),
	"rug_green": Rect2(540, 858, 72, 54),
	"rug_green_square": Rect2(489, 1353, 78, 84),
	"rug_sand": Rect2(9, 2022, 129, 84),
	"rug_slate": Rect2(144, 2022, 144, 84),
	"table_long": Rect2(351, 648, 114, 63),
	"stool": Rect2(291, 627, 42, 42),
	"desk": Rect2(246, 1749, 84, 75),
	"wardrobe": Rect2(342, 2316, 81, 117),
	"wardrobe_glass": Rect2(537, 2331, 81, 96),
	"dresser": Rect2(102, 2337, 84, 90),
	"pot": Rect2(3, 3204, 45, 48),
	"pot_gold": Rect2(51, 3204, 45, 48),
	"basket_greens": Rect2(3, 2568, 45, 51),
	"basket_fruit": Rect2(51, 2565, 42, 54),
	"side_table_plants": Rect2(576, 2478, 96, 66),
	"globe": Rect2(579, 3171, 39, 63),
	"fireplace": Rect2(192, 3300, 96, 72),
}

## Estilo de cada casa: suelo (bloque 3×2 de Room_Builder), fila de la pared
## (2 tiles de alto) y la decoración que se coloca sin bloquear caminos.
const INTERIOR_STYLES: Dictionary = {
	"house1": {
		"floor": Vector2i(11, 13), "wall_row": 11, "rug": "rug_red",
		"wall": ["window_red", "painting_2", "window_red"],
		"top": ["shelf_books", "plant_tall", "dresser", "lamp_red"],
		"corners": ["plant_small", "pot", "basket_fruit"],
	},
	"house2": {
		"floor": Vector2i(11, 7), "wall_row": 5, "rug": "rug_red",
		"wall": ["window_red", "frame_gold", "window_red"],
		"top": ["wardrobe", "plant_tall", "shelf_small", "lamp_red2"],
		"corners": ["plant_small", "basket_greens", "pot_gold"],
	},
	"house3": {
		"floor": Vector2i(11, 13), "wall_row": 7, "rug": "rug_blue",
		"wall": ["window_red", "world_map", "painting_1", "window_red"],
		"top": ["shelf_books", "shelf_books2", "side_table_plants", "plant_tall", "floor_lamp"],
		"corners": ["plant_small", "pot", "basket_fruit", "stool"],
	},
	"north_house1": {
		"floor": Vector2i(11, 13), "wall_row": 13, "rug": "rug_green_square",
		"wall": ["window_gray", "painting_5", "window_gray"],
		"top": ["shelf_books2", "plant_tall", "wardrobe_glass", "floor_lamp"],
		"corners": ["plant_small", "pot", "basket_greens"],
	},
	"east_house1": {
		"floor": Vector2i(11, 9), "wall_row": 9, "rug": "rug_blue",
		"wall": ["window_gray", "painting_3", "window_gray"],
		"top": ["shelf_white", "plant_tall", "dresser", "floor_lamp_blue"],
		"corners": ["plant_small", "pot_gold", "basket_fruit"],
	},
	"east_house2": {
		"floor": Vector2i(11, 7), "wall_row": 9, "rug": "rug_sand",
		"wall": ["window_gray", "frame_gold2", "window_gray"],
		"top": ["shelf_small", "plant_tall", "wardrobe", "lamp_red"],
		"corners": ["plant_small", "basket_greens", "pot"],
	},
	"west_house1": {
		"floor": Vector2i(11, 11), "wall_row": 17, "rug": "rug_slate",
		"wall": ["window_gray", "world_map", "window_gray"],
		"top": ["shelf_books", "globe", "shelf_books2", "floor_lamp"],
		"corners": ["plant_small", "pot", "stool"],
	},
	"northeast_house1": {
		"floor": Vector2i(11, 5), "wall_row": 15, "rug": "rug_green",
		"wall": ["window_red", "painting_4", "window_red"],
		"top": ["fireplace", "shelf_books2", "plant_tall", "lamp_red2"],
		"corners": ["plant_small", "pot_gold", "basket_greens"],
	},
}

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
	_apply_camera_framing(room_rect)
	get_viewport().size_changed.connect(_apply_camera_framing.bind(room_rect))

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
	backdrop.color = WALL_TOP_COLOR.darkened(0.35)
	ground.visible = false
	var style: Dictionary = _get_interior_style()

	_build_floor(room_rect, style.get("floor", Vector2i(11, 13)))
	_build_walls(room_rect, int(style.get("wall_row", 11)))

	var blockers: Array[Rect2] = _collect_layout_blockers(room_rect)
	_build_furniture_visuals(blockers)
	for visual_group_name: String in ["FloorDetails", "Walls", "Furniture"]:
		var visual_group: Node = get_node_or_null(visual_group_name)
		if visual_group != null:
			_replace_color_rects_recursive(visual_group, style)
	_add_exit_door_visual(room_rect)
	_decorate_room(room_rect, style, blockers)


func _get_interior_style() -> Dictionary:
	var source_path: String = scene_path if not scene_path.is_empty() else scene_file_path
	var key: String = source_path.get_file().get_basename()
	if INTERIOR_STYLES.has(key):
		return INTERIOR_STYLES[key]
	return INTERIOR_STYLES["house1"]


## Centra la habitación en pantalla: si es más pequeña que la vista, los
## límites de cámara se amplían a ambos lados en lugar de pegarla a una esquina.
func _apply_camera_framing(room_rect: Rect2) -> void:
	var content: Rect2 = Rect2(
		room_rect.position + Vector2(0.0, WALL_FACE_TOP - 16.0),
		room_rect.size + Vector2(0.0, 16.0 - WALL_FACE_TOP)
	)
	var view_size: Vector2 = get_viewport_rect().size
	var limits: Rect2 = content
	if content.size.x < view_size.x:
		limits = limits.grow_individual((view_size.x - content.size.x) / 2.0, 0.0, (view_size.x - content.size.x) / 2.0, 0.0)
	if content.size.y < view_size.y:
		limits = limits.grow_individual(0.0, (view_size.y - content.size.y) / 2.0, 0.0, (view_size.y - content.size.y) / 2.0)
	player.set_camera_limits(Rect2i(
		Vector2i(floori(limits.position.x), floori(limits.position.y)),
		Vector2i(ceili(limits.size.x), ceili(limits.size.y))
	))


func _build_floor(room_rect: Rect2, floor_origin: Vector2i) -> void:
	var floor_layer: TileMapLayer = TileMapLayer.new()
	floor_layer.name = "InteriorFloorTiles"
	floor_layer.tile_set = INTERIOR_TILESET
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_layer.position = room_rect.position
	_set_interior_visual_order(floor_layer, -5)
	add_child(floor_layer)

	# Se recorta a celdas completas: el resto queda bajo el muro de 32 px.
	var tile_columns: int = floori(room_rect.size.x / float(TILE_SIZE))
	var tile_rows: int = floori(room_rect.size.y / float(TILE_SIZE))
	for y: int in range(tile_rows):
		for x: int in range(tile_columns):
			# Los suelos del atlas son bloques 3×2 que encajan sin costuras.
			floor_layer.set_cell(
				Vector2i(x, y),
				ROOM_BUILDER_SOURCE_ID,
				floor_origin + Vector2i(posmod(x, 3), posmod(y, 2))
			)


## Pared superior con frontal de dos tiles (sin escalar) y remates oscuros
## nítidos en los laterales, la parte inferior y el borde del techo.
func _build_walls(room_rect: Rect2, wall_row: int) -> void:
	var walls_root: Node2D = Node2D.new()
	walls_root.name = "InteriorWallVisuals"
	add_child(walls_root)

	var face_left: float = room_rect.position.x + WALL_THICKNESS
	var face_right: float = room_rect.end.x - WALL_THICKNESS
	var face_top: float = room_rect.position.y + WALL_FACE_TOP
	var x: float = face_left
	while x < face_right:
		for row_offset: int in range(2):
			var tile: Sprite2D = _make_sprite(
				ROOM_BUILDER_SOURCE_ID,
				Rect2(48, (wall_row + row_offset) * TILE_SIZE, TILE_SIZE, TILE_SIZE)
			)
			if tile == null:
				return
			tile.centered = false
			tile.position = to_local(Vector2(x, face_top + row_offset * TILE_SIZE))
			_set_interior_visual_order(tile, -4)
			walls_root.add_child(tile)
		x += TILE_SIZE

	var top: float = room_rect.position.y + WALL_FACE_TOP - 24.0
	var bands: Array[Rect2] = [
		Rect2(room_rect.position.x, top, room_rect.size.x, room_rect.position.y + WALL_FACE_TOP - top),
		Rect2(room_rect.position.x, top, WALL_THICKNESS, room_rect.end.y - top),
		Rect2(room_rect.end.x - WALL_THICKNESS, top, WALL_THICKNESS, room_rect.end.y - top),
		Rect2(room_rect.position.x, room_rect.end.y - WALL_THICKNESS, room_rect.size.x, WALL_THICKNESS),
	]
	for band: Rect2 in bands:
		_add_wall_band(walls_root, band)


func _add_wall_band(parent_node: Node2D, band: Rect2) -> void:
	var edge: ColorRect = ColorRect.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.color = WALL_EDGE_COLOR
	edge.position = to_local(band.position)
	edge.size = band.size
	_set_interior_visual_order(edge, -3)
	parent_node.add_child(edge)

	var fill: ColorRect = ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = WALL_TOP_COLOR
	fill.position = to_local(band.position + Vector2(4.0, 4.0))
	fill.size = band.size - Vector2(8.0, 8.0)
	_set_interior_visual_order(fill, -3)
	parent_node.add_child(fill)


## Zonas que la decoración no puede ocupar: muebles con colisión, NPCs,
## camas interactivas, la entrada y el pasillo central de la puerta.
func _collect_layout_blockers(room_rect: Rect2) -> Array[Rect2]:
	var blockers: Array[Rect2] = []
	var center_x: float = room_rect.get_center().x
	blockers.append(Rect2(center_x - 64.0, room_rect.position.y + WALL_THICKNESS + 72.0, 128.0, room_rect.size.y))
	blockers.append(Rect2(exit_door.global_position - Vector2(90.0, 170.0), Vector2(180.0, 220.0)))
	blockers.append(Rect2(entry_position - Vector2(70.0, 90.0), Vector2(140.0, 150.0)))
	for node: Node in find_children("*", "", true, false):
		if node is NPC:
			var npc_position: Vector2 = (node as Node2D).global_position
			blockers.append(Rect2(npc_position - Vector2(64.0, 110.0), Vector2(128.0, 170.0)))
		elif node is InteractableProp:
			var prop_position: Vector2 = (node as Node2D).global_position
			blockers.append(Rect2(prop_position - Vector2(90.0, 70.0), Vector2(180.0, 140.0)))
		elif node is CollisionShape2D and str(node.get_path()).contains("/Furniture/"):
			var shape_node: CollisionShape2D = node as CollisionShape2D
			var rect_shape: RectangleShape2D = shape_node.shape as RectangleShape2D
			if rect_shape != null:
				var size: Vector2 = rect_shape.size * shape_node.global_scale.abs()
				blockers.append(Rect2(shape_node.global_position - size / 2.0, size).grow(56.0))
	return blockers


func _build_furniture_visuals(blockers: Array[Rect2]) -> void:
	var furniture: Node = get_node_or_null("Furniture")
	if furniture == null:
		return
	for child: Node in furniture.get_children():
		if child is InteractableProp or not child is Node2D:
			continue
		var body: Node2D = child as Node2D
		var lower_name: String = str(body.name).to_lower()
		if lower_name == "bed":
			_add_furniture_sprite(BED_REGION, body.global_position, 0)
			_add_furniture_sprite(
				FURNITURE_REGIONS["lamp_red"],
				body.global_position + Vector2(72.0, -14.0),
				0
			)
		elif lower_name.contains("study"):
			_add_furniture_sprite(FURNITURE_REGIONS["desk"], body.global_position, 0)
			_add_furniture_sprite(FURNITURE_REGIONS["stool"], body.global_position + Vector2(0.0, 52.0), 0)
		elif lower_name.contains("table"):
			_add_furniture_sprite(FURNITURE_REGIONS["table_long"], body.global_position, 0)
			_add_furniture_sprite(FURNITURE_REGIONS["stool"], body.global_position + Vector2(-34.0, 50.0), 0)
			_add_furniture_sprite(FURNITURE_REGIONS["stool"], body.global_position + Vector2(34.0, 50.0), 0)
			if lower_name.contains("work"):
				_add_furniture_sprite(FURNITURE_REGIONS["basket_greens"], body.global_position + Vector2(-28.0, -22.0), 1)
		else:
			continue
		for rect_node: Node in body.find_children("*", "ColorRect", true, false):
			(rect_node as ColorRect).visible = false
	# Las camas funcionales también reservan su hueco.
	for node: Node in find_children("*", "InteractableProp", true, false):
		blockers.append(Rect2((node as Node2D).global_position - Vector2(70.0, 60.0), Vector2(140.0, 120.0)))


func _add_furniture_sprite(region: Rect2, global_center: Vector2, layer: int) -> Sprite2D:
	var sprite: Sprite2D = _make_sprite(FURNITURE_SOURCE_ID, region)
	if sprite == null:
		return null
	# Esquina en píxel entero: evita medios píxeles en sprites de tamaño impar.
	sprite.centered = false
	sprite.position = (to_local(global_center) - region.size / 2.0).round()
	_set_interior_visual_order(sprite, layer)
	add_child(sprite)
	return sprite


func _make_sprite(source_id: int, region: Rect2) -> Sprite2D:
	var texture: AtlasTexture = _make_atlas_texture(source_id, region)
	if texture == null:
		return null
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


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


## Los ColorRect de marcador se ocultan; la alfombra se sustituye por una
## alfombra del atlas a tamaño nativo, centrada en el mismo sitio.
func _replace_color_rects_recursive(node: Node, style: Dictionary) -> void:
	for child: Node in node.get_children():
		if child == ground or child.name == "Backdrop":
			continue
		if child is ColorRect:
			var color_rect: ColorRect = child as ColorRect
			if color_rect.name == "Rug":
				var rug_name: String = str(style.get("rug", "rug_red"))
				_add_furniture_sprite(FURNITURE_REGIONS[rug_name], color_rect.get_global_rect().get_center(), -2)
			elif color_rect.name == "HearthGlow":
				_add_furniture_sprite(FURNITURE_REGIONS["rug_small"], color_rect.get_global_rect().get_center(), -2)
			color_rect.visible = false
		elif not child is InteractableProp:
			_replace_color_rects_recursive(child, style)


## Cuadros y ventanas en el frontal de la pared, muebles pegados a ella y
## plantas o cestas en las esquinas. Solo los muebles grandes tienen colisión
## (en su base), y nunca se colocan sobre los huecos de paso.
func _decorate_room(room_rect: Rect2, style: Dictionary, blockers: Array[Rect2]) -> void:
	var inner_left: float = room_rect.position.x + WALL_THICKNESS
	var inner_right: float = room_rect.end.x - WALL_THICKNESS
	var inner_width: float = inner_right - inner_left

	var wall_items: Array = style.get("wall", [])
	for index: int in range(wall_items.size()):
		var fraction: float = (float(index) + 0.5) / float(wall_items.size())
		var region: Rect2 = FURNITURE_REGIONS[wall_items[index]]
		var center: Vector2 = Vector2(
			inner_left + inner_width * fraction,
			room_rect.position.y + WALL_FACE_TOP + 44.0
		)
		_add_furniture_sprite(region, center, -1)

	var wall_line: float = room_rect.position.y + WALL_THICKNESS
	var top_items: Array = style.get("top", [])
	var slot_count: int = maxi(1, floori(inner_width / 64.0))
	var placed_count: int = 0
	var leftovers: Array = []
	for item_name: Variant in top_items:
		var region: Rect2 = FURNITURE_REGIONS[item_name]
		# Alterna izquierda/derecha para repartir los muebles por la pared.
		var from_left: bool = placed_count % 2 == 0
		var item_placed: bool = false
		for step: int in range(slot_count):
			var slot: int = step if from_left else slot_count - 1 - step
			var center_x: float = inner_left + 40.0 + slot * (inner_width - 80.0) / float(maxi(1, slot_count - 1))
			var rect: Rect2 = Rect2(Vector2(center_x - region.size.x / 2.0, wall_line + 4.0), region.size)
			if _try_place_decor(rect, region, blockers, room_rect, true):
				item_placed = true
				placed_count += 1
				break
		if not item_placed:
			leftovers.append(item_name)

	# Lo que no cabe junto a la pared superior se apoya en las laterales.
	var side_index: int = 0
	for item_name: Variant in leftovers:
		var region: Rect2 = FURNITURE_REGIONS[item_name]
		var y: float = wall_line + 120.0
		var placed: bool = false
		while y + region.size.y < room_rect.end.y - WALL_THICKNESS - 40.0 and not placed:
			for side: int in [side_index % 2, (side_index + 1) % 2]:
				var x: float = inner_left + 4.0 if side == 0 else inner_right - 4.0 - region.size.x
				if _try_place_decor(Rect2(Vector2(x, y), region.size), region, blockers, room_rect, true):
					placed = true
					side_index += 1
					break
			y += 48.0

	var corner_items: Array = style.get("corners", [])
	var corner_points: Array[Vector2] = [
		Vector2(inner_left + 34.0, room_rect.end.y - WALL_THICKNESS - 40.0),
		Vector2(inner_right - 34.0, room_rect.end.y - WALL_THICKNESS - 40.0),
		Vector2(inner_left + 34.0, room_rect.get_center().y + 40.0),
		Vector2(inner_right - 34.0, room_rect.get_center().y + 40.0),
	]
	for index: int in range(mini(corner_items.size(), corner_points.size())):
		var region: Rect2 = FURNITURE_REGIONS[corner_items[index]]
		var rect: Rect2 = Rect2(corner_points[index] - region.size / 2.0, region.size)
		_try_place_decor(rect, region, blockers, room_rect, region.size.y > 56.0)


func _try_place_decor(
	rect: Rect2,
	region: Rect2,
	blockers: Array[Rect2],
	room_rect: Rect2,
	solid: bool
) -> bool:
	var inner: Rect2 = room_rect.grow(-WALL_THICKNESS + 2.0)
	if not inner.encloses(rect):
		return false
	for blocker: Rect2 in blockers:
		if blocker.intersects(rect):
			return false
	_add_furniture_sprite(region, rect.get_center(), 0)
	blockers.append(rect.grow(12.0))
	if solid:
		var body: StaticBody2D = StaticBody2D.new()
		body.name = "DecorCollision"
		var shape: CollisionShape2D = CollisionShape2D.new()
		var box: RectangleShape2D = RectangleShape2D.new()
		var base_height: float = minf(28.0, rect.size.y * 0.5)
		box.size = Vector2(maxf(24.0, rect.size.x - 12.0), base_height)
		shape.shape = box
		body.add_child(shape)
		body.position = to_local(Vector2(rect.get_center().x, rect.end.y - base_height / 2.0))
		add_child(body)
	return true


func _set_interior_visual_order(item: CanvasItem, layer: int) -> void:
	item.visible = true
	item.modulate = Color.WHITE
	item.z_as_relative = false
	item.z_index = layer


func _add_exit_door_visual(room_rect: Rect2) -> void:
	var placeholder: ColorRect = exit_door.get_node_or_null("Visual") as ColorRect
	if placeholder != null:
		placeholder.visible = false

	# Puerta encajada en el muro inferior.
	var door_center: Vector2 = Vector2(exit_door.global_position.x, room_rect.end.y - WALL_THICKNESS / 2.0)
	var door_sprite: Sprite2D = _add_furniture_sprite(EXIT_DOOR_REGION, door_center + Vector2(0.0, -8.0), -2)
	if door_sprite != null:
		door_sprite.name = "ExitDoorSprite"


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
