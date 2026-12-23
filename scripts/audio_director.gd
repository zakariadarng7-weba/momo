extends Node

const FOREST_AMBIENCE := "res://music/soundreality-birds-576540.mp3"
const STORM_RAIN := "res://music/freesound_community-rain-falling-inside-the-courtyard-34468.mp3"

@export var forest_volume_db := -14.0
@export var storm_ambience_volume_db := -20.0
@export var rain_volume_db := -9.0
@export var transition_duration := 1.8

var ambience_player: AudioStreamPlayer
var weather_player: AudioStreamPlayer
var _ambience_tween: Tween
var _weather_tween: Tween

func _ready() -> void:
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "AmbiencePlayer"
	ambience_player.volume_db = -60.0
	add_child(ambience_player)
	weather_player = AudioStreamPlayer.new()
	weather_player.name = "WeatherPlayer"
	weather_player.volume_db = -60.0
	add_child(weather_player)

func start_forest() -> void:
	_play_loop(ambience_player, FOREST_AMBIENCE, forest_volume_db)
	_fade_player(weather_player, -60.0, true)

func enter_storm() -> void:
	_play_loop(weather_player, STORM_RAIN, rain_volume_db)
	_fade_player(ambience_player, storm_ambience_volume_db)

func _play_loop(player: AudioStreamPlayer, resource_path: String, target_volume_db: float) -> void:
	if player.playing and player.stream != null and player.stream.resource_path == resource_path:
		_fade_player(player, target_volume_db)
		return
	var stream := load(resource_path) as AudioStreamMP3
	if stream == null:
		push_warning("THE LAST PETAL audio could not be loaded: " + resource_path)
		return
	stream.loop = true
	player.stream = stream
	player.volume_db = -60.0
	player.play()
	_fade_player(player, target_volume_db)

func _fade_player(player: AudioStreamPlayer, target_volume_db: float, stop_after: bool = false) -> void:
	if not is_instance_valid(player):
		return
	var tween: Tween
	if player == ambience_player:
		if is_instance_valid(_ambience_tween):
			_ambience_tween.kill()
		_ambience_tween = create_tween()
		tween = _ambience_tween
	else:
		if is_instance_valid(_weather_tween):
			_weather_tween.kill()
		_weather_tween = create_tween()
		tween = _weather_tween
	tween.tween_property(player, "volume_db", target_volume_db, transition_duration)
	if stop_after:
		tween.tween_callback(player.stop)
