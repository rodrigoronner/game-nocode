extends Node2D

# Ambientação de uma sala: penumbra, trilhas com pulsos de dados, luzes, placa e
# brilho no terminal. É só visual: não tem colisão nem altera as atividades.
# A área da sala vem das células do piso calculadas pelo guia de salas.
# Este nó desenha as partes fixas; o filho _animation, só o que se move.

const COLORS := {&"seguranca": Color("f2b84b"), &"redes_sem_fio": Color("b494ff")}
const DEFAULT_COLOR := Color("4fe3e8")
const DONE := Color("8eeac0")
# Da maior para a menor: as salas pequenas usam uma placa compacta.
const PLATE_WIDTHS := [480.0, 340.0, 140.0]
const PLATE_HEIGHT := 48.0

var _slot: Node2D
var _floor: TileMapLayer
var _cells: Dictionary = {}
var _tile := Vector2(32, 32)
var _bounds := Rect2()
var _center := Vector2.ZERO
var _has_terminal := false
var _color := DEFAULT_COLOR
var _traces: Array[PackedVector2Array] = []
var _leds: Array[Vector2] = []
var _plate := Rect2()
var _animation: Node2D
var _light: PointLight2D
var _time := 0.0

func setup(floor_layer: TileMapLayer, cells: Dictionary) -> void:
	_floor = floor_layer
	_cells = cells

func _ready() -> void:
	_slot = get_parent()
	z_as_relative = false
	z_index = -1
	_color = COLORS.get(StudySession.topic_id, DEFAULT_COLOR)
	_tile = Vector2(_floor.tile_set.tile_size) * _floor.global_scale
	for cell in _cells:
		var rect := _cell_rect(cell)
		_bounds = rect if _bounds.size == Vector2.ZERO else _bounds.merge(rect)
	_center = _find_center()
	_build_traces()
	_build_leds()
	_plate = _find_plate()

	_animation = Node2D.new()
	_animation.draw.connect(_draw_animation)
	add_child(_animation)
	_light = _build_light()
	StudySession.progress_changed.connect(_refresh)

	# Salas fora da tela não precisam redesenhar a cada quadro.
	var notifier := VisibleOnScreenNotifier2D.new()
	notifier.rect = _bounds
	notifier.screen_entered.connect(set_process.bind(true))
	notifier.screen_exited.connect(set_process.bind(false))
	add_child(notifier)
	set_process(false)
	_refresh()

func _refresh() -> void:
	_light.color = _accent()
	queue_redraw()
	_animation.queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_light.energy = 0.55 + 0.1 * sin(_time * 2.4)
	_animation.queue_redraw()

func _draw() -> void:
	if _cells.is_empty():
		return
	var accent := _accent()
	for cell in _cells:
		var rect := _cell_rect(cell)
		draw_rect(rect, Color(0.01, 0.04, 0.08, 0.42))
		# Contorno onde a sala termina.
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		var sides := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
		for index in 4:
			if not _cells.has(cell + sides[index]):
				draw_line(corners[index], corners[(index + 1) % 4], Color(accent, 0.45), 4.0)
	for points in _traces:
		draw_polyline(points, Color(0.02, 0.08, 0.1, 0.9), 10.0)
		draw_polyline(points, Color(accent, 0.35), 3.0)
		for point in points:
			draw_circle(point, 6.0, Color("0d2530"))
			draw_circle(point, 3.0, Color(accent, 0.7))

func _draw_animation() -> void:
	var accent := _accent()
	for index in _traces.size():
		_draw_pulses(_traces[index], accent, index * 0.27)
	for index in _leds.size():
		var at := _leds[index]
		var on := sin(_time * 3.0 + index * 1.7) > 0.0
		_animation.draw_rect(Rect2(at - Vector2(7, 11), Vector2(14, 22)), Color("10252f"))
		_animation.draw_rect(Rect2(at - Vector2(4, 8), Vector2(8, 6)), accent if on else Color(accent, 0.2))
		_animation.draw_rect(Rect2(at - Vector2(4, -2), Vector2(8, 6)), Color(DONE, 0.25) if on else DONE)
	if _has_terminal:
		_animation.draw_set_transform(_center + Vector2(0, 44), 0.0, Vector2(1.0, 0.5))
		_animation.draw_arc(Vector2.ZERO, 118.0, 0, TAU, 64, Color(accent, 0.75), 4.0)
		if accent != DONE:
			# Anel que se expande para indicar onde interagir.
			var wave := fposmod(_time * 0.8, 1.0)
			_animation.draw_arc(Vector2.ZERO, 118.0 + wave * 70.0, 0, TAU, 64, Color(accent, 0.6 * (1.0 - wave)), 4.0)
		_animation.draw_set_transform(Vector2.ZERO)
	# Por último, para os pulsos passarem por baixo da placa.
	_draw_plaque(accent)

