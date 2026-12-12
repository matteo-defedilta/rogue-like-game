class_name HuntArena
extends Node2D
## Arena della caccia (prototipo M1): il cacciatore contro il mostro bersaglio.
## È il "regista" della scena: crea giocatore e mostro dai dati, collega i loro segnali
## a HUD, suoni ed effetti, gestisce il bottino e la fine della caccia.

const PlayerScene := preload("res://scenes/player/player.tscn")
const PickupScene := preload("res://scenes/pickups/loot_pickup.tscn")
const DATA_LAB_SCENE := "res://scenes/debug/data_lab.tscn"
const FALLBACK_WEAPON_ID := &"iron_greatsword"
## Ricompensa in lire del contratto (GDD 9.2), provvisoria.
const CONTRACT_REWARD := 150
## Secondi per raccogliere il bottino prima della schermata finale.
const LOOT_TIME := 7.0

enum HuntState { FIGHT, LOOTING, OVER }

@export var monster_id: StringName = &"gruvak"
## Seed della caccia: 0 = casuale. Impostalo per riprodurre una caccia (debug).
@export var hunt_seed: int = 0

var rng := RandomNumberGenerator.new()
var player: Player
var monster: Monster
var bag: Array[ItemAmount] = []
var state: HuntState = HuntState.FIGHT

var _loot_time_left: float = 0.0
var _stats: Dictionary[String, int] = {"damage": 0, "hits_taken": 0, "perfect_dodges": 0, "parts": 0}

@onready var entities: Node2D = $Entities
@onready var effects: Node2D = $Effects
@onready var camera: GameCamera = $Camera
@onready var hud: HuntHud = $Hud
@onready var sfx: SfxPlayer = $Sfx
@onready var feel: GameFeel = $GameFeel
@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var monster_spawn: Marker2D = $MonsterSpawn


func _ready() -> void:
	get_tree().paused = false
	if hunt_seed != 0:
		rng.seed = hunt_seed
	else:
		rng.randomize()
	print("Caccia avviata, seed %d" % rng.seed)
	_spawn_player()
	_spawn_monster()
	camera.target = player
	camera.snap_to_target()
	hud.retry_requested.connect(_retry)
	hud.lab_requested.connect(func() -> void: get_tree().change_scene_to_file(DATA_LAB_SCENE))
	Events.run_started.emit(rng.seed)
	hud.announce("Caccia: %s" % monster.data.display_name, Color(1, 0.9, 0.6), 1.6)


func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.position = player_spawn.position
	entities.add_child(player)
	var weapon := Database.get_weapon(Profile.equipped_weapon_id)
	if weapon == null or weapon.scene == null:
		# Per ora solo lo spadone ha un moveset: le altre armi arriveranno in M3.
		weapon = Database.get_weapon(FALLBACK_WEAPON_ID)
	player.equip(weapon, rng)
	hud.bind_player(player)
	player.attack_landed.connect(_on_player_attack_landed)
	player.hurt.connect(_on_player_hurt)
	player.perfect_dodged.connect(_on_perfect_dodge)
	player.attack_deflected.connect(_on_attack_deflected)
	player.died.connect(_on_player_died)
	player.sound_requested.connect(sfx.play)


func _spawn_monster() -> void:
	var data := Database.get_monster(monster_id)
	assert(data != null and data.scene != null, "Mostro senza scena: %s" % monster_id)
	monster = data.scene.instantiate()
	monster.position = monster_spawn.position
	entities.add_child(monster)
	monster.setup(data, player, rng)
	hud.bind_monster(monster)
	monster.damaged.connect(_on_monster_damaged)
	monster.part_broken.connect(_on_part_broken)
	monster.died.connect(_on_monster_died)
	monster.sound_requested.connect(sfx.play)
	monster.effect_spawned.connect(effects.add_child)
	monster.announced.connect(func(text: String) -> void: hud.announce(text, Color(1, 0.55, 0.35)))
	monster.attack_landed.connect(func(hit: HitData) -> void:
		if hit.attack != null:
			camera.add_trauma(hit.attack.shake)
			feel.hitstop(hit.attack.hitstop))


func _process(delta: float) -> void:
	if state == HuntState.LOOTING:
		_loot_time_left -= delta
		if _loot_time_left <= 0.0 or effects.get_children().filter(func(n: Node) -> bool: return n is LootPickup).is_empty():
			_finish(true)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey or not event.is_pressed():
		return
	# Scorciatoie di debug (solo nelle build di sviluppo).
	match (event as InputEventKey).physical_keycode:
		KEY_F6:
			player.health.heal(999)
			player.potions = 3
			player.potions_changed.emit(3)
		KEY_F7:
			if not monster.is_dead():
				monster.health.take_damage(300)


