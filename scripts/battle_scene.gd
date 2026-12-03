class_name BattleScene
extends CanvasLayer

signal battle_ended(player_won: bool)

enum BattleState {
	START,
	PLAYER_TURN,
	ENEMY_TURN,
	WIN,
	LOSE,
}

@export var player_data: BattlerData
@export var enemy_data: BattlerData

@onready var party_container: VBoxContainer = $RootControl/MainLayout/ArenaRow/PlayerPanel/VBox/PartyStatusContainer
@onready var enemy_name_label: Label = $RootControl/MainLayout/ArenaRow/EnemyPanel/VBox/EnemyHeader/EnemyNameLabel
@onready var enemy_badge_slot: HBoxContainer = $RootControl/MainLayout/ArenaRow/EnemyPanel/VBox/EnemyHeader/EnemyBadgeSlot
@onready var enemy_hp_bar: ProgressBar = $RootControl/MainLayout/ArenaRow/EnemyPanel/VBox/EnemyBody/EnemyStats/EnemyHpBar
@onready var enemy_hp_label: Label = $RootControl/MainLayout/ArenaRow/EnemyPanel/VBox/EnemyBody/EnemyStats/EnemyHpLabel
@onready var enemy_portrait: TextureRect = $RootControl/MainLayout/ArenaRow/EnemyPanel/VBox/EnemyBody/EnemyPortraitFrame/EnemyPortrait
@onready var enemy_visual: ColorRect = $RootControl/MainLayout/ArenaRow/EnemyPanel/VBox/EnemyBody/EnemyPortraitFrame/EnemyVisual
@onready var controls_hint: Label = $RootControl/MainLayout/BottomBar/ControlsHint
@onready var battle_log_label: Label = $RootControl/MainLayout/LogPanel/MarginContainer/BattleLogLabel
@onready var attacks_container: GridContainer = $RootControl/MainLayout/BottomBar/AttacksContainer
@onready var return_button: Button = $RootControl/MainLayout/BottomBar/ReturnButton

var current_state: BattleState = BattleState.START
var _party: Array[BattlerData] = []
var _enemy_hp: int = 0
var _active_member_index: int = -1
var _member_panels: Array[PanelContainer] = []
var _member_name_labels: Array[Label] = []
var _member_hp_bars: Array[ProgressBar] = []
var _member_hp_labels: Array[Label] = []
var _attack_buttons: Array[Button] = []


func setup(p_party: Array[BattlerData], p_enemy_data: BattlerData) -> void:
	_party.clear()
	for member: BattlerData in p_party:
		if member != null:
			_party.append(member)
	enemy_data = p_enemy_data
	player_data = _party[0] if not _party.is_empty() else null


func _ready() -> void:
	MusicManager.start_battle_music(enemy_data != null and enemy_data.is_boss)
	return_button.visible = false
	return_button.pressed.connect(_on_return_button_pressed)
	_start_battle()


func _exit_tree() -> void:
	MusicManager.end_battle_music()


func _start_battle() -> void:
	if _party.is_empty() and player_data != null:
		_party.append(player_data)
	if _party.is_empty() or enemy_data == null:
		battle_log_label.text = "Error: Faltan datos de combate."
		return_button.visible = true
		return

	current_state = BattleState.START
	_enemy_hp = enemy_data.max_hp
	enemy_name_label.text = enemy_data.battler_name.to_upper() if enemy_data.is_boss else enemy_data.battler_name
	for child: Node in enemy_badge_slot.get_children():
		child.queue_free()
	enemy_badge_slot.add_child(UIStyle.make_element_badge(enemy_data.element_type, 15))
	if enemy_data.is_boss:
		var boss_label: Label = Label.new()
		boss_label.text = "JEFE"
		boss_label.add_theme_color_override("font_color", UIStyle.HP_LOW.lightened(0.2))
		boss_label.add_theme_font_size_override("font_size", 15)
		enemy_badge_slot.add_child(boss_label)
	enemy_portrait.texture = enemy_data.portrait
	enemy_portrait.modulate = enemy_data.portrait_modulate
	enemy_portrait.visible = enemy_data.portrait != null
	enemy_visual.visible = enemy_data.portrait == null
	enemy_hp_bar.max_value = float(maxi(1, enemy_data.max_hp))
	_build_party_status()
	_update_hp_ui()
	_build_attack_buttons(null)
	_set_attack_buttons_disabled(true)

	battle_log_label.text = "¡Un %s salvaje apareció!" % enemy_data.battler_name
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree():
		return
	_enter_player_turn()


