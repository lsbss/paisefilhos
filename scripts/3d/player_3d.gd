extends CharacterBody3D
## Pai/mae no modo 3D. Movimento top-down relativo ao mundo (camera com yaw travado).

const SPEED: float = 5.0
const GRAVITY: float = 18.0

func _ready() -> void:
	add_to_group("player")
	if has_node("CaptureArea"):
		var capture_area: Area3D = $CaptureArea
		capture_area.body_entered.connect(_on_capture_area_body_entered)

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := Vector3(input.x, 0.0, input.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _on_capture_area_body_entered(body: Node3D) -> void:
	if body.has_method("on_caught"):
		body.on_caught()
