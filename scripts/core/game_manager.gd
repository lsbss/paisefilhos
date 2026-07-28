extends Node
## Autoload (singleton) registrado como /root/GameManager em project.godot.
## Controla configuracao da partida, cronometro e condicoes de vitoria/derrota.

signal game_started
signal child_count_updated(caught, remaining)
signal match_time_updated(time_left)
signal game_ended(result)

var child_count: int = 3
var match_time: float = 60.0
var time_remaining: float = 60.0
var caught_children: int = 0
var escaped_children: int = 0
var game_active: bool = false
## Quantos filhos precisam alcancar a porta para os filhos vencerem.
var escape_threshold: int = 1
## Resultado da ultima partida: "", "caught", "escaped" ou "time_up".
var last_result: String = ""

enum GameMode { DOIS_D, TRES_D }

const LEVEL_SCENES := {
	GameMode.DOIS_D: "res://scenes/2d/Level01.tscn",
	GameMode.TRES_D: "res://scenes/3d/Level3D.tscn",
}

var mode: int = GameMode.DOIS_D
## Desligado pelos testes: sem esta costura, end_game() troca de cena e
## libera o proprio no de teste no meio da verificacao.
var auto_return_to_menu: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func level_scene_for(game_mode: int) -> String:
	return LEVEL_SCENES.get(game_mode, LEVEL_SCENES[GameMode.DOIS_D])

func start_game(children: int = 3, time_seconds: int = 60, game_mode: int = GameMode.DOIS_D) -> void:
	mode = game_mode
	child_count = max(1, children)
	match_time = max(10.0, float(time_seconds))
	time_remaining = match_time
	caught_children = 0
	escaped_children = 0
	last_result = ""
	game_active = true
	child_count_updated.emit(caught_children, child_count - caught_children)
	match_time_updated.emit(time_remaining)
	game_started.emit()
	get_tree().change_scene_to_file(level_scene_for(mode))

## O nivel informa quantos filhos realmente nasceram, para que a condicao de
## vitoria do pai/mae nunca fique inalcancavel por falta de ponto de spawn.
func set_active_children(count: int) -> void:
	child_count = max(0, count)
	child_count_updated.emit(caught_children, child_count - caught_children)

func _process(delta: float) -> void:
	if not game_active:
		return
	time_remaining = max(0.0, time_remaining - delta)
	match_time_updated.emit(time_remaining)
	if time_remaining <= 0.0:
		end_game("time_up")

func on_child_caught() -> void:
	if not game_active:
		return
	caught_children += 1
	child_count_updated.emit(caught_children, child_count - caught_children)
	if caught_children >= child_count:
		end_game("caught")

func on_child_escaped() -> void:
	if not game_active:
		return
	escaped_children += 1
	if escaped_children >= escape_threshold:
		end_game("escaped")

func end_game(result: String) -> void:
	if not game_active:
		return
	game_active = false
	last_result = result
	game_ended.emit(result)
	if auto_return_to_menu:
		call_deferred("return_to_menu")

func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
