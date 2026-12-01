#!/usr/bin/env python3
"""Genera todo el arte pixelado del prototipo (sprites, iconos y texturas).

Uso:  python3 tools/generar_arte.py      (necesita Pillow)

Todo es arte propio hecho con código. Para cambiar colores de los
protagonistas, edita PERSONAJES y vuelve a ejecutar el script. También puedes
sustituir cualquier PNG por uno dibujado a mano con el mismo tamaño.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent / "assets"
SPRITES = RAIZ / "sprites"
TEXTURAS = RAIZ / "textures"
TINTA = (38, 34, 58, 255)
ANCHO, ALTO = 24, 32

PERSONAJES = {
    "player1": dict(piel="#f0bf94", pelo="#3b2a2a", ropa="#1aa39a", ropa2="#127a78",
                    pantalon="#34406b", zapato="#e8e2d0", mochila="#f0863f", gorra="#f4b942"),
    "player2": dict(piel="#e0a878", pelo="#7a4326", ropa="#e8574a", ropa2="#b83c3a",
                    pantalon="#4d5a52", zapato="#f7f0dc", mochila="#5b8f4e", melena=True),
    "npc_local": dict(piel="#d99a6c", pelo="#d8d2c4", ropa="#6f5aa8", ropa2="#51408a",
                      pantalon="#5a4a42", zapato="#3a2e2c"),
    "npc_juego": dict(piel="#f2c9a0", pelo="#1f2a44", ropa="#f4b942", ropa2="#cf9226",
                      pantalon="#34406b", zapato="#2c2438", gorra="#34406b"),
}


def rgb(valor, factor=1.0):
    valor = valor.lstrip("#")
    return tuple(min(255, int(int(valor[i:i + 2], 16) * factor)) for i in (0, 2, 4)) + (255,)


def contorno(img):
    """Añade un borde oscuro de 1 px alrededor de lo que no es transparente."""
    src, out = img.load(), img.copy()
    dst = out.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3]:
                    dst[x, y] = TINTA
                    break
    return out


def dibuja_personaje(direccion, paso, p):
    img = Image.new("RGBA", (ANCHO, ALTO), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def caja(x0, y0, x1, y1, color):
        d.rectangle((x0, y0, x1, y1), fill=color)

    piel, pelo = rgb(p["piel"]), rgb(p["pelo"])
    ropa, ropa2 = rgb(p["ropa"]), rgb(p["ropa2"])
    pantalon, zapato = rgb(p["pantalon"]), rgb(p["zapato"])
    mochila = p.get("mochila")
    b = -1 if paso in (1, 3) else 0  # pequeño rebote al andar

    if direccion in ("abajo", "arriba"):
        for i, x in enumerate((8, 13)):
            sube = 2 if (paso == 1 and i == 0) or (paso == 3 and i == 1) else 0
            caja(x, 25, x + 2, 28 - sube, pantalon)
            caja(x, 28 - sube, x + 2, 29 - sube, zapato)
        caja(7, 17 + b, 16, 25 + b, ropa)
        caja(7, 24 + b, 16, 25 + b, ropa2)
        balanceo = {1: 1, 3: -1}.get(paso, 0)
        caja(5, 18 + b, 6, 22 + b + balanceo, ropa2)
        caja(17, 18 + b, 18, 22 + b - balanceo, ropa2)
        caja(5, 23 + b + balanceo, 6, 23 + b + balanceo, piel)
        caja(17, 23 + b - balanceo, 18, 23 + b - balanceo, piel)
        d.rounded_rectangle((6, 5 + b, 17, 16 + b), 3, fill=piel)
        if direccion == "abajo":
            if mochila:
                caja(8, 17 + b, 9, 23 + b, rgb(mochila))
                caja(14, 17 + b, 15, 23 + b, rgb(mochila))
            else:
                caja(11, 17 + b, 12, 23 + b, ropa2)
            d.rounded_rectangle((6, 3 + b, 17, 8 + b), 3, fill=pelo)
            caja(6, 7 + b, 6, 11 + b, pelo)
            caja(17, 7 + b, 17, 11 + b, pelo)
            caja(9, 11 + b, 9, 12 + b, TINTA)
            caja(14, 11 + b, 14, 12 + b, TINTA)
            mejilla = tuple(int(a * 0.7 + c * 0.3) for a, c in zip(piel[:3], (232, 87, 74))) + (255,)
            caja(8, 14 + b, 8, 14 + b, mejilla)
            caja(15, 14 + b, 15, 14 + b, mejilla)
            caja(11, 14 + b, 12, 14 + b, rgb("#9a4a3f"))
            if p.get("melena"):
                caja(5, 7 + b, 6, 17 + b, pelo)
                caja(17, 7 + b, 18, 17 + b, pelo)
                caja(7, 5 + b, 16, 5 + b, rgb("#f4b942"))
        else:
            d.rounded_rectangle((6, 3 + b, 17, 14 + b), 3, fill=pelo)
            if p.get("melena"):
                caja(5, 7 + b, 18, 17 + b, pelo)
                caja(7, 5 + b, 16, 5 + b, rgb("#f4b942"))
            if mochila:
                d.rounded_rectangle((7, 17 + b, 16, 25 + b), 2, fill=rgb(mochila))
                caja(9, 21 + b, 14, 23 + b, rgb(mochila, 0.78))
                caja(6, 15 + b, 17, 17 + b, rgb("#8fb7d9"))  # esterilla enrollada
                caja(8, 15 + b, 8, 17 + b, rgb("#4f7ba3"))
                caja(15, 15 + b, 15, 17 + b, rgb("#4f7ba3"))
        if p.get("gorra"):
            d.rounded_rectangle((6, 2 + b, 17, 6 + b), 3, fill=rgb(p["gorra"]))
            caja(6, 6 + b, 17, 6 + b, rgb(p["gorra"], 0.78))
            if direccion == "abajo":
                caja(8, 7 + b, 15, 7 + b, rgb(p["gorra"], 0.65))
    else:  # perfil mirando a la izquierda
        abre = {0: 0, 1: 2, 2: 0, 3: -2}[paso]
        caja(12 + abre, 25, 14 + abre, 28, rgb(p["pantalon"], 0.8))
        caja(11 + abre, 28, 14 + abre, 29, zapato)
        caja(10 - abre, 25, 12 - abre, 28, pantalon)
        caja(9 - abre, 28, 12 - abre, 29, zapato)
        if mochila:
            d.rounded_rectangle((14, 17 + b, 19, 25 + b), 2, fill=rgb(mochila))
            caja(17, 20 + b, 19, 23 + b, rgb(mochila, 0.78))
            d.ellipse((15, 14 + b, 18, 17 + b), fill=rgb("#8fb7d9"))
        caja(8, 17 + b, 14, 25 + b, ropa)
        caja(8, 24 + b, 14, 25 + b, ropa2)
        caja(10 - abre // 2, 19 + b, 12 - abre // 2, 22 + b, ropa2)
        caja(10 - abre // 2, 23 + b, 11 - abre // 2, 23 + b, piel)
        d.rounded_rectangle((6, 5 + b, 16, 16 + b), 3, fill=piel)
        d.rounded_rectangle((7, 3 + b, 17, 8 + b), 3, fill=pelo)
        caja(12, 6 + b, 17, 12 + b, pelo)
        if p.get("melena"):
            caja(13, 8 + b, 18, 17 + b, pelo)
            caja(8, 5 + b, 17, 5 + b, rgb("#f4b942"))
        caja(8, 11 + b, 8, 12 + b, TINTA)
        if p.get("gorra"):
            d.rounded_rectangle((7, 2 + b, 17, 6 + b), 3, fill=rgb(p["gorra"]))
            caja(4, 6 + b, 12, 6 + b, rgb(p["gorra"], 0.7))
    return contorno(img)


def hoja_personaje(nombre, paleta):
    hoja = Image.new("RGBA", (ANCHO * 4, ALTO * 4), (0, 0, 0, 0))
    for fila, direccion in enumerate(("abajo", "izquierda", "derecha", "arriba")):
        for paso in range(4):
            cuadro = dibuja_personaje("izquierda" if direccion == "derecha" else direccion, paso, paleta)
            if direccion == "derecha":
                cuadro = cuadro.transpose(Image.FLIP_LEFT_RIGHT)
            hoja.paste(cuadro, (paso * ANCHO, fila * ALTO))
    hoja.save(SPRITES / f"{nombre}.png")


# --- Iconos de 16x16. El orden debe coincidir con ICONS en scripts/world/sprites.gd ---
def i_gofre(d):
    d.rounded_rectangle((2, 2, 13, 13), 2, fill=rgb("#d98d3a"))
    for k in (4, 8, 12):
        d.line((k, 3, k, 12), fill=rgb("#a8611f"))
        d.line((3, k, 12, k), fill=rgb("#a8611f"))
    d.rectangle((5, 5, 7, 7), fill=rgb("#fff6e0"))


def i_chocolate(d):
    d.rectangle((3, 2, 12, 13), fill=rgb("#5c3320"))
    d.rectangle((3, 8, 12, 13), fill=rgb("#e8574a"))
    for x in (4, 9):
        d.rectangle((x, 3, x + 2, 6), fill=rgb("#86502f"))


def i_gota(d):
    d.polygon([(8, 1), (12, 8), (8, 9), (4, 8)], fill=rgb("#4aa3df"))
    d.ellipse((3, 5, 12, 14), fill=rgb("#4aa3df"))
    d.rectangle((5, 8, 6, 10), fill=rgb("#d7f1ff"))


def i_camiseta(d):
    d.polygon([(1, 4), (5, 2), (10, 2), (14, 4), (13, 8), (2, 8)], fill=rgb("#1aa39a"))
    d.rectangle((4, 4, 11, 13), fill=rgb("#1aa39a"))
    d.rectangle((4, 8, 11, 9), fill=rgb("#fff6e0"))


def i_pasaporte(d):
    d.rounded_rectangle((3, 1, 12, 14), 1, fill=rgb("#8a2f3c"))
    d.ellipse((5, 4, 10, 9), fill=rgb("#f4b942"))
    d.rectangle((5, 11, 10, 11), fill=rgb("#f4b942"))


def i_piedra(d):
    d.polygon([(2, 12), (3, 6), (7, 3), (12, 5), (14, 12)], fill=rgb("#8b8799"))
    d.polygon([(4, 7), (7, 4), (9, 6), (6, 9)], fill=rgb("#b9b5c7"))


def i_nota(d):
    d.rectangle((6, 2, 7, 11), fill=rgb("#51408a"))
    d.rectangle((6, 2, 12, 4), fill=rgb("#51408a"))
    d.rectangle((11, 2, 12, 9), fill=rgb("#51408a"))
    d.ellipse((2, 9, 7, 13), fill=rgb("#6f5aa8"))
    d.ellipse((8, 7, 12, 11), fill=rgb("#6f5aa8"))


def i_trueno(d):
    d.polygon([(9, 1), (3, 8), (7, 8), (5, 14), (12, 6), (8, 6)], fill=rgb("#f4d23c"))


def i_lavanda(d):
    d.line((8, 8, 8, 14), fill=rgb("#4f8a4a"), width=2)
    for x, y in ((6, 1), (4, 4), (8, 4), (5, 7), (9, 7)):
        d.ellipse((x, y, x + 3, y + 3), fill=rgb("#9a72d8"))


def i_abeja(d):
    d.ellipse((3, 2, 7, 7), fill=rgb("#d7f1ff"))
    d.ellipse((8, 2, 12, 7), fill=rgb("#d7f1ff"))
    d.ellipse((2, 5, 13, 13), fill=rgb("#f4b942"))
    d.rectangle((5, 6, 6, 12), fill=TINTA)
    d.rectangle((9, 6, 10, 12), fill=TINTA)


def i_postal(d):
    d.rectangle((1, 3, 14, 12), fill=rgb("#fff6e0"))
    d.rectangle((2, 4, 7, 11), fill=rgb("#4aa3df"))
    d.polygon([(2, 11), (4, 7), (7, 11)], fill=rgb("#5b8f4e"))
    d.rectangle((11, 4, 13, 6), fill=rgb("#e8574a"))
    d.line((9, 8, 13, 8), fill=rgb("#a59f8c"))
    d.line((9, 10, 13, 10), fill=rgb("#a59f8c"))


def i_camara(d):
    d.rectangle((5, 2, 10, 5), fill=rgb("#51506b"))
    d.rounded_rectangle((1, 4, 14, 13), 1, fill=rgb("#6b6a88"))
    d.ellipse((4, 5, 11, 12), fill=rgb("#1f2a44"))
    d.ellipse((6, 7, 9, 10), fill=rgb("#8fd3ff"))


def i_estrella(d):
    d.polygon([(8, 1), (10, 6), (15, 6), (11, 9), (12, 14), (8, 11), (3, 14), (4, 9), (0, 6), (6, 6)],
              fill=rgb("#f4b942"))


def i_billete(d):
    d.rectangle((1, 4, 14, 11), fill=rgb("#f0863f"))
    d.rectangle((10, 5, 10, 10), fill=rgb("#fff6e0"))
    d.rectangle((3, 6, 8, 6), fill=rgb("#fff6e0"))
    d.rectangle((3, 8, 6, 8), fill=rgb("#fff6e0"))


def i_exclamacion(d):
    d.rectangle((6, 1, 9, 9), fill=rgb("#e8574a"))
    d.rectangle((6, 11, 9, 14), fill=rgb("#e8574a"))


def i_charla(d):
    d.rounded_rectangle((1, 2, 14, 10), 2, fill=rgb("#fff6e0"))
    d.polygon([(4, 10), (8, 10), (4, 14)], fill=rgb("#fff6e0"))
    for x in (4, 7, 10):
        d.rectangle((x, 6, x + 1, 7), fill=TINTA)


ICONOS = [i_gofre, i_chocolate, i_gota, i_camiseta, i_pasaporte, i_piedra, i_nota, i_trueno,
          i_lavanda, i_abeja, i_postal, i_camara, i_estrella, i_billete, i_exclamacion, i_charla]


def hoja_iconos():
    hoja = Image.new("RGBA", (18 * 8, 18 * 2), (0, 0, 0, 0))
    for n, dibuja in enumerate(ICONOS):
        icono = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
        dentro = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        dibuja(ImageDraw.Draw(dentro))
        icono.paste(dentro, (1, 1))
        hoja.paste(contorno(icono), ((n % 8) * 18, (n // 8) * 18))
    hoja.save(SPRITES / "iconos.png")


# --- Texturas de 32x32, claras y grises: el juego las tiñe con el color de cada ciudad ---
def textura(nombre, pinta, base=238):
    random.seed(nombre)
    img = Image.new("RGB", (32, 32), (base,) * 3)
    pinta(img, ImageDraw.Draw(img))
    img.save(TEXTURAS / f"{nombre}.png")


def g(v):
    return (v, v, v)


def t_cesped(img, d):
    for _ in range(70):
        img.putpixel((random.randrange(32), random.randrange(32)), g(random.choice((222, 228, 250))))
    for _ in range(9):
        x, y = random.randrange(1, 30), random.randrange(2, 31)
        for px, py in ((x, y), (x - 1, y - 1), (x + 1, y - 1)):
            img.putpixel((px % 32, py % 32), g(204))


def t_adoquin(img, d):
    d.rectangle((0, 0, 31, 31), fill=g(196))
    for fila in range(4):
        for col in range(-1, 4):
            x, y = col * 8 + (4 if fila % 2 else 0), fila * 8
            d.rectangle((x, y, x + 6, y + 6), fill=g(random.choice((226, 234, 242, 248))))
    for y in range(32):  # cierra la junta horizontal de la textura
        if img.getpixel((31, y)) != g(196) and (y // 8) % 2 == 0:
            img.putpixel((31, y), g(196))


def t_arena(img, d):
    for _ in range(90):
        img.putpixel((random.randrange(32), random.randrange(32)), g(random.choice((218, 226, 252))))


def t_tablas(img, d):
    for y in range(0, 32, 8):
        d.rectangle((0, y, 31, y + 6), fill=g(random.choice((222, 234, 244))))
        d.line((0, y + 7, 31, y + 7), fill=g(150))


def t_tejas(img, d):
    for fila in range(4):
        y = fila * 8
        d.rectangle((0, y, 31, y + 7), fill=g(240 - (fila % 2) * 10))
        d.line((0, y + 7, 31, y + 7), fill=g(176))
        for x in range(4 if fila % 2 else 0, 32, 8):
            d.line((x, y, x, y + 7), fill=g(200))


def t_piedra(img, d):
    d.rectangle((0, 0, 31, 31), fill=g(206))
    for fila in range(4):
        for col in range(-1, 3):
            x, y = col * 16 + (8 if fila % 2 else 0), fila * 8
            d.rectangle((x, y, x + 14, y + 6), fill=g(random.choice((230, 238, 246))))


def t_yeso(img, d):
    for _ in range(40):
        img.putpixel((random.randrange(32), random.randrange(32)), g(random.choice((230, 246))))


def t_rombos(img, d):
    """Tejas de colores en rombos (tejados de Zagreb y Basilea)."""
    colores = [rgb("#e8574a")[:3], rgb("#fff6e0")[:3], rgb("#3f6fb5")[:3], rgb("#fff6e0")[:3]]
    for y in range(32):
        for x in range(32):
            img.putpixel((x, y), colores[((x + y) // 8 + (x - y) // 8) % 4])


def main():
    SPRITES.mkdir(parents=True, exist_ok=True)
    TEXTURAS.mkdir(parents=True, exist_ok=True)
    for nombre, paleta in PERSONAJES.items():
        hoja_personaje(nombre, paleta)
    hoja_iconos()
    for nombre, pinta in (("cesped", t_cesped), ("adoquin", t_adoquin), ("arena", t_arena),
                          ("tablas", t_tablas), ("tejas", t_tejas), ("piedra", t_piedra),
                          ("yeso", t_yeso), ("rombos", t_rombos)):
        textura(nombre, pinta)
    print(f"Arte generado en {RAIZ}")


if __name__ == "__main__":
    main()
