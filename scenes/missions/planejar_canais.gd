extends "res://scenes/missions/network_repair_panel.gd"

# Atividade guiada: um roteador por vez, com a explicação de cada escolha.
# Corredor com cinco redes; só quem está lado a lado se atrapalha.
const CHANNELS := [1, 6, 11]
const NAMES := ["Vizinho", "Roteador A", "Roteador B", "Roteador C", "Vizinho"]
const COLORS := {0: Color("6d8089"), 1: Color("59e6ee"), 6: Color("e6c780"), 11: Color("b494ff")}
const WIDTH := 680.0
const COLUMN := WIDTH / 5.0
const RADIUS := 78.0
const ROUTERS := 3
const SUMMARY := "Muito bem! Regra para lembrar: quem está perto usa canais diferentes (1, 6 ou 11). Quem está longe pode repetir o canal."

# Canal de cada posição do corredor; 0 = ainda não escolhido.
var channels: Array = [1, 0, 0, 0, 11]
var step := 1 # posição do roteador que está sendo configurado
var options := {} # canal -> botão
var _question: Label
var _map: Control

func _ready() -> void:
	setup("Canais de Wi-Fi",
		"Canal é a “faixa” de rádio do Wi-Fi. Dois aparelhos próximos no mesmo canal se atrapalham, como duas pessoas falando ao mesmo tempo.")
	use_cards()
	_map = Control.new()
	_map.custom_minimum_size = Vector2(WIDTH, 162)
	_map.draw.connect(_draw_map)
	interaction.add_child(_map)

	_question = make_label("", 17)
	_question.custom_minimum_size.y = 48
	interaction.add_child(_question)
	make_card(_question, Color("15384a"), ACCENT)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	interaction.add_child(row)
	for channel in CHANNELS:
		var button := make_button("Canal %d" % channel)
		button.custom_minimum_size.y = 42
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(choose.bind(channel))
		options[channel] = button
		row.add_child(button)
	_refresh()

# Posição vizinha que já usa o canal, ou -1 quando o canal está livre.
func conflict_with(channel: int) -> int:
	for neighbor in [step - 1, step + 1]:
		if channels[neighbor] == channel:
			return neighbor
	return -1

func choose(channel: int) -> void:
	if finished:
		return
	var neighbor := conflict_with(channel)
	if neighbor >= 0:
		SoundEffects.play_error()
		show_feedback("Ainda não. O %s está ao lado e já usa o canal %d: os dois iriam disputar o mesmo espaço. Tente outro."
			% [NAMES[neighbor], channel], false)
		return
	channels[step] = channel
	if step == ROUTERS:
		show_feedback(SUMMARY, true)
		finish()
	else:
		SoundEffects.play_correct()
		show_feedback("Isso! Nenhum vizinho do %s usa o canal %d." % [NAMES[step], channel], true)
		step += 1
	_refresh()

func _refresh() -> void:
	if finished:
		_question.text = "Atividade concluída: os três roteadores funcionam sem se atrapalhar."
	else:
		var near := PackedStringArray()
		for neighbor in [step - 1, step + 1]:
			if channels[neighbor] != 0:
				near.append("%s (canal %d)" % [NAMES[neighbor], channels[neighbor]])
		_question.text = "Passo %d de %d: escolha o canal do %s. Ao lado dele: %s." % [
			step, ROUTERS, NAMES[step], " e ".join(near)]
	for channel in options:
		options[channel].disabled = finished
	_map.queue_redraw()

func _draw_map() -> void:
	var font := ThemeDB.fallback_font
	for position in NAMES.size():
		var center := Vector2(COLUMN * (position + 0.5), RADIUS + 3)
		var channel: int = channels[position]
		var color: Color = COLORS[channel]
		var current := position == step and not finished
		_map.draw_circle(center, RADIUS, Color(color, 0.16))
		_map.draw_arc(center, RADIUS, 0, TAU, 64, Color.WHITE if current else color, 5.0 if current else 2.0)
		_map.draw_string(font, center + Vector2(-60, -10), NAMES[position],
			HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color("e8fcff"))
		_map.draw_string(font, center + Vector2(-60, 18), "canal %s" % (str(channel) if channel != 0 else "?"),
			HORIZONTAL_ALIGNMENT_CENTER, 120, 18, color)

func restore_completed() -> void:
	if finished:
		return
	finished = true
	channels = [1, 6, 1, 6, 11]
	show_feedback(SUMMARY, true)
	_refresh()
