extends Node

var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
	if condition:
		print("  [OK]   ", message)
	else:
		failures.append(message)
		print("  [FALHA] ", message)

func _ready() -> void:
	await get_tree().process_frame
	await _test_player()
	await _test_level()
	await _test_child_ai()
	await _test_mao_dada()
	await _test_casos_de_borda()
	await _test_fim_de_partida()
	_finish()

func _test_player() -> void:
	print("== Player 3D ==")
	var player: Node3D = load("res://scenes/3d/Player3D.tscn").instantiate()
	add_child(player)
	await get_tree().physics_frame
	check(player is CharacterBody3D, "Player3D e um CharacterBody3D")
	check(player.is_in_group("player"), "Player3D entra no grupo 'player'")
	var before: Vector3 = player.global_position
	player.velocity = Vector3(3.0, 0.0, 0.0)
	player.move_and_slide()
	await get_tree().physics_frame
	check(player.global_position.x > before.x, "Player3D se move no eixo X")
	player.queue_free()

func _test_level() -> void:
	print("== Level 3D: navmesh e areas ==")
	var level: Node3D = load("res://scenes/3d/Level3D.tscn").instantiate()
	add_child(level)
	# O _ready() do nivel consome um frame antes de assar, e o NavigationServer3D
	# leva mais alguns para o mapa virar consultavel. Esperar por condicao em vez
	# de por um numero magico de frames.
	for i in range(2):
		await get_tree().physics_frame

	check(get_tree().get_first_node_in_group("exit") != null, "porta da rua no grupo 'exit'")
	check(get_tree().get_first_node_in_group("bathroom") != null, "banheiro no grupo 'bathroom'")

	var region := level.find_child("NavigationRegion3D", true, false) as NavigationRegion3D
	check(region != null, "Level3D tem NavigationRegion3D")
	if region == null:
		return

	var map: RID = region.get_navigation_map()
	var spawns := level.find_child("ChildSpawnPoints", true, false)
	var exit_node: Node3D = get_tree().get_first_node_in_group("exit")
	check(spawns != null and spawns.get_child_count() >= 6, "ha ao menos 6 pontos de spawn")

	var poligonos: int = region.navigation_mesh.get_polygon_count() if region.navigation_mesh != null else 0
	check(poligonos > 0, "navmesh assou poligonos (%d)" % poligonos)

	var todos_alcancam := false
	if spawns != null and exit_node != null:
		# Espera o mapa ficar consultavel, ate 90 frames de fisica.
		for tentativa in range(90):
			var faltou := false
			for marker in spawns.get_children():
				var caminho := NavigationServer3D.map_get_path(
					map, marker.global_position, exit_node.global_position, true)
				if caminho.size() < 2:
					faltou = true
					break
			if not faltou:
				todos_alcancam = true
				print("     (mapa ficou consultavel no frame %d)" % tentativa)
				break
			await get_tree().physics_frame
	check(todos_alcancam, "todo spawn tem caminho navegavel ate a porta da rua")
	level.queue_free()
	await get_tree().process_frame

func _test_child_ai() -> void:
	print("== IA do filho 3D ==")
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		check(false, "GameManager disponivel")
		return
	gm.child_count = 6
	gm.caught_children = 0
	gm.escaped_children = 0
	gm.auto_return_to_menu = false
	gm.escape_threshold = 999
	gm.time_remaining = 300.0
	gm.game_active = true

	var level: Node3D = load("res://scenes/3d/Level3D.tscn").instantiate()
	add_child(level)
	for i in range(10):
		await get_tree().physics_frame

	var filhos := get_tree().get_nodes_in_group("child")
	check(filhos.size() == 6, "spawnou 6 filhos (spawnou %d)" % filhos.size())

	var inicio := {}
	for c in filhos:
		inicio[c] = c.global_position
	for i in range(150):
		await get_tree().physics_frame
	var moveram := 0
	for c in filhos:
		if is_instance_valid(c) and c.global_position.distance_to(inicio[c]) > 0.5:
			moveram += 1
	check(moveram > 0, "a IA move os filhos (%d de %d)" % [moveram, filhos.size()])

	var player: Node3D = get_tree().get_first_node_in_group("player")
	var alvo: Node3D = null
	for c in get_tree().get_nodes_in_group("child"):
		if is_instance_valid(c):
			alvo = c
			break
	var antes: int = gm.caught_children
	if alvo != null and player != null:
		player.global_position = alvo.global_position
		for i in range(8):
			await get_tree().physics_frame
	check(gm.caught_children == antes, "encostar NAO captura mais na hora")

	level.queue_free()
	await get_tree().process_frame

