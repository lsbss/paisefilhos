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

	var vs: PackedVector3Array = region.navigation_mesh.get_vertices()
	if vs.size() > 0:
		var vmin := vs[0]
		var vmax := vs[0]
		for v in vs:
			vmin = vmin.min(v)
			vmax = vmax.max(v)
		print("     navmesh abrange de %s ate %s" % [str(vmin), str(vmax)])
		print("     regiao transform: %s" % str(region.global_transform.origin))
		print("     saida em: %s" % str(exit_node.global_position))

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
