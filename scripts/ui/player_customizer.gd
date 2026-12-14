extends VBoxContainer

const SKIN_RENDERER := preload("res://scripts/player_skin.gd")
const INK := Color("e7f7fa")
const MUTED := Color("8fb6bf")
const CYAN := Color("59e6ee")
const PREVIEW_DIRECTIONS := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]

var _draft: Dictionary
var _preview: AnimatedSprite2D
var _horse_spin_elapsed := 0.0
var _preview_area: Control
var _motion_controls: HFlowContainer
var _direction: OptionButton
var _walking: CheckButton
var _tabs: TabBar
var _appearance_options: VBoxContainer
var _accessory_options: VBoxContainer
var _horse_options: VBoxContainer
var _material_options: VBoxContainer
var _visor_options: VBoxContainer
var _flame_options: VBoxContainer
var _buttons: Dictionary = {}
var _labels: Dictionary = {}
var _save_button: Button
var _status: Label

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _style(Color("0a1923"), Color("24515d"), 2))
	add_child(frame)
	_preview_area = Control.new()
	_preview_area.custom_minimum_size.y = 264
	_preview_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_preview_area)
	_preview = AnimatedSprite2D.new()
	_preview.name = "SkinPreview"
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.scale = Vector2.ONE * 3.0
	_preview_area.add_child(_preview)
	_preview_area.resized.connect(_center_preview)
	_center_preview()
	_add_motion_controls()

	_tabs = TabBar.new()
	_tabs.name = "SkinTabs"
	_tabs.add_theme_font_override("font", ThemeDB.fallback_font)
	_tabs.add_theme_font_size_override("font_size", 20)
	_tabs.add_theme_color_override("font_selected_color", INK)
	_tabs.add_theme_color_override("font_unselected_color", MUTED)
	_tabs.add_theme_color_override("font_hovered_color", INK)
	var tab_colors := {"tab_selected": Color("18505c"), "tab_unselected": Color("102330"), "tab_hovered": Color("15394a")}
	for state in tab_colors:
		var tab_style := _style(tab_colors[state], CYAN if state == "tab_selected" else Color("2d495b"), 2)
		tab_style.content_margin_left = 16
		tab_style.content_margin_right = 16
		tab_style.content_margin_top = 8
		tab_style.content_margin_bottom = 8
		_tabs.add_theme_stylebox_override(state, tab_style)
	_tabs.add_tab("Aparência")
	_tabs.add_tab("Acessórios")
	add_child(_tabs)
	_appearance_options = VBoxContainer.new()
	_appearance_options.add_theme_constant_override("separation", 14)
	add_child(_appearance_options)
	_add_choice_row(_appearance_options, &"chassis", "Chassi", PlayerData.CHASSIS)
	_add_horse_options()
	_material_options = _add_choice_row(_appearance_options, &"material", "Cor da carcaça", PlayerData.MATERIALS, true)
	_visor_options = _add_choice_row(_appearance_options, &"visor", "Cor do visor", PlayerData.PALETTE, true)
	_flame_options = _add_choice_row(_appearance_options, &"flame", "Cor da chama", PlayerData.PALETTE, true)
	_add_accessory_options()
	_tabs.tab_changed.connect(_show_tab)
	_show_tab(0)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 12)
	actions.add_theme_constant_override("v_separation", 8)
	add_child(actions)
	_save_button = _button("Salvar visual")
	_save_button.name = "SaveSkin"
	_save_button.pressed.connect(_save)
	actions.add_child(_save_button)
	var reset := _button("Restaurar original")
	reset.name = "ResetSkinDraft"
	reset.pressed.connect(_reset_draft)
	actions.add_child(reset)
	_status = _label("", 18, MUTED)
	_status.name = "SkinStatus"
	add_child(_status)

func open() -> void:
	_draft = PlayerData.get_skin()
	_status.text = ""
	show()
	_tabs.current_tab = 0
	_update_preview()
	_buttons[&"chassis"][_draft[&"chassis"]].grab_focus()

