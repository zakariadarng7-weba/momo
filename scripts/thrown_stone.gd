extends Area3D
## Non-graphic warning projectile. It only applies a brief movement impulse; no damage or injury system.

@export var speed := 11.0
@export var lifetime := 2.2
var direction := Vector3.ZERO
var _age := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)

func launch(heading: Vector3) -> void:
	direction = heading.normalized()

func _physics_process(delta: float) -> void:
	_age += delta
	global_position += direction * speed * delta
	if _age >= lifetime:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body is CharacterBody3D:
		var push := direction
		push.y = maxf(push.y, 0.15)
		body.velocity += push.normalized() * 2.0
	queue_free()
