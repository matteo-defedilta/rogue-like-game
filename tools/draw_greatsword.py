#!/usr/bin/env python3
"""Disegna lo sprite pixel art dello spadone (orizzontale, punta a destra).

Uso:  python3 tools/draw_greatsword.py
Scrive assets/sprites/weapons/greatsword.png. Serve Pillow.
Lo sprite è del progetto (CC0): stile e misure pensati per stare accanto agli sprite LPC,
ingranditi 2x nel gioco. Il punto d'impugnatura è a GRIP_PIVOT (lo usa greatsword.gd).
"""
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "weapons", "greatsword.png")

W, H = 68, 17
CY = H // 2  # riga centrale
POMMEL = (0, 5)  # colonne del pomolo
GRIP = (5, 17)
GUARD = (17, 21)
BLADE = (21, 67)
GRIP_PIVOT = (11, CY)

OUTLINE = (24, 20, 28, 255)
STEEL_HI = (236, 240, 244, 255)
STEEL_LIGHT = (196, 203, 212, 255)
STEEL_MID = (150, 158, 170, 255)
STEEL_DARK = (98, 104, 118, 255)
FULLER = (120, 128, 142, 255)
GOLD = (214, 162, 70, 255)
GOLD_DARK = (140, 92, 36, 255)
GOLD_HI = (250, 214, 130, 255)
LEATHER = (92, 54, 32, 255)
LEATHER_LIGHT = (128, 80, 48, 255)
GEM = (190, 40, 50, 255)


def main() -> None:
	img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	px = img.load()

	def put(x: int, y: int, c: tuple) -> None:
		if 0 <= x < W and 0 <= y < H:
			px[x, y] = c

	# Lama: larga 7 pixel (più il contorno), si assottiglia negli ultimi 9 verso la punta.
	b0, b1 = BLADE
	for x in range(b0, b1):
		to_tip = b1 - 1 - x
		half = 3 if to_tip >= 9 else max(0, round(to_tip * 3 / 9))
		for dy in range(-half, half + 1):
			y = CY + dy
			if dy == -half:
				c = STEEL_HI
			elif dy < 0:
				c = STEEL_LIGHT
			elif dy == 0:
				c = FULLER if (x < b1 - 14 and x > b0 + 1) else STEEL_MID
			elif dy < half:
				c = STEEL_MID
			else:
				c = STEEL_DARK
			put(x, y, c)
	# Riflesso lungo il filo superiore.
	for x in range(b0 + 3, b1 - 12, 7):
		put(x, CY - 2, STEEL_HI)
		put(x + 1, CY - 2, STEEL_HI)

	# Guardia: barra verticale dorata con le estremità piegate verso la lama.
	g0, g1 = GUARD
	for x in range(g0, g1):
		for y in range(1, H - 1):
			c = GOLD if x < g1 - 1 else GOLD_DARK
			if x == g0:
				c = GOLD_HI
			put(x, y, c)
	for y in (1, 2, H - 3, H - 2):
		put(g1, y, GOLD_DARK)
	put(g0 + 1, CY, GEM)
	put(g0 + 2, CY, GEM)

	# Impugnatura in cuoio con fasciatura a spirale.
	p0, p1 = GRIP
	for x in range(p0, p1):
		for dy in range(-2, 3):
			c = LEATHER_LIGHT if (x + dy) % 3 == 0 else LEATHER
			if dy == 2:
				c = (66, 38, 22, 255)
			put(x, CY + dy, c)

	# Pomolo.
	q0, q1 = POMMEL
	for x in range(q0, q1):
		for dy in range(-3, 4):
			if abs(dy) == 3 and x in (q0, q1 - 1):
				continue
			put(x, CY + dy, GOLD if dy < 2 else GOLD_DARK)
	put(q0 + 1, CY - 1, GOLD_HI)

	# Contorno scuro intorno a tutto (come gli sprite LPC).
	solid = [[px[x, y][3] > 0 for y in range(H)] for x in range(W)]
	for x in range(W):
		for y in range(H):
			if solid[x][y]:
				continue
			for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				nx, ny = x + dx, y + dy
				if 0 <= nx < W and 0 <= ny < H and solid[nx][ny]:
					px[x, y] = OUTLINE
					break

	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	img.save(OUT)
	print("Scritto", OUT, "impugnatura in", GRIP_PIVOT)


if __name__ == "__main__":
	main()
