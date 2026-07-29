extends CharacterBody3D
## Filho no modo 3D. Navega por NavigationAgent3D em vez de vetor cru,
## que e o que permite contornar paredes e atravessar portas.

enum State { FLEEING, SEEKING_EXIT, HELD, CAUGHT }

const SPEED: float = 3.2
const GRAVITY: float = 18.0
const FLEE_DISTANCE: float = 5.0
const REPLAN_INTERVAL: float = 0.5
const FLEE_TARGET_DISTANCE: float = 6.0

const HOLD_DURATION: float = 6.0
const IMMUNITY_DURATION: float = 1.5
const FOLLOW_DISTANCE: float = 1.0
## Um pouco mais rapido que o valor original: seguir por navmesh percorre a
## rota real pelo corredor (mais longa que a linha reta que a constante
## original assumia), entao precisa de folga para cobrir a mesma distancia
## no mesmo tempo.
const FOLLOW_SPEED: float = 5.6

@onready var agent: NavigationAgent3D = $NavigationAgent3D

var state: int = State.SEEKING_EXIT
var game_manager: Node = null
var rng := RandomNumberGenerator.new()
var _replan_timer: float = 0.0

var holder: Node3D = null
var _hold_timer: float = 0.0
var _immunity_timer: float = 0.0

func _ready() -> void:
	rng.randomize()
	add_to_group("child")
	game_manager = get_node_or_null("/root/GameManager")
	# Sem isto, o filho e o pai/mae (dois CharacterBody3D solidos) se
	# empurram fisicamente quando coincidem de posicao -- e o proprio
	# reboque exige exatamente essa coincidencia. A engine resolve a
	# interpenetracao profunda empurrando o corpo para cima, tirando-o do
	# alcance da CaptureArea antes que ela detecte a sobreposicao.
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		add_collision_exception_with(player)
		player.add_collision_exception_with(self)

func _physics_process(delta: float) -> void:
	if _immunity_timer > 0.0:
		_immunity_timer -= delta

	if state == State.CAUGHT:
		return

	if state == State.HELD:
		_processar_reboque(delta)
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

## Seguir usa o mesmo NavigationAgent3D da fuga. A ideia original era
## movimento direto (o pai/mae normalmente esta a menos de um metro, e pedir
## rota para isso so geraria tremedeira), mas a casa tem paredes internas
## entre os quartos e o corredor central: se o pai/mae atravessa a casa
## enquanto reboca, o filho em linha reta fica preso num canto de parede
## para sempre. Perto do alvo (dentro de FOLLOW_DISTANCE) ainda anda direto,
## sem consultar o mapa.
func _processar_reboque(delta: float) -> void:
	_hold_timer -= delta
	if _hold_timer <= 0.0 or not is_instance_valid(holder):
		break_free()
		return

	var alvo := holder.global_position
	var distancia := global_position.distance_to(alvo)
	if distancia <= FOLLOW_DISTANCE:
		velocity.x = 0.0
		velocity.z = 0.0
	elif NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		# Mapa ainda nao sincronizou: linha reta como recurso temporario.
		var direcao := alvo - global_position
		direcao.y = 0.0
		direcao = direcao.normalized()
		velocity.x = direcao.x * FOLLOW_SPEED
		velocity.z = direcao.z * FOLLOW_SPEED
	else:
		_replan_timer -= delta
		if _replan_timer <= 0.0:
			_replan_timer = REPLAN_INTERVAL
			agent.target_position = NavigationServer3D.map_get_closest_point(
				agent.get_navigation_map(), alvo)
		if agent.is_navigation_finished():
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			var proximo := agent.get_next_path_position()
			var direcao := proximo - global_position
			direcao.y = 0.0
			if direcao.length() > 0.01:
				direcao = direcao.normalized()
				velocity.x = direcao.x * FOLLOW_SPEED
				velocity.z = direcao.z * FOLLOW_SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func can_be_grabbed() -> bool:
	return state != State.CAUGHT and state != State.HELD and _immunity_timer <= 0.0

func on_grabbed(novo_holder: Node3D) -> void:
	state = State.HELD
	holder = novo_holder
	_hold_timer = HOLD_DURATION
	_replan_timer = 0.0

## Fracao de resistencia restante: 1.0 acabou de ser pego, 0.0 vai se soltar.
func hold_ratio() -> float:
	return clampf(_hold_timer / HOLD_DURATION, 0.0, 1.0)

## Impede repegar no mesmo passo, o que anularia a fuga.
func break_free() -> void:
	if is_instance_valid(holder) and holder.has_method("release"):
		holder.release(self)
	holder = null
	state = State.FLEEING
	_immunity_timer = IMMUNITY_DURATION
	_replan_timer = 0.0

## Entregue no banheiro: e isto que conta como capturado, nao o toque.
func on_delivered() -> void:
	if state == State.CAUGHT:
		return
	state = State.CAUGHT
	holder = null
	if game_manager != null and game_manager.has_method("on_child_caught"):
		game_manager.on_child_caught()
	queue_free()

## A porta da rua so vale para quem esta livre. Sem esta guarda, o pai/mae
## faria o filho "escapar" ao carrega-lo pela porta.
func on_escape() -> void:
	if state == State.CAUGHT or state == State.HELD:
		return
	state = State.CAUGHT
	if game_manager != null and game_manager.has_method("on_child_escaped"):
		game_manager.on_child_escaped()
	queue_free()
