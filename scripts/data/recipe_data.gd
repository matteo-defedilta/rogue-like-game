class_name RecipeData
extends Resource
## Costo per creare o potenziare qualcosa alla fucina.

@export var ingredients: Array[ItemAmount] = []
@export_range(0, 1000000) var coin_cost: int = 0
