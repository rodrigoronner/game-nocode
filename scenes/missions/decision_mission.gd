extends "res://scenes/missions/network_repair_panel.gd"

# Base das atividades de decisão, um caso por vez.
# As subclasses preenchem os dados em _configure().

var mission_title := ""
var concept := "" # explicação curta mostrada antes da pergunta
var summary := "" # o que o aluno deve lembrar ao terminar
var choices: Array = []
# [pergunta, índice da resposta, dica para o erro, motivo do acerto]
var rounds: Array = []

var round_index := 0
var options: Array[Button] = []
var _progress: Label
var _request: Label

func _configure() -> void:
	pass

func _ready() -> void:
	_configure()
	setup(mission_title, concept)
	use_cards()
	_progress = make_label("", 16)
	_progress.add_theme_color_override("font_color", ACCENT)
	interaction.add_child(_progress)
	_request = make_label("")
	_request.custom_minimum_size.y = 48
	interaction.add_child(_request)
	make_card(_request, Color("15384a"), ACCENT)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	interaction.add_child(actions)
	for index in choices.size():
		var option := make_button(choices[index])
		option.custom_minimum_size = Vector2(160, 40)
		option.size_flags_horizontal = SIZE_EXPAND_FILL
		option.pressed.connect(answer.bind(index))
		options.append(option)
		actions.add_child(option)
	_refresh()

func current_answer() -> int:
	return rounds[round_index][1]

func answer(index: int) -> void:
	if finished:
		return
	var current: Array = rounds[round_index]
	if index != current[1]:
		SoundEffects.play_error()
		show_feedback("Ainda não. " + current[2], false)
		return
	round_index += 1
	show_feedback("Isso! " + current[3], true)
	if round_index == rounds.size():
		finish()
	else:
		SoundEffects.play_correct()
	_refresh()

func _refresh() -> void:
	_progress.text = "Atividade concluída" if finished else "Caso %d de %d" % [round_index + 1, rounds.size()]
	_request.text = summary if finished else rounds[round_index][0]
	for option in options:
		option.disabled = finished

func restore_completed() -> void:
	if finished:
		return
	finished = true
	round_index = rounds.size()
	show_feedback("", true)
	_refresh()
