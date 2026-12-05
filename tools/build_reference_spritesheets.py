"""Monta los spritesheets del juego con los sprites extraídos de las láminas.

Usa `reference_frames/*.png` (generados por extract_reference_sprites.py) y
respeta el layout del manifest.json existente: una animación por fila, frame 0
a la izquierda,celda de 160x160. El frame N de la hoja sigue siendo el frame N
de la simulación; solo cambia el arte (ahora el del usuario).

Uso:
    python tools/build_reference_spritesheets.py
"""

import json
from pathlib import Path

from PIL import Image

OUT_DIR = Path(__file__).resolve().parent.parent / "gfx" / "characters"

# Animación del motor -> animación de la lámina de referencia.
ANIMATION_MAP = {
    "idle": "idle",
    "walk_forward": "walk",
    "walk_back": "walk",
    "crouch": "idle",
    "crouch_loop": "idle",
    "jump_up": "jump",
    "jump_forward": "jump",
    "jump_back": "jump",
    "jump_land": "jump",
    "block_high": "block",
    "block_low": "block",
    "hitstun_high": "hit",
    "hitstun_low": "hit",
    "knockdown": "ko",
    "win_pose": "idle",
    "lose_pose": "ko",
    "intro": "idle",
    "light_punch": "punch",
    "medium_punch": "punch",
    "heavy_punch": "punch",
    "light_kick": "kick",
    "medium_kick": "kick",
    "heavy_kick": "kick",
    "crouch_light_punch": "punch",
    "crouch_medium_kick": "kick",
    "crouch_heavy_kick": "kick",
    "air_light_punch": "punch",
    "air_medium_kick": "kick",
    "air_heavy_kick": "kick",
    "special_punch": "special",
}


def main() -> None:
    for character in ("ryu", "kaze"):
        folder = OUT_DIR / character
        manifest_path = folder / "manifest.json"
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        cell_w = int(manifest["cell_width"])
        cell_h = int(manifest["cell_height"])
        columns = int(manifest["columns"])

        sheet = Image.new(
            "RGBA", (cell_w * columns, cell_h * len(manifest["animations"])), (0, 0, 0, 0)
        )
        frames_dir = folder / "reference_frames"
        cache: dict[str, list[Image.Image]] = {}

        for row, entry in enumerate(manifest["animations"]):
            anim_id = entry["id"]
            source = ANIMATION_MAP.get(anim_id, "idle")
            if source not in cache:
                files = sorted(frames_dir.glob(f"{source}_*.png"))
                if not files:
                    raise RuntimeError(f"faltan frames de {character}/{source}")
                cache[source] = [Image.open(f).convert("RGBA") for f in files]
            variants = cache[source]
            for frame in range(int(entry["frame_count"])):
                sprite = variants[frame % len(variants)]
                sheet.alpha_composite(
                    sprite, ((frame % columns) * cell_w, row * cell_h)
                )

        sheet.save(folder / "spritesheet.png")

        portrait = cache["idle"][0].resize(
            (cell_w * 2, cell_h * 2), Image.Resampling.NEAREST
        )
        portrait.save(folder / "portrait.png")
        print(f"{character}: spritesheet {sheet.width}x{sheet.height} desde láminas")


if __name__ == "__main__":
    main()
