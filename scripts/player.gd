class_name Player
extends CharacterBody2D

@export var speed: float = 300.0

@onready var camera: Camera2D = $Camera2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var can_move: bool = true
var _facing_direction: StringName = &"down"
var _sprite_frames: SpriteFrames

const IDLE_SHEET: Texture2D = preload("res://assets/Characters_free/Alex_idle_16x16.png")
const WALK_SHEET: Texture2D = preload("res://assets/Characters_free/Alex_run_16x16.png")

const DIRECTION_ORDER: Array[StringName] = [&"down", &"left", &"right", &"up"]
const DIRECTION_IDLE_INDEX: Dictionary = {
	&"down": 3,
	&"left": 2,
	&"right": 0,
	&"up": 1,
}
const DIRECTION_WALK_INDEX: Dictionary = {
	&"down": 3,
	&"left": 2,
	&"right": 0,
	&"up": 1,
}


func _ready() -> void:
	add_to_group("player")
	_build_sprite_frames()
	animated_sprite.sprite_frames = _sprite_frames
	animated_sprite.play("idle_down")


func _build_sprite_frames() -> void:
	_sprite_frames = SpriteFrames.new()
	for direction: StringName in DIRECTION_ORDER:
		var idle_animation: StringName = StringName("idle_%s" % direction)
		_sprite_frames.add_animation(idle_animation)
		_sprite_frames.set_animation_loop(idle_animation, true)
		_sprite_frames.set_animation_speed(idle_animation, 1.0)
		_sprite_frames.add_frame(
			idle_animation,
			_get_atlas_frame(IDLE_SHEET, int(DIRECTION_IDLE_INDEX[direction]), 16, 32)
		)

		var walk_animation: StringName = StringName("walk_%s" % direction)
		_sprite_frames.add_animation(walk_animation)
		_sprite_frames.set_animation_loop(walk_animation, true)
		_sprite_frames.set_animation_speed(walk_animation, 10.0)
		var direction_index: int = int(DIRECTION_WALK_INDEX[direction])
		for frame_index: int in range(6):
			_sprite_frames.add_frame(
				walk_animation,
				_get_atlas_frame(WALK_SHEET, direction_index * 6 + frame_index, 16, 32)
			)


func _get_atlas_frame(
	texture: Texture2D,
	frame_index: int,
	frame_width: int,
	frame_height: int
) -> AtlasTexture:
	var atlas_frame: AtlasTexture = AtlasTexture.new()
	atlas_frame.atlas = texture
	atlas_frame.region = Rect2(
		Vector2(frame_index * frame_width, 0),
		Vector2(frame_width, frame_height)
	)
	return atlas_frame


func set_camera_limits(map_rect: Rect2i) -> void:
	camera.limit_left = map_rect.position.x
	camera.limit_top = map_rect.position.y
	camera.limit_right = map_rect.end.x
	camera.limit_bottom = map_rect.end.y


func set_movement_enabled(enabled: bool) -> void:
	can_move = enabled
	if not can_move:
		velocity = Vector2.ZERO
		_play_facing_animation(false)


func _physics_process(_delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		return
	var input_direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_direction * speed
	move_and_slide()
	if not input_direction.is_zero_approx():
		_update_facing_direction(input_direction)
		_play_facing_animation(true)
	else:
		_play_facing_animation(false)


func _update_facing_direction(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		_facing_direction = &"left" if direction.x < 0.0 else &"right"
	else:
		_facing_direction = &"up" if direction.y < 0.0 else &"down"


func _play_facing_animation(is_moving: bool) -> void:
	var animation_name: StringName = StringName(
		"%s_%s" % ["walk" if is_moving else "idle", _facing_direction]
	)
	if animated_sprite.animation != animation_name or not animated_sprite.is_playing():
		animated_sprite.play(animation_name)
