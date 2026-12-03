class_name VictoryScreen
extends Control

const VICTORY_SCENE_PATH: String = "res://scenes/victory_screen.tscn"
const TOTAL_ENEMIES: int = 5
const TOTAL_CHESTS: int = 6
const CHEST_IDS: Array[String] = [
	"world_chest_pocion",
	"world_chest_superpocion",
	"north_chest_1",
	"east_chest_1",
	"west_chest_1",
	"northeast_chest_1",
]

@onready var party_summary: HBoxContainer = %PartySummary
@onready var defeated_label: Label = %DefeatedLabel
@onready var chests_label: Label = %ChestsLabel
@onready var title_button: Button = %TitleButton

var _state: GameStateData


func _ready() -> void:
	get_tree().paused = false
	_state = get_node_or_null("/root/GameState") as GameStateData
	SceneManager.notify_scene_ready(VICTORY_SCENE_PATH)
	title_button.pressed.connect(_on_title_pressed)
	_refresh_summary()
	title_button.grab_focus()


func _refresh_summary() -> void:
	for child: Node in party_summary.get_children():
		child.queue_free()

	if _state != null:
		for member: BattlerData in _state.party:
			if member == null:
				continue
			var member_card: VBoxContainer = VBoxContainer.new()
			member_card.add_theme_constant_override("separation", 4)
			party_summary.add_child(member_card)
			if member.portrait != null:
				member_card.add_child(UIStyle.make_portrait_frame(member.portrait, 64.0))
			var member_label: Label = Label.new()
			member_label.text = "%s\nNivel %d" % [member.battler_name, member.level]
			member_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			member_card.add_child(member_label)
		defeated_label.text = "Guardianes derrotados: %d/%d" % [
			mini(_state.get_defeated_enemies_count(), TOTAL_ENEMIES),
			TOTAL_ENEMIES,
		]
		if _state.is_enemy_defeated("jramon_final_boss_1"):
			defeated_label.text += "\nJ.Ramón derrotado: Sí"
		var opened_chest_count: int = 0
		for chest_id: String in CHEST_IDS:
			if _state.is_chest_opened(chest_id):
				opened_chest_count += 1
		chests_label.text = "Cofres abiertos: %d/%d" % [opened_chest_count, TOTAL_CHESTS]
	else:
		defeated_label.text = "Guardianes derrotados: 0/%d" % TOTAL_ENEMIES
		chests_label.text = "Cofres abiertos: 0/%d" % TOTAL_CHESTS


func _on_title_pressed() -> void:
	SceneManager.go_to_title()
