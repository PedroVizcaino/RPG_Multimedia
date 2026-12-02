class_name EnemyOverworld
extends Area2D

signal battle_triggered(enemy_node: EnemyOverworld, battler_data: BattlerData)

@export var enemy_data: BattlerData
@export var enemy_id: String = "slime_botanico_1"

@onready var placeholder_visual: ColorRect = $Visual
@onready var sprite_visual: Sprite2D = $Sprite2D
@onready var name_label: Label = $NameLabel

var _battle_cooldown: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if enemy_data != null:
		name_label.text = enemy_data.battler_name
		var guardian_texture: Texture2D = enemy_data.overworld_texture
		if guardian_texture == null:
			guardian_texture = enemy_data.portrait
		if guardian_texture != null:
			sprite_visual.texture = guardian_texture
			sprite_visual.scale = enemy_data.overworld_scale
			sprite_visual.modulate = enemy_data.overworld_modulate
			sprite_visual.visible = true
			placeholder_visual.visible = false


func start_grace_cooldown(duration: float = 1.5) -> void:
	_battle_cooldown = true
	await get_tree().create_timer(duration).timeout
	_battle_cooldown = false


func _on_body_entered(body: Node2D) -> void:
	if _battle_cooldown:
		return
	if body.is_in_group("player") and enemy_data != null:
		battle_triggered.emit(self, enemy_data)