func _build_party_status() -> void:
	for child: Node in party_container.get_children():
		child.queue_free()
	_member_panels.clear()
	_member_name_labels.clear()
	_member_hp_bars.clear()
	_member_hp_labels.clear()

	for member: BattlerData in _party:
		var member_panel: PanelContainer = PanelContainer.new()
		member_panel.theme_type_variation = &"InnerPanel"
		member_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		party_container.add_child(member_panel)
		_member_panels.append(member_panel)

		var member_row: HBoxContainer = HBoxContainer.new()
		member_row.add_theme_constant_override("separation", 12)
		member_panel.add_child(member_row)

		# Solo la cara del personaje, enmarcada; el cuerpo entero se usa en el mapa.
		if member.portrait != null:
			member_row.add_child(UIStyle.make_portrait_frame(member.portrait, 64.0))

		var member_layout: VBoxContainer = VBoxContainer.new()
		member_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		member_layout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		member_layout.add_theme_constant_override("separation", 4)
		member_row.add_child(member_layout)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 8)
		member_layout.add_child(name_row)

		var member_name_label: Label = Label.new()
		member_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		member_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_row.add_child(member_name_label)
		_member_name_labels.append(member_name_label)
		name_row.add_child(UIStyle.make_element_badge(member.element_type, 12))

		var hp_bar: ProgressBar = ProgressBar.new()
		hp_bar.custom_minimum_size = Vector2(0, 20)
		hp_bar.max_value = float(maxi(1, member.max_hp))
		hp_bar.show_percentage = false
		member_layout.add_child(hp_bar)
		_member_hp_bars.append(hp_bar)

		var hp_label: Label = Label.new()
		hp_label.theme_type_variation = &"SubtleLabel"
		member_layout.add_child(hp_label)
		_member_hp_labels.append(hp_label)


func _build_attack_buttons(member: BattlerData) -> void:
	for child: Node in attacks_container.get_children():
		attacks_container.remove_child(child)
		child.queue_free()
	_attack_buttons.clear()
	if member == null:
		return

	for attack: AttackData in member.attacks:
		if attack == null:
			continue
		var btn: Button = Button.new()
		var type_name: String = ElementTypes.get_type_name(attack.element_type)
		btn.text = "%s (%s | Pot: %d)" % [attack.attack_name, type_name, attack.power]
		btn.tooltip_text = attack.description
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_attack_button_pressed.bind(attack))
		attacks_container.add_child(btn)
		UIStyle.style_element_button(btn, attack.element_type)
		_attack_buttons.append(btn)


func _set_attack_buttons_disabled(disabled: bool) -> void:
	for btn: Button in _attack_buttons:
		btn.disabled = disabled


func _update_hp_ui() -> void:
	for index: int in range(_party.size()):
		var member: BattlerData = _party[index]
		if index >= _member_hp_bars.size():
			continue
		var current_hp: int = member.get_current_hp()
		var is_active: bool = index == _active_member_index and current_state == BattleState.PLAYER_TURN
		var turn_marker: String = "» " if is_active else ""
		_member_name_labels[index].text = "%s%s  ·  Nv. %d" % [turn_marker, member.battler_name, member.level]
		_member_name_labels[index].add_theme_color_override("font_color", UIStyle.GOLD_LIGHT if is_active else Color(0.88, 0.9, 0.95))
		UIStyle.apply_hp_bar(_member_hp_bars[index], current_hp, member.max_hp)
		_member_hp_labels[index].text = "HP: %d / %d" % [current_hp, member.max_hp]
		_member_panels[index].self_modulate = Color(1.0, 0.9, 0.62) if is_active else Color(0.82, 0.84, 0.9)

	UIStyle.apply_hp_bar(enemy_hp_bar, _enemy_hp, enemy_data.max_hp)
	enemy_hp_label.text = "HP: %d / %d" % [_enemy_hp, enemy_data.max_hp]


func _get_next_living_member(start_index: int) -> int:
	for index: int in range(maxi(0, start_index), _party.size()):
		var member: BattlerData = _party[index]
		if member != null and member.get_current_hp() > 0:
			return index
	return -1


func _enter_player_turn() -> void:
	_active_member_index = _get_next_living_member(0)
	if _active_member_index < 0:
		_enter_lose_state()
		return
	current_state = BattleState.PLAYER_TURN
	var member: BattlerData = _party[_active_member_index]
	_build_attack_buttons(member)
	battle_log_label.text = "Turno de %s. Elige un ataque:" % member.battler_name
	_update_hp_ui()
	_set_attack_buttons_disabled(false)
	_focus_first_attack()


## Pone el foco en el primer ataque disponible para elegir con W/A/S/D o flechas.
func _focus_first_attack() -> void:
	for btn: Button in _attack_buttons:
		if not btn.disabled:
			btn.call_deferred("grab_focus")
			return


