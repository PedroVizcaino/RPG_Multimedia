class_name UIStyle
extends RefCounted

## Utilidades visuales compartidas por los menús: colores por elemento,
## insignias, barras de vida dinámicas y retratos enmarcados.

const GOLD: Color = Color("d4a853")
const GOLD_LIGHT: Color = Color("f0ce80")
const BRONZE: Color = Color("8c6d3f")
const NIGHT: Color = Color("141926")
const SLATE: Color = Color("1c2336")
const TEXT_SUBTLE: Color = Color(0.635, 0.686, 0.776)

const ELEMENT_COLORS: Dictionary = {
	ElementTypes.Type.FUEGO: Color("e8622c"),
	ElementTypes.Type.AGUA: Color("3d8fe8"),
	ElementTypes.Type.PLANTA: Color("4cbb52"),
	ElementTypes.Type.ELECTRICO: Color("f2c531"),
}
const HP_HIGH: Color = Color("2ebd6d")
const HP_MID: Color = Color("e8b83a")
const HP_LOW: Color = Color("e0483c")


static func element_color(element_type: int) -> Color:
	return ELEMENT_COLORS.get(element_type, Color.GRAY) as Color


## Insignia redondeada con el color y el nombre del elemento.
static func make_element_badge(element_type: int, font_size: int = 14) -> PanelContainer:
	var color: Color = element_color(element_type)
	var badge: PanelContainer = PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color.darkened(0.55)
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 2.0
	badge.add_theme_stylebox_override("panel", style)

	var label: Label = Label.new()
	label.text = ElementTypes.get_type_name(element_type as ElementTypes.Type).to_upper()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color.lightened(0.45))
	badge.add_child(label)
	return badge


## Color de relleno de la barra de vida según el porcentaje restante.
static func hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return HP_HIGH
	if ratio > 0.25:
		return HP_MID
	return HP_LOW


static func apply_hp_bar(bar: ProgressBar, current: int, maximum: int) -> void:
	bar.max_value = float(maxi(1, maximum))
	bar.value = float(current)
	var ratio: float = float(current) / float(maxi(1, maximum))
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	if fill == null:
		return
	fill.bg_color = hp_color(ratio)
	bar.add_theme_stylebox_override("fill", fill)


## Retrato dentro de un marco dorado (variación de tema "PortraitFrame").
static func make_portrait_frame(texture: Texture2D, display_size: float) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.theme_type_variation = &"PortraitFrame"
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rect: TextureRect = TextureRect.new()
	rect.name = "Portrait"
	rect.texture = texture
	rect.custom_minimum_size = Vector2(display_size, display_size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(rect)
	return frame


## Da a un botón de ataque una franja lateral del color de su elemento.
static func style_element_button(button: Button, element_type: int) -> void:
	var color: Color = element_color(element_type)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var base: StyleBoxFlat = button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		if base == null:
			continue
		base.border_width_left = 8
		base.border_color = color if state != "disabled" else color.darkened(0.6)
		if state == "hover":
			base.bg_color = base.bg_color.lerp(color, 0.18)
		button.add_theme_stylebox_override(state, base)


static func make_separator() -> HSeparator:
	return HSeparator.new()


static func make_header(text: String, font_size: int = 22) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"HeaderLabel"
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label
