#!/usr/bin/env python3
"""Scarica e compone gli sprite placeholder in stile LPC (Liberated Pixel Cup).

Uso:  python3 tools/build_lpc_sprites.py
Serve: git, curl, Pillow (pip install pillow). Scrive in assets/sprites/lpc/.

Cosa fa:
- Cacciatore: compone gli strati (corpo, testa, capelli, armatura...) dal generatore
  "Universal LPC Spritesheet Character Generator" (GitHub, commit fissato) e li colora.
- Gruvak: compone il "LPC Wild Boar" (OpenGameArt) in tre strati separati,
  così le parti rompibili si possono nascondere: corpo, elmo del muso, corazza dorsale.
- Terreno: copia l'atlante "LPC Tile Atlas" (OpenGameArt), da cui prendiamo erba, rocce e alberi.
- Scrive assets/sprites/lpc/CREDITS_LPC.md con autori e licenze di ogni file usato.

Tutti questi asset sono CC-BY-SA 3.0 / GPL 3.0 (alcuni anche OGA-BY/CC-BY): si possono usare
anche in un gioco commerciale, ma vanno citati gli autori e le modifiche a QUESTE immagini
restano sotto la stessa licenza. Sono placeholder: verranno sostituiti dall'arte definitiva.
"""
import csv
import os
import shutil
import subprocess
import sys
import zipfile

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "lpc")
CACHE = os.path.join(ROOT, ".lpc_cache")  # ignorata da git

LPC_REPO = "https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator"
LPC_COMMIT = "5062450da9533a28e24c80fb5da959af3c225b82"
OGA = "https://opengameart.org/sites/default/files/"

# Strati del cacciatore, dal basso verso l'alto, con un colore opzionale (moltiplica la luminosità).
HUNTER_LAYERS = [
	("body/bodies/male", None),
	("legs/pants/male", (0.42, 0.36, 0.30)),
	("feet/boots/basic/male", (0.50, 0.33, 0.20)),
	("torso/armour/leather/male", None),
	("shoulders/pauldrons/male", (0.80, 0.82, 0.88)),
	("arms/hands/gloves/male", (0.55, 0.38, 0.24)),
	("head/heads/human/male", None),
	("hair/messy1/adult", None),
]
HUNTER_ANIMS = ["walk", "slash", "thrust", "hurt"]

# Spada lunga LPC ("lpc extended weapon animations"): l'arma è disegnata nei fotogrammi,
# così è davvero in mano. Per le camminate ci sono uno strato dietro e uno davanti al corpo;
# per gli attacchi i fotogrammi sono "oversize" (192 px) perché la lama esce dal riquadro da 64.
SWORD = "weapon/sword/longsword"
SWORD_SMALL = {
	# animazione del corpo: (strato dietro, strato davanti)
	"walk": (SWORD + "/universal_behind/walk", SWORD + "/walk"),
	"hurt": (SWORD + "/universal_behind/hurt", SWORD + "/hurt"),
}
# Attacchi: nome del file in uscita -> (cartella della spada, animazione del corpo, fotogrammi del corpo al contrario)
SWORD_ATTACKS = {
	"slash_big": (SWORD + "/attack_slash", "slash", False),
	"backslash_big": (SWORD + "/attack_slash_reverse", "slash", True),
	"thrust_big": (SWORD + "/attack_thrust", "thrust", False),
}
BIG = 192
# La spada lunga non è in CREDITS.csv: crediti presi da sheet_definitions/weapons/sword/weapon_sword_longsword.json.
SWORD_CREDITS = {
	"authors": "Johannes Sjölund (wulax), bluecarrot16",
	"licenses": "OGA-BY 3.0, CC-BY-SA 3.0",
	"urls": "https://opengameart.org/content/lpc-medieval-fantasy-character-sprites, https://opengameart.org/content/lpc-extended-weapon-animations",
}

# Gruvak: strati del Wild Boar raggruppati per parte rompibile.
BOAR_ANIMS = {"stand": "Stand", "walk": "Walk", "attack": "Attack", "die": "Die"}
BOAR_GROUPS = {
	# Corpo: il cinghiale con i parastinchi (non si rompono).
	"body": ["Boar/Boar {a}.png", "Armor/{a}/Leg Guard Straps {a}.png", "Armor/{a}/Leg Guards {a}.png"],
	# Muso: l'elmo sulla testa. Rotto = sparisce e si vede il muso nudo.
	"snout": ["Armor/{a}/Headpiece {a}.png"],
	# Corazza dorsale: placca, fianchi, groppa e spuntoni.
	"back": [
		"Armor/{a}/Flank Armor Straps {a}.png", "Armor/{a}/Flank Armor {a}.png",
		"Armor/{a}/Backplate Straps {a}.png", "Armor/{a}/Backplate {a}.png",
		"Armor/{a}/Rump Armor Straps {a}.png", "Armor/{a}/Rump Armor {a}.png",
		"Armor/{a}/Spikes {a}.png",
	],
}


