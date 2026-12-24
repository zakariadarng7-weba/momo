extends Node

const FOREST_AMBIENCE := "res://music/soundreality-birds-576540.mp3"
const STORM_RAIN := "res://music/freesound_community-rain-falling-inside-the-courtyard-34468.mp3"
# These four danger cues are already present in the repository's music folder.
# They are arranged as a rising-intensity score for the twelve-petal countdown.
const PETAL_DANGER_TRACKS := [
	"res://music/nastelbom-thriller-451589.mp3",
	"res://music/nastelbom-dramatic-647446.mp3",
	"res://music/nastelbom-intense-453507.mp3",
	"res://music/nastelbom-action-440170.mp3"
]

@export var forest_volume_db := -14.0
@export var storm_ambience_volume_db := -20.0
@export var rain_volume_db := -9.0
@export var transition_duration := 1.8
@export var petal_danger_start_db := -18.0
@export var petal_danger_peak_db := -5.0

var ambience_player: AudioStreamPlayer
var weather_player: AudioStreamPlayer
var danger_player: AudioStreamPlayer
var _ambience_tween: Tween
var _weather_tween: Tween
var _danger_tween: Tween
var _active_danger_tier := -1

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

## Called only after the puppy camera/input handoff has completed.
func start_petal_danger() -> void:
	_active_danger_tier = -1
	_on_petal_danger_mix(0, 12)

## Escalates the score as each confirmed story milestone removes one petal.
func on_petal_fall(petal_number: int, total_petals: int = 12) -> void:
	_on_petal_danger_mix(petal_number, total_petals)

func _on_petal_danger_mix(petal_number: int, total_petals: int) -> void:
	var safe_total := maxi(total_petals, 1)
	var progress_ratio := clampf(float(petal_number) / float(safe_total), 0.0, 1.0)
	var tier := clampi(int(floor(float(maxi(petal_number - 1, 0)) * 4.0 / float(safe_total))), 0, PETAL_DANGER_TRACKS.size() - 1)
	var target_volume := lerpf(petal_danger_start_db, petal_danger_peak_db, progress_ratio)
	if tier != _active_danger_tier or not is_instance_valid(danger_player):
		_active_danger_tier = tier
		_switch_danger_track(PETAL_DANGER_TRACKS[tier], target_volume)
	else:
		_fade_danger_player(target_volume)

func _switch_danger_track(resource_path: String, target_volume_db: float) -> void:
	var stream := load(resource_path) as AudioStreamMP3
	if stream == null:
		push_warning("THE LAST PETAL danger music could not be loaded: " + resource_path)
		return
	stream.loop = true
	var previous := danger_player
	var next_player := AudioStreamPlayer.new()
	next_player.name = "PetalDangerMusic"
	next_player.stream = stream
	next_player.volume_db = -60.0
	add_child(next_player)
	next_player.play()
	danger_player = next_player
	if is_instance_valid(_danger_tween):
		_danger_tween.kill()
	_danger_tween = create_tween()
	_danger_tween.set_parallel(true)
	_danger_tween.tween_property(next_player, "volume_db", target_volume_db, 2.4)
	if is_instance_valid(previous):
		_danger_tween.tween_property(previous, "volume_db", -60.0, 2.4)
	_danger_tween.set_parallel(false)
	if is_instance_valid(previous):
		_danger_tween.tween_callback(previous.stop)
		_danger_tween.tween_callback(previous.queue_free)

func _fade_danger_player(target_volume_db: float) -> void:
	if not is_instance_valid(danger_player):
		return
	if is_instance_valid(_danger_tween):
		_danger_tween.kill()
	_danger_tween = create_tween()
	_danger_tween.tween_property(danger_player, "volume_db", target_volume_db, 1.2)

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
