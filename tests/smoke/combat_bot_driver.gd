extends Node
## Bot che gioca la caccia (caricato da combat_bot.gd dopo gli autoload).

var _arena: HuntArena
var _time: float = 0.0
var _max_time: float = 240.0
var _screenshot_path: String = ""
var _screenshot_times: Array[float] = [6.0]
var _rng := RandomNumberGenerator.new()
var _dodge_cooldown: float = 0.0
var _heavy_hold: bool = false
var _side: float = 1.0
var _hooked: bool = false
var _end_wait: float = 0.0
var _finished: bool = false
var _frames: int = 0


func start(args: PackedStringArray) -> void:
	if args.size() > 0:
		_max_time = float(args[0])
	var arena_scene: PackedScene = load("res://scenes/rooms/hunt_arena.tscn")
	_arena = arena_scene.instantiate()
	if args.size() > 1:
		_arena.hunt_seed = int(args[1])
	if args.size() > 2:
		_screenshot_path = args[2]
	if args.size() > 3:
		_screenshot_times.clear()
		for value in args[3].split(","):
			_screenshot_times.append(float(value))
	_rng.seed = 42
	get_tree().root.add_child.call_deferred(_arena)
	get_tree().set_deferred(&"current_scene", _arena)


func _physics_process(delta: float) -> void:
	if _finished:
		return
	_time += delta
	_frames += 1
	if _frames % 300 == 0:
		print("[%.0fs] gruvak %s %d HP %s, giocatore %d HP %s %s, arma occupata %s" % [_time,
			Gruvak.State.keys()[(_arena.monster as Gruvak).state], _arena.monster.health.current, _arena.monster.global_position, _arena.player.health.current, _arena.player.global_position, Player.State.keys()[_arena.player.state], _arena.player.weapon.is_busy()])
	var player := _arena.player
	var monster := _arena.monster as Gruvak
	if player == null or monster == null:
		return
	player.set(&"_using_mouse", false)
	if not _hooked:
		_hooked = true
		player.hurtbox.hit_received.connect(func(hit: HitData, _hb: Hurtbox) -> void:
			print("  colpito da %s (%.0f) a t=%.1f, gruvak %s, distanza %.0f, stato giocatore %s" % [
				hit.attack.id if hit.attack else &"?", hit.damage, _time, Gruvak.State.keys()[monster.state],
				player.global_position.distance_to(monster.global_position), Player.State.keys()[player.state]]))
	_release_all()

	if _screenshot_path != "" and not _screenshot_times.is_empty() and _time >= _screenshot_times[0]:
		var shot_time: float = _screenshot_times.pop_front()
		var label := str(roundi(shot_time)) if is_equal_approx(shot_time, roundf(shot_time)) else "%.2f" % shot_time
		var path := _screenshot_path.replace("%t", label)
		get_viewport().get_texture().get_image().save_png(path)
		print("screenshot: ", path)

	if _arena.state == HuntArena.HuntState.OVER and _screenshot_path != "" and _end_wait < 1.5:
		# Lascia apparire la schermata finale e la fotografa.
		_end_wait += delta
		if _end_wait >= 1.5:
			get_viewport().get_texture().get_image().save_png(_screenshot_path.replace("%t", "fine"))
			print("screenshot: fine")
		return
	if _arena.state == HuntArena.HuntState.OVER or _time >= _max_time:
		_report()
		_finished = true
		Engine.time_scale = 1.0
		_arena.queue_free()
		# Qualche frame di attesa: l'audio libera i suoni fermati prima di chiudere.
		get_tree().create_timer(1.5, true, false, true).timeout.connect(get_tree().quit)
		return
	if player.is_dead():
		return
	if _arena.state == HuntArena.HuntState.LOOTING:
		# Va a raccogliere il bottino più vicino.
		for node in _arena.effects.get_children():
			if node is LootPickup:
				_move_towards(player, (node as Node2D).global_position)
				break
		return

	_dodge_cooldown -= delta
	var threat := _threat_direction(player, monster)
	if threat != Vector2.ZERO and _dodge_cooldown <= 0.0 and player.weapon.can_dodge_cancel():
		_heavy_hold = false
		Input.action_release(&"heavy_attack")
		_press_dir(threat)
		Input.action_press(&"dodge")
		_dodge_cooldown = 0.45
		return
	if threat != Vector2.ZERO:
		_press_dir(threat)
		return
	var dist := player.global_position.distance_to(monster.global_position)
	if player.health.ratio() < 0.45 and player.potions > 0 and dist > 380.0 and not player.weapon.is_busy():
		Input.action_press(&"use_item")
		return
	var stunned := monster.state in [Gruvak.State.CRASHED, Gruvak.State.STAGGER]
	# Si attacca solo nelle aperture: come farebbe un giocatore che "legge" il mostro.
	var think_left: float = monster.get(&"_think_left")
	var opening := stunned or monster.state in [Gruvak.State.RECOVER, Gruvak.State.SKID, Gruvak.State.ROAR] \
		or (monster.state == Gruvak.State.CHASE and think_left > 0.9)
	# Bersaglio: il muso quando il mostro è stordito, altrimenti un fianco.
	var spot := monster.global_position + monster.facing * 215.0
	if not stunned:
		var side := monster.facing.orthogonal() * _side
		spot = monster.global_position + side * (175.0 if opening else 340.0) - monster.facing * 20.0
	var arena_rect := Rect2(60, 60, 2480, 1480)
	if not arena_rect.has_point(spot):
		_side = -_side
		spot = spot.clamp(arena_rect.position, arena_rect.end)
	var to_spot := spot - player.global_position
	if _heavy_hold:
		_press_dir((monster.global_position - player.global_position).normalized() * 0.1)
		Input.action_press(&"heavy_attack")
		if player.weapon.charge_level() >= (3 if stunned else 1) or not (stunned or monster.state == Gruvak.State.RECOVER):
			_heavy_hold = false
		return
	if (to_spot.length() > 60.0 and (dist > 250.0 or not opening)) and not player.weapon.is_busy():
		_press_dir(to_spot.normalized())
		return
	# In posizione: mira al mostro e colpisci.
	var aim := (monster.global_position + monster.facing * (140.0 if stunned else 0.0) - player.global_position).normalized()
	_press_dir(aim * 0.3)
	var sword := player.weapon as Greatsword
	if sword != null and sword.state == Greatsword.State.SWING and (sword.current_attack in sword.charged or sword.current_attack in sword.strong_charged or sword.current_attack == sword.tackle):
		# Catena dei caricati: caricato → Spallata → caricato forte (tenuto premuto).
		if sword.current_attack in sword.charged or sword.current_attack in sword.strong_charged:
			Input.action_press(&"heavy_attack")
		elif sword.current_attack == sword.tackle:
			_heavy_hold = true
			Input.action_press(&"heavy_attack")
	elif stunned and player.weapon.charge_level() == 0 and not player.weapon.is_busy():
		_heavy_hold = true
		Input.action_press(&"heavy_attack")
	elif dist < 260.0 and opening:
		Input.action_press(&"attack")
	if _rng.randf() < 0.01:
		_side = -_side