def run(cmd: list[str], cwd: str | None = None) -> None:
	subprocess.run(cmd, cwd=cwd, check=True)


def download(url: str, dest: str) -> str:
	if not os.path.exists(dest):
		run(["curl", "-sSfL", "-o", dest, url])
	return dest


def fetch_lpc_generator() -> str:
	repo = os.path.join(CACHE, "lpc-generator")
	if not os.path.isdir(repo):
		run(["git", "clone", "-q", "--filter=blob:none", "--no-checkout", LPC_REPO, repo])
		run(["git", "sparse-checkout", "set", "--no-cone"] + ["/spritesheets/%s/" % p for p, _ in HUNTER_LAYERS] + ["/spritesheets/%s/" % SWORD, "/CREDITS.csv"], cwd=repo)
		run(["git", "checkout", "-q", LPC_COMMIT], cwd=repo)
	return repo


def tint(image: Image.Image, color: tuple[float, float, float] | None) -> Image.Image:
	if color is None:
		return image
	px = image.load()
	for y in range(image.height):
		for x in range(image.width):
			r, g, b, a = px[x, y]
			if a == 0:
				continue
			lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255.0
			px[x, y] = tuple(min(255, int(lum * c * 255 * 1.25)) for c in color) + (a,)
	return image


def sword_layer(sheets: str, folder: str, used: list[str]) -> Image.Image:
	f = os.path.join(sheets, folder, "longsword.png")
	used.append("%s/longsword.png" % folder)
	return Image.open(f).convert("RGBA")


def compose_body(sheets: str, anim: str, used: list[str]) -> Image.Image:
	base = Image.open(os.path.join(sheets, HUNTER_LAYERS[0][0], anim + ".png"))
	canvas = Image.new("RGBA", base.size)
	for path, color in HUNTER_LAYERS:
		f = os.path.join(sheets, path, anim + ".png")
		if not os.path.exists(f):
			continue
		used.append("%s/%s.png" % (path, anim))
		canvas.alpha_composite(tint(Image.open(f).convert("RGBA"), color))
	return canvas


def build_hunter(repo: str) -> list[str]:
	sheets = os.path.join(repo, "spritesheets")
	used: list[str] = []
	os.makedirs(os.path.join(OUT, "hunter"), exist_ok=True)
	bodies = {anim: compose_body(sheets, anim, used) for anim in HUNTER_ANIMS}
	# Camminata e colpo subito, con la spada in mano (strato dietro + corpo + strato davanti).
	for anim, (behind, front) in SWORD_SMALL.items():
		canvas = sword_layer(sheets, behind, used)
		canvas.alpha_composite(bodies[anim])
		canvas.alpha_composite(sword_layer(sheets, front, used))
		canvas.save(os.path.join(OUT, "hunter", "hunter_%s.png" % anim))
		if anim == "walk":
			# Fermo: il primo fotogramma della camminata ("in piedi") per ogni direzione.
			canvas.crop((0, 0, 64, canvas.height)).save(os.path.join(OUT, "hunter", "hunter_idle.png"))
	# Attacchi oversize: il corpo (64 px) va al centro del riquadro da 192 px.
	for name, (folder, body_anim, reverse) in SWORD_ATTACKS.items():
		behind = sword_layer(sheets, folder + "/behind", used)
		front = sword_layer(sheets, folder, used)
		body = bodies[body_anim]
		frames = front.width // BIG
		canvas = Image.new("RGBA", front.size)
		canvas.alpha_composite(behind)
		for row in range(4):
			for col in range(frames):
				src = frames - 1 - col if reverse else col
				cell = body.crop((src * 64, row * 64, src * 64 + 64, row * 64 + 64))
				canvas.alpha_composite(cell, (col * BIG + 64, row * BIG + 64))
		canvas.alpha_composite(front)
		canvas.save(os.path.join(OUT, "hunter", "hunter_%s.png" % name))
	return sorted(set(used))


