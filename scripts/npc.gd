class_name NPC
extends StaticBody2D

signal interaction_requested(
	npc_name: String,
	greeting: String,
	options: Array[DialogOption],
	portrait: Texture2D
)

## Fila (dentro del frame de 48x96) donde empieza el busto del retrato de diálogo.
const BUST_OFFSET_Y: float = 26.0

@export var npc_name: String = "Guía del Valle"
@export_multiline var greeting_text: String = "¡Hola, viajero! Este valle está lleno de criaturas elementales. ¿Sobre qué quieres saber?"
@export var options: Array[DialogOption] = []
@export var sprite_texture: Texture2D
@export var sprite_region: Rect2 = Rect2(0.0, 0.0, 48.0, 48.0)

@onready var interaction_zone: Area2D = $InteractionZone
@onready var prompt_label: Label = $PromptLabel
@onready var name_label: Label = $NameLabel
@onready var sprite: Sprite2D = $Visual

var _player_in_range: bool = false
var _interaction_locked: bool = false


func _ready() -> void:
	name_label.text = npc_name
	prompt_label.visible = false
	sprite.texture = sprite_texture
	sprite.region_enabled = sprite_texture != null
	sprite.region_rect = sprite_region
	sprite.visible = sprite_texture != null
	interaction_zone.body_entered.connect(_on_interaction_zone_body_entered)
	interaction_zone.body_exited.connect(_on_interaction_zone_body_exited)


func get_portrait_texture() -> Texture2D:
	if sprite_texture == null:
		return null
	var portrait_texture: AtlasTexture = AtlasTexture.new()
	portrait_texture.atlas = sprite_texture
	portrait_texture.region = _get_bust_region()
	return portrait_texture


## Para los personajes de 48x96 se recorta solo la cabeza y los hombros, de modo
## que el diálogo muestre la cara; el mapa sigue usando el cuerpo entero.
func _get_bust_region() -> Rect2:
	if is_equal_approx(sprite_region.size.x, 48.0) and is_equal_approx(sprite_region.size.y, 96.0):
		return Rect2(sprite_region.position + Vector2(0.0, BUST_OFFSET_Y), Vector2(48.0, 48.0))
	return sprite_region


func set_npc_name(value: String) -> void:
	npc_name = value
	if is_node_ready():
		name_label.text = npc_name


func set_interaction_locked(locked: bool) -> void:
	_interaction_locked = locked
	prompt_label.visible = _player_in_range and not _interaction_locked


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and not _interaction_locked and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		interaction_requested.emit(npc_name, greeting_text, options, get_portrait_texture())


func _on_interaction_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		prompt_label.visible = not _interaction_locked


func _on_interaction_zone_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		prompt_label.visible = false