func _process(delta: float) -> void:
	if is_visible_in_tree() and _draft.get(&"chassis") == &"horse":
		_horse_spin_elapsed = fposmod(_horse_spin_elapsed + delta, SKIN_RENDERER.HORSE.SPIN_PERIOD)
		_preview.rotation = SKIN_RENDERER.HORSE.spin_angle(_horse_spin_elapsed)

func _center_preview() -> void:
	_preview.position = _preview_area.size * 0.5

func _add_motion_controls() -> void:
	_motion_controls = HFlowContainer.new()
	_motion_controls.add_theme_constant_override("h_separation", 12)
	_motion_controls.add_theme_constant_override("v_separation", 8)
	add_child(_motion_controls)
	_direction = OptionButton.new()
	_direction.name = "SkinPreviewDirection"
	_direction.accessibility_name = "Direção da prévia"
	_direction.add_theme_font_override("font", ThemeDB.fallback_font)
	_direction.add_theme_font_size_override("font_size", 16)
	for label in ["De frente", "Para a direita", "De costas", "Para a esquerda"]:
		_direction.add_item(label)
	_direction.item_selected.connect(func(_index: int) -> void: _play_preview())
	_motion_controls.add_child(_direction)
	_walking = CheckButton.new()
	_walking.name = "SkinPreviewWalking"
	_walking.text = "Em movimento"
	_walking.button_pressed = true
	_walking.add_theme_font_override("font", ThemeDB.fallback_font)
	_walking.add_theme_font_size_override("font_size", 16)
	_walking.toggled.connect(func(_enabled: bool) -> void: _play_preview())
	_motion_controls.add_child(_walking)

func _show_tab(tab: int) -> void:
	_appearance_options.visible = tab == 0
	_accessory_options.visible = tab == 1

func _add_choice_row(parent: Container, part: StringName, title: String, choices: Dictionary, swatches := false, columns := 0) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.name = "%sOptions" % part
	group.add_theme_constant_override("separation", 6)
	parent.add_child(group)
	var heading := _label(title, 20, CYAN)
	group.add_child(heading)
	_labels[part] = [heading, title]
	var row: Container
	if columns > 0:
		var grid := GridContainer.new()
		grid.columns = columns
		grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row = grid
	else:
		row = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	group.add_child(row)
	_buttons[part] = {}
	var selection := ButtonGroup.new()
	for id in choices:
		var title_text: String = choices[id][0] if swatches else choices[id]
		var button := _button("" if swatches else title_text)
		button.name = "%s_%s" % [part, id]
		button.accessibility_name = "%s: %s" % [title, title_text]
		button.tooltip_text = title_text
		button.toggle_mode = true
		button.button_group = selection
		if swatches:
			_style_swatch(button, choices[id][1])
		button.pressed.connect(_select.bind(part, id))
		row.add_child(button)
		_buttons[part][id] = button
	return group

func _add_horse_options() -> void:
	_horse_options = _add_choice_row(_appearance_options, &"horse", "Tipo de cavalo", PlayerData.HORSES, false, 8)
	for id in _buttons[&"horse"]:
		var button: Button = _buttons[&"horse"][id]
		_style_thumbnail(button, SKIN_RENDERER.HORSE.texture_for(id))

func _add_accessory_options() -> void:
	_accessory_options = _add_choice_row(self, &"accessory", "Acessório", PlayerData.ACCESSORIES, false, 2)
	var grid := _accessory_options.get_child(1) as GridContainer
	grid.name = "AccessoryGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var none: Button = _buttons[&"accessory"][SKIN_RENDERER.ACCESSORY.NONE]
	none.reparent(_accessory_options)
	_accessory_options.move_child(none, 1)
	none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for id in _buttons[&"accessory"]:
		if id == SKIN_RENDERER.ACCESSORY.NONE:
			continue
		var button: Button = _buttons[&"accessory"][id]
		_style_thumbnail(button, SKIN_RENDERER.ACCESSORY.texture_for(id))
		button.text = PlayerData.ACCESSORIES[id]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.add_theme_constant_override("icon_max_width", 36)
		button.add_theme_constant_override("h_separation", 10)
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _style_thumbnail(button: Button, texture: Texture2D) -> void:
	button.text = ""
	button.icon = texture
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.custom_minimum_size = Vector2(64, 64)
	button.add_theme_stylebox_override("normal", _style(Color("102330"), Color("2d495b"), 2))
	button.add_theme_stylebox_override("hover", _style(Color("15394a"), CYAN, 2))
	button.add_theme_stylebox_override("pressed", _style(Color("18505c"), INK, 2))
	button.add_theme_stylebox_override("hover_pressed", _style(Color("18505c"), INK, 2))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, CYAN, 2))

