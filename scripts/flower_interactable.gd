extends StaticBody3D

var collected := false

func interact(_player: Node3D) -> void:
	if collected:
		GameManager.set_message("The flower's memory stays with you.")
		return
	collected = true
	GameManager.collect_first_flower()
	var bloom := get_node_or_null("Bloom")
	if bloom:
		bloom.visible = false
