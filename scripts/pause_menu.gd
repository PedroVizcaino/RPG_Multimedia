class_name PauseMenu
extends CanvasLayer

signal opened
signal closed
signal save_completed(success: bool)

const MAX_PARTY_SIZE: int = 6

const TAB_MAP: StringName = &"map"
const TAB_MISSION: StringName = &"mission"
const TAB_PARTY: StringName = &"party"
const TAB_INVENTORY: StringName = &"inventory"
const TAB_QUIT: StringName = &"quit"

@onready var portrait_rect: TextureRect = %Portrait
@onready var name_label: Label = %NameLabel
@onready var level_label: Label = %LevelLabel
@onready var type_label: Label = %TypeLabel
@onready var level_row: HBoxContainer = %LevelRow
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_label: Label = %HpLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_label: Label = %ExpLabel
@onready var stats_hp_label: Label = %StatsHpLabel
@onready var stats_atk_label: Label = %StatsAtkLabel
@onready var stats_def_label: Label = %StatsDefLabel
@onready var status_label: Label = %StatusLabel
@onready var content_container: VBoxContainer = %ContentContainer
@onready var map_button: Button = %MapButton
@onready var mission_button: Button = %MissionButton
@onready var party_button: Button = %PartyButton
@onready var inventory_button: Button = %InventoryButton
@onready var save_button: Button = %SaveButton
@onready var quit_button: Button = %QuitButton

var is_open: bool = false

var _state: GameStateData
var _player: Player
var _active_tab: StringName = TAB_MAP
var _can_open: Callable = Callable()
var _minimap: ColorRect
var _map_marker: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_state = get_node_or_null("/root/GameState") as GameStateData

	if _state != null:
		if not _state.inventory_changed.is_connected(_on_inventory_changed):
			_state.inventory_changed.connect(_on_inventory_changed)
		if not _state.player_stats_changed.is_connected(_on_player_stats_changed):
			_state.player_stats_changed.connect(_on_player_stats_changed)
		if not _state.mission_progress_changed.is_connected(_on_mission_progress_changed):
			_state.mission_progress_changed.connect(_on_mission_progress_changed)

	map_button.pressed.connect(_show_map)
	mission_button.pressed.connect(_show_mission)
	party_button.pressed.connect(_show_party)
	inventory_button.pressed.connect(_show_inventory)
	save_button.pressed.connect(_save_game)
	quit_button.pressed.connect(_show_quit_confirmation)


func setup(p_player: Player, p_can_open: Callable) -> void:
	_player = p_player
	_can_open = p_can_open
	_update_profile()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return

	if is_open:
		close_menu()
	elif _can_open.is_valid() and bool(_can_open.call()):
		open_menu()
	else:
		return

	get_viewport().set_input_as_handled()


func open_menu() -> void:
	if is_open:
		return
	if _can_open.is_valid() and not bool(_can_open.call()):
		return

	is_open = true
	visible = true
	get_tree().paused = true
	status_label.text = "Escape para volver al juego."
	_update_profile()
	_show_map()
	map_button.grab_focus()
	opened.emit()


func close_menu() -> void:
	if not is_open:
		return

	is_open = false
	visible = false
	get_tree().paused = false
	get_viewport().gui_release_focus()
	closed.emit()


func _exit_tree() -> void:
	if is_open:
		get_tree().paused = false


func _process(_delta: float) -> void:
	if is_open and _active_tab == TAB_MAP:
		_update_map_marker()


func _update_profile() -> void:
	var player_data: BattlerData = _state.player_data if _state != null else null

	if player_data == null:
		name_label.text = "Sin datos"
		level_label.text = "Nivel --"
		type_label.text = "Tipo: --"
		hp_bar.max_value = 1.0
		hp_bar.value = 0.0
		hp_label.text = "HP: -- / --"
		exp_bar.max_value = 1.0
		exp_bar.value = 0.0
		exp_label.text = "EXP: -- / --"
		stats_hp_label.text = "Vida: --"
		stats_atk_label.text = "Ataque: --"
		stats_def_label.text = "Defensa: --"
		portrait_rect.texture = null
		portrait_rect.visible = false
		return

	var current_hp: int = player_data.get_current_hp()
	name_label.text = player_data.battler_name
	level_label.text = "Nivel %d" % player_data.level
	type_label.text = "Tipo: %s" % ElementTypes.get_type_name(player_data.element_type)
	_set_profile_badge(player_data.element_type)
	portrait_rect.texture = player_data.portrait
	portrait_rect.visible = player_data.portrait != null
	UIStyle.apply_hp_bar(hp_bar, current_hp, player_data.max_hp)
	hp_label.text = "HP: %d / %d" % [current_hp, player_data.max_hp]

	var exp_requirement: int = maxi(1, player_data.exp_to_next_level)
	var current_exp: int = clampi(player_data.current_exp, 0, exp_requirement)
	exp_bar.max_value = float(exp_requirement)
	exp_bar.value = float(current_exp)
	exp_label.text = "EXP: %d / %d (Faltan %d)" % [
		current_exp,
		exp_requirement,
		player_data.get_remaining_exp(),
	]
	stats_hp_label.text = "Vida: %d" % player_data.max_hp
	stats_atk_label.text = "Ataque: %d" % player_data.attack
	stats_def_label.text = "Defensa: %d" % player_data.defense


