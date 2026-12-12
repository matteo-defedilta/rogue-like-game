extends SceneTree
## Prova di fumo del combattimento: avvia l'arena e fa giocare un bot semplice
## (si avvicina, attacca, carica, schiva i telegrafi). Stampa un resoconto.
## Uso:  godot --headless --path . -s res://tests/smoke/combat_bot.gd -- [secondi] [seed] [shot_%t.png] [tempi,separati,da,virgola]
## Con lo screenshot serve un display (non --headless), es. con xvfb-run.



func _initialize() -> void:
	# Il bot vero è in uno script separato: così viene compilato dopo gli autoload
	# (Events, Database, Profile), che uno script lanciato con -s non vede.
	var driver_script: GDScript = load("res://tests/smoke/combat_bot_driver.gd")
	if not driver_script.can_instantiate():
		push_error("combat_bot_driver.gd non compila")
		quit(1)
		return
	var driver: Node = driver_script.new()
	driver.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(driver)
	driver.call_deferred(&"start", OS.get_cmdline_user_args())
