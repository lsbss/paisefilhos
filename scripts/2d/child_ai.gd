extends CharacterBody2D

enum State { FLEEING, SEEKING_EXIT, CAUGHT }

var state: int = State.SEEKING_EXIT
var speed: float = 95.0
var flee_distance: float = 180.0
var rng := RandomNumberGenerator.new()
var game_manager: Node = null

func _ready() -> void:
	rng.randomize()
	add_to_group("child")
	if has_node("/root/GameManager"):
		game_manager = get_node("/root/GameManager")

func _physics_process(_delta: float) -> void:
	if state == State.CAUGHT:
		return

	var player = get_tree().get_first_node_in_group("player")
	var exit_node = get_tree().get_first_node_in_group("exit")
	if player == null:
		return

	var distance_to_player := global_position.distance_to(player.global_position)
	if distance_to_player <= flee_distance:
		state = State.FLEEING
	else:
		state = State.SEEKING_EXIT

	var direction := Vector2.ZERO
	if state == State.FLEEING:
		direction = (global_position - player.global_position).normalized()
	else:
		if exit_node != null:
			direction = (exit_node.global_position - global_position).normalized()
		else:
			direction = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()

	direction += Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))
	direction = direction.normalized()

	if is_blocked(direction):
		direction = direction.rotated(PI / 2.0)
		direction = direction.normalized()

	velocity = direction * speed
	move_and_slide()
	# A fuga e detectada pelo sinal body_entered da porta (ver level_01.gd),
	# nao por distancia ate o centro da Area2D.

func is_blocked(direction: Vector2) -> bool:
	var space_state = get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + direction * 26.0)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func on_caught() -> void:
	if state == State.CAUGHT:
		return
	state = State.CAUGHT
	if game_manager != null and game_manager.has_method("on_child_caught"):
		game_manager.on_child_caught()
	queue_free()

func on_escape() -> void:
	if state == State.CAUGHT:
		return
	state = State.CAUGHT
	if game_manager != null and game_manager.has_method("on_child_escaped"):
		game_manager.on_child_escaped()
	queue_free()
