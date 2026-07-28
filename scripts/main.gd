extends Control
## Cena inicial do jogo: hospeda o menu de configuracao pre-partida e mostra
## o resultado da partida anterior quando o GameManager volta para o menu.

@onready var result_label: Label = $ResultLabel

func _ready() -> void:
	result_label.text = _result_text()

func _result_text() -> String:
	var game_manager := get_node_or_null("/root/GameManager")
	if game_manager == null:
		return ""
	match game_manager.last_result:
		"caught":
			return "Todos os filhos foram para o banho! Vitoria do pai/mae."
		"escaped":
			return "Um filho escapou pela porta! Vitoria dos filhos."
		"time_up":
			return "O tempo acabou! Vitoria dos filhos."
		_:
			return ""
