class_name GameFeel
extends Node
## Effetti sul tempo di gioco: hitstop (micro-pausa all'impatto) e rallentatore.
## Agisce su Engine.time_scale e usa il tempo reale per sapere quando smettere.

var _hitstop_until: int = 0
var _slowmo_until: int = 0
var _slowmo_scale: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func hitstop(duration: float) -> void:
	_hitstop_until = maxi(_hitstop_until, Time.get_ticks_msec() + roundi(duration * 1000.0))


func slow_motion(time_scale: float, duration: float) -> void:
	_slowmo_until = maxi(_slowmo_until, Time.get_ticks_msec() + roundi(duration * 1000.0))
	_slowmo_scale = time_scale


func _process(_delta: float) -> void:
	if get_tree().paused:
		return
	var now := Time.get_ticks_msec()
	var scale := 1.0
	if now < _slowmo_until:
		scale = _slowmo_scale
	if now < _hitstop_until:
		scale = 0.03
	Engine.time_scale = scale


func _exit_tree() -> void:
	Engine.time_scale = 1.0
