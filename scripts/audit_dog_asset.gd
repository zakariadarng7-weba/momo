extends SceneTree
## Run after editor import: godot --headless --path . --script res://scripts/audit_dog_asset.gd
func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var path := "res://dogs/Untitled.blend"
	if not ResourceLoader.exists(path):
		printerr("Dog asset not imported: ", path)
		quit(1)
		return
	var scene := load(path) as PackedScene
	if scene == null:
		printerr("Dog asset is not a PackedScene")
		quit(1)
		return
	var dog := scene.instantiate()
	root.add_child(dog)
	var players := dog.find_children("*", "AnimationPlayer", true, false)
	var skeletons := dog.find_children("*", "Skeleton3D", true, false)
	print("DOG AUDIT: players=", players.size(), " skeletons=", skeletons.size())
	for node in players:
		var player := node as AnimationPlayer
		print("AnimationPlayer: ", player.get_path())
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			print("  ", clip, " duration=", animation.length, " tracks=", animation.get_track_count())
	for node in skeletons:
		var skeleton := node as Skeleton3D
		print("Skeleton: ", skeleton.get_path(), " bones=", skeleton.get_bone_count())
		for i in range(skeleton.get_bone_count()):
			print("  bone ", i, ": ", skeleton.get_bone_name(i))
	dog.queue_free()
	quit()
