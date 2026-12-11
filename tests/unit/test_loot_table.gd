extends TestCase


func _item(id: String, rarity: GameEnums.Rarity) -> ItemData:
	var item := ItemData.new()
	item.id = StringName(id)
	item.rarity = rarity
	return item


func _entry(item: ItemData, weight: float, min_amount := 1, max_amount := 1) -> DropEntry:
	var entry := DropEntry.new()
	entry.item = item
	entry.weight = weight
	entry.min_amount = min_amount
	entry.max_amount = max_amount
	return entry


func test_roll_is_deterministic_with_same_seed() -> void:
	var table := LootTable.new()
	table.rolls = 5
	table.entries = [_entry(_item("a", GameEnums.Rarity.COMMON), 70), _entry(_item("b", GameEnums.Rarity.RARE), 30)]
	var rng_a := RandomNumberGenerator.new()
	var rng_b := RandomNumberGenerator.new()
	rng_a.seed = 42
	rng_b.seed = 42
	var first := table.roll(rng_a).map(func(e: ItemAmount) -> String: return "%s%d" % [e.item.id, e.amount])
	var second := table.roll(rng_b).map(func(e: ItemAmount) -> String: return "%s%d" % [e.item.id, e.amount])
	check_eq(first, second, "stesso seed, stesso loot")


func test_guaranteed_and_amounts() -> void:
	var common := _item("common", GameEnums.Rarity.COMMON)
	var table := LootTable.new()
	table.rolls = 10
	table.entries = [_entry(common, 1, 2, 3)]
	table.guaranteed = [ItemAmount.create(common, 1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var loot := table.roll(rng)
	check_eq(loot.size(), 1, "le quantità dello stesso oggetto vengono sommate")
	check(loot[0].amount >= 21 and loot[0].amount <= 31, "quantità fuori range: %d" % loot[0].amount)


func test_luck_increases_rare_chance() -> void:
	var rare := _item("rare", GameEnums.Rarity.RARE)
	var table := LootTable.new()
	table.entries = [_entry(_item("common", GameEnums.Rarity.COMMON), 90), _entry(rare, 10)]
	check(absf(table.get_chances(0.0)[rare] - 0.1) < 0.0001, "senza fortuna la rara è al 10%")
	check(table.get_chances(5.0)[rare] > 0.1, "la fortuna aumenta la probabilità della rara")


func test_empty_table_returns_nothing() -> void:
	var table := LootTable.new()
	check(table.roll(RandomNumberGenerator.new()).is_empty(), "tabella vuota, loot vuoto")
