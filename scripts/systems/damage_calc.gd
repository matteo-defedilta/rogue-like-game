class_name DamageCalc
extends RefCounted
## Formule del danno, in un posto solo. Funzioni statiche: facili da testare e da tarare.

const CRIT_MULTIPLIER := 1.25


## Crea il colpo di un'arma con una certa mossa. Il critico si tira qui, con l'rng della caccia.
static func weapon_hit(weapon: WeaponData, attack: AttackData, rng: RandomNumberGenerator,
		extra_multiplier: float = 1.0) -> HitData:
	var hit := HitData.new()
	hit.attack = attack
	hit.is_crit = weapon.crit_chance > 0.0 and rng.randf() < weapon.crit_chance
	var crit := CRIT_MULTIPLIER if hit.is_crit else 1.0
	hit.damage = weapon.attack * attack.motion_value * extra_multiplier * crit
	hit.element = weapon.element
	# L'elemento non dipende dal critico, ma scala con la mossa.
	hit.element_damage = weapon.element_power * attack.motion_value * 0.1
	hit.part_break_multiplier = attack.part_break_multiplier
	hit.knockback = attack.knockback
	return hit


## Colpo semplice di un mostro (danno fisso, senza critico).
static func flat_hit(damage: float, attack: AttackData = null) -> HitData:
	var hit := HitData.new()
	hit.attack = attack
	hit.damage = damage
	if attack != null:
		hit.knockback = attack.knockback
		hit.part_break_multiplier = attack.part_break_multiplier
	return hit


## Danno finale su un mostro, dato il colpo e il moltiplicatore della parte colpita.
static func damage_to_monster(hit: HitData, monster: MonsterData, part_multiplier: float) -> int:
	var physical := hit.damage * part_multiplier
	var elemental := 0.0
	if hit.element != GameEnums.Element.NONE:
		elemental = hit.element_damage * monster.get_element_multiplier(hit.element)
	return maxi(1, roundi(physical + elemental))


## Danno che accumula una parte rompibile per un colpo che ha inflitto `damage`.
static func part_break_damage(damage: int, hit: HitData) -> float:
	return damage * hit.part_break_multiplier
