class_name Oblique
## Vista 3/4 obliqua (come The Binding of Isaac o Enter the Gungeon).
## Il gioco "vive" sul pavimento: posizioni, collisioni e colpi restano in 2D sul piano.
## Solo il disegno aggiunge l'altezza: un punto a quota `h` si disegna `h` pixel più in alto.
## Così un oggetto diventa un "volume" estruso dal suo ingombro a terra.

## Quanto l'altezza sale sullo schermo per ogni unità di quota (1 = 45°, meno = camera più alta).
const HEIGHT_SCALE := 0.85
## Direzione della luce sulle facce laterali (le facce verso sinistra sono più scure).
const LIGHT := Vector2(0.6, 0.8)


## Posizione sullo schermo di un punto del pavimento sollevato di `height`.
static func lift(point: Vector2, height: float) -> Vector2:
	return point + Vector2(0.0, -height * HEIGHT_SCALE)


static func lift_all(points: PackedVector2Array, height: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points:
		result.append(lift(p, height))
	return result


## Ellisse sul pavimento (ingombro), ruotata di `angle`.
static func ellipse(center: Vector2, rx: float, ry: float, angle: float = 0.0, steps: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps:
		var a := TAU * i / steps
		pts.append((center + Vector2(cos(a) * rx, sin(a) * ry)).rotated(angle))
	return pts


## Disegna un prisma: l'ingombro `base` (poligono convesso sul pavimento) estruso da `bottom` a `top`.
## Si vedono solo le facce rivolte verso la camera (verso il basso dello schermo) e il tetto.
static func draw_prism(canvas: CanvasItem, base: PackedVector2Array, bottom: float, top: float,
		color: Color, outline: Color = Color(0.08, 0.06, 0.05), outline_width: float = 2.0) -> void:
	var count := base.size()
	if count < 3:
		return
	var center := Vector2.ZERO
	for p in base:
		center += p
	center /= count
	for i in count:
		var a := base[i]
		var b := base[(i + 1) % count]
		var normal := (b - a).orthogonal().normalized()
		if normal.dot(a - center) < 0.0:
			normal = -normal
		if normal.y <= 0.0:
			continue
		var shade := 0.45 - 0.2 * normal.dot(LIGHT)
		var quad := PackedVector2Array([lift(a, bottom), lift(b, bottom), lift(b, top), lift(a, top)])
		canvas.draw_colored_polygon(quad, Color(color.darkened(clampf(shade, 0.15, 0.6)), color.a))
	var roof := lift_all(base, top)
	canvas.draw_colored_polygon(roof, color)
	if outline_width > 0.0:
		canvas.draw_polyline(roof + PackedVector2Array([roof[0]]), Color(outline, color.a), outline_width)


## Ombra morbida sul pavimento.
static func draw_shadow(canvas: CanvasItem, center: Vector2, rx: float, ry: float, alpha: float = 0.3) -> void:
	canvas.draw_colored_polygon(ellipse(center, rx, ry), Color(0, 0, 0, alpha))
