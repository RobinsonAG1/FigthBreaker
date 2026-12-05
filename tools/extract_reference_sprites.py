"""Extrae los sprites reales de las láminas de referencia del usuario.

Las láminas son imágenes de presentación (no hojas de sprites importables):
contienen texto, paneles y fondos con textura. Este script recorta cada celda,
elimina el fondo mediante flood-fill desde los bordes (el contorno oscuro de
cada sprite protege las zonas claras del personaje) y genera celdas RGBA
centras y escaladas, listas para montar el spritesheet del juego.

Uso:
    python tools/extract_reference_sprites.py
"""

from collections import deque
from pathlib import Path

from PIL import Image

# Las láminas del usuario se copian dentro del proyecto para que todo sea
# reproducible sin depender de rutas externas de OneDrive.
SOURCE_DIR = Path(__file__).resolve().parent.parent / "gfx" / "reference"
MAIN_SHEET = SOURCE_DIR / "Implementacion.png"
EXTRA_SHEET = SOURCE_DIR / "Ryuro y Kaze_ Hoja de Animaciones Pixel Art-1.png"
OUT_DIR = Path(__file__).resolve().parent.parent / "gfx" / "characters"

# Grupos de animación medidos sobre la lámina de 1536x1024.
# (nombre, x0, x1, y0, y1, n_frames)
KAIEN_GROUPS = [
    ("idle", 205, 450, 378, 468, 4),
    ("walk", 450, 875, 378, 468, 8),
    ("jump", 875, 1190, 378, 468, 4),
    ("punch", 205, 500, 497, 593, 4),
    ("kick", 500, 750, 497, 593, 4),
    ("hit", 750, 985, 497, 593, 3),
    ("block", 985, 1190, 497, 593, 3),
]
KUROGANE_GROUPS = [
    ("idle", 205, 448, 648, 738, 4),
    ("walk", 448, 870, 648, 738, 8),
    ("jump", 870, 1190, 648, 738, 4),
    ("punch", 205, 500, 773, 872, 4),
    ("kick", 500, 750, 773, 872, 4),
    ("hit", 750, 985, 773, 872, 3),
    ("block", 985, 1190, 773, 872, 3),
]

# Animaciones que solo aparecen en la tercera lámina (con efectos y KO).
EXTRA_GROUPS = {
    "ryu": [
        ("special", 180, 760, 766, 812, 7),
        ("ko", 180, 660, 816, 860, 7),
    ],
    "kaze": [
        ("special", 925, 1500, 766, 812, 7),
        ("ko", 925, 1500, 816, 860, 7),
    ],
}
BG_DARK = (18, 18, 34)

CELL = 160
SCALE = 2


def is_background(r: int, g: int, b: int) -> bool:
    """Fondo gris claro de los paneles (con textura suave)."""
    return min(r, g, b) > 105 and max(r, g, b) - min(r, g, b) < 58


def _flood_background(
    pixels, w: int, h: int, test
) -> list[list[bool]]:
    """Marca los píxeles conectados al borde que parecen fondo."""
    visited = [[False] * h for _ in range(w)]
    queue: deque[tuple[int, int]] = deque()
    seeds = [(x, y) for x in range(w) for y in (0, h - 1)]
    seeds += [(x, y) for y in range(h) for x in (0, w - 1)]
    for x, y in seeds:
        if not visited[x][y] and test(*pixels[x, y]):
            visited[x][y] = True
            queue.append((x, y))
    while queue:
        x, y = queue.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[nx][ny]:
                if test(*pixels[nx, ny]):
                    visited[nx][ny] = True
                    queue.append((nx, ny))
    return visited


def remove_background(crop: Image.Image) -> Image.Image:
    src = crop.convert("RGB")
    w, h = src.size
    pixels = src.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()

    # 1) Fondo gris claro. 2) Sombra/gris residual bajo los pies; el contorno
    #    oscuro del personaje impide que el flood-fill entre en el gi blanco.
    visited = _flood_background(pixels, w, h, is_background)
    visited2 = _flood_background(
        pixels, w, h, lambda r, g, b: min(r, g, b) > 88 and max(r, g, b) - min(r, g, b) < 82
    )

    for x in range(w):
        for y in range(h):
            if visited[x][y] or visited2[x][y]:
                continue
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                continue
            r, g, b = pixels[x, y]
            dst[x, y] = (r, g, b, 255)
    return keep_main_components(out)