func _set_profile_badge(element_type: int) -> void:
	for child: Node in level_row.get_children():
		if child != level_label and child != type_label:
			child.queue_free()
	level_row.add_child(UIStyle.make_element_badge(element_type, 13))


func _on_player_stats_changed() -> void:
	_update_profile()
	if not is_open:
		return
	if _active_tab == TAB_PARTY:
		_show_party()
	elif _active_tab == TAB_INVENTORY:
		_show_inventory()


func _on_inventory_changed() -> void:
	if is_open and _active_tab == TAB_INVENTORY:
		_show_inventory()


func _on_mission_progress_changed() -> void:
	if is_open and _active_tab == TAB_MISSION:
		_show_mission()


func _show_map() -> void:
	_active_tab = TAB_MAP
	_clear_content()
	_add_content_title("Mapa")

	var inside: bool = _state != null and _state.is_interior
	var zone_label: Label = Label.new()
	zone_label.text = "Zona: %s%s" % [_get_zone_name(), " (interior)" if inside else ""]
	content_container.add_child(zone_label)

	_minimap = ColorRect.new()
	_minimap.name = "Minimap"
	_minimap.custom_minimum_size = Vector2(300.0, 200.0)
	_minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_minimap.color = _get_minimap_background(inside)
	_minimap.clip_contents = true
	content_container.add_child(_minimap)

	if inside:
		_draw_interior_minimap(_minimap)
	else:
		_draw_exterior_minimap(_minimap)

	_map_marker = ColorRect.new()
	_map_marker.name = "PlayerMarker"
	_map_marker.color = Color(1.0, 0.28, 0.20, 1.0)
	_map_marker.size = Vector2(14.0, 14.0)
	_map_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.add_child(_map_marker)

	var help_label: Label = Label.new()
	help_label.text = "● Posición aproximada en el interior" if inside else "● Posición aproximada del protagonista"
	help_label.add_theme_font_size_override("font_size", 14)
	content_container.add_child(help_label)

	_update_map_marker()
	call_deferred("_update_map_marker")


func _show_mission() -> void:
	_active_tab = TAB_MISSION
	_clear_content()
	if _state == null:
		_add_content_title("Misión")
		_add_message("No hay datos de misión disponibles.")
		return

	var mission: Dictionary = _state.get_mission_status()
	_add_content_title(str(mission.get("title", "Misión principal")))

	var objective_panel: PanelContainer = PanelContainer.new()
	objective_panel.theme_type_variation = &"InnerPanel"
	objective_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_container.add_child(objective_panel)

	var objective_margin: MarginContainer = MarginContainer.new()
	objective_margin.add_theme_constant_override("margin_left", 12)
	objective_margin.add_theme_constant_override("margin_top", 10)
	objective_margin.add_theme_constant_override("margin_right", 12)
	objective_margin.add_theme_constant_override("margin_bottom", 10)
	objective_panel.add_child(objective_margin)

	var objective_layout: VBoxContainer = VBoxContainer.new()
	objective_layout.add_theme_constant_override("separation", 6)
	objective_margin.add_child(objective_layout)

	var objective_heading: Label = Label.new()
	objective_heading.text = "Objetivo actual"
	objective_heading.theme_type_variation = &"HeaderLabel"
	objective_heading.add_theme_font_size_override("font_size", 19)
	objective_layout.add_child(objective_heading)

	var objective_text: Label = Label.new()
	objective_text.text = str(mission.get("current_objective", ""))
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_layout.add_child(objective_text)

	var steps: Variant = mission.get("steps", [])
	if steps is Array:
		for step_value: Variant in steps as Array:
			if not (step_value is Dictionary):
				continue
			var step: Dictionary = step_value as Dictionary
			var completed: bool = bool(step.get("completed", false))
			var step_label: Label = Label.new()
			step_label.text = "%s %s" % [
				"[✓]" if completed else "[ ]",
				str(step.get("text", "")),
			]
			step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if completed:
				step_label.add_theme_color_override("font_color", Color(0.55, 0.82, 0.62, 1.0))
			content_container.add_child(step_label)


