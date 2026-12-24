extends Node

signal story_message_changed(message: String)
signal flower_collected
signal story_phase_changed(previous_phase: int, current_phase: int)
signal puppy_journey_started
signal flower_countdown_started
signal flower_progress_changed(progress: int)
signal flower_progress_completed

enum StoryPhase {
	FAMILY_OPENING,
	FATHER_MISSING,
	MOTHER_SEARCH,
	PUPPY_JOURNEY,
	ENDING
}

const SAVE_PATH := "user://the_last_petal_save.cfg"
const SAVE_VERSION := 5
const FLOWER_PETAL_COUNT := 12
var story_phase: int = StoryPhase.FAMILY_OPENING
var flower_progress: int = 0
## Persists which of the four puppies witnessed the capture and becomes playable.
var witness_puppy_number: int = 1
## Persistent IDs prevent a story milestone from removing the same petal twice.
var flower_milestones: Array[String] = []
var story_flags: Dictionary = {
	"prologue_started": false,
	"father_departed": false,
	"mother_search_started": false,
	"puppy_journey_started": false,
	"flower_countdown_started": false,
	"flower_progress_completed": false,
	"flower_found": false
}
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
	_add_key_action("sneak", [KEY_Z])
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
	story_phase = StoryPhase.FAMILY_OPENING
	flower_progress = 0
	witness_puppy_number = 1
	flower_milestones.clear()
	story_flags = {
		"prologue_started": true,
		"father_departed": false,
		"mother_search_started": false,
		"puppy_journey_started": false,
		"flower_countdown_started": false,
		"flower_progress_completed": false,
		"flower_found": false
	}
	last_checkpoint = "forest_prologue"
	save_game()

## Story beats are advanced explicitly by authored gameplay/cinematics.
## This deliberately does not invent timing, dialogue, or departure choreography.
func advance_story_phase(next_phase: int) -> bool:
	if next_phase < StoryPhase.FAMILY_OPENING or next_phase > StoryPhase.ENDING:
		return false
	if next_phase != story_phase + 1:
		return false

	var previous_phase := story_phase
	story_phase = next_phase
	_sync_story_flags_for_phase()
	save_game()
	story_phase_changed.emit(previous_phase, story_phase)
	if story_phase == StoryPhase.PUPPY_JOURNEY:
		puppy_journey_started.emit()
	return true

## The flower countdown belongs only to the playable puppy chapter.
## ENDING is deliberately excluded so no late trigger can remove another petal.
func can_start_flower_countdown() -> bool:
	return story_phase == StoryPhase.PUPPY_JOURNEY

## The phase gate only permits the countdown; this method records its actual start.
func start_flower_countdown() -> bool:
	if not can_start_flower_countdown():
		return false
	if story_flags.get("flower_countdown_started", false):
		return false
	story_flags["flower_countdown_started"] = true
	save_game()
	flower_countdown_started.emit()
	return true

## Advances exactly one petal for one explicitly authored story event.
## The event ID is saved before the visual signal, so re-entry/reloads cannot
## consume the same petal twice. No time-based or anonymous progress is allowed.
func advance_flower_progress(steps: int = 1, milestone_id: String = "") -> bool:
	if not can_start_flower_countdown() or not story_flags.get("flower_countdown_started", false):
		return false
	var stable_id := milestone_id.strip_edges()
	if steps != 1 or stable_id.is_empty() or flower_milestones.has(stable_id):
		return false
	if flower_progress >= FLOWER_PETAL_COUNT:
		return false
	flower_milestones.append(stable_id)
	flower_progress += 1
	save_game()
	flower_progress_changed.emit(flower_progress)
	if flower_progress >= FLOWER_PETAL_COUNT and not story_flags.get("flower_progress_completed", false):
		story_flags["flower_progress_completed"] = true
		save_game()
		flower_progress_completed.emit()
	return true

func _sync_story_flags_for_phase() -> void:
	story_flags["prologue_started"] = story_phase >= StoryPhase.FAMILY_OPENING
	story_flags["father_departed"] = story_phase >= StoryPhase.FATHER_MISSING
	story_flags["mother_search_started"] = story_phase >= StoryPhase.MOTHER_SEARCH
	story_flags["puppy_journey_started"] = story_phase >= StoryPhase.PUPPY_JOURNEY

func _migrate_legacy_story_phase() -> void:
	story_phase = StoryPhase.FAMILY_OPENING
	if story_flags.get("father_departed", false):
		story_phase = StoryPhase.FATHER_MISSING
	if story_flags.get("mother_search_started", false):
		story_phase = StoryPhase.MOTHER_SEARCH
	if story_flags.get("puppy_journey_started", false) or story_flags.get("flower_countdown_started", false):
		story_phase = StoryPhase.PUPPY_JOURNEY

func checkpoint_spawn_position() -> Vector3:
	match last_checkpoint:
		"forest_memory":
			return Vector3(0.0, 1.1, -18.5)
		"flooded_crossing":
			return Vector3(0.0, 1.1, -330.0)
		"cave_entrance":
			return Vector3(0.0, 1.1, -660.0)
		"storm_front":
			return Vector3(0.0, 1.1, -1085.0)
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
	config.set_value("story", "phase", story_phase)
	config.set_value("story", "flower_progress", flower_progress)
	config.set_value("story", "witness_puppy_number", witness_puppy_number)
	config.set_value("story", "flower_milestones", flower_milestones)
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
		story_flags.merge(loaded_flags, true)
	if config.has_section_key("story", "phase"):
		var loaded_phase: Variant = config.get_value("story", "phase", StoryPhase.FAMILY_OPENING)
		if loaded_phase is int:
			story_phase = clampi(loaded_phase, StoryPhase.FAMILY_OPENING, StoryPhase.ENDING)
	else:
		_migrate_legacy_story_phase()
	_sync_story_flags_for_phase()
	var loaded_flower_progress: Variant = config.get_value("story", "flower_progress", 0)
	if loaded_flower_progress is int:
		flower_progress = clampi(loaded_flower_progress, 0, FLOWER_PETAL_COUNT)
	var loaded_milestones: Variant = config.get_value("story", "flower_milestones", [])
	flower_milestones.clear()
	if loaded_milestones is Array:
		for milestone in loaded_milestones:
			if milestone is String and not milestone.strip_edges().is_empty() and not flower_milestones.has(milestone):
				flower_milestones.append(milestone)
	# Reconcile saves created before milestone IDs were persisted. Existing
	# petals remain lost; their original event IDs cannot be reconstructed.
	if flower_milestones.size() > flower_progress:
		flower_milestones.resize(flower_progress)
	if flower_progress >= FLOWER_PETAL_COUNT:
		story_flags["flower_progress_completed"] = true
	var loaded_witness: Variant = config.get_value("story", "witness_puppy_number", 1)
	if loaded_witness is int:
		witness_puppy_number = clampi(loaded_witness, 1, 4)
	var loaded_checkpoint: Variant = config.get_value("story", "checkpoint", last_checkpoint)
	if loaded_checkpoint is String:
		last_checkpoint = loaded_checkpoint
