extends CharacterBody3D
## Pai/mae no modo 3D. Movimento top-down relativo ao mundo (camera com yaw
## travado). Dono da lista de filhos rebocados e das regras de reboque.

const SPEED: float = 5.0
const GRAVITY: float = 18.0
## Uma mao cada. O limite e o que obriga a escolher quem levar.
const MAX_HELD: int = 2
## Cada filho rebocado cobra seu preco: levar dois e uma aposta.
const SLOWDOWN_PER_HELD: float = 0.12

var held_children: Array = []

func _ready() -> void:
	add_to_group("player")
	if has_node("CaptureArea"):
		var capture_area: Area3D = $CaptureArea
		capture_area.body_entered.connect(_on_capture_area_body_entered)

func _physics_process(delta: float) -> void:
	_limpar_rebocados_invalidos()

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := Vector3(input.x, 0.0, input.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	var speed := current_speed()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func current_speed() -> float:
	# Piso de 40% para que dois filhos deixem lento, nao imovel.
	return SPEED * maxf(0.4, 1.0 - SLOWDOWN_PER_HELD * float(held_children.size()))

func _on_capture_area_body_entered(body: Node3D) -> void:
	if body.has_method("can_be_grabbed"):
		try_grab(body)

## Confirmacao de distancia antes de aceitar uma captura.
##
## Observado: no primeiro passo de fisica depois que o nivel spawna pai/mae e
## seis filhos no mesmo frame, chegaram eventos body_entered de corpos
## distantes, consumindo as duas vagas antes de qualquer interacao real. A
## causa exata nao foi isolada -- pode ser ordem de registro no broadphase ou
## transformacao ainda nao aplicada no frame do spawn.
##
## Independente da causa, confirmar a distancia e barato e correto: 1.0 m e
## mais permissivo que o raio da propria CaptureArea (0.75 m), entao nada de
## legitimo e recusado em jogo. Trata sintoma de proposito.
const GRAB_CONFIRM_DISTANCE: float = 1.0

func try_grab(child: Node3D) -> bool:
	if held_children.size() >= MAX_HELD:
		return false
	if not child.can_be_grabbed():
		return false
	var aqui := Vector2(global_position.x, global_position.z)
	var la := Vector2(child.global_position.x, child.global_position.z)
	if aqui.distance_to(la) > GRAB_CONFIRM_DISTANCE:
		return false
	held_children.append(child)
	child.on_grabbed(self)
	return true

## Chamado pelo filho quando ele se solta sozinho.
func release(child: Node3D) -> void:
	held_children.erase(child)

func _limpar_rebocados_invalidos() -> void:
	var validos: Array = []
	for c in held_children:
		if is_instance_valid(c):
			validos.append(c)
	held_children = validos

## Consumido pela HUD. Devolve quantos estao de mao dada e a fracao de
## resistencia do filho mais proximo de se soltar (1.0 = acabou de ser pego).
func get_held_info() -> Dictionary:
	var menor := 1.0
	for c in held_children:
		if is_instance_valid(c) and c.has_method("hold_ratio"):
			menor = minf(menor, c.hold_ratio())
	return {
		"count": held_children.size(),
		"max": MAX_HELD,
		"ratio": menor if held_children.size() > 0 else 0.0,
	}

## Chamado pelo nivel quando o pai/mae entra na area do banheiro.
func deliver_held() -> void:
	for child in held_children.duplicate():
		if is_instance_valid(child) and child.has_method("on_delivered"):
			child.on_delivered()
	held_children.clear()