func _draw_exterior_minimap(minimap: ColorRect) -> void:
	var scene_path: String = SceneManagerData.WORLD_SCENE
	if _state != null:
		scene_path = _state.current_scene_path

	match scene_path:
		SceneManagerData.NORTH_ZONE_SCENE:
			_draw_north_minimap(minimap)
		SceneManagerData.EAST_ZONE_SCENE:
			_draw_east_minimap(minimap)
		SceneManagerData.WEST_ZONE_SCENE:
			_draw_west_minimap(minimap)
		SceneManagerData.NORTHEAST_ZONE_SCENE:
			_draw_northeast_minimap(minimap)
		_:
			_draw_world_minimap(minimap)


func _draw_world_minimap(minimap: ColorRect) -> void:
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.08, 0.47, 0.82, 0.07))
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.31, 0.12, 0.06, 0.38))
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.84, 0.47, 0.06, 0.37))
	_add_minimap_patch(minimap, Color(0.22, 0.40, 0.24, 1.0), Rect2(0.76, 0.74, 0.20, 0.20))


func _draw_north_minimap(minimap: ColorRect) -> void:
	_add_minimap_patch(minimap, Color(0.30, 0.38, 0.36, 1.0), Rect2(0.0, 0.0, 1.0, 0.16))
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.47, 0.12, 0.06, 0.82))
	_add_minimap_patch(minimap, Color(0.12, 0.24, 0.15, 1.0), Rect2(0.08, 0.38, 0.18, 0.22))
	_add_minimap_patch(minimap, Color(0.12, 0.24, 0.15, 1.0), Rect2(0.70, 0.58, 0.18, 0.20))
	_add_minimap_patch(minimap, Color(0.62, 0.36, 0.28, 1.0), Rect2(0.22, 0.20, 0.13, 0.10))


func _draw_east_minimap(minimap: ColorRect) -> void:
	_add_minimap_patch(minimap, Color(0.20, 0.40, 0.55, 1.0), Rect2(0.92, 0.0, 0.08, 1.0))
	_add_minimap_patch(minimap, Color(0.66, 0.60, 0.42, 1.0), Rect2(0.86, 0.0, 0.06, 1.0))
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.05, 0.45, 0.81, 0.07))
	_add_minimap_patch(minimap, Color(0.32, 0.45, 0.62, 1.0), Rect2(0.20, 0.24, 0.12, 0.10))
	_add_minimap_patch(minimap, Color(0.52, 0.46, 0.28, 1.0), Rect2(0.56, 0.20, 0.12, 0.10))
	_add_minimap_patch(minimap, Color(0.14, 0.28, 0.16, 1.0), Rect2(0.72, 0.60, 0.16, 0.18))


func _draw_west_minimap(minimap: ColorRect) -> void:
	_add_minimap_patch(minimap, Color(0.38, 0.39, 0.45, 1.0), Rect2(0.08, 0.08, 0.84, 0.84))
	_add_minimap_patch(minimap, Color(0.56, 0.48, 0.34, 1.0), Rect2(0.86, 0.47, 0.09, 0.07))
	_add_minimap_patch(minimap, Color(0.25, 0.26, 0.31, 1.0), Rect2(0.16, 0.20, 0.17, 0.14))
	_add_minimap_patch(minimap, Color(0.25, 0.26, 0.31, 1.0), Rect2(0.62, 0.64, 0.18, 0.16))
	_add_minimap_patch(minimap, Color(0.68, 0.54, 0.25, 1.0), Rect2(0.42, 0.48, 0.07, 0.07))


