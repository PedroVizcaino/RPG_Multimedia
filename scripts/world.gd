class_name World
extends ExteriorScene

const VICTORY_SCENE_PATH: String = "res://scenes/victory_screen.tscn"
const GUIDE_NAME: String = "Guía del Valle"
const FINAL_BOSS_NAME: String = "J.Ramón"
const FINAL_BOSS_ID: String = "jramon_final_boss_1"
const FINAL_BOSS_DATA: BattlerData = preload("res://resources/enemy_battler_jramon.tres")

@onready var guide_npc: NPC = $NPC

var _pending_final_boss_dialog: bool = false
var _is_final_boss_battle: bool = false


func _ready() -> void:
	super._ready()
	if _game_state != null and _game_state.are_all_enemies_defeated():
		guide_npc.set_npc_name(FINAL_BOSS_NAME)


func _on_npc_interaction_requested(
	npc_name_value: String,
	greeting: String,
	options: Array[DialogOption],
	portrait: Texture2D
) -> void:
	if (npc_name_value != GUIDE_NAME and npc_name_value != FINAL_BOSS_NAME) or _game_state == null:
		super._on_npc_interaction_requested(npc_name_value, greeting, options, portrait)
		return
	if _active_battle != null or dialog_ui.is_open or pause_menu.is_open or SceneManager.is_transitioning:
		return

	_game_state.talked_to_guide = true
	_game_state.mission_progress_changed.emit()
	if _game_state.are_all_enemies_defeated():
		guide_npc.set_npc_name(FINAL_BOSS_NAME)
		if _game_state.is_enemy_defeated(FINAL_BOSS_ID):
			dialog_ui.start_dialog(
				FINAL_BOSS_NAME,
				"Ya has demostrado tu fuerza, viajero. Los cinco guardianes y yo hemos sido derrotados.",
				[],
				FINAL_BOSS_DATA.portrait
			)
			return

		_game_state.main_mission_completed = false
		_game_state.mission_progress_changed.emit()
		_pending_final_boss_dialog = true
		dialog_ui.start_dialog(
			FINAL_BOSS_NAME,
			"Has logrado vencer a todos los guardianes. Ahora me tendrás que vencer a mí.",
			[],
			FINAL_BOSS_DATA.portrait
		)
		return
	else:
		greeting += "\n\nProgreso: %d/5 guardianes derrotados. Aún quedan enemigos en: %s." % [
			_game_state.get_defeated_enemies_count(),
			_get_remaining_enemy_zones(),
		]

	dialog_ui.start_dialog(npc_name_value, greeting, options, portrait)


func _on_dialog_finished() -> void:
	super._on_dialog_finished()
	if not _pending_final_boss_dialog or _game_state == null:
		return
	_pending_final_boss_dialog = false
	if not _game_state.are_all_enemies_defeated() or _game_state.is_enemy_defeated(FINAL_BOSS_ID):
		return
	_is_final_boss_battle = true
	_start_battle(FINAL_BOSS_DATA)


func _on_battle_ended(player_won: bool) -> void:
	if not _is_final_boss_battle:
		super._on_battle_ended(player_won)
		return

	_is_final_boss_battle = false
	super._on_battle_ended(player_won)
	if not player_won or _game_state == null:
		return

	_game_state.mark_enemy_defeated(FINAL_BOSS_ID)
	_game_state.main_mission_completed = true
	_game_state.mission_progress_changed.emit()
	SceneManager.start_transition(VICTORY_SCENE_PATH, Vector2.ZERO, false)


func _get_remaining_enemy_zones() -> String:
	var remaining_zones: PackedStringArray = []
	var enemy_zones: Array[Dictionary] = [
		{"id": "slime_botanico_1", "zone": "Valle Central"},
		{"id": "north_enemy_1", "zone": "Zona Norte"},
		{"id": "east_enemy_1", "zone": "Zona Este"},
		{"id": "west_enemy_1", "zone": "Zona Oeste"},
		{"id": "northeast_boss_1", "zone": "Zona Noreste"},
	]
	for enemy: Dictionary in enemy_zones:
		if not _game_state.is_enemy_defeated(str(enemy["id"])):
			remaining_zones.append(str(enemy["zone"]))
	return ", ".join(remaining_zones)
