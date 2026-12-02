class_name DialogUI
extends CanvasLayer

signal dialog_started
signal dialog_finished
signal option_selected(option_index: int)

@onready var dialog_panel: PanelContainer = $DialogPanel
@onready var npc_name_label: Label = $DialogPanel/MarginContainer/VBoxContainer/NpcNameLabel
@onready var portrait_rect: TextureRect = $DialogPanel/MarginContainer/VBoxContainer/Portrait
@onready var dialog_text_label: Label = $DialogPanel/MarginContainer/VBoxContainer/DialogTextLabel
@onready var options_container: VBoxContainer = $DialogPanel/MarginContainer/VBoxContainer/OptionsContainer
@onready var close_button: Button = $DialogPanel/MarginContainer/VBoxContainer/CloseButton

var is_open: bool = false


func _ready() -> void:
	visible = false
	close_button.visible = false
	close_button.pressed.connect(_on_close_button_pressed)


func start_dialog(
	npc_name: String,
	initial_text: String,
	options: Array[DialogOption],
	portrait: Texture2D = null
) -> void:
	is_open = true
	visible = true
	npc_name_label.text = npc_name
	portrait_rect.texture = portrait
	portrait_rect.visible = portrait != null
	dialog_text_label.text = initial_text
	_clear_options()
	close_button.visible = false

	if options.is_empty():
		close_button.visible = true
		close_button.grab_focus()
	else:
		for i: int in range(options.size()):
			var option: DialogOption = options[i]
			var button: Button = Button.new()
			button.text = option.option_text
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(_on_option_pressed.bind(i, option))
			options_container.add_child(button)
			if i == 0:
				button.grab_focus()

	dialog_started.emit()


func _clear_options() -> void:
	for child: Node in options_container.get_children():
		child.queue_free()


func _on_option_pressed(index: int, option: DialogOption) -> void:
	option_selected.emit(index)
	_clear_options()
	dialog_text_label.text = option.npc_response
	close_button.visible = true
	close_button.grab_focus()


func _on_close_button_pressed() -> void:
	is_open = false
	visible = false
	_clear_options()
	dialog_finished.emit()
