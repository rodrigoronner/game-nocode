extends Control

# Aparece quando todas as atividades do assunto são concluídas,
# para o jogador escolher o que fazer em seguida.

const MAIN_MENU_SCENE := "res://scenes/menu.tscn"
const UI_THEME := preload("res://assets/ui/netbot_theme.tres")

var next_button: Button
var menu_button: Button
var stay_button: Button
var badge_icon: TextureRect
var badge_text: Label
var _title: Label
var _message: Label
var _next_topic: StudyTopic

func _ready() -> void:
	# A janela pausa o jogo, então precisa continuar respondendo durante a pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UI_THEME
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0.02, 0.04, 0.72)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0b1925")
	style.border_color = Color("8eeac0")
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 560
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	_title = _label(content, 24, Color("8eeac0"))
	_message = _label(content, 18, Color("e8fcff"))
	_message.add_theme_font_override("font", ThemeDB.fallback_font)
	badge_icon = TextureRect.new()
	badge_icon.custom_minimum_size = Vector2(96, 96)
	badge_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	content.add_child(badge_icon)
	badge_text = _label(content, 18, Color("e6c780"))
	badge_text.add_theme_font_override("font", ThemeDB.fallback_font)
	next_button = _button(content, _go_to_next)
	menu_button = _button(content, _go_to_menu)
	menu_button.text = "Escolher outro assunto"
	stay_button = _button(content, close)
	stay_button.text = "Ficar no mapa"
	hide()

func open() -> void:
	var discipline := StudySession.current_discipline()
	var topic := StudySession.current_topic()
	_next_topic = _find_next(discipline, topic)
	_title.text = "Parabéns!"
	_message.text = "Você concluiu com sucesso todas as tarefas de “%s”." % topic.title
	_message.text += " O que deseja fazer agora?" if _next_topic != null else " Todos os assuntos estão concluídos!"
	badge_icon.texture = topic.icon
	badge_icon.visible = topic.icon != null
	badge_text.text = "Você ganhou o distintivo “%s”. Ele fica guardado no seu Perfil." % topic.title
	next_button.visible = _next_topic != null
	if _next_topic != null:
		next_button.text = "Próximo: %s" % _next_topic.title
	show()
	get_tree().paused = true
	(next_button if _next_topic != null else menu_button).grab_focus()

func close() -> void:
	hide()
	get_tree().paused = false

# Primeiro assunto ainda não concluído depois do atual, voltando ao início se preciso.
func _find_next(discipline: StudyDiscipline, current: StudyTopic) -> StudyTopic:
	var start := discipline.topics.find(current)
	for offset in range(1, discipline.topics.size()):
		var topic := discipline.topics[(start + offset) % discipline.topics.size()]
		if StudySession.topic_summary(discipline, topic).state not in [&"completed", &"unavailable"]:
			return topic
	return null

func _go_to_next() -> void:
	var discipline := StudySession.current_discipline()
	var topic := _next_topic
	_leave_world()
	if not StudySession.select(discipline.id, topic.id):
		return
	PlayerData.story_discipline = discipline.id
	PlayerData.story_topic = topic.id
	SceneTransition.change_scene(topic.map_scene if not topic.map_scene.is_empty() else discipline.map_scene)

func _go_to_menu() -> void:
	# Sem assunto definido, o menu abre na lista de assuntos da disciplina.
	PlayerData.story_discipline = StudySession.discipline_id
	PlayerData.story_topic = &""
	_leave_world()
	SceneTransition.change_scene(MAIN_MENU_SCENE)

func _leave_world() -> void:
	close()
	SoundEffects.set_world_ambience_enabled(false)
	LanSession.leave()
	StudySession.reset_singleplayer()

func _label(parent: Node, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(parent: Node, callback: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 48
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
