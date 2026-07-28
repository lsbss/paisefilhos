extends CanvasLayer

@onready var timer_label: Label = $Control/Panel/TimerLabel
@onready var stats_label: Label = $Control/Panel/StatsLabel
var game_manager: Node = null

func _ready() -> void:
	if has_node("/root/GameManager"):
		game_manager = get_node("/root/GameManager")
		game_manager.child_count_updated.connect(_on_child_count_updated)
		game_manager.match_time_updated.connect(_on_time_updated)
		_on_child_count_updated(game_manager.caught_children, game_manager.child_count - game_manager.caught_children)
		_on_time_updated(game_manager.time_remaining)

func _on_child_count_updated(caught: int, remaining: int) -> void:
	stats_label.text = "Pego: %d | Restantes: %d" % [caught, remaining]

func _on_time_updated(time_left: float) -> void:
	var seconds := int(ceil(time_left))
	timer_label.text = "Tempo: %02d" % seconds
