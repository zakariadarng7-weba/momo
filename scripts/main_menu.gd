extends Control

const GAME_SCENE := "res://scenes/world/forest_prologue.tscn"

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.035, 0.045, 1)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var title := Label.new()
	title.text = "THE LAST PETAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(0.91, 0.88, 0.78))
	title.anchor_left = 0.15
	title.anchor_right = 0.85
	title.anchor_top = 0.25
	title.anchor_bottom = 0.39
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A story about the ones we love — and the ones we refuse to lose."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color(0.64, 0.68, 0.67))
	subtitle.anchor_left = 0.1
	subtitle.anchor_right = 0.9
	subtitle.anchor_top = 0.4
	subtitle.anchor_bottom = 0.47
	add_child(subtitle)

	var buttons := VBoxContainer.new()
	buttons.anchor_left = 0.38
	buttons.anchor_right = 0.62
	buttons.anchor_top = 0.57
	buttons.anchor_bottom = 0.83
	buttons.add_theme_constant_override("separation", 14)
	add_child(buttons)

	var play := _make_button("BEGIN JOURNEY")
	play.pressed.connect(_start_game)
	buttons.add_child(play)

	var continue_button := _make_button("CONTINUE")
	continue_button.pressed.connect(_continue_game)
	buttons.add_child(continue_button)

	var quit := _make_button("QUIT")
	quit.pressed.connect(func(): get_tree().quit())
	buttons.add_child(quit)

	var footer := Label.new()
	footer.text = "WASD MOVE   •   SHIFT RUN   •   E INTERACT   •   ESC PAUSE"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.43, 0.48, 0.48))
	footer.anchor_left = 0.1
	footer.anchor_right = 0.9
	footer.anchor_top = 0.91
	footer.anchor_bottom = 0.97
	add_child(footer)

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 54)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0.9, 0.88, 0.81))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.10, 0.14, 0.15, 0.95)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.18, 0.23, 0.21, 1)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.24, 0.27, 0.22, 1)))
	return button

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.47, 0.49, 0.40, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style

func _start_game() -> void:
	GameManager.story_flags["prologue_started"] = true
	GameManager.last_checkpoint = "forest_prologue"
	GameManager.save_game()
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)