func _draw_northeast_minimap(minimap: ColorRect) -> void:
	_add_minimap_patch(minimap, Color(0.32, 0.29, 0.43, 1.0), Rect2(0.08, 0.08, 0.84, 0.84))
	_add_minimap_patch(minimap, Color(0.50, 0.47, 0.60, 1.0), Rect2(0.15, 0.14, 0.70, 0.13))
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.08, 0.47, 0.84, 0.07))
	_add_minimap_patch(minimap, Color(0.58, 0.47, 0.32, 1.0), Rect2(0.47, 0.19, 0.06, 0.70))
	_add_minimap_patch(minimap, Color(0.63, 0.42, 0.30, 1.0), Rect2(0.68, 0.62, 0.16, 0.18))


func _add_minimap_patch(minimap: ColorRect, color: Color, rect: Rect2) -> void:
	var patch: ColorRect = ColorRect.new()
	patch.color = color
	patch.anchor_left = rect.position.x
	patch.anchor_top = rect.position.y
	patch.anchor_right = rect.end.x
	patch.anchor_bottom = rect.end.y
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(patch)


func _draw_interior_minimap(minimap: ColorRect) -> void:
	var room_floor: ColorRect = ColorRect.new()
	room_floor.color = Color(0.30, 0.24, 0.18, 1.0)
	room_floor.anchor_left = 0.08
	room_floor.anchor_top = 0.08
	room_floor.anchor_right = 0.92
	room_floor.anchor_bottom = 0.84
	room_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(room_floor)

	var furniture: ColorRect = ColorRect.new()
	furniture.color = Color(0.48, 0.38, 0.26, 1.0)
	furniture.anchor_left = 0.16
	furniture.anchor_top = 0.18
	furniture.anchor_right = 0.38
	furniture.anchor_bottom = 0.34
	furniture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(furniture)

	var exit_door: ColorRect = ColorRect.new()
	exit_door.color = Color(0.68, 0.48, 0.24, 1.0)
	exit_door.anchor_left = 0.42
	exit_door.anchor_top = 0.84
	exit_door.anchor_right = 0.58
	exit_door.anchor_bottom = 0.95
	exit_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(exit_door)

	var exit_label: Label = Label.new()
	exit_label.text = "Salida"
	exit_label.add_theme_font_size_override("font_size", 12)
	exit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exit_label.anchor_left = 0.35
	exit_label.anchor_top = 0.72
	exit_label.anchor_right = 0.65
	exit_label.anchor_bottom = 0.83
	exit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(exit_label)


func _update_map_marker() -> void:
	if not is_instance_valid(_minimap) or not is_instance_valid(_map_marker) or not is_instance_valid(_player):
		return
	if _minimap.size.x <= 0.0 or _minimap.size.y <= 0.0:
		return

	var map_rect: Rect2 = _get_map_rect()
	if map_rect.size.x <= 0.0 or map_rect.size.y <= 0.0:
		return

	var relative_position: Vector2 = _player.global_position - map_rect.position
	var normalized_position: Vector2 = Vector2(
		clampf(relative_position.x / map_rect.size.x, 0.0, 1.0),
		clampf(relative_position.y / map_rect.size.y, 0.0, 1.0)
	)
	_map_marker.position = normalized_position * _minimap.size - _map_marker.size * 0.5


func _show_party() -> void:
	_active_tab = TAB_PARTY
	_clear_content()
	_add_content_title("Equipo")

	var party: Array[BattlerData] = []
	if _state != null:
		party = _state.party

	if party.is_empty():
		_add_message("No hay miembros en el equipo.")
	else:
		var visible_members: int = mini(party.size(), MAX_PARTY_SIZE)
		for index: int in range(visible_members):
			_add_party_member(party[index])

	_add_message("Miembros: %d / %d" % [mini(party.size(), MAX_PARTY_SIZE), MAX_PARTY_SIZE])


