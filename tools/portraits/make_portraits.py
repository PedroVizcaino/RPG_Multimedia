"""Genera los retratos de cara/busto 64x64 del combate y los diálogos.

Recorta el busto frontal de cada personaje de la hoja LimeZu
`assets/Characters_free/RPGMAKERMV/Characters_MV.png` (a escala 1:1, sin
reescalar), recolorea pelo y ropa de los guardianes según su elemento, añade
accesorios dibujados píxel a píxel y lo compone sobre un fondo con marco
dorado. Resultado en `assets/portraits/`.

Uso (desde la raíz del proyecto): python tools/portraits/make_portraits.py
"""
import colorsys
import os

from PIL import Image

SHEET = "assets/Characters_free/RPGMAKERMV/Characters_MV.png"
OUT_DIR = "assets/portraits"
SIZE = 64
BUST_TOP = 30          # fila de la hoja donde empieza el recorte (pelo)
BUST_H = 56
BUST_Y = SIZE - BUST_H  # el busto apoya en el borde inferior

# Columna (frame de 48 px) del frame frontal central de cada personaje base.
BASE_COLUMN = {"bob": 1, "amelia": 4, "adam": 7, "alex": 10}

# Colores de pelo y ropa de cada base (tomados de la hoja).
HAIR = {
    "bob": [(93, 88, 95), (113, 107, 110), (85, 81, 87)],
    "adam": [(104, 114, 83), (149, 157, 88), (93, 96, 67), (95, 105, 74)],
    "amelia": [(138, 101, 82), (149, 115, 80), (186, 141, 94), (199, 140, 89), (103, 77, 73), (141, 112, 81)],
    "alex": [(141, 112, 81), (186, 141, 94), (149, 115, 80), (138, 101, 82)],
}
CLOTHES = {
    "bob": [(86, 89, 114), (108, 110, 133), (194, 184, 213), (216, 208, 224)],
    "adam": [(128, 94, 142), (159, 116, 168)],
    "amelia": [(168, 83, 119), (185, 93, 114), (170, 94, 86), (171, 74, 54), (179, 94, 63)],
    "alex": [(90, 68, 74), (111, 73, 77), (174, 74, 82), (162, 57, 75), (120, 125, 147), (157, 163, 183), (128, 145, 165), (139, 139, 171)],
}

GOLD = (212, 168, 83)
GOLD_LIGHT = (240, 206, 128)
BRONZE = (140, 109, 63)
NIGHT = (20, 25, 38)
OUTLINE = (58, 58, 80)

ELEMENT_COLORS = {
    "fuego": [(120, 30, 24), (214, 74, 38), (250, 156, 60), (255, 226, 120)],
    "agua": [(24, 50, 110), (46, 110, 196), (96, 176, 236), (190, 232, 255)],
    "planta": [(28, 74, 40), (58, 140, 62), (120, 196, 82), (206, 240, 140)],
    "electrico": [(110, 84, 16), (214, 172, 30), (250, 222, 70), (255, 250, 190)],
    "electrico_fondo": [(62, 50, 18), (138, 108, 28), (214, 172, 30), (255, 240, 160)],
    "arcano": [(52, 30, 92), (110, 64, 170), (168, 120, 220), (230, 200, 255)],
    "sombra": [(26, 20, 40), (60, 40, 78), (104, 70, 120), (170, 140, 190)],
    "heroe": [(30, 46, 92), (60, 92, 160), (110, 150, 210), (200, 220, 250)],
    "lia": [(20, 70, 80), (40, 130, 140), (90, 190, 190), (200, 240, 235)],
}

# --- Accesorios: mapas de píxeles ('.' transparente; letras -> color) --------

FLAME = [
    "....3.......3.......3...",
    "...323.....323.....323..",
    "..32123...32123...32123.",
    "..21012...21012...21012.",
    ".2100012.2100012.210001.",
]
LEAF_CROWN = [
    "..1.........1.........1..",
    ".121.......121.......121.",
    "12321..1..12321..1..12321",
    ".121..121..121..121..121.",
    "..1..12321..1..12321..1..",
]
CROWN = [
    "1...1...1...1...1",
    "11.121.111.121.11",
    "1211111111111112.",
    "12a1b1c1d1a1b1c12",
    "11111111111111111",
]
BOLT = [
    "..11",
    ".12.",
    "1221",
    ".21.",
    "12..",
    "1...",
]
DROP = [
    "..1..",
    ".121.",
    "12321",
    "12221",
    ".111.",
]
HORNS = [
    "1.................1",
    "12...............21",
    ".12.............21.",
    ".122...........221.",
    "..12...........21..",
]

