extends Control

@onready var child_slider: HSlider = $Panel/VBoxContainer/ChildSlider
@onready var child_value: Label = $Panel/VBoxContainer/ChildValue
@onready var time_slider: HSlider = $Panel/VBoxContainer/TimeSlider
@onready var time_value: Label = $Panel/VBoxContainer/TimeValue
@onready var start_button: Button = $Panel/VBoxContainer/StartButton
@onready var mode_option: OptionButton = $Panel/VBoxContainer/ModeOption

func _ready() -> void:
	mode_option.clear()
	mode_option.add_item("2D (classico)", 0)
	mode_option.add_item("3D", 1)
	mode_option.selected = 0
	mode_option.item_selected.connect(_on_mode_selected)
	_update_labels()
	child_slider.value_changed.connect(_on_child_value_changed)
	time_slider.value_changed.connect(_on_time_value_changed)
	start_button.pressed.connect(_on_start_pressed)

func _on_child_value_changed(value: float) -> void:
	child_value.text = str(int(value))

func _on_time_value_changed(value: float) -> void:
	time_value.text = str(int(value))

func _on_mode_selected(index: int) -> void:
	time_slider.value = 120.0 if index == 1 else 60.0
	_update_labels()

func _on_start_pressed() -> void:
	var game_manager = get_node("/root/GameManager")
	var chosen_mode: int = game_manager.GameMode.TRES_D if mode_option.selected == 1 \
		else game_manager.GameMode.DOIS_D
	game_manager.start_game(int(child_slider.value), int(time_slider.value), chosen_mode)

func _update_labels() -> void:
	child_value.text = str(int(child_slider.value))
	time_value.text = str(int(time_slider.value))
