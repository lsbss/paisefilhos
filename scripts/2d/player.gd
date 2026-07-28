extends CharacterBody2D
class_name Player

const SPEED: float = 220.0

func _ready() -> void:
	add_to_group("player")
	if has_node("CaptureArea"):
		var capture_area: Area2D = $CaptureArea
		capture_area.body_entered.connect(_on_capture_area_body_entered)
		capture_area.area_entered.connect(_on_capture_area_area_entered)

func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_action_pressed("move_up"):
		direction.y -= 1
	if Input.is_action_pressed("move_down"):
		direction.y += 1
	if Input.is_action_pressed("move_left"):
		direction.x -= 1
	if Input.is_action_pressed("move_right"):
		direction.x += 1
	if direction.length() > 0:
		direction = direction.normalized()
	velocity = direction * SPEED
	move_and_slide()

func _on_capture_area_body_entered(body: Node2D) -> void:
	if body.has_method("on_caught"):
		body.on_caught()

func _on_capture_area_area_entered(area: Area2D) -> void:
	if area.has_method("on_caught"):
		area.on_caught()