EMBLEMS = {
    "fuego": [
        "...1.....",
        "...11....",
        "..1221...",
        "..12221..",
        ".1223221.",
        ".1233321.",
        ".1233321.",
        "..12321..",
        "...111...",
    ],
    "agua": [
        "....1....",
        "...121...",
        "...121...",
        "..12321..",
        ".1233321.",
        ".1233321.",
        ".1223221.",
        "..12221..",
        "...111...",
    ],
    "planta": [
        ".....111.",
        "...11331.",
        "..123321.",
        ".1233221.",
        ".123221..",
        ".12221...",
        ".1211....",
        "1.1......",
        "1........",
    ],
    "electrico": [
        "....1111.",
        "...1331..",
        "..1331...",
        ".133111..",
        ".1333331.",
        "..11331..",
        "...131...",
        "..131....",
        "..11.....",
    ],
}


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def ramp_map(sources, ramp):
    """Asigna cada color origen al tono del ramp con luminancia equivalente."""
    ordered = sorted(sources, key=lum)
    mapping = {}
    for i, src in enumerate(ordered):
        t = i / max(1, len(ordered) - 1)
        mapping[src] = ramp[min(len(ramp) - 1, int(round(t * (len(ramp) - 1))))]
    return mapping


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def draw_map(img, pattern, x, y, colors):
    for j, row in enumerate(pattern):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            px, py = x + i, y + j
            if 0 <= px < img.width and 0 <= py < img.height:
                img.putpixel((px, py), colors[ch] + (255,))


def outline_layer(layer, color):
    """Contorno de 1 px alrededor de los píxeles opacos de una capa."""
    out = layer.copy()
    w, h = layer.size
    src = layer.load()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] != 0:
                    dst[x, y] = color + (255,)
                    break
    return out


def background(palette):
    dark, mid, light, pale = palette
    img = Image.new("RGBA", (SIZE, SIZE))
    px = img.load()
    cx, cy = SIZE / 2, SIZE * 0.42
    for y in range(SIZE):
        for x in range(SIZE):
            d = ((x - cx) ** 2 + ((y - cy) * 1.1) ** 2) ** 0.5 / (SIZE * 0.62)
            # bandas con tramado ordenado (estilo pixel-art)
            bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]][y % 4][x % 4] / 16.0
            v = d + (bayer - 0.5) * 0.18
            if v < 0.38:
                c = shade(mid, 0.92)
            elif v < 0.62:
                c = shade(mid, 0.62)
            elif v < 0.85:
                c = shade(dark, 0.95)
            else:
                c = shade(dark, 0.62)
            px[x, y] = c + (255,)
    # brillo suave detrás de la cabeza
    for y in range(SIZE):
        for x in range(SIZE):
            if ((x - cx) ** 2 + (y - 22) ** 2) < 70 and (x + y) % 2 == 0:
                px[x, y] = shade(light, 0.75) + (255,)
    return img


def frame(img, accent):
    w = h = SIZE
    px = img.load()
    for i in range(w):
        for t, col in ((0, NIGHT), (1, BRONZE), (2, GOLD), (3, NIGHT)):
            px[i, t] = col + (255,)
            px[i, h - 1 - t] = col + (255,)
            px[t, i] = col + (255,)
            px[w - 1 - t, i] = col + (255,)
    # reflejo superior del marco
    for i in range(3, w - 3):
        px[i, 2] = GOLD_LIGHT + (255,)
    # esquinas remachadas con el color de acento
    for cx, cy in ((4, 4), (w - 6, 4), (4, h - 6), (w - 6, h - 6)):
        for dx in range(2):
            for dy in range(2):
                px[cx + dx, cy + dy] = accent + (255,)
    return img


def make_portrait(base, palette_name, hair_ramp=None, cloth_ramp=None, accessories=(), emblem=None, skin_tone=None):
    sheet = Image.open(SHEET).convert("RGBA")
    col = BASE_COLUMN[base]
    bust = sheet.crop((col * 48, BUST_TOP, col * 48 + 48, BUST_TOP + BUST_H))
    mapping = {}
    if hair_ramp:
        mapping.update(ramp_map(HAIR[base], hair_ramp))
    if cloth_ramp:
        mapping.update(ramp_map(CLOTHES[base], cloth_ramp))
    if skin_tone:
        mapping.update(skin_tone)
    if mapping:
        bp = bust.load()
        for y in range(bust.height):
            for x in range(bust.width):
                r, g, b, a = bp[x, y]
                if a and (r, g, b) in mapping:
                    bp[x, y] = mapping[(r, g, b)] + (a,)

    palette = ELEMENT_COLORS[palette_name]
    img = background(ELEMENT_COLORS.get(palette_name + "_fondo", palette))
    # sombra suave del busto
    shadow = Image.new("RGBA", bust.size, (0, 0, 0, 0))
    sp = shadow.load()
    bp = bust.load()
    for y in range(bust.height):
        for x in range(bust.width):
            if bp[x, y][3]:
                sp[x, y] = shade(palette[0], 0.5) + (255,)
    img.alpha_composite(shadow, (8 + 2, BUST_Y))
    img.alpha_composite(bust, (8, BUST_Y))

    # el marco va antes que los accesorios: coronas y llamas "rompen" el marco
    frame(img, palette[2])
    for pattern, x, y, colors in accessories:
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        draw_map(layer, pattern, x, y, colors)
        img.alpha_composite(outline_layer(layer, OUTLINE))
    if emblem:
        epal = ELEMENT_COLORS[emblem]
        badge = Image.new("RGBA", img.size, (0, 0, 0, 0))
        # medallón 13x13 en la esquina inferior derecha
        bx, by = SIZE - 18, SIZE - 18
        for j in range(13):
            for i in range(13):
                if (i - 6) ** 2 + (j - 6) ** 2 <= 40:
                    badge.putpixel((bx + i, by + j), (NIGHT if (i - 6) ** 2 + (j - 6) ** 2 > 30 else shade(epal[0], 0.8)) + (255,))
        draw_map(badge, EMBLEMS[emblem], bx + 2, by + 2, {"1": NIGHT, "2": epal[1], "3": epal[3]})
        img.alpha_composite(outline_layer(badge, GOLD))
    return img


