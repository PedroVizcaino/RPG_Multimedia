class_name BattlerData
extends Resource

signal stats_changed

@export var battler_name: String = ""
## Los jefes usan una pista de combate propia.
@export var is_boss: bool = false
@export var level: int = 1
@export var current_exp: int = 0
@export var exp_to_next_level: int = 50
@export var exp_reward: int = 40
@export var portrait: Texture2D
@export var portrait_modulate: Color = Color.WHITE
@export var overworld_texture: Texture2D
@export var overworld_scale: Vector2 = Vector2.ONE
@export var overworld_modulate: Color = Color.WHITE
@export var max_hp: int = 100
@export var current_hp: int = -1
@export var attack: int = 15
@export var defense: int = 10
@export var element_type: ElementTypes.Type = ElementTypes.Type.FUEGO
@export var attacks: Array[AttackData] = []


func get_current_hp() -> int:
	if max_hp <= 0:
		return 0
	if current_hp < 0:
		return max_hp
	return clampi(current_hp, 0, max_hp)


func set_current_hp(value: int) -> void:
	var clamped_value: int = clampi(value, 0, maxi(0, max_hp))
	if clamped_value == get_current_hp():
		return
	current_hp = clamped_value
	stats_changed.emit()


func reset_hp() -> void:
	if current_hp >= 0 and get_current_hp() == max_hp:
		return
	current_hp = maxi(0, max_hp)
	stats_changed.emit()


func get_remaining_exp() -> int:
	return maxi(0, exp_to_next_level - current_exp)


func gain_exp(amount: int) -> bool:
	if amount <= 0:
		return false

	current_exp += amount
	var leveled_up: bool = false

	while exp_to_next_level > 0 and current_exp >= exp_to_next_level:
		current_exp -= exp_to_next_level
		level += 1
		exp_to_next_level = maxi(1, roundi(exp_to_next_level * 1.5))
		max_hp += 15
		attack += 3
		defense += 2
		leveled_up = true

	if leveled_up:
		current_hp = maxi(0, max_hp)

	stats_changed.emit()
	return leveled_up
