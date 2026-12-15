#!/usr/bin/env python3
"""Convertit une image en fond de cadran 260×260 pour l'écran MIP du Forerunner 255.

Même calcul que le configurateur web (configurateur/index.html) :
cadrage « couvrir » avec zoom et décalage, assombrissement, puis réduction
à la palette de l'écran : 64 couleurs (chaque canal ∈ {00, 55, AA, FF}) ou
4 niveaux de gris, avec tramage de Floyd-Steinberg facultatif.

    scripts/convertir-fond.py photo.jpg                       # → resources/drawables/fond.png
    scripts/convertir-fond.py photo.jpg --gris --assombrir 40 --zoom 1.3 --y -0.5

Nécessite Pillow (paquet python3-pil).
"""
import argparse
import sys

try:
    from PIL import Image, ImageOps
except ImportError:
    sys.exit("Pillow est requis : sudo apt install python3-pil")

TAILLE = 260
NIVEAUX = (0, 85, 170, 255)


def proche(v):
    """Niveau de la palette le plus proche d'une valeur 0..255."""
    return NIVEAUX[min(3, max(0, int(v / 85 + 0.5)))]


def cadrer(img, zoom, dx, dy):
    """Recadrage « couvrir » : remplit le carré, zoom ≥ 1, décalage -1..1 dans la marge restante."""
    l, h = img.size
    echelle = max(TAILLE / l, TAILLE / h) * zoom
    nl, nh = max(TAILLE, round(l * echelle)), max(TAILLE, round(h * echelle))
    img = img.resize((nl, nh), Image.LANCZOS)
    x = round((nl - TAILLE) / 2 * (1 + dx))
    y = round((nh - TAILLE) / 2 * (1 + dy))
    return img.crop((x, y, x + TAILLE, y + TAILLE))


def convertir(img, gris=False, tramage=True, assombrir=0, zoom=1.0, dx=0.0, dy=0.0):
    img = cadrer(ImageOps.exif_transpose(img).convert("RGB"), zoom, dx, dy)
    k = 1 - assombrir / 100
    px = [[list(c) for c in ligne] for ligne in
          [[img.getpixel((x, y)) for x in range(TAILLE)] for y in range(TAILLE)]]
    for ligne in px:
        for c in ligne:
            if gris:
                g = 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]
                c[:] = [g, g, g]
            c[:] = [v * k for v in c]

    out = Image.new("RGB", (TAILLE, TAILLE))
    for y in range(TAILLE):
        for x in range(TAILLE):
            ancien = px[y][x]
            neuf = [proche(v) for v in ancien]
            if gris:
                neuf = [neuf[0]] * 3
            out.putpixel((x, y), tuple(neuf))
            if not tramage:
                continue
            err = [a - n for a, n in zip(ancien, neuf)]
            for ox, oy, f in ((1, 0, 7 / 16), (-1, 1, 3 / 16), (0, 1, 5 / 16), (1, 1, 1 / 16)):
                xx, yy = x + ox, y + oy
                if 0 <= xx < TAILLE and yy < TAILLE:
                    voisin = px[yy][xx]
                    for i in range(3):
                        voisin[i] += err[i] * f
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("image")
    p.add_argument("-o", "--sortie", default="resources/drawables/fond.png")
    p.add_argument("--gris", action="store_true", help="4 niveaux de gris au lieu de 64 couleurs")
    p.add_argument("--sans-tramage", action="store_true", help="aplats sans tramage")
    p.add_argument("--assombrir", type=float, default=0, help="0 à 80 %% (lisibilité des chiffres blancs)")
    p.add_argument("--zoom", type=float, default=1.0, help="1 à 3")
    p.add_argument("--x", type=float, default=0.0, help="décalage horizontal, -1 (gauche) à 1 (droite)")
    p.add_argument("--y", type=float, default=0.0, help="décalage vertical, -1 (haut) à 1 (bas)")
    a = p.parse_args()

    res = convertir(Image.open(a.image), a.gris, not a.sans_tramage,
                    min(80, max(0, a.assombrir)), min(3, max(1, a.zoom)),
                    min(1, max(-1, a.x)), min(1, max(-1, a.y)))
    res.save(a.sortie, optimize=True)
    print(f"OK : {a.sortie} ({len(res.getcolors(4096) or [])} couleurs). Recompiler le cadran, puis Fond › Image sur la montre.")


if __name__ == "__main__":
    main()