func _add_party_member(member: BattlerData) -> void:
	if member == null:
		return

	var member_panel: PanelContainer = PanelContainer.new()
	member_panel.theme_type_variation = &"InnerPanel"
	member_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_container.add_child(member_panel)

	var member_layout: HBoxContainer = HBoxContainer.new()
	member_layout.add_theme_constant_override("separation", 14)
	member_panel.add_child(member_layout)

	if member.portrait != null:
		member_layout.add_child(UIStyle.make_portrait_frame(member.portrait, 64.0))

	var member_details: VBoxContainer = VBoxContainer.new()
	member_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	member_details.add_theme_constant_override("separation", 4)
	member_layout.add_child(member_details)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	member_details.add_child(name_row)

	var member_name: Label = Label.new()
	member_name.text = "%s  ·  Nivel %d" % [member.battler_name, member.level]
	member_name.add_theme_color_override("font_color", UIStyle.GOLD_LIGHT)
	member_name.add_theme_font_size_override("font_size", 19)
	name_row.add_child(member_name)
	name_row.add_child(UIStyle.make_element_badge(member.element_type, 12))

	var current_hp: int = member.get_current_hp()
	var hp_value: Label = Label.new()
	hp_value.theme_type_variation = &"SubtleLabel"
	hp_value.text = "Vida %d/%d   ·   Ataque %d   ·   Defensa %d" % [
		current_hp,
		member.max_hp,
		member.attack,
		member.defense,
	]
	member_details.add_child(hp_value)

	var member_hp_bar: ProgressBar = ProgressBar.new()
	member_hp_bar.custom_minimum_size = Vector2(0.0, 18.0)
	member_hp_bar.show_percentage = false
	member_details.add_child(member_hp_bar)
	UIStyle.apply_hp_bar(member_hp_bar, current_hp, member.max_hp)

	var exp_requirement: int = maxi(1, member.exp_to_next_level)
	var current_exp: int = clampi(member.current_exp, 0, exp_requirement)
	var member_exp_label: Label = Label.new()
	member_exp_label.theme_type_variation = &"SubtleLabel"
	member_exp_label.text = "EXP: %d / %d (Faltan %d)" % [
		current_exp,
		exp_requirement,
		member.get_remaining_exp(),
	]
	member_exp_label.add_theme_font_size_override("font_size", 13)
	member_details.add_child(member_exp_label)

	var member_exp_bar: ProgressBar = ProgressBar.new()
	member_exp_bar.theme_type_variation = &"ExpBar"
	member_exp_bar.custom_minimum_size = Vector2(0.0, 14.0)
	member_exp_bar.max_value = float(exp_requirement)
	member_exp_bar.value = float(current_exp)
	member_exp_bar.show_percentage = false
	member_details.add_child(member_exp_bar)


func _show_inventory() -> void:
	_active_tab = TAB_INVENTORY
	_clear_content()
	_add_content_title("Inventario")

	var inventory: Array[ItemData] = []
	if _state != null:
		inventory = _state.inventory

	if inventory.is_empty():
		_add_message("No llevas objetos.")
		return

	var party: Array[BattlerData] = []
	if _state != null:
		party = _state.party
	var default_target: BattlerData = _state.player_data if _state != null else null

	for item: ItemData in inventory:
		if item == null:
			continue

		var item_panel: PanelContainer = PanelContainer.new()
		item_panel.theme_type_variation = &"InnerPanel"
		item_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content_container.add_child(item_panel)

		var item_row: HBoxContainer = HBoxContainer.new()
		item_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_row.add_theme_constant_override("separation", 12)
		item_panel.add_child(item_row)

		var item_details: VBoxContainer = VBoxContainer.new()
		item_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_row.add_child(item_details)

		var item_name: Label = Label.new()
		item_name.text = "%s  x%d" % [item.item_name, item.quantity]
		item_name.add_theme_color_override("font_color", UIStyle.GOLD_LIGHT)
		item_details.add_child(item_name)

		var description: Label = Label.new()
		description.text = item.description
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.theme_type_variation = &"SubtleLabel"
		description.add_theme_font_size_override("font_size", 14)
		item_details.add_child(description)

		var use_button: Button = Button.new()
		use_button.text = "Usar"
		use_button.custom_minimum_size = Vector2(84.0, 0.0)
		var target_selector: OptionButton = null
		if party.size() > 1:
			target_selector = OptionButton.new()
			target_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for member: BattlerData in party:
				target_selector.add_item("%s (%d/%d HP)" % [
					member.battler_name,
					member.get_current_hp(),
					member.max_hp,
				])
				target_selector.set_item_metadata(target_selector.item_count - 1, member)
			target_selector.select(0)
			item_row.add_child(target_selector)

		var has_missing_hp: bool = false
		for member: BattlerData in party:
			if member != null and member.get_current_hp() < member.max_hp:
				has_missing_hp = true
				break
		use_button.disabled = item.quantity <= 0 or not has_missing_hp
		if target_selector != null:
			target_selector.item_selected.connect(
				_on_inventory_target_selected.bind(target_selector, item, use_button)
			)
			_on_inventory_target_selected(target_selector.selected, target_selector, item, use_button)
			use_button.pressed.connect(_use_item_with_selector.bind(item, target_selector))
		else:
			use_button.pressed.connect(_use_item.bind(item, default_target))
		item_row.add_child(use_button)


