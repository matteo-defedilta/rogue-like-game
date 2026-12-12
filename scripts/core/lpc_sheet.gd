class_name LpcSheet
## Aiuti per gli sprite sheet in stile LPC (Liberated Pixel Cup), usati come placeholder.
## Uno sheet LPC è una griglia: ogni riga è una direzione, ogni colonna un fotogramma.
## Righe: 0 = verso l'alto (di spalle), 1 = sinistra, 2 = verso il basso (di fronte), 3 = destra.
## Paragone web: è come uno "sprite CSS" in cui sposti background-position per cambiare immagine.

const ROW_UP := 0
const ROW_LEFT := 1
const ROW_DOWN := 2
const ROW_RIGHT := 3


## Riga dello sheet che corrisponde a una direzione di sguardo sul pavimento.
## `vertical_bias` > 1 favorisce le viste laterali (utile per i corpi lunghi come il Gruvak).
static func row_for(facing: Vector2, vertical_bias: float = 1.0) -> int:
	if absf(facing.x) * vertical_bias >= absf(facing.y):
		return ROW_RIGHT if facing.x >= 0.0 else ROW_LEFT
	return ROW_DOWN if facing.y >= 0.0 else ROW_UP


## Crea uno Sprite2D pixel-art (filtro "nearest", niente sfocatura quando si ingrandisce).
static func make_sprite(scale: float, foot_offset: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.scale = Vector2(scale, scale)
	# I piedi del personaggio (punto in basso al centro del fotogramma) vanno sull'origine del nodo.
	sprite.offset = -foot_offset
	return sprite


## Mostra il fotogramma `frame` della riga `row` di `texture`, con fotogrammi quadrati di lato `size`.
static func show(sprite: Sprite2D, texture: Texture2D, size: int, row: int, frame: int) -> void:
	if sprite.texture != texture:
		sprite.texture = texture
		sprite.hframes = maxi(texture.get_width() / size, 1)
		sprite.vframes = maxi(texture.get_height() / size, 1)
	sprite.frame = clampi(row, 0, sprite.vframes - 1) * sprite.hframes + clampi(frame, 0, sprite.hframes - 1)
