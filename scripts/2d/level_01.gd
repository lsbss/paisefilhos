extends Node2D
## Nivel de teste do MVP: instancia HUD, player e filhos nos pontos de spawn.

@onready var player_spawn: Marker2D = $SpawnPoints/PlayerSpawn
@onready var child_spawn_points: Node2D = $SpawnPoints/ChildSpawnPoints
@onready var exit_area: Area2D = $ExitArea

var player_scene: PackedScene
var child_scene: PackedScene
var hud_scene: PackedScene

func _ready() -> void:
	player_scene = load("res://scenes/2d/Player.tscn")
	child_scene = load("res://scenes/2d/Child.tscn")
	hud_scene = load("res://scenes/UI_HUD.tscn")

	exit_area.add_to_group("exit")
	exit_area.body_entered.connect(_on_exit_body_entered)

	var hud = hud_scene.instantiate()
	add_child(hud)
	spawn_player()
	spawn_children()

func spawn_player() -> void:
	var player = player_scene.instantiate()
	add_child(player)
	player.global_position = player_spawn.global_position

func spawn_children() -> void:
	var game_manager = get_node_or_null("/root/GameManager")
	if game_manager == null:
		return
	var child_spawns = child_spawn_points.get_children()
	var wanted: int = min(game_manager.child_count, child_spawns.size())
	for index in range(wanted):
		var child = child_scene.instantiate()
		add_child(child)
		child.global_position = child_spawns[index].global_position
	# Sincroniza a meta do GameManager com o que realmente nasceu, senao a
	# vitoria do pai/mae fica impossivel se faltarem pontos de spawn.
	game_manager.set_active_children(wanted)

func _on_exit_body_entered(body: Node2D) -> void:
	if body.has_method("on_escape"):
		body.on_escape()
