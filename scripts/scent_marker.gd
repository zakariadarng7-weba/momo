extends Node3D
## Reusable authored scent clue. Hidden until the player uses Sniff nearby.
## Place and configure these only where the confirmed story chronology requires them.

signal scent_discovered(marker: Node3D)

@export var clue_name := "Scent trace"
@export_multiline var clue_hint := "A faint scent lingers here."
@export_range(1.0, 15.0, 0.5) var reveal_duration := 5.0
@export_range(0.5, 6.0, 0.1) var pulse_speed := 2.2
@export var available_at_start := true

var _is_available := true
var _has_been_discovered := false
var _reveal_remaining := 0.0
var _ring: MeshInstance3D
var _label: Label3D
var _ring_material: StandardMaterial3D

func _ready() -> void:
	_is_available = available_at_start
	if _is_available:
		add_to_group("scent_marker")
	_build_reveal_visuals()

func set_scent_available(available: bool) -> void:
	_is_available = available
	if _is_available:
		if not is_in_group("scent_marker"):
			add_to_group("scent_marker")
	else:
		if is_in_group("scent_marker"):
			remove_from_group("scent_marker")
		_hide_reveal()

func reset_scent_discovery() -> void:
	_has_been_discovered = false
	_hide_reveal()

func _hide_reveal() -> void:
	_reveal_remaining = 0.0
	if is_instance_valid(_ring):
		_ring.visible = false
	if is_instance_valid(_label):
		_label.visible = false

func is_scent_available() -> bool:
	return _is_available

func reveal_scent(_observer: Node3D = null) -> void:
	if not _is_available:
		return
	_reveal_remaining = reveal_duration
	if is_instance_valid(_ring):
		_ring.visible = true
	if is_instance_valid(_label):
		_label.visible = true
		_label.modulate.a = 1.0
	if is_instance_valid(_ring_material):
		var ring_color := _ring_material.albedo_color
		ring_color.a = 0.82
		_ring_material.albedo_color = ring_color
	if not _has_been_discovered:
		_has_been_discovered = true
		scent_discovered.emit(self)

func get_scent_hint() -> String:
	var hint := clue_hint.strip_edges()
	return hint if not hint.is_empty() else "A faint scent lingers here."

func _process(delta: float) -> void:
	if _reveal_remaining <= 0.0:
		return
	_reveal_remaining = maxf(0.0, _reveal_remaining - delta)
	if not is_instance_valid(_ring):
		return
	_ring.rotation.y += delta * pulse_speed
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.12
	_ring.scale = Vector3.ONE * pulse
	var fade := clampf(_reveal_remaining / 1.2, 0.0, 1.0)
	if is_instance_valid(_ring_material):
		var ring_color := _ring_material.albedo_color
		ring_color.a = 0.82 * fade
		_ring_material.albedo_color = ring_color
	if is_instance_valid(_label):
		_label.modulate.a = fade
	if _reveal_remaining <= 0.0:
		_ring.visible = false
		_label.visible = false

func _build_reveal_visuals() -> void:
	_ring = MeshInstance3D.new()
	_ring.name = "ScentRevealRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.22
	torus.rings = 24
	torus.ring_segments = 8
	_ring.mesh = torus
	_ring.position.y = 0.08
	_ring.visible = false
	_ring_material = StandardMaterial3D.new()
	_ring_material.albedo_color = Color(0.78, 0.67, 0.42, 0.82)
	_ring_material.emission_enabled = true
	_ring_material.emission = Color(0.62, 0.43, 0.18)
	_ring_material.emission_energy_multiplier = 1.15
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = _ring_material
	add_child(_ring)

	_label = Label3D.new()
	_label.name = "ScentClueLabel"
	_label.text = clue_name
	_label.position.y = 0.72
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 42
	_label.pixel_size = 0.004
	_label.modulate = Color(0.96, 0.86, 0.64)
	_label.outline_size = 8
	_label.visible = false
	add_child(_label)
