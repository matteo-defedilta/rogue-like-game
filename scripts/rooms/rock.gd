@tool
class_name Rock
extends StaticBody2D
## Roccia: ostacolo dell'arena. Se il Gruvak ci sbatte contro durante la carica, resta stordito.

@export var radius: float = 70.0:
	set(value):
		radius = value
		_apply_radius()
		queue_redraw()
@export var shape_seed: int = 1:
	set(value):
		shape_seed = value
		queue_redraw()


func _ready() -> void:
	_apply_radius()


func _apply_radius() -> void:
	var shape_node := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is CircleShape2D:
		var circle := (shape_node.shape as CircleShape2D).duplicate() as CircleShape2D
		circle.radius = radius
		shape_node.shape = circle


## Massi dell'atlante LPC (regioni in pixel di terrain_atlas.png), scelti con `shape_seed`.
const ATLAS: Texture2D = preload("res://assets/sprites/lpc/terrain/terrain_atlas.png")
const BOULDERS: Array[Rect2] = [Rect2(864, 736, 64, 64), Rect2(576, 384, 64, 64), Rect2(864, 832, 64, 64)]
## Punto del masso (pixel della regione) che sta sull'origine: il centro della base.
const BASE := Vector2(32, 46)


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	# Vista 3/4: lo sprite del masso "esce" dal suo ingombro circolare sul pavimento.
	var region := BOULDERS[absi(shape_seed) % BOULDERS.size()]
	var s := radius * 2.4 / region.size.x
	Oblique.draw_shadow(self, Vector2(6, 4), radius * 1.1, radius * 0.6, 0.3)
	draw_texture_rect_region(ATLAS, Rect2(-BASE * s, region.size * s), region)
