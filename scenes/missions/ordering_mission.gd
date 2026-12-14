extends "res://scenes/missions/network_repair_panel.gd"

# Base das atividades de sequência, uma etapa por vez.

var mission_title := ""
var concept := ""
var summary := ""
# [etapa, dica para o erro, motivo do acerto], já na ordem correta
var steps: Array = []
var scope: StringName

var next_step := 0
var options: Array[Button] = [] # indexados pela posição correta
var _sequence: Label
var _question: Label

func _configure() -> void:
	pass

func _ready() -> void:
	_configure()
	setup(mission_title, concept)
	use_cards()
	_sequence = make_label("", 15)
	_sequence.add_theme_color_override("font_color", ACCENT)
	interaction.add_child(_sequence)
	_question = make_label("", 16)
	interaction.add_child(_question)
	make_card(_question, Color("15384a"), ACCENT)

	options.resize(steps.size())
	var order: Array = ChallengeSession.shuffled(scope, range(steps.size()))
	if order == range(steps.size()):
		order.reverse()
	for index in order:
		var option := make_button(steps[index][0])
		option.pressed.connect(choose.bind(index))
		options[index] = option
		interaction.add_child(option)
	_refresh()

func choose(index: int) -> void:
	if finished or index < next_step:
		return
	if index != next_step:
		SoundEffects.play_error()
		show_feedback("Ainda não. " + steps[next_step][1], false)
		return
	show_feedback("Isso! " + steps[next_step][2], true)
	next_step += 1
	if next_step == steps.size():
		finish()
	else:
		SoundEffects.play_correct()
	_refresh()

func _refresh() -> void:
	var lines := PackedStringArray()
	for index in next_step:
		lines.append("%d. %s" % [index + 1, steps[index][0]])
	_sequence.text = "\n".join(lines)
	_sequence.visible = next_step > 0
	_question.text = summary if finished else "Passo %d de %d: o que acontece %s?" % [
		next_step + 1, steps.size(), "primeiro" if next_step == 0 else "agora"]
	for index in options.size():
		options[index].visible = index >= next_step

func restore_completed() -> void:
	if finished:
		return
	finished = true
	next_step = steps.size()
	show_feedback("", true)
	_refresh()