def keep_main_components(img: Image.Image) -> Image.Image:
    """Descarta retazos de celdas vecinas: solo conserva componentes grandes."""
    w, h = img.size
    src = img.load()
    seen = [[False] * h for _ in range(w)]
    components: list[tuple[int, list[tuple[int, int]]]] = []
    for x in range(w):
        for y in range(h):
            if seen[x][y] or src[x, y][3] == 0:
                continue
            stack = [(x, y)]
            seen[x][y] = True
            pixels: list[tuple[int, int]] = []
            while stack:
                px, py = stack.pop()
                pixels.append((px, py))
                for nx, ny in (
                    (px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)
                ):
                    if 0 <= nx < w and 0 <= ny < h and not seen[nx][ny]:
                        if src[nx, ny][3] != 0:
                            seen[nx][ny] = True
                            stack.append((nx, ny))
            components.append((len(pixels), pixels))

    if not components:
        return img
    largest = max(size for size, _ in components)
    result = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = result.load()
    for size, pixels in components:
        if size < max(60, largest * 0.45):
            continue
        for px, py in pixels:
            dst[px, py] = src[px, py]
    return result


def remove_dark_background(crop: Image.Image) -> Image.Image:
    """Fondo azul oscuro de la lámina de animaciones (efectos y KO)."""
    src = crop.convert("RGB")
    w, h = src.size
    pixels = src.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()

    def is_dark_bg(r: int, g: int, b: int) -> bool:
        br, bg, bb = BG_DARK
        return abs(r - br) + abs(g - bg) + abs(b - bb) < 72

    visited = _flood_background(pixels, w, h, is_dark_bg)
    for x in range(w):
        for y in range(h):
            if visited[x][y] or x == 0 or y == 0 or x == w - 1 or y == h - 1:
                continue
            r, g, b = pixels[x, y]
            dst[x, y] = (r, g, b, 255)
    return keep_main_components(out)


def extract_group(
    sheet: Image.Image, group: tuple, dark: bool = False
) -> list[Image.Image]:
    name, x0, x1, y0, y1, count = group
    frames: list[Image.Image] = []
    for i in range(count):
        cx0 = x0 + (x1 - x0) * i // count
        cx1 = x0 + (x1 - x0) * (i + 1) // count
        # Un pequeño margen evita arrastrar retazos del fotograma vecino.
        raw = sheet.crop((cx0 + 3, y0, cx1 - 3, y1))
        sprite = remove_dark_background(raw) if dark else remove_background(raw)
        bbox = sprite.getbbox()
        if bbox is None:
            raise RuntimeError(f"celda vacía: {name} #{i}")
        sprite = sprite.crop(bbox)
        sprite = sprite.resize(
            (sprite.width * SCALE, sprite.height * SCALE), Image.Resampling.NEAREST
        )
        if sprite.width > CELL or sprite.height > CELL:
            sprite.thumbnail((CELL, CELL), Image.Resampling.NEAREST)
        cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        cell.alpha_composite(
            sprite, ((CELL - sprite.width) // 2, CELL - sprite.height - 4)
        )
        frames.append(cell)
    return frames


def main() -> None:
    sheet = Image.open(MAIN_SHEET).convert("RGB")
    for character, groups in (("ryu", KAIEN_GROUPS), ("kaze", KUROGANE_GROUPS)):
        target = OUT_DIR / character / "reference_frames"
        target.mkdir(parents=True, exist_ok=True)
        for group in groups:
            frames = extract_group(sheet, group)
            for i, frame in enumerate(frames):
                frame.save(target / f"{group[0]}_{i:02d}.png")
            print(f"{character}/{group[0]}: {len(frames)} frames")

    extra = Image.open(EXTRA_SHEET).convert("RGB")
    for character, groups in EXTRA_GROUPS.items():
        target = OUT_DIR / character / "reference_frames"
        for group in groups:
            frames = extract_group(extra, group, dark=True)
            for i, frame in enumerate(frames):
                frame.save(target / f"{group[0]}_{i:02d}.png")
            print(f"{character}/{group[0]}: {len(frames)} frames (extra sheet)")


if __name__ == "__main__":
    main()
