extends Node

const FOREST_AMBIENCE := "res://music/soundreality-birds-576540.mp3"
const RIVER_AMBIENCE := "res://music/allyinnature-running-stream-water-sound-239612.mp3"
const STORM_RAIN := "res://music/freesound_community-rain-falling-inside-the-courtyard-34468.mp3"
const TORNADO_WIND := "res://music/freesound_community-tornado-sound-better-quality-68141.mp3"

var ambience_player: AudioStreamPlayer
var weather_player: AudioStreamPlayer

func _ready() -> void:
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "AmbiencePlayer"
	add_child(ambience_player)
	weather_player = AudioStreamPlayer.new()
	weather_player.name = "WeatherPlayer"
	add_child(weather_player)

func start_forest() -> void:
	_play_loop(ambience_player, FOREST_AMBIENCE)
	_play_loop(weather_player, RIVER_AMBIENCE)

func enter_storm() -> void:
	_play_loop(ambience_player, STORM_RAIN)
	_play_loop(weather_player, TORNADO_WIND)

func _play_loop(player: AudioStreamPlayer, resource_path: String) -> void:
	if player.playing and player.stream != null and player.stream.resource_path == resource_path:
		return
	var stream := load(resource_path) as AudioStreamMP3
	if stream == null:
		push_warning("THE LAST PETAL audio could not be loaded: " + resource_path)
		return
	stream.loop = true
	player.stream = stream
	player.play()
