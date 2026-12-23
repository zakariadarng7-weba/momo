extends Node

signal story_message_changed(message: String)
signal flower_collected

const SAVE_PATH := "user://the_last_petal_save.cfg"
const SAVE_VERSION := 1
var story_flags: Dictionary = {"prologue_started": false, "flower_found": false}
var last_checkpoint := "forest_prologue"
var current_message := ""

func _ready() -> void:
	_setup_input()
	load_game()

func _setup_input() -> void:
	_add_key_action("move_forward", [KEY_W, KEY_UP])
	_add_key_action("move_back", [KEY_S, KEY_DOWN])
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("interact", [KEY_E])
	_add_key_action("pause", [KEY_ESCAPE])
	_add_key_action("sprint", [KEY_SHIFT])
	_add_key_action("jump", [KEY_SPACE])
	_add_key_action("dog_bark", [KEY_B])
	_add_key_action("dog_drink", [KEY_R])
	_add_key_action("dog_play", [KEY_P])
	_add_key_action("dog_sniff", [KEY_Q])
	_add_key_action("dog_sit", [KEY_C])

func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func start_new_game() -> void:
	story_flags = {"prologue_started": true, "flower_found": false}
	last_checkpoint = "forest_prologue"
	save_game()

func checkpoint_spawn_position() -> Vector3:
	match last_checkpoint:
		"forest_memory":
			return Vector3(0.0, 1.1, -18.5)
		"flooded_crossing":
			return Vector3(0.0, 1.1, -26.0)
		"cave_entrance":
			return Vector3(0.0, 1.1, -57.0)
		"storm_front":
			return Vector3(15.0, 1.1, -83.0)
		_:
			return Vector3(0.0, 1.1, 7.0)

func set_message(message: String) -> void:
	current_message = message
	story_message_changed.emit(message)

func collect_first_flower() -> void:
	if story_flags.get("flower_found", false):
		return
	story_flags["flower_found"] = true
	flower_collected.emit()
	set_message("The little flower is still alive. Maybe hope is, too.")
	save_game()

func save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("save", "version", SAVE_VERSION)
	config.set_value("story", "flags", story_flags)
	config.set_value("story", "checkpoint", last_checkpoint)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save THE LAST PETAL: %s" % error_string(error))

func load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	var loaded_flags: Variant = config.get_value("story", "flags", story_flags)
	if loaded_flags is Dictionary:
		story_flags = loaded_flags
	var loaded_checkpoint: Variant = config.get_value("story", "checkpoint", last_checkpoint)
	if loaded_checkpoint is String:
		last_checkpoint = loaded_checkpoint
