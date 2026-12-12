class_name SfxPlayer
extends Node
## Riproduce effetti sonori per nome, con un piccolo pool di player e una leggera
## variazione di tono, così lo stesso suono ripetuto non stanca l'orecchio.

const SFX_DIR := "res://assets/audio/sfx"
const POOL_SIZE := 14

## Volume per suono, in decibel (i suoni non elencati usano 0).
const VOLUMES: Dictionary[StringName, float] = {
	&"swing": -6.0,
	&"dodge": -8.0,
	&"pickup": -6.0,
	&"eruption": -7.0,
	&"denied": -10.0,
}

var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for file in ResourceLoader.list_directory(SFX_DIR):
		if file.get_extension() in ["wav", "ogg"]:
			_streams[StringName(file.get_basename())] = load(SFX_DIR.path_join(file))
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: StringName, pitch_variation: float = 0.07) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.volume_db = VOLUMES.get(sound, 0.0)
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


func _exit_tree() -> void:
	# Ferma i suoni in corso: evita riproduzioni "orfane" quando la scena viene chiusa.
	for player in _players:
		player.stop()
