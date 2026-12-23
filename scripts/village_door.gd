extends StaticBody3D

@export var open_angle := 1.28
@export var transition_time := 0.48
var is_open := false
var _door_tween: Tween

func interact(_actor: Node3D) -> void:
	is_open = not is_open
	if is_instance_valid(_door_tween) and _door_tween.is_running():
		_door_tween.kill()
	var target_angle := open_angle if is_open else 0.0
	_door_tween = create_tween()
	_door_tween.set_trans(Tween.TRANS_SINE)
	_door_tween.set_ease(Tween.EASE_IN_OUT)
	_door_tween.tween_property(self, "rotation:y", target_angle, transition_time)
