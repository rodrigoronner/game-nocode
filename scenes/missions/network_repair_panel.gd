extends Control

signal completed

const ACCENT := Color("69edf0")

@onready var title: Label = %Title
@onready var instruction: Label = %Instruction
@onready var interaction: VBoxContainer = %Interaction
@onready var feedback: Label = %Feedback

var finished := false
var _feedback_card: PanelContainer

func setup(panel_title: String, directions: String) -> void:
	title.text = panel_title
	instruction.text = directions
	_set_body_font(instruction, 17)
	_set_body_font(feedback, 16)

# Atividades guiadas separam explicação, pergunta e retorno em cartões.
func use_cards() -> void:
	custom_minimum_size = Vector2(700, 560)
	size = custom_minimum_size
	make_card(instruction, Color("0d2230"), Color("285461"))
	_feedback_card = make_card(feedback, Color.TRANSPARENT, Color.TRANSPARENT)
	_feedback_card.hide()

func make_card(content: Control, fill: Color, border: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style(fill, border))
	var parent := content.get_parent()
	parent.add_child(card)
	parent.move_child(card, content.get_index())
	content.reparent(card, false)
	return card

func _card_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style

func _set_body_font(control: Control, font_size: int) -> void:
	control.add_theme_font_override("font", ThemeDB.fallback_font)
	control.add_theme_font_size_override("font_size", font_size)

func make_label(caption: String, font_size: int = 17) -> Label:
	var label := Label.new()
	label.text = caption
	_set_body_font(label, font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	_set_body_font(button, 16)
	return button

func show_feedback(message: String, success: bool) -> void:
	feedback.text = message
	var color := ACCENT if success else Color("ffd080")
	feedback.add_theme_color_override("font_color", color)
	if _feedback_card != null:
		_feedback_card.visible = not message.is_empty()
		if not message.is_empty():
			feedback.text = ("√  " if success else "!  ") + message
			_feedback_card.add_theme_stylebox_override("panel",
				_card_style(Color("10332e") if success else Color("3a2a14"), color))

func finish() -> void:
	if finished:
		return
	finished = true
	SoundEffects.play_task_complete()
	completed.emit()
