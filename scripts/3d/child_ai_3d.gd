extends CharacterBody3D
## Filho no modo 3D. Navega por NavigationAgent3D em vez de vetor cru,
## que e o que permite contornar paredes e atravessar portas.

enum State { FLEEING, SEEKING_EXIT, CAUGHT }

const SPEED: float = 3.2
const GRAVITY: float = 18.0
const FLEE_DISTANCE: float = 5.0
const REPLAN_INTERVAL: float = 0.5
const FLEE_TARGET_DISTANCE: float = 6.0

@onready var agent: NavigationAgent3D = $NavigationAgent3D

var state: int = State.SEEKING_EXIT
var game_manager: Node = null
var rng := RandomNumberGenerator.new()
var _replan_timer: float = 0.0

func _ready() -> void:
	rng.randomize()
	add_to_group("child")
	game_manager = get_node_or_null("/root/GameManager")

func _physics_process(delta: float) -> void:
	if state == State.CAUGHT:
		return

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return

	# No primeiro(s) frame(s) apos o spawn o NavigationServer3D ainda nao
	# sincronizou o mapa; consultar antes disso gera erro no console.
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return

	state = State.FLEEING if global_position.distance_to(player.global_position) <= FLEE_DISTANCE \
		else State.SEEKING_EXIT

	_replan_timer -= delta
	if _replan_timer <= 0.0:
		_replan_timer = REPLAN_INTERVAL
		agent.target_position = _pick_target(player)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if agent.is_navigation_finished():
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		var proximo := agent.get_next_path_position()
		var direcao := proximo - global_position
		direcao.y = 0.0
		if direcao.length() > 0.01:
			direcao = direcao.normalized()
			velocity.x = direcao.x * SPEED
			velocity.z = direcao.z * SPEED

	move_and_slide()

func _pick_target(player: Node3D) -> Vector3:
	if state == State.FLEEING:
		var fuga := global_position - player.global_position
		fuga.y = 0.0
		if fuga.length() < 0.01:
			fuga = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		var bruto := global_position + fuga.normalized() * FLEE_TARGET_DISTANCE
		# Sem projetar na navmesh, o alvo pode cair dentro de uma parede
		# e o agente para de gerar caminho.
		return NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), bruto)
	var saida := get_tree().get_first_node_in_group("exit") as Node3D
	if saida != null:
		return saida.global_position
	return global_position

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