## Direzione in cui scappare se sta per arrivare un colpo, altrimenti ZERO.
func _threat_direction(player: Player, monster: Gruvak) -> Vector2:
	var rel := player.global_position - monster.global_position
	var state_time: float = monster.get(&"_state_time")
	var rage := monster.rage_windup_multiplier if monster.enraged else 1.0
	match monster.state:
		Gruvak.State.CHARGE_WINDUP, Gruvak.State.CHARGING:
			var ahead := rel.dot(monster.facing)
			var lateral := rel.dot(monster.facing.orthogonal())
			var late := monster.state == Gruvak.State.CHARGING or state_time > monster.charge_attack.startup * rage * 0.8
			if late and ahead > -50.0 and absf(lateral) < 150.0 and ahead < 700.0:
				return monster.facing.orthogonal() * (1.0 if lateral >= 0.0 else -1.0)
		Gruvak.State.SWIPE_WINDUP:
			var in_arc := absf(monster.facing.angle_to(rel)) < deg_to_rad(70.0)
			if in_arc and rel.length() < 320.0 and state_time > monster.swipe_attack.startup * rage * 0.55:
				return rel.normalized()
	for node in _arena.effects.get_children():
		if node is TrenchEruption:
			var away := player.global_position - (node as Node2D).global_position
			if away.length() < 80.0 and not node.get(&"_erupted"):
				return away.normalized().orthogonal()
	return Vector2.ZERO


func _move_towards(player: Player, where: Vector2) -> void:
	_press_dir((where - player.global_position).normalized())


func _press_dir(dir: Vector2) -> void:
	for pair: Array in [[&"move_right", dir.x], [&"move_left", -dir.x], [&"move_down", dir.y], [&"move_up", -dir.y]]:
		var action: StringName = pair[0]
		var strength: float = pair[1]
		if strength > 0.2:
			Input.action_press(action, clampf(strength, 0.0, 1.0))


func _release_all() -> void:
	for action: StringName in [&"move_right", &"move_left", &"move_down", &"move_up", &"attack", &"dodge", &"use_item"]:
		Input.action_release(action)
	if not _heavy_hold:
		Input.action_release(&"heavy_attack")


func _report() -> void:
	var monster := _arena.monster
	print("--- Resoconto bot (%.0f s) ---" % _time)
	print("Esito: %s" % HuntArena.HuntState.keys()[_arena.state])
	print("Giocatore: %d/%d HP, pozioni %d" % [_arena.player.health.current, _arena.player.health.max_health, _arena.player.potions])
	print("Gruvak: %d/%d HP, infuriato %s" % [monster.health.current, monster.health.max_health, (monster as Gruvak).enraged])
	print("Statistiche: %s" % _arena._stats)
	for part in monster.data.parts:
		print("  %s: %.0f%%%s" % [part.display_name, monster.parts.progress(part.id) * 100.0, " ROTTO" if monster.parts.is_broken(part.id) else ""])
	print("Bottino: %s" % ", ".join(_arena.bag.map(func(e: ItemAmount) -> String: return "%s×%d" % [e.item.display_name, e.amount])))
