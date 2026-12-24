extends Node3D
## Drives available imported clips on the playable dog. Missing clips are not
## synthesized: the asset still needs authored locomotion and action animation.
@export var run_threshold := 4.8
@export var jog_threshold := 2.8
@export var blend_seconds := 0.18
var _player: AnimationPlayer
var _actor: CharacterBody3D
var _clips: Dictionary = {}
var _current := ""
var _action := ""
var _remaining := 0.0

func _ready() -> void:
	_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	_actor = get_parent() as CharacterBody3D
	if not is_instance_valid(_player):
		return
	var tree := find_child("AnimationTree", true, false) as AnimationTree
	if is_instance_valid(tree) and tree.active:
		# An active tree owns playback; do not fight it.
		push_warning("Dog animation tree already active; clip driver disabled.")
		_player = null
		return
	for key in ["idle", "walk", "run", "sprint", "swim", "bark", "drink", "play", "sniff", "sit", "rest"]:
		_clips[key] = _find_clip(key)

func _find_clip(key: String) -> String:
	for clip in _player.get_animation_list():
		var name_lower := str(clip).get_file().to_lower()
		if name_lower == "reset":
			continue
		if name_lower.contains(key):
			return str(clip)
	return ""

func play_action_pose(action_name: String, duration: float = 1.5) -> void:
	_action = action_name
	_remaining = duration

func clear_action_pose() -> void:
	_action = ""
	_remaining = 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_actor):
		return
	var speed := Vector2(_actor.velocity.x, _actor.velocity.z).length()
	if _remaining > 0.0:
		_remaining = maxf(0.0, _remaining - delta)
		if _remaining <= 0.0:
			_action = ""
	var key := "idle"
	if _actor.is_in_group("swimming"):
		key = "swim"
	elif speed > run_threshold:
		key = "sprint" if not str(_clips.get("sprint", "")).is_empty() else ("run" if not str(_clips.get("run", "")).is_empty() else "walk")
	elif speed > jog_threshold:
		key = "run" if not str(_clips.get("run", "")).is_empty() else "walk"
	elif speed > 0.15:
		key = "walk"
	elif not _action.is_empty():
		key = _action
	var clip := str(_clips.get(key, ""))
	if clip.is_empty():
		clip = str(_clips.get("idle", ""))
	if clip.is_empty():
		return
	if clip != _current:
		_current = clip
		_player.play(clip, blend_seconds)
	elif not _player.is_playing() and _remaining <= 0.0:
		_player.play(clip, blend_seconds)