# --- Combattimento ------------------------------------------------------------

func _on_player_attack_landed(hit: HitData, _hurtbox: Hurtbox) -> void:
	if hit.attack != null:
		feel.hitstop(hit.attack.hitstop)
		camera.add_trauma(hit.attack.shake)


func _on_monster_damaged(amount: int, at: Vector2, is_crit: bool, multiplier: float) -> void:
	_stats["damage"] += amount
	# Vista 3/4: i numeri escono dal corpo, non dal pavimento.
	DamageNumber.spawn(effects, Oblique.lift(at, 80.0), amount, is_crit, multiplier)


func _on_part_broken(part: MonsterPartData, at: Vector2) -> void:
	_stats["parts"] += 1
	hud.announce("%s rotto!" % part.display_name, Color(1, 0.75, 0.3))
	camera.add_trauma(0.6)
	feel.hitstop(0.18)
	Events.monster_part_broken.emit(monster.data, part)
	_spill_loot(HuntRewards.roll_part(part, rng), at)


func _on_attack_deflected(at: Vector2) -> void:
	camera.add_trauma(0.25)
	feel.hitstop(0.05)
	Sparks.spawn(effects, Oblique.lift(at, 30.0))


func _on_player_hurt(_amount: int) -> void:
	_stats["hits_taken"] += 1
	camera.add_trauma(0.45)


func _on_perfect_dodge() -> void:
	_stats["perfect_dodges"] += 1
	hud.announce("Schivata perfetta!", Color(0.5, 0.9, 1.0), 0.6)
	feel.slow_motion(0.35, 0.3)


func _on_monster_died() -> void:
	state = HuntState.LOOTING
	_loot_time_left = LOOT_TIME
	hud.stop_timer()
	hud.announce("%s abbattuto!" % monster.data.display_name, Color(0.6, 1.0, 0.55), 2.0)
	feel.slow_motion(0.25, 1.0)
	camera.add_trauma(0.8)
	Events.monster_killed.emit(monster.data)
	_spill_loot(HuntRewards.roll_body(monster.data, rng), monster.global_position)
	# Il bottino delle parti non raccolto viene comunque assegnato a fine caccia.


func _on_player_died() -> void:
	if state != HuntState.FIGHT:
		return
	hud.announce("Sei caduto...", Color(1, 0.4, 0.35), 2.0)
	feel.slow_motion(0.3, 1.0)
	sfx.play(&"defeat", 0.0)
	await get_tree().create_timer(1.8, true, false, true).timeout
	_finish(false)


# --- Bottino ------------------------------------------------------------------

func _spill_loot(items: Array[ItemAmount], at: Vector2) -> void:
	for entry in items:
		var pickup: LootPickup = PickupScene.instantiate()
		var burst := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(250.0, 520.0)
		pickup.setup(entry, player, burst)
		pickup.position = at
		pickup.collected.connect(_on_pickup_collected)
		effects.add_child.call_deferred(pickup)


func _on_pickup_collected(entry: ItemAmount) -> void:
	bag = HuntRewards.merge([bag, [entry]])
	hud.set_bag(bag)
	sfx.play(&"pickup")


func _finish(success: bool) -> void:
	if state == HuntState.OVER:
		return
	state = HuntState.OVER
	var stats: Dictionary[String, String] = {
		"Tempo": "%d:%02d" % [int(hud.hunt_time()) / 60, int(hud.hunt_time()) % 60],
		"Danni inflitti": str(_stats["damage"]),
		"Parti rotte": "%d / %d" % [_stats["parts"], monster.data.parts.size()],
		"Colpi subiti": str(_stats["hits_taken"]),
		"Schivate perfette": str(_stats["perfect_dodges"]),
	}
	if success:
		# Raccoglie automaticamente ciò che è rimasto a terra.
		for node in effects.get_children():
			if node is LootPickup:
				(node as LootPickup).collect()
		Profile.stash.add_all(bag)
		Profile.coins += CONTRACT_REWARD
		Profile.save_game()
		Events.loot_collected.emit(bag)
		stats["Ricompensa"] = "%d lire" % CONTRACT_REWARD
		sfx.play(&"victory", 0.0)
	else:
		# Sconfitta: niente bottino del bersaglio (GDD 5.5).
		bag.clear()
	Events.run_ended.emit(success)
	hud.show_results(success, bag, stats)


func _retry() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