func _test_mao_dada() -> void:
	print("== Mao dada ==")
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		check(false, "GameManager disponivel")
		return
	gm.child_count = 6
	gm.caught_children = 0
	gm.escaped_children = 0
	gm.auto_return_to_menu = false
	gm.escape_threshold = 999
	gm.time_remaining = 300.0
	gm.game_active = true

	var level: Node3D = load("res://scenes/3d/Level3D.tscn").instantiate()
	add_child(level)
	for i in range(10):
		await get_tree().physics_frame

	var player: Node3D = get_tree().get_first_node_in_group("player")
	var filhos := get_tree().get_nodes_in_group("child")
	check(player.has_method("get_held_info"), "player expoe get_held_info()")

	# Encostar em tres filhos: so dois podem ser rebocados.
	var antes: int = gm.caught_children
	for i in range(3):
		if i < filhos.size():
			player.global_position = filhos[i].global_position
			for j in range(4):
				await get_tree().physics_frame
	var info: Dictionary = player.get_held_info()
	check(info["count"] == 2, "reboca no maximo 2 filhos (rebocando %d)" % info["count"])
	check(gm.caught_children == antes, "rebocar NAO conta como capturado")

	# Filho rebocado segue o pai/mae.
	var rebocado: Node3D = player.held_children[0]
	player.global_position = Vector3(0, 0, 0)
	for i in range(40):
		await get_tree().physics_frame
	check(rebocado.global_position.distance_to(player.global_position) < 2.5,
		"filho rebocado segue o pai/mae")

	# Penalidade de velocidade acumula por filho rebocado.
	check(player.current_speed() < player.SPEED, "rebocar deixa o pai/mae mais lento")

	# Entrega: levar os rebocados ao banheiro e o que marca ponto.
	var banheiro: Node3D = get_tree().get_first_node_in_group("bathroom")
	var rebocados_antes: int = player.get_held_info()["count"]
	var capturados_antes: int = gm.caught_children
	player.global_position = banheiro.global_position
	for i in range(8):
		await get_tree().physics_frame
	check(gm.caught_children == capturados_antes + rebocados_antes,
		"entregar no banheiro conta os %d rebocados" % rebocados_antes)
	check(player.get_held_info()["count"] == 0, "entrega esvazia as maos")

	var hud := level.find_child("HUD", true, false)
	check(hud != null, "HUD existe no nivel 3D")
	if hud != null:
		check(hud.find_child("HeldLabel", true, false) != null, "HUD tem contador de mao dada")
		check(hud.find_child("HoldBar", true, false) != null, "HUD tem barra de resistencia")

	level.queue_free()
	await get_tree().process_frame

