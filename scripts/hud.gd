extends CanvasLayer

@onready var timer_label: Label = $Control/Panel/TimerLabel
@onready var stats_label: Label = $Control/Panel/StatsLabel
@onready var held_label: Label = $Control/Panel/HeldLabel
@onready var hold_bar: ProgressBar = $Control/Panel/HoldBar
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

## Pergunta ao jogador, e nao ao GameManager: mao dada e exclusiva do modo 3D,
## e o GameManager serve tambem ao 2D congelado. Enfiar estado de reboque no
## nucleo compartilhado vazaria a mecanica para o modo que nao a tem. No 2D o
## jogador nao sabe responder e os dois elementos ficam escondidos.
##
## Sem a barra de resistencia, "se solta" vira punicao aleatoria; com ela, o
## jogador decide se corre ao banheiro ou larga e pega outro.
func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var suporta: bool = player != null and player.has_method("get_held_info")
	held_label.visible = suporta
	hold_bar.visible = suporta
	if not suporta:
		return
	var info: Dictionary = player.get_held_info()
	held_label.text = "De maos dadas: %d/%d" % [info["count"], info["max"]]
	hold_bar.value = info["ratio"]
