"""Genera las texturas 9-patch pixel-art de los paneles de la interfaz.

Cada "píxel de arte" ocupa 2x2 píxeles reales para que los bordes se vean
nítidos a la resolución del juego. Resultado en `assets/ui/`.

Uso (desde la raíz del proyecto): python tools/ui/make_ui_textures.py
"""
from PIL import Image

PX = 2  # tamaño de cada píxel de arte

NIGHT = (20, 25, 38, 247)       # #141926
SLATE = (28, 35, 54, 250)       # #1c2336
OUTLINE = (8, 10, 16, 255)
GOLD = (212, 168, 83, 255)      # #d4a853
GOLD_LIGHT = (240, 206, 128, 255)
BRONZE = (140, 109, 63, 255)    # #8c6d3f
BRONZE_DARK = (92, 70, 40, 255)
INNER_LINE = (52, 60, 86, 255)


def build(size, layers, corner_cut, fill):
    """layers: lista de (color_luz, color_sombra) desde el borde hacia dentro.
    Arriba/izquierda usan el color de luz y abajo/derecha el de sombra (bisel)."""
    img = Image.new("RGBA", (size * PX, size * PX), (0, 0, 0, 0))
    for y in range(size):
        for x in range(size):
            cx = min(x, size - 1 - x)
            cy = min(y, size - 1 - y)
            if cx + cy < corner_cut:
                continue
            layer = min(cx, cy, cx + cy - corner_cut)
            if layer < len(layers):
                light, dark = layers[layer]
                color = light if x + y < size - 1 else dark
            else:
                color = fill
            for j in range(PX):
                for i in range(PX):
                    img.putpixel((x * PX + i, y * PX + j), color)
    return img


def main():
    # Panel principal: contorno, doble borde dorado/bronce y fondo azul noche.
    main_panel = build(
        16,
        [(OUTLINE, OUTLINE), (GOLD_LIGHT, GOLD), (BRONZE, BRONZE_DARK), (NIGHT, NIGHT), (BRONZE_DARK, BRONZE_DARK)],
        corner_cut=2,
        fill=NIGHT,
    )
    main_panel.save("assets/ui/panel_main.png")

    # Panel interior: pizarra con borde de bronce simple.
    inner_panel = build(
        12,
        [(OUTLINE, OUTLINE), (BRONZE, BRONZE_DARK), (INNER_LINE, INNER_LINE)],
        corner_cut=1,
        fill=SLATE,
    )
    inner_panel.save("assets/ui/panel_inner.png")

    # Marco para retratos: borde dorado grueso.
    portrait_frame = build(
        12,
        [(OUTLINE, OUTLINE), (GOLD_LIGHT, GOLD), (BRONZE, BRONZE_DARK)],
        corner_cut=1,
        fill=(12, 15, 24, 255),
    )
    portrait_frame.save("assets/ui/portrait_frame.png")
    print("ok")


if __name__ == "__main__":
    main()