def ramp(*colors):
    return list(colors)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    fire = ELEMENT_COLORS["fuego"]
    water = ELEMENT_COLORS["agua"]
    plant = ELEMENT_COLORS["planta"]
    elec = ELEMENT_COLORS["electrico"]
    portraits = {
        "portrait_hero": make_portrait("alex", "heroe"),
        "portrait_lia": make_portrait("amelia", "lia"),
        # Guardián del Bosque: pelo de hojas, ropa musgo y corona de hojas.
        "portrait_guardian_bosque": make_portrait(
            "bob", "planta",
            hair_ramp=ramp((34, 70, 38), (52, 104, 48), (78, 138, 60)),
            cloth_ramp=ramp((44, 62, 38), (70, 96, 56), (150, 180, 110), (190, 214, 150)),
            accessories=[(LEAF_CROWN, 19, 3, {"1": plant[0], "2": plant[1], "3": plant[3]})],
            emblem="planta",
        ),
        # Piroguardia Ignis: pelo en llamas.
        "portrait_piroguardia_ignis": make_portrait(
            "bob", "fuego",
            hair_ramp=ramp((150, 40, 30), (214, 84, 40), (240, 130, 50)),
            cloth_ramp=ramp((70, 30, 34), (110, 44, 40), (220, 150, 90), (250, 200, 130)),
            accessories=[(FLAME, 20, 2, {"0": fire[3], "1": fire[2], "2": fire[1], "3": fire[0]})],
            emblem="fuego",
        ),
        # Vigía de la Marea: pelo azul marino y gota en el pelo.
        "portrait_vigia_marea": make_portrait(
            "adam", "agua",
            hair_ramp=ramp((30, 64, 120), (46, 104, 170), (80, 150, 214), (120, 190, 240)),
            cloth_ramp=ramp((30, 80, 110), (60, 140, 170)),
            accessories=[(DROP, 41, 9, {"1": water[0], "2": water[1], "3": water[3]})],
            emblem="agua",
        ),
        # Centinela Voltaico: pelo rubio eléctrico y horquilla de rayo.
        "portrait_centinela_voltaico": make_portrait(
            "amelia", "electrico",
            hair_ramp=ramp((150, 120, 30), (200, 164, 40), (236, 200, 70), (250, 226, 110), (255, 240, 160), (255, 250, 210)),
            cloth_ramp=ramp((40, 44, 70), (60, 66, 100), (80, 90, 130), (100, 110, 150), (120, 130, 170)),
            accessories=[(BOLT, 15, 12, {"1": elec[0], "2": elec[2]})],
            emblem="electrico",
        ),
        # Coloso Elemental: corona con las cuatro gemas elementales.
        "portrait_coloso_elemental": make_portrait(
            "adam", "arcano",
            hair_ramp=ramp((120, 110, 140), (170, 160, 190), (210, 200, 228), (236, 230, 246)),
            cloth_ramp=ramp((140, 100, 40), (212, 168, 83)),
            accessories=[(CROWN, 16, 3, {"1": GOLD, "2": GOLD_LIGHT, "a": fire[1], "b": water[2], "c": plant[2], "d": elec[2]})],
            emblem="fuego",
        ),
        # J.Ramón (jefe final): cuernos oscuros sobre fondo sombrío.
        "portrait_jramon": make_portrait(
            "bob", "sombra",
            cloth_ramp=ramp((40, 30, 50), (70, 50, 80), (150, 120, 170), (190, 160, 210)),
            accessories=[(HORNS, 14, 3, {"1": (150, 130, 150), "2": (226, 214, 200)})],
        ),
    }
    for name, img in portraits.items():
        img.save(os.path.join(OUT_DIR, name + ".png"))
        print("ok", name)


if __name__ == "__main__":
    main()