func _draw_pulses(points: PackedVector2Array, color: Color, phase: float) -> void:
	var length := 0.0
	for index in points.size() - 1:
		length += points[index].distance_to(points[index + 1])
	for pulse in 2:
		var travelled := fposmod(_time * 130.0 + (phase + pulse * 0.5) * length, length)
		for tail in 5:
			var at := _point_at(points, travelled - tail * 8.0)
			_animation.draw_circle(at, 6.0 - tail, Color(color.lightened(0.4), 1.0 - tail * 0.2))

func _point_at(points: PackedVector2Array, distance: float) -> Vector2:
	var remaining := maxf(distance, 0.0)
	for index in points.size() - 1:
		var step := points[index].distance_to(points[index + 1])
		if remaining <= step:
			return points[index].lerp(points[index + 1], remaining / step)
		remaining -= step
	return points[-1]

func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(to_local(_floor.to_global(_floor.map_to_local(cell))) - _tile * 0.5, _tile)

func _inside(point: Vector2) -> bool:
	return _cells.has(_floor.local_to_map(_floor.to_local(to_global(point))))

func _find_center() -> Vector2:
	for node_name in ["TerminalInteraction", "InspectionInteraction"]:
		var area := _slot.get_node_or_null(node_name) as Node2D
		if area != null:
			_has_terminal = node_name == "TerminalInteraction"
			return area.position - Vector2(0, 8)
	return _bounds.get_center()

# Cada trilha sai de uma parede, numa direção, e chega perto do ponto da atividade.
func _build_traces() -> void:
	for degrees in [180.0, 130.0, 90.0, 35.0, 325.0]:
		var direction := Vector2.from_angle(deg_to_rad(degrees))
		var distance := 0.0
		while _inside(_center + direction * (distance + 16.0)) and distance < 900.0:
			distance += 16.0
		if distance < 190.0:
			continue
		var start := _center + direction * (distance - 14.0)
		var finish := _center + direction * 100.0
		var side := direction.orthogonal() * 36.0
		var elbow := start.lerp(finish, 0.55) + side
		if not _inside(elbow):
			elbow = start.lerp(finish, 0.55) - side
		_traces.append(PackedVector2Array([start, elbow, finish]))

# Luzes junto às paredes laterais, a cada três linhas do piso.
func _build_leds() -> void:
	var rows := {}
	for cell in _cells:
		var span: Vector2i = rows.get(cell.y, Vector2i(cell.x, cell.x))
		rows[cell.y] = Vector2i(mini(span.x, cell.x), maxi(span.y, cell.x))
	var keys := rows.keys()
	keys.sort()
	for index in range(2, keys.size() - 2, 3):
		var y: int = keys[index]
		var span: Vector2i = rows[y]
		_leds.append(_cell_rect(Vector2i(span.x, y)).get_center())
		_leds.append(_cell_rect(Vector2i(span.y, y)).get_center())

# Maior placa que cabe inteira na sala, abaixo ou acima da atividade.
func _find_plate() -> Rect2:
	for width in PLATE_WIDTHS:
		for offset in [268.0, 200.0, 140.0, -250.0, -190.0, -140.0, 340.0]:
			var plate := Rect2(_center + Vector2(-width * 0.5, offset), Vector2(width, PLATE_HEIGHT))
			if _inside(plate.position) and _inside(plate.end) \
					and _inside(Vector2(plate.end.x, plate.position.y)) and _inside(Vector2(plate.position.x, plate.end.y)):
				return plate
	return Rect2()

func _draw_plaque(color: Color) -> void:
	var index := _task_index()
	if index < 0 or _plate.size == Vector2.ZERO:
		return
	var title := "SALA %02d  ·  %s" % [index + 1, StudySession.current_topic().tasks[index].title.to_upper()]
	if _plate.size.x <= PLATE_WIDTHS[-1]:
		title = "SALA %02d" % (index + 1)
	var font := ThemeDB.fallback_font
	var font_size := 20
	while font_size > 13 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > _plate.size.x - 16:
		font_size -= 1
	_animation.draw_rect(_plate, Color(0.03, 0.09, 0.12, 0.92))
	_animation.draw_rect(_plate, color, false, 3.0)
	_animation.draw_string(font, _plate.position + Vector2(8, 31), title,
		HORIZONTAL_ALIGNMENT_CENTER, _plate.size.x - 16, font_size, Color("e8fcff"))

func _task_index() -> int:
	var tasks := StudySession.current_topic().tasks
	for index in tasks.size():
		if tasks[index].map_slot == _slot.get("slot_id"):
			return index
	return -1

func _accent() -> Color:
	var index := _task_index()
	if index >= 0 and StudySession.task_state(StudySession.current_topic().tasks[index].id) == &"completed":
		return DONE
	return _color

func _build_light() -> PointLight2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 512
	texture.height = 512
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var light := PointLight2D.new()
	light.texture = texture
	light.position = _center
	add_child(light)
	return light
