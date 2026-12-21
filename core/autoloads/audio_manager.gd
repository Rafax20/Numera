extends Node

## Autoload 6/7: Buses de audio, persistencia de volumen y reproduccion 100% offline.

signal voice_finished

const CONFIG_PATH: String = "user://config_audio.cfg"
const BUS_NAMES: Array[String] = ["Master", "Music", "Voice", "SFX"]

var _volumes: Dictionary = {
	"Master": 1.0,
	"Music": 0.75,
	"Voice": 1.0,
	"SFX": 0.9,
}

var _music_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var praise_paths: Array[String] = []
var encouragement_paths: Array[String] = []


func _ready() -> void:
	_ensure_audio_buses()
	_setup_players()
	load_audio_config()


func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "Voice", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	add_child(_music_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.bus = "Voice"
	_voice_player.finished.connect(func() -> void: voice_finished.emit())
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SfxPlayer"
	_sfx_player.bus = "SFX"
	add_child(_sfx_player)


func set_bus_volume(bus_name: String, linear_value: float, persist: bool = true) -> void:
	var clamped := clampf(linear_value, 0.0, 1.0)
	_volumes[bus_name] = clamped
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		if clamped <= 0.01:
			AudioServer.set_bus_mute(idx, true)
		else:
			AudioServer.set_bus_mute(idx, false)
			AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))
	if persist:
		save_audio_config()


func get_bus_volume(bus_name: String) -> float:
	return float(_volumes.get(bus_name, 1.0))


func save_audio_config(path: String = CONFIG_PATH) -> Error:
	var cfg := ConfigFile.new()
	for bus_name in BUS_NAMES:
		cfg.set_value("audio", bus_name.to_lower(), get_bus_volume(bus_name))
	return cfg.save(path)


func load_audio_config(path: String = CONFIG_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for bus_name in BUS_NAMES:
			var key := bus_name.to_lower()
			_volumes[bus_name] = clampf(float(cfg.get_value("audio", key, get_bus_volume(bus_name))), 0.0, 1.0)
	for bus_name in BUS_NAMES:
		set_bus_volume(bus_name, get_bus_volume(bus_name), false)


func play_music(path: String, volume_db: float = -14.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.volume_db = volume_db
	_music_player.play()


func stop_music() -> void:
	if _music_player != null and _music_player.playing:
		_music_player.stop()


func play_sfx(path: String, volume_db: float = 0.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = volume_db
	_sfx_player.play()


func play_voice(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	stop_voice()
	_voice_player.stream = stream
	_voice_player.play()


func stop_voice() -> void:
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()


func play_praise() -> void:
	if praise_paths.is_empty():
		return
	play_voice(praise_paths.pick_random())


func play_encouragement() -> void:
	if encouragement_paths.is_empty():
		return
	play_voice(encouragement_paths.pick_random())
