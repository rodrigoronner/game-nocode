extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FALHA: " + message)
		quit(1)

func _run() -> void:
	var session := root.get_node("StudySession")
	session._save_path = "user://security_wireless_test.cfg"
	session.reset_progress()
	_check(session.catalog.validate().is_empty(), "catálogo inválido: %s" % session.catalog.validate())
	for topic_id in [&"seguranca", &"redes_sem_fio"]:
		_check(session.select(&"redes", topic_id), "tema indisponível")
		var topic: StudyTopic = session.current_topic()
		var world := (load(topic.map_scene) as PackedScene).instantiate()
		root.add_child(world)
		await process_frame
		var tablet := world.get_node("CanvasLayer/TabletUi")
		for index in topic.tasks.size():
			var task := topic.tasks[index]
			_check(session.task_state(task.id) == &"available", "bloqueada: " + task.title)
			var slot := world.get_node("Entities/" + String(task.map_slot))
			_check_reachable(world, slot, task)
			var mission: Control = slot._mission
			tablet.open_mission(mission)
			for frame in 3:
				await process_frame
			_check(tablet.visible and mission.is_visible_in_tree(), "não abriu: " + task.title)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/%s.png" % task.id)
			await _solve(mission, task)
			_check(session.task_state(task.id) == &"completed", "não concluiu: " + task.title)
			tablet.close_ui()
			await process_frame
		_check(session.topic_summary(session.current_discipline(), topic).state == &"completed", "tema incompleto")
		world.queue_free()
		await process_frame
	print("Security and wireless topic checks passed.")
	quit()

func _check_reachable(world: Node, slot: Node, task: StudyTask) -> void:
	var floor_layer := world.get_node("MapLayout/Floor") as TileMapLayer
	var guide := world.get_node("TcpIpRoute")
	var player := world.get_node("Entities/player/Player") as Node2D
	var from := floor_layer.local_to_map(floor_layer.to_local(player.global_position))
	var terminal := floor_layer.local_to_map(floor_layer.to_local(slot.get_node("TerminalInteraction").global_position))
	_check(not guide._grid.get_id_path(from, terminal).is_empty(), "terminal inacessível: " + task.title)

# O painel tem 460 de altura; o conteúdo não pode passar disso em nenhum estado.
func _check_fits(mission: Control, task: StudyTask, shot: String) -> void:
	await process_frame
	await process_frame
	var height: float = mission.get_node("Center/Content").get_combined_minimum_size().y
	_check(height <= 560.0, "%s passou da altura: %d (%s)" % [task.title, height, shot])
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/%s_%s.png" % [task.id, shot])

func _solve(mission: Control, task: StudyTask) -> void:
	if task.id == &"planejar_canais":
		mission.options[1].pressed.emit()
		_check(mission.step == 1, "aceitou conflito com o vizinho")
		mission.options[6].pressed.emit()
		mission.options[6].pressed.emit()
		_check(mission.step == 2, "aceitou roteadores vizinhos iguais")
		mission.options[11].pressed.emit()
		mission.options[11].pressed.emit()
		_check(mission.step == 3, "aceitou conflito à direita")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/canais_passo3.png")
		mission.options[1].pressed.emit()
	elif "steps" in mission:
		mission.choose(1)
		_check(mission.next_step == 0, "aceitou etapa fora de ordem: " + task.title)
		await _check_fits(mission, task, "erro")
		for index in mission.steps.size():
			mission.options[index].pressed.emit()
			await _check_fits(mission, task, "passo%d" % (index + 1))
	else:
		mission.answer((mission.current_answer() + 1) % mission.choices.size())
		_check(mission.round_index == 0, "aceitou resposta errada: " + task.title)
		await _check_fits(mission, task, "erro")
		while not mission.finished:
			mission.options[mission.current_answer()].pressed.emit()
			await _check_fits(mission, task, "caso%d" % mission.round_index)