def build_boar() -> None:
	zip_path = download(OGA + "wild_boar_0.zip", os.path.join(CACHE, "wild_boar.zip"))
	src = os.path.join(CACHE, "wild_boar")
	if not os.path.isdir(src):
		with zipfile.ZipFile(zip_path) as z:
			z.extractall(src)
	base_dir = os.path.join(src, "Wild Boar")
	os.makedirs(os.path.join(OUT, "gruvak"), exist_ok=True)
	for anim_id, anim in BOAR_ANIMS.items():
		for group, layers in BOAR_GROUPS.items():
			canvas = None
			for layer in layers:
				f = os.path.join(base_dir, layer.format(a=anim))
				if not os.path.exists(f):
					continue
				img = Image.open(f).convert("RGBA")
				canvas = canvas or Image.new("RGBA", img.size)
				canvas.alpha_composite(img)
			canvas.save(os.path.join(OUT, "gruvak", "gruvak_%s_%s.png" % (group, anim_id)))


def build_terrain() -> None:
	zip_path = download(OGA + "Atlas_0.zip", os.path.join(CACHE, "atlas.zip"))
	os.makedirs(os.path.join(OUT, "terrain"), exist_ok=True)
	with zipfile.ZipFile(zip_path) as z:
		for name in ["terrain_atlas.png", "Attribution.txt"]:
			with z.open(name) as f, open(os.path.join(OUT, "terrain", name), "wb") as out:
				shutil.copyfileobj(f, out)


def write_credits(repo: str, hunter_files: list[str]) -> None:
	rows = {}
	with open(os.path.join(repo, "CREDITS.csv"), newline="", encoding="utf-8") as f:
		for row in csv.DictReader(f, skipinitialspace=True):
			rows[row["filename"].strip()] = row
	groups: dict[tuple[str, str, str], list[str]] = {}
	for name in hunter_files:
		row = rows.get(name) or (SWORD_CREDITS if name.startswith(SWORD + "/") else None)
		if row is None:
			print("crediti mancanti per", name, file=sys.stderr)
			continue
		key = (row["authors"].strip(), row["licenses"].strip(), row["urls"].strip())
		part = SWORD if name.startswith(SWORD + "/") else name.rsplit("/", 1)[0]
		groups.setdefault(key, []).append(part)
	lines = [
		"# Crediti degli sprite LPC (placeholder)",
		"",
		"File generato da `tools/build_lpc_sprites.py`: non modificarlo a mano.",
		"Le immagini in questa cartella sono **modificate** (strati composti e ricolorati) e restano",
		"sotto le licenze originali indicate qui sotto (CC-BY-SA 3.0 / GPL 3.0, alcune anche OGA-BY o CC-BY).",
		"",
		"## Cacciatore (`hunter/`)",
		"",
		"Composto con il [Universal LPC Spritesheet Character Generator](%s) (commit `%s`)." % (LPC_REPO, LPC_COMMIT[:10]),
		"",
	]
	for (authors, licenses, urls), parts in groups.items():
		lines.append("- **%s**" % ", ".join(sorted(set(parts))))
		lines.append("  - Autori: %s" % authors)
		lines.append("  - Licenze: %s" % licenses)
		lines.append("  - Fonti: %s" % ", ".join(u.strip() for u in urls.split(",") if u.strip()))
	lines += [
		"",
		"## Gruvak (`gruvak/`)",
		"",
		"- **LPC Wild Boar** di Benjamin K. Smith (BenCreating), Daniel Eddeland (daneeklu) e Lanea Zimmerman (Sharm).",
		"  Commissionato da Castelonia. Licenze: CC-BY-SA 3.0, GPL 3.0.",
		"  Fonte: https://opengameart.org/content/lpc-wild-boar",
		"  Modifica: strati raggruppati in corpo, elmo del muso e corazza dorsale.",
		"",
		"## Terreno (`terrain/`)",
		"",
		"- **LPC Tile Atlas** (`terrain_atlas.png`), raccolta di Casper Nilsson con tile di molti autori LPC.",
		"  Elenco completo degli autori e delle licenze in `terrain/Attribution.txt` (copiato dal pacchetto originale).",
		"  Licenze: CC-BY-SA 3.0, GPL 3.0.",
		"  Fonte: https://opengameart.org/content/lpc-tile-atlas",
		"",
	]
	with open(os.path.join(OUT, "CREDITS_LPC.md"), "w", encoding="utf-8") as f:
		f.write("\n".join(lines))


def main() -> None:
	os.makedirs(CACHE, exist_ok=True)
	repo = fetch_lpc_generator()
	hunter_files = build_hunter(repo)
	build_boar()
	build_terrain()
	write_credits(repo, hunter_files)
	print("Sprite scritti in", OUT)


if __name__ == "__main__":
	main()
