extends Node
## Smoke test headless do MVP.
## Executar com:
##   Godot_console.exe --headless --path <projeto> res://tests/SmokeTest.tscn
## Sai com codigo 0 se tudo passar, 1 caso contrario.

var failures: Array[String] = []

func _ready() -> void:
	await get_tree().process_frame
	_test_autoload()
	await _test_main_menu()
	await _test_level_spawn_and_gameplay()
	_finish()

func check(condition: bool, message: String) -> void:
	if condition:
		print("  [OK]   ", message)
	else:
		failures.append(message)
		print("  [FALHA] ", message)

func _test_autoload() -> void:
	print("== GameManager ==")
	var gm := get_node_or_null("/root/GameManager")
	check(gm != null, "autoload GameManager registrado em /root/GameManager")
	if gm != null:
		check(gm.has_method("start_game"), "GameManager expoe start_game()")
		check(gm.has_method("on_child_caught"), "GameManager expoe on_child_caught()")
		check(gm.has_method("on_child_escaped"), "GameManager expoe on_child_escaped()")
		check("last_result" in gm, "GameManager guarda o resultado da ultima partida")
		check("mode" in gm, "GameManager guarda o modo da partida")
		check(gm.level_scene_for(gm.GameMode.DOIS_D) == "res://scenes/2d/Level01.tscn",
			"modo 2D resolve para o Level01 2D")
		check(gm.level_scene_for(gm.GameMode.TRES_D) == "res://scenes/3d/Level3D.tscn",
			"modo 3D resolve para o Level3D")
		check("auto_return_to_menu" in gm, "GameManager permite desligar a volta automatica ao menu")

func _test_main_menu() -> void:
	print("== Menu inicial (Main.tscn) ==")
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var menu := main.find_child("ConfigMenu", true, false)
	check(menu != null, "Main.tscn contem a tela de configuracao pre-partida")
	if menu != null:
		check(menu.find_child("ChildSlider", true, false) != null, "menu tem slider de quantidade de filhos")
		check(menu.find_child("TimeSlider", true, false) != null, "menu tem slider de tempo de partida")
		check(menu.find_child("StartButton", true, false) != null, "menu tem botao de iniciar partida")

		# Entregar seis filhos no banheiro leva muito mais tempo que encostar
		# em seis: o tempo sugerido acompanha o modo escolhido.
		var seletor: OptionButton = menu.find_child("ModeOption", true, false)
		var slider_tempo: HSlider = menu.find_child("TimeSlider", true, false)
		if seletor != null and slider_tempo != null:
			seletor.selected = 1
			seletor.item_selected.emit(1)
			await get_tree().process_frame
			check(slider_tempo.value >= 120.0,
				"modo 3D sugere partida mais longa (%d s)" % int(slider_tempo.value))
			seletor.selected = 0
			seletor.item_selected.emit(0)
			await get_tree().process_frame
			check(slider_tempo.value == 60.0, "modo 2D volta para 60 s")
		check(menu.find_child("ModeOption", true, false) != null, "menu tem seletor de modo 2D/3D")
	main.queue_free()
	await get_tree().process_frame

func _test_level_spawn_and_gameplay() -> void:
	print("== Level01: spawn, IA, captura e fuga ==")
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return

	gm.child_count = 6
	gm.match_time = 60.0
	gm.time_remaining = 60.0
	gm.caught_children = 0
	gm.escaped_children = 0
	# escape_threshold alto durante todo o teste: end_game() chamaria
	# change_scene_to_file(), o que liberaria este proprio no de teste.
	gm.escape_threshold = 999
	gm.game_active = true

	var level: Node = load("res://scenes/2d/Level01.tscn").instantiate()
	add_child(level)
	await get_tree().process_frame

	var children := get_tree().get_nodes_in_group("child")
	check(children.size() == 6, "spawnou 6 filhos quando child_count=6 (spawnou %d)" % children.size())
	check(get_tree().get_first_node_in_group("player") != null, "player spawnou e entrou no grupo 'player'")
	check(get_tree().get_first_node_in_group("exit") != null, "porta de saida esta no grupo 'exit'")

	# Deixa a IA rodar: com o player parado no centro, os filhos devem buscar a saida.
	var start_positions := {}
	for c in children:
		start_positions[c] = c.global_position
	for i in range(90):
		await get_tree().physics_frame
	var moved := 0
	for c in children:
		if is_instance_valid(c) and c.global_position.distance_to(start_positions[c]) > 20.0:
			moved += 1
	check(moved > 0, "a IA dos filhos move os NPCs (%d de %d se moveram)" % [moved, children.size()])

	# Captura: encosta o player em um filho vivo.
	var player := get_tree().get_first_node_in_group("player")
	var target: Node2D = null
	for c in get_tree().get_nodes_in_group("child"):
		if is_instance_valid(c):
			target = c
			break
	var caught_before: int = gm.caught_children
	if target != null and player != null:
		player.global_position = target.global_position
		for i in range(6):
			await get_tree().physics_frame
	check(gm.caught_children > caught_before, "encostar no filho registra captura no GameManager")

	# Fuga: coloca um filho dentro da area da porta (nao no centro exato).
	var exit_node: Node2D = get_tree().get_first_node_in_group("exit")
	var runner: Node2D = null
	for c in get_tree().get_nodes_in_group("child"):
		if is_instance_valid(c) and c != target:
			runner = c
			break
	var escaped_before: int = gm.escaped_children
	if runner != null and exit_node != null:
		if player != null:
			player.global_position = Vector2(100, 100)
		runner.global_position = exit_node.global_position + Vector2(0, 45)
		for i in range(6):
			await get_tree().physics_frame
	check(gm.escaped_children > escaped_before, "entrar na area da porta registra fuga no GameManager")

	# Alcancabilidade: a partir do spawn, a IA precisa conseguir chegar na porta.
	gm.escaped_children = 0
	gm.game_active = true
	for c in get_tree().get_nodes_in_group("child"):
		if is_instance_valid(c):
			c.queue_free()
	await get_tree().physics_frame
	var scout: Node2D = load("res://scenes/2d/Child.tscn").instantiate()
	level.add_child(scout)
	scout.global_position = Vector2(960, 260)
	if player != null:
		player.global_position = Vector2(100, 100)
	var reached := false
	for i in range(900):
		await get_tree().physics_frame
		if gm.escaped_children > 0 or not is_instance_valid(scout):
			reached = true
			break
	check(reached, "um filho consegue alcancar a porta de saida a partir do spawn")

func _finish() -> void:
	print("")
	if failures.is_empty():
		print("SMOKE TEST: todas as verificacoes passaram.")
		get_tree().quit(0)
	else:
		print("SMOKE TEST: %d falha(s):" % failures.size())
		for f in failures:
			print("  - ", f)
		get_tree().quit(1)
