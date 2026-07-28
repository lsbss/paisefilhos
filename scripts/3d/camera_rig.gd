extends Node3D
## Segue o alvo suavemente sem nunca girar: o yaw travado e o que mantem
## WASD mapeando direto para as direcoes do mundo.

@export var target_path: NodePath
@export var follow_speed: float = 6.0

func _process(delta: float) -> void:
	var target := get_node_or_null(target_path) as Node3D
	if target == null:
		return
	global_position = global_position.lerp(target.global_position, min(1.0, delta * follow_speed))
