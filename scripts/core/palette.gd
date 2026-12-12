class_name Palette
## Colori condivisi dell'interfaccia (placeholder finché non c'è uno stile definitivo).


static func rarity_color(rarity: GameEnums.Rarity) -> Color:
	match rarity:
		GameEnums.Rarity.UNCOMMON:
			return Color(0.45, 0.9, 0.45)
		GameEnums.Rarity.RARE:
			return Color(0.35, 0.65, 1.0)
		GameEnums.Rarity.EPIC:
			return Color(0.8, 0.45, 1.0)
		GameEnums.Rarity.LEGENDARY:
			return Color(1.0, 0.65, 0.2)
	return Color(0.92, 0.92, 0.92)
