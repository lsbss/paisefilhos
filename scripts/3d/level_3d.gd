extends Node3D
## Casa 3D: assa a navmesh, instancia HUD, jogador e filhos.

@onready var nav_region: NavigationRegion3D = $NavigationRegion3D
@onready var player_spawn: Marker3D = $SpawnPoints/PlayerSpawn
@onready var child_spawn_points: Node3D = $SpawnPoints/ChildSpawnPoints
@onready var exit_area: Area3D = $ExitArea
@onready var bathroom_area: Area3D = $BathroomArea

## Precisam bater com o NavigationAgent3D dos filhos.
const AGENT_RADIUS: float = 0.4
const AGENT_HEIGHT: float = 1.6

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

	await _bake_navmesh()

	add_child(hud_scene.instantiate())
	spawn_player()
	spawn_children()

## Assa a navmesh a partir das caixas da cena.
##
## Por que nao usar nav_region.bake_navigation_mesh(): esse caminho parseia a
## geometria lendo as malhas de volta da GPU (o proprio Godot avisa sobre isso).
## O recurso resultante fica correto no lado do cliente -- polygon_count certo --
## mas nunca chega ao NavigationServer3D: o mapa itera e responde toda consulta
## de caminho vazia, para sempre, sem erro algum. Verificado experimentalmente
## neste projeto com 400 frames de espera.
##
## O caminho que funciona e o documentado para bake em runtime: montar um
## NavigationMeshSourceGeometryData3D com add_mesh() e assar com
## NavigationServer3D.bake_from_source_geometry_data(). Fica consultavel em
## ~6 frames de fisica.
func _bake_navmesh() -> void:
	# Os CSGBox3D so geram malha e colisao no frame seguinte ao _ready().
	await get_tree().process_frame

	var fonte := NavigationMeshSourceGeometryData3D.new()
	_coletar_caixas(nav_region, fonte)

	# A cena deixa a NavigationRegion3D SEM navmesh de proposito: esta e a
	# primeira e unica atribuicao. Atribuir por cima de um recurso ja existente
	# nao chega a ser propagado para o servidor.
	var malha := NavigationMesh.new()
	malha.agent_radius = AGENT_RADIUS
	malha.agent_height = AGENT_HEIGHT

	NavigationServer3D.bake_from_source_geometry_data(malha, fonte)
	nav_region.navigation_mesh = malha

## A cena e a fonte unica de verdade da planta: cada CSGBox3D sob a regiao
## vira geometria de origem da navmesh, com sua propria transformacao.
func _coletar_caixas(node: Node, fonte: NavigationMeshSourceGeometryData3D) -> void:
	for child in node.get_children():
		if child is CSGBox3D:
			var caixa := BoxMesh.new()
			caixa.size = child.size
			fonte.add_mesh(caixa, nav_region.global_transform.affine_inverse() * child.global_transform)
		_coletar_caixas(child, fonte)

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
