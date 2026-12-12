@tool
class_name ArenaFloor
extends Node2D
## Pavimento dell'arena del sottobosco, fatto con le tile dell'atlante LPC (placeholder):
## erba con ciuffi e fiori, chiazze di terra, alberi sul bordo in fondo e cespugli ai lati.
## @tool: si vede anche nell'editor di Godot.
## Tutto è "pavimento": si disegna sotto alle entità, che restano ordinate dallo y-sort.

const ATLAS: Texture2D = preload("res://assets/sprites/lpc/terrain/terrain_atlas.png")
const TILE := 32
## Ingrandimento delle tile (stesso fattore del cacciatore, così i pixel hanno la stessa misura).
const SCALE := 2.0

## Coordinate (colonna, riga) delle tile nell'atlante.
const GRASS: Array[Vector2i] = [Vector2i(22, 3), Vector2i(22, 3), Vector2i(22, 3), Vector2i(21, 5), Vector2i(22, 5), Vector2i(23, 5)]
const FLOWERS: Array[Vector2i] = [Vector2i(21, 11), Vector2i(22, 11), Vector2i(23, 11)]
## Chiazza di terra 3x3: angoli, bordi e centro (il centro si ripete per allargarla).
const DIRT_ORIGIN := Vector2i(15, 2)

## Sprite interi (regioni in pixel dell'atlante) con il punto di appoggio a terra.
const PINE := {"rect": Rect2(960, 0, 64, 160), "base": Vector2(32, 150)}
const BIG_TREE := {"rect": Rect2(928, 896, 96, 128), "base": Vector2(48, 122)}
const SMALL_TREE := {"rect": Rect2(864, 928, 64, 96), "base": Vector2(32, 90)}
const BUSHES: Array[Dictionary] = [
	{"rect": Rect2(768, 384, 96, 96), "base": Vector2(48, 84)},
	{"rect": Rect2(864, 384, 96, 96), "base": Vector2(48, 84)},
]

@export var size: Vector2 = Vector2(2600, 1600):
	set(value):
		size = value
		queue_redraw()
@export var decoration_seed: int = 7:
	set(value):
		decoration_seed = value
		queue_redraw()


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = decoration_seed
	var step := TILE * SCALE
	# Fuori dall'arena: erba scura del sottobosco.
	var margin := 800.0
	var outer := Rect2(-Vector2(margin, margin), size + Vector2(margin, margin) * 2.0)
	_fill_grass(outer, rng, Color(0.35, 0.45, 0.35))
	# Dentro: erba chiara con qualche fiore.
	_fill_grass(Rect2(Vector2.ZERO, size), rng, Color.WHITE, 0.03)
	# Chiazze di terra battuta (dove il Gruvak ha già scavato).
	# Chiazze che non si sovrappongono (i bordi sovrapposti farebbero vedere i quadrati).
	var placed: Array[Rect2i] = []
	for attempt in 40:
		if placed.size() >= 6:
			break
		var w := rng.randi_range(3, 5)
		var h := 3
		var cell := Vector2i(rng.randi_range(1, int(size.x / step) - w - 1), rng.randi_range(2, int(size.y / step) - h - 1))
		var patch := Rect2i(cell, Vector2i(w, h))
		var free := true
		for other in placed:
			if other.grow(2).intersects(patch):
				free = false
				break
		if free:
			placed.append(patch)
			_draw_dirt_patch(Vector2(cell) * step, w, h)

	# Bordo in fondo: una fila di alberi (in vista 3/4 il bordo alto è la "parete" più visibile).
	# Due file: quella dietro più scura, per dare profondità al bosco.
	var x := 0.0
	for row: float in [-170.0, 0.0]:
		x = -160.0
		var shade := 0.3 if row < 0.0 else 0.0
		while x < size.x + 160.0:
			var tree: Dictionary = PINE if rng.randf() < 0.55 else (BIG_TREE if rng.randf() < 0.6 else SMALL_TREE)
			_draw_sprite(tree, Vector2(x, row + rng.randf_range(-40.0, 10.0)), Color.WHITE.darkened(shade + rng.randf() * 0.15))
			x += rng.randf_range(90.0, 150.0)
	# Lati e bordo davanti: cespugli bassi, per non coprire chi combatte vicino al bordo.
	for side: float in [-40.0, size.x + 40.0]:
		var y := 40.0
		while y < size.y + 80.0:
			_draw_sprite(BUSHES[rng.randi() % BUSHES.size()], Vector2(side + rng.randf_range(-20.0, 20.0), y), Color.WHITE.darkened(rng.randf() * 0.2))
			y += rng.randf_range(110.0, 160.0)
	x = 40.0
	while x < size.x:
		_draw_sprite(BUSHES[rng.randi() % BUSHES.size()], Vector2(x, size.y + 110.0 + rng.randf_range(-10.0, 15.0)), Color.WHITE.darkened(rng.randf() * 0.2))
		x += rng.randf_range(120.0, 180.0)


func _fill_grass(area: Rect2, rng: RandomNumberGenerator, tint: Color, flower_chance: float = 0.0) -> void:
	var step := TILE * SCALE
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x
		while x < area.end.x:
			var cell: Vector2i = GRASS[rng.randi() % GRASS.size()]
			if rng.randf() < flower_chance:
				cell = FLOWERS[rng.randi() % FLOWERS.size()]
			_draw_tile(cell, Vector2(x, y), tint)
			x += step
		y += step


func _draw_dirt_patch(at: Vector2, w: int, h: int) -> void:
	var step := TILE * SCALE
	for j in h:
		for i in w:
			var col := 0 if i == 0 else (2 if i == w - 1 else 1)
			var row := 0 if j == 0 else (2 if j == h - 1 else 1)
			_draw_tile(DIRT_ORIGIN + Vector2i(col, row), at + Vector2(i, j) * step, Color(1, 1, 1, 0.9))


func _draw_tile(cell: Vector2i, at: Vector2, tint: Color = Color.WHITE) -> void:
	var step := TILE * SCALE
	draw_texture_rect_region(ATLAS, Rect2(at, Vector2(step, step)), Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE)), tint)


func _draw_sprite(sprite: Dictionary, base_at: Vector2, tint: Color = Color.WHITE) -> void:
	var rect: Rect2 = sprite["rect"]
	var base: Vector2 = sprite["base"]
	draw_texture_rect_region(ATLAS, Rect2(base_at - base * SCALE, rect.size * SCALE), rect, tint)