func _use_item(item: ItemData, target: BattlerData) -> void:
	if _state == null or item == null:
		return

	var healed: int = _state.use_item(item, target)
	if healed <= 0:
		status_label.text = "No puedes usar %s ahora mismo." % item.item_name
		return

	var target_name: String = target.battler_name if target != null else "el equipo"
	status_label.text = "%s: %s recuperó %d HP." % [item.item_name, target_name, healed]


func _use_item_with_selector(item: ItemData, target_selector: OptionButton) -> void:
	if target_selector.item_count == 0:
		return
	var target: Variant = target_selector.get_item_metadata(target_selector.selected)
	if target is BattlerData:
		_use_item(item, target as BattlerData)


func _on_inventory_target_selected(
	index: int,
	target_selector: OptionButton,
	item: ItemData,
	use_button: Button
) -> void:
	var target: Variant = target_selector.get_item_metadata(index)
	if target is BattlerData:
		var member: BattlerData = target as BattlerData
		use_button.disabled = item.quantity <= 0 or member.get_current_hp() >= member.max_hp


func _save_game() -> void:
	if _state == null or not is_instance_valid(_player):
		status_label.text = "No se pudo guardar: faltan los datos del protagonista."
		return

	var success: bool = _state.save_game(_player.global_position)
	status_label.text = "¡Partida guardada correctamente!" if success else "Error al guardar la partida."
	save_completed.emit(success)

	if not success:
		push_error("No se pudo escribir el archivo de guardado: %s" % SaveSystem.SAVE_PATH)


func _show_quit_confirmation() -> void:
	_active_tab = TAB_QUIT
	_clear_content()
	_add_content_title("Salir")
	_add_message("¿Quieres volver al título o cerrar el juego? Los cambios no guardados se perderán.")

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	content_container.add_child(buttons)

	var title_button: Button = Button.new()
	title_button.text = "Volver al título"
	title_button.pressed.connect(_on_return_to_title)
	buttons.add_child(title_button)

	var confirm_button: Button = Button.new()
	confirm_button.text = "Sí, salir"
	confirm_button.pressed.connect(_on_confirm_quit)
	buttons.add_child(confirm_button)

	var cancel_button: Button = Button.new()
	cancel_button.text = "Seguir jugando"
	cancel_button.pressed.connect(_on_cancel_quit)
	buttons.add_child(cancel_button)
	cancel_button.grab_focus()


func _on_return_to_title() -> void:
	if _state == null:
		return
	close_menu()
	_state.go_to_title()


func _on_confirm_quit() -> void:
	get_tree().quit()


func _on_cancel_quit() -> void:
	_show_map()
	map_button.grab_focus()


func _get_minimap_background(inside: bool) -> Color:
	if inside:
		return Color(0.12, 0.14, 0.17, 1.0)

	var scene_path: String = SceneManagerData.WORLD_SCENE
	if _state != null:
		scene_path = _state.current_scene_path

	match scene_path:
		SceneManagerData.NORTH_ZONE_SCENE:
			return Color(0.18, 0.27, 0.23, 1.0)
		SceneManagerData.EAST_ZONE_SCENE:
			return Color(0.22, 0.34, 0.30, 1.0)
		SceneManagerData.WEST_ZONE_SCENE:
			return Color(0.22, 0.23, 0.28, 1.0)
		SceneManagerData.NORTHEAST_ZONE_SCENE:
			return Color(0.20, 0.18, 0.30, 1.0)
		_:
			return Color(0.16, 0.29, 0.20, 1.0)


func _get_map_rect() -> Rect2:
	if _state != null and _state.map_rect.size.x > 0.0 and _state.map_rect.size.y > 0.0:
		return _state.map_rect
	return Rect2(Vector2.ZERO, Vector2(2400.0, 1800.0))


func _get_zone_name() -> String:
	if _state != null:
		return _state.zone_name
	return GameStateData.DEFAULT_ZONE_NAME


func _add_content_title(title: String) -> void:
	var title_label: Label = Label.new()
	title_label.text = title.to_upper()
	title_label.theme_type_variation = &"HeaderLabel"
	content_container.add_child(title_label)
	content_container.add_child(HSeparator.new())


func _add_message(message: String) -> void:
	var message_label: Label = Label.new()
	message_label.text = message
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content_container.add_child(message_label)


func _clear_content() -> void:
	for child: Node in content_container.get_children():
		child.queue_free()
	_minimap = null
	_map_marker = null
