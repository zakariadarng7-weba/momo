extends Node

signal story_message_changed(message: String)
signal flower_collected

const SAVE_PATH := "user://the_last_petal_save.cfg"
var story_flags: Dictionary = {"prologue_started": false, "flower_found": false}
var last_checkpoint := "forest_prologue"
var current_message := "Somewhere beyond the trees, a small light is waiting."

func _ready() -> void:
	load_game()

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
	config.set_value("story", "flags", story_flags)
	config.set_value("story", "checkpoint", last_checkpoint)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save THE LAST PETAL: %s" % error_string(error))

func load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	story_flags = config.get_value("story", "flags", story_flags)
	last_checkpoint = config.get_value("story", "checkpoint", last_checkpoint)
