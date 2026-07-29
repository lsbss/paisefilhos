extends Node3D
## Casa 3D: instancia HUD, jogador e filhos.
##
## A navmesh NAO e assada aqui. Ela e assada no editor (selecione o no
## NavigationRegion3D e clique em "Bake NavMesh") e fica salva dentro de
## Level3D.tscn. Esse e o fluxo padrao da engine.
##
## Bake em runtime foi tentado e abandonado: nav_region.bake_navigation_mesh()
## parseia a geometria lendo as malhas de volta da GPU, e o resultado fica
## correto no recurso -- polygon_count certo, limites certos -- mas nunca chega
## ao NavigationServer3D. O mapa itera e responde toda consulta de caminho
## vazia, para sempre, sem erro algum.

@onready var nav_region: NavigationRegion3D = $NavigationRegion3D
@onready var player_spawn: Marker3D = $SpawnPoints/PlayerSpawn
@onready var child_spawn_points: Node3D = $SpawnPoints/ChildSpawnPoints
@onready var exit_area: Area3D = $ExitArea
@onready var bathroom_area: Area3D = $BathroomArea

var player_scene: PackedScene
var child_scene: PackedScene
var hud_scene: PackedScene

func _ready() -> void:
	player_scene = load("res://scenes/3d/Player3D.tscn")
	child_scene = load("res://scenes/3d/Child3D.tscn")
	hud_scene = load("res://scenes/UI_HUD.tscn")

	exit_area.add_to_group("exit")
	bathroom_area.add_to_group("bathroom")
	exit_area.body_entered.connect(_on_exit_body_entered)
	bathroom_area.body_entered.connect(_on_bathroom_body_entered)

	_avisar_se_navmesh_vazia()

	add_child(hud_scene.instantiate())
	spawn_player()
	spawn_children()

## Falha barulhenta: sem navmesh os filhos simplesmente nao andam, e sem este
## aviso o sintoma nao aponta para a causa.
func _avisar_se_navmesh_vazia() -> void:
	var malha: NavigationMesh = nav_region.navigation_mesh
	if malha == null or malha.get_polygon_count() == 0:
		push_warning(
			"Navmesh vazia em Level3D.tscn. Abra a cena no editor, selecione o no " +
			"NavigationRegion3D e clique em 'Bake NavMesh', depois salve a cena.")

func spawn_player() -> void:
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = player_spawn.global_position
	var rig := get_node_or_null("CameraRig")
	if rig != null:
		rig.target_path = rig.get_path_to(player)

func spawn_children() -> void:
	var game_manager = get_node_or_null("/root/GameManager")
	if game_manager == null:
		return
	var spawns := child_spawn_points.get_children()
	var wanted: int = min(game_manager.child_count, spawns.size())
	for index in range(wanted):
		var child = child_scene.instantiate()
		add_child(child)
		child.global_position = spawns[index].global_position
	game_manager.set_active_children(wanted)

func _on_exit_body_entered(body: Node3D) -> void:
	if body.has_method("on_escape"):
		body.on_escape()

func _on_bathroom_body_entered(body: Node3D) -> void:
	if body.has_method("deliver_held"):
		body.deliver_held()