func _on_attack_button_pressed(attack: AttackData) -> void:
	if current_state != BattleState.PLAYER_TURN or _active_member_index < 0:
		return

	_set_attack_buttons_disabled(true)
	var member: BattlerData = _party[_active_member_index]
	var multiplier: float = ElementTypes.get_multiplier(attack.element_type, enemy_data.element_type)
	var damage: int = _calculate_damage(member.attack, attack.power, enemy_data.defense, multiplier)
	_enemy_hp = maxi(0, _enemy_hp - damage)
	_update_hp_ui()

	var eff_text: String = ElementTypes.get_effectiveness_text(multiplier)
	var log_msg: String = "%s usó %s e infligió %d de daño." % [member.battler_name, attack.attack_name, damage]
	if not eff_text.is_empty():
		log_msg += " " + eff_text
	battle_log_label.text = log_msg

	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return

	if _enemy_hp <= 0:
		_enter_win_state()
		return

	var next_member_index: int = _get_next_living_member(_active_member_index + 1)
	if next_member_index >= 0:
		_active_member_index = next_member_index
		current_state = BattleState.PLAYER_TURN
		var next_member: BattlerData = _party[_active_member_index]
		_build_attack_buttons(next_member)
		battle_log_label.text = "Turno de %s. Elige un ataque:" % next_member.battler_name
		_update_hp_ui()
		_set_attack_buttons_disabled(false)
		_focus_first_attack()
	else:
		_enter_enemy_turn()


func _enter_enemy_turn() -> void:
	current_state = BattleState.ENEMY_TURN
	if enemy_data.attacks.is_empty():
		_enter_player_turn()
		return

	var living_members: Array[BattlerData] = []
	for member: BattlerData in _party:
		if member != null and member.get_current_hp() > 0:
			living_members.append(member)
	if living_members.is_empty():
		_enter_lose_state()
		return

	var attack: AttackData = enemy_data.attacks[randi_range(0, enemy_data.attacks.size() - 1)]
	var target: BattlerData = living_members[randi_range(0, living_members.size() - 1)]
	var multiplier: float = ElementTypes.get_multiplier(attack.element_type, target.element_type)
	var damage: int = _calculate_damage(enemy_data.attack, attack.power, target.defense, multiplier)
	target.set_current_hp(maxi(0, target.get_current_hp() - damage))
	_update_hp_ui()

	var eff_text: String = ElementTypes.get_effectiveness_text(multiplier)
	var log_msg: String = "%s usó %s contra %s e infligió %d de daño." % [
		enemy_data.battler_name,
		attack.attack_name,
		target.battler_name,
		damage,
	]
	if not eff_text.is_empty():
		log_msg += " " + eff_text
	battle_log_label.text = log_msg

	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return

	if _get_next_living_member(0) < 0:
		_enter_lose_state()
	else:
		_enter_player_turn()


func _enter_win_state() -> void:
	current_state = BattleState.WIN
	MusicManager.play_battle_won()
	var exp_gained: int = maxi(0, enemy_data.exp_reward)
	var result_lines: PackedStringArray = ["¡Has derrotado a %s!" % enemy_data.battler_name]
	for member: BattlerData in _party:
		if member == null or member.get_current_hp() <= 0:
			continue
		var old_max_hp: int = member.max_hp
		var old_attack: int = member.attack
		var old_defense: int = member.defense
		var old_level: int = member.level
		member.gain_exp(exp_gained)
		result_lines.append("%s ganó %d EXP." % [member.battler_name, exp_gained])
		if member.level > old_level:
			result_lines.append(
				"%s subió al nivel %d: Vida +%d, Ataque +%d, Defensa +%d. HP restaurado." % [
					member.battler_name,
					member.level,
					member.max_hp - old_max_hp,
					member.attack - old_attack,
					member.defense - old_defense,
				]
			)

	_active_member_index = -1
	_update_hp_ui()
	battle_log_label.text = "\n".join(result_lines)
	attacks_container.visible = false
	controls_hint.visible = false
	return_button.text = "Volver al mapa"
	return_button.visible = true
	return_button.grab_focus()


func _enter_lose_state() -> void:
	current_state = BattleState.LOSE
	_active_member_index = -1
	_update_hp_ui()
	battle_log_label.text = "Todo el equipo ha caído en combate..."
	attacks_container.visible = false
	controls_hint.visible = false
	return_button.text = "Continuar"
	return_button.visible = true
	return_button.grab_focus()


func _calculate_damage(attacker_atk: int, attack_power: int, defender_def: int, multiplier: float) -> int:
	var raw_damage: float = float(attacker_atk + attack_power - defender_def) * multiplier
	return maxi(1, int(roundf(raw_damage)))


func _on_return_button_pressed() -> void:
	battle_ended.emit(current_state == BattleState.WIN)