func _test_casos_de_borda() -> void:
	print("== Casos de borda da mao dada ==")
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	gm.child_count = 6
	gm.caught_children = 0
	gm.escaped_children = 0
	gm.auto_return_to_menu = false
	gm.escape_threshold = 999
	gm.time_remaining = 300.0
	gm.game_active = true

	var level: Node3D = load("res://scenes/3d/Level3D.tscn").instantiate()
	add_child(level)
	for i in range(10):
		await get_tree().physics_frame

	var player: Node3D = get_tree().get_first_node_in_group("player")
	var filhos := get_tree().get_nodes_in_group("child")

	# CASO 1: filho de mao dada NAO conta como fuga ao cruzar a porta da rua.
	# Sem isto o pai/mae faz o filho escapar ao carrega-lo pela porta.
	player.global_position = filhos[0].global_position
	for i in range(4):
		await get_tree().physics_frame
	check(player.get_held_info()["count"] == 1, "pegou um filho para o teste da porta")
	var fugas_antes: int = gm.escaped_children
	var saida: Node3D = get_tree().get_first_node_in_group("exit")
	# Coloca o PROPRIO filho rebocado dentro da area, e nao o pai/mae. Movendo
	# so o pai/mae, o filho fica ~1m atras e talvez nem entre na area: o teste
	# passaria sem ter testado nada.
	player.held_children[0].global_position = saida.global_position
	for i in range(8):
		await get_tree().physics_frame
	check(gm.escaped_children == fugas_antes,
		"filho de mao dada NAO escapa ao passar pela porta da rua")

	# CASO 2: imunidade apos se soltar impede repegar no mesmo passo.
	var rebocado: Node3D = player.held_children[0]
	rebocado.break_free()
	await get_tree().physics_frame
	check(not rebocado.can_be_grabbed(), "filho recem-solto fica imune por um tempo")
	check(player.get_held_info()["count"] == 0, "soltar tira o filho das maos do pai/mae")

	level.queue_free()
	await get_tree().process_frame

func _test_fim_de_partida() -> void:
	print("== Fim de partida 3D ==")
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		check(false, "GameManager disponivel")
		return
	# Sem auto_return_to_menu = false, end_game() troca de cena e libera
	# este proprio no no meio do teste.
	gm.auto_return_to_menu = false
	gm.escape_threshold = 999
	gm.child_count = 6
	gm.caught_children = 0
	gm.escaped_children = 0
	gm.time_remaining = 300.0
	gm.last_result = ""
	gm.game_active = true

	var level: Node3D = load("res://scenes/3d/Level3D.tscn").instantiate()
	add_child(level)
	for i in range(10):
		await get_tree().physics_frame

	# Fuga: coloca um filho dentro da area da porta da rua.
	var saida: Node3D = get_tree().get_first_node_in_group("exit")
	var fugitivo: Node3D = get_tree().get_first_node_in_group("child")
	var antes: int = gm.escaped_children
	if fugitivo != null and saida != null:
		fugitivo.global_position = saida.global_position
		for i in range(8):
			await get_tree().physics_frame
	check(gm.escaped_children > antes, "entrar na porta da rua registra fuga")

	# O banheiro existe e e alcancavel: e o destino do pai/mae na proxima fatia.
	var banheiro: Node3D = get_tree().get_first_node_in_group("bathroom")
	var region := level.find_child("NavigationRegion3D", true, false) as NavigationRegion3D
	var ate_banheiro := 0
	if banheiro != null and region != null:
		ate_banheiro = NavigationServer3D.map_get_path(
			region.get_navigation_map(), Vector3(0, 0, 0), banheiro.global_position, true).size()
	check(ate_banheiro >= 2, "ha caminho navegavel do corredor ate o banheiro")

	# Fim do tempo encerra a partida.
	gm.game_active = true
	gm.last_result = ""
	gm.time_remaining = 0.01
	for i in range(4):
		await get_tree().process_frame
	check(gm.last_result == "time_up", "fim do tempo encerra a partida com 'time_up'")
	check(not gm.game_active, "partida encerrada desliga game_active")

	level.queue_free()
	await get_tree().process_frame

func _finish() -> void:
	print("")
	if failures.is_empty():
		print("SMOKE TEST 3D: todas as verificacoes passaram.")
		get_tree().quit(0)
	else:
		print("SMOKE TEST 3D: %d falha(s):" % failures.size())
		for f in failures:
			print("  - ", f)
		get_tree().quit(1)
