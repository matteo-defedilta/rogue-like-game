extends TestCase
## Test dei sistemi di combattimento: stamina, formule del danno, parti rompibili, bottino.

const GRUVAK := preload("res://data/monsters/gruvak.tres")
const IRON_GREATSWORD := preload("res://data/weapons/iron_greatsword.tres")
const SLASH := preload("res://data/attacks/greatsword_slash.tres")
const CHARGED_3 := preload("res://data/attacks/greatsword_charged_3.tres")


func test_stamina_spend_and_regen() -> void:
	var stamina := Stamina.new(100.0, 50.0, 0.5)
	check(stamina.spend(25.0), "deve poter spendere con la barra piena")
	check_eq(stamina.current, 75.0, "stamina dopo la spesa")
	stamina.tick(0.4)
	check_eq(stamina.current, 75.0, "durante il ritardo non si ricarica")
	stamina.tick(0.2)
	stamina.tick(0.2)
	check_eq(stamina.current, 85.0, "dopo il ritardo si ricarica a 50/s")
	stamina.tick(10.0)
	check_eq(stamina.current, 100.0, "non supera il massimo")


func test_stamina_blocks_when_almost_empty() -> void:
	var stamina := Stamina.new(100.0, 50.0, 0.5)
	for i in 4:
		stamina.spend(25.0)
	check_eq(stamina.current, 0.0, "quattro schivate svuotano la barra")
	check(not stamina.spend(25.0), "a secco la schivata è bloccata")
	stamina.restore(20.0)
	check(not stamina.spend(25.0), "serve tutto il costo della schivata")
	stamina.restore(5.0)
	check(stamina.spend(25.0), "con il costo pieno si schiva")
	check_eq(stamina.current, 0.0, "non scende sotto zero")


func test_weapon_hit_scales_with_motion_value() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var light := DamageCalc.weapon_hit(IRON_GREATSWORD, SLASH, rng)
	var heavy := DamageCalc.weapon_hit(IRON_GREATSWORD, CHARGED_3, rng)
	check_eq(light.damage, IRON_GREATSWORD.attack * SLASH.motion_value, "danno del fendente")
	check(heavy.damage > light.damage * 2.5, "il colpo caricato III fa molto più male")
	check(heavy.part_break_multiplier > light.part_break_multiplier, "il caricato rompe meglio le parti")


func test_crit_multiplier() -> void:
	var weapon := WeaponData.new()
	weapon.attack = 100
	weapon.crit_chance = 1.0
	var hit := DamageCalc.weapon_hit(weapon, SLASH, RandomNumberGenerator.new())
	check(hit.is_crit, "con probabilità 1 il critico esce sempre")
	check_eq(hit.damage, 100.0 * SLASH.motion_value * DamageCalc.CRIT_MULTIPLIER, "danno critico")


func test_damage_to_monster_uses_part_and_element() -> void:
	var hit := HitData.new()
	hit.damage = 100.0
	check_eq(DamageCalc.damage_to_monster(hit, GRUVAK, 1.3), 130, "punto debole")
	check_eq(DamageCalc.damage_to_monster(hit, GRUVAK, 0.7), 70, "parte corazzata")
	hit.element = GameEnums.Element.THUNDER
	hit.element_damage = 10.0
	check_eq(DamageCalc.damage_to_monster(hit, GRUVAK, 1.0), 114, "il Gruvak è debole al tuono (x1.4)")
	hit.damage = 0.0
	hit.element = GameEnums.Element.NONE
	check_eq(DamageCalc.damage_to_monster(hit, GRUVAK, 1.0), 1, "minimo 1 danno")