func _style_swatch(button: Button, color: Color) -> void:
	button.custom_minimum_size = Vector2(52, 42)
	button.add_theme_stylebox_override("normal", _style(color.darkened(0.18), Color("2d495b"), 2))
	button.add_theme_stylebox_override("hover", _style(color, INK, 2))
	button.add_theme_stylebox_override("pressed", _style(color, INK, 3))
	button.add_theme_stylebox_override("hover_pressed", _style(color, INK, 3))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("10202b"), 2))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("07131a"))

func _select(part: StringName, id: StringName) -> void:
	_draft[part] = id
	_status.text = ""
	_update_preview()

func _reset_draft() -> void:
	_draft = PlayerData.DEFAULT_SKIN.duplicate()
	_status.text = ""
	_update_preview()

func _update_preview() -> void:
	var previous_animation := _preview.animation
	var previous_frame := _preview.frame
	var previous_progress := _preview.frame_progress
	var humanoid: bool = _draft[&"chassis"] == &"popsul"
	var horse: bool = _draft[&"chassis"] == &"horse"
	_motion_controls.visible = humanoid
	_horse_options.visible = horse
	_material_options.visible = not horse
	_visor_options.visible = not horse
	_flame_options.visible = not humanoid and not horse
	_preview.scale = Vector2.ONE * (2.25 if horse else 3.0)
	if not horse:
		_horse_spin_elapsed = 0.0
		_preview.rotation = 0.0
	_preview.sprite_frames = SKIN_RENDERER.frames_for(_draft)
	_play_preview()
	if not horse and _preview.animation == previous_animation:
		_preview.set_frame_and_progress(previous_frame, previous_progress)
	for part in _buttons:
		var id: StringName = _draft[part]
		for option in _buttons[part]:
			_buttons[part][option].set_pressed_no_signal(option == id)
		var chosen: String = _buttons[part][id].tooltip_text
		if part in [&"material", &"visor", &"flame"]:
			for swatch in _buttons[part]:
				_buttons[part][swatch].text = "√" if swatch == id else ""
		_labels[part][0].text = "%s · %s" % [_labels[part][1], chosen]
	_save_button.disabled = _draft == PlayerData.get_skin()

func _play_preview() -> void:
	if _draft[&"chassis"] == &"horse":
		_preview.flip_h = false
		_preview.animation = SKIN_RENDERER.ANIMATION
		_preview.stop()
	elif _draft[&"chassis"] == &"popsul":
		var facing: Vector2 = PREVIEW_DIRECTIONS[_direction.selected]
		_preview.flip_h = facing.x < 0.0
		_preview.play(SKIN_RENDERER.POPSUL.animation_for(facing, _walking.button_pressed))
	else:
		_preview.flip_h = false
		_preview.play(SKIN_RENDERER.ANIMATION)

func _save() -> void:
	if PlayerData.save_skin(_draft) == OK:
		_status.text = "Visual salvo."
		_status.add_theme_color_override("font_color", Color("8eeac0"))
		_save_button.disabled = true
	else:
		_status.text = "Não foi possível salvar o visual. Tente novamente."
		_status.add_theme_color_override("font_color", Color("ff9a9a"))

func _button(copy: String) -> Button:
	var button := Button.new()
	button.text = copy
	button.custom_minimum_size.y = 45
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_font_size_override("font_size", 18)
	return button

func _label(copy: String, point_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	return label

func _style(fill: Color, outline: Color, border: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(border)
	style.set_corner_radius_all(5)
	return style