func test_part_tracker_breaks_once() -> void:
	var tracker := PartTracker.new(GRUVAK.parts)
	var snout: MonsterPartData = GRUVAK.parts[0]
	check(tracker.apply(snout.id, snout.break_damage - 1.0) == null, "non ancora rotto")
	check(tracker.progress(snout.id) > 0.9, "quasi rotto")
	check_eq(tracker.apply(snout.id, 5.0), snout, "si rompe superando la soglia")
	check(tracker.is_broken(snout.id), "risulta rotto")
	check(tracker.apply(snout.id, 9999.0) == null, "una parte si rompe una volta sola")
	check(tracker.apply(&"non_esiste", 100.0) == null, "parte sconosciuta ignorata")
	check_eq(tracker.broken_parts().size(), 1, "una parte rotta")


func test_hunt_rewards_roll_and_merge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var body := HuntRewards.roll_body(GRUVAK, rng)
	check(not body.is_empty(), "il corpo dà sempre qualcosa (la pelle è garantita)")
	var part := HuntRewards.roll_part(GRUVAK.parts[0], rng)
	check_eq(part.size(), 1, "una parte rotta dà un materiale")
	var hide: ItemData = GRUVAK.body_loot.guaranteed[0].item
	var merged := HuntRewards.merge([[ItemAmount.create(hide, 2)], [ItemAmount.create(hide, 3)]])
	check_eq(merged.size(), 1, "stesso oggetto unito")
	check_eq(merged[0].amount, 5, "quantità sommate")


func test_same_seed_same_loot() -> void:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 99
	b.seed = 99
	var loot_a := HuntRewards.roll_body(GRUVAK, a)
	var loot_b := HuntRewards.roll_body(GRUVAK, b)
	check_eq(loot_a.size(), loot_b.size(), "stesso seed, stesso numero di oggetti")
	for i in mini(loot_a.size(), loot_b.size()):
		check(loot_a[i].item == loot_b[i].item and loot_a[i].amount == loot_b[i].amount, "stesso seed, stesso bottino")


func test_sector_points() -> void:
	var pts := Hitbox.sector_points(100.0, 90.0)
	check(pts.size() >= 7, "il settore ha abbastanza punti")
	check(pts[pts.size() - 1] == Vector2.ZERO, "il settore pieno parte dal centro")
	for i in pts.size() - 1:
		check(absf(pts[i].length() - 100.0) < 0.01, "i punti dell'arco stanno sul raggio")
		check(absf(pts[i].angle()) <= deg_to_rad(45.0) + 0.001, "i punti stanno dentro l'apertura")


func test_greatsword_combo_routes() -> void:
	var scene: PackedScene = load("res://scenes/weapons/greatsword.tscn")
	var sword := scene.instantiate() as Greatsword
	var light := Greatsword.ComboInput.LIGHT
	var heavy := Greatsword.ComboInput.HEAVY
	check_eq(sword.next_in_combo(sword.slash, light), sword.sweep, "L → L: spazzata")
	check_eq(sword.next_in_combo(sword.sweep, light), sword.finisher, "L → L → L: colpo discendente")
	check_eq(sword.next_in_combo(sword.sweep, heavy), sword.rising, "L → L → R: montante")
	check(sword.next_in_combo(sword.finisher, light) == null, "il colpo discendente chiude la combo")
	check(sword.finisher.motion_value > sword.sweep.motion_value, "il finale fa più danno della spazzata")
	check(sword.rising.part_break_multiplier > sword.sweep.part_break_multiplier, "il montante rompe meglio le parti")
	# Catena dei caricati: caricato → Spallata → caricato forte.
	check_eq(sword.next_in_combo(sword.charged[2], heavy), sword.tackle, "caricato → R: spallata")
	check_eq(sword.next_in_combo(sword.strong_charged[0], heavy), sword.tackle, "caricato forte → R: spallata")
	check(sword.next_in_combo(sword.charged[0], light) == null, "dopo un caricato L non continua la catena")
	check_eq(sword.strong_charged.size(), sword.charged.size(), "un caricato forte per ogni livello")
	for i in sword.charged.size():
		check(sword.strong_charged[i].motion_value > sword.charged[i].motion_value, "il caricato forte %d fa più danno" % (i + 1))
	sword.free()
