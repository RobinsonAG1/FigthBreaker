"""Imports Dyon's hand-made sprite sheet (player 1) into the game.

Source: gfx/reference/dyon_sheet_source.png (transparent PNG, 8 rows, figures
not on a regular grid: some columns sit lower than their row).

Pipeline (same idea as tools/import_kaze_sheet.py):
  1. Clean alpha: the faint haze (< ALPHA_CUT) becomes transparent, the rest
     opaque, giving crisp pixel-art edges.
  2. Every figure is one connected piece. Pieces are assigned to a row by the
     bottom of their box (ROW_BOTTOMS) and numbered left to right, so frame
     "r.c" is row r, column c as seen on the sheet. Effects drawn touching a
     figure stay with it; loose effects (fireballs alone) get their own id.
  3. Every frame is scaled by one factor so Dyon matches the rig height and is
     anchored by the feet.
  4. Unique used frames are packed into gfx/characters/dyon/spritesheet.png and
     visual_config.tres gets a per-tick `frame_map`; portrait.png (menu) comes
     from the idle frame.

Usage:
  python tools/import_dyon_sheet.py [--preview out.png]
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from import_kaze_sheet import PHASES, feet_anchor, hold, scale, spread

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "gfx" / "reference" / "dyon_sheet_source.png"
OUT_DIR = ROOT / "gfx" / "characters" / "dyon"
RES_DIR = "res://gfx/characters/dyon"

ALPHA_CUT = 128
MIN_PIECE = 300
TARGET_IDLE_HEIGHT = 146
FEET_PAD = 6
# Upper limit (exclusive) of the box bottom for each row.
ROW_BOTTOMS = [135, 320, 420, 550, 690, 790, 920, 1024]
# Loose pieces that belong to the figure on their left: (row, col) merged.
MERGE_INTO_PREVIOUS = {(6, 6)}  # the crescent of the slash special

# ---------------------------------------------------------------------------
# Animations (frame ids "row.col")
# ---------------------------------------------------------------------------
ATTACKS = {
    "light_punch": (["3.1", "3.2", "3.3", "3.4", "3.1"], "3.4"),
    "medium_punch": (["4.1", "4.2", "4.3", "4.4", "4.5", "4.1"], "4.4"),
    "heavy_punch": (["5.6", "5.10", "5.11", "1.1"], "5.10"),
    "light_kick": (["4.9", "4.10", "4.11"], "4.10"),
    "medium_kick": (["4.9", "4.10", "4.11"], "4.10"),
    "heavy_kick": (["5.6", "5.10", "5.11", "1.1"], "5.10"),
    "crouch_light_punch": (["3.9", "3.11", "3.10"], "3.11"),
    "crouch_medium_kick": (["3.9", "4.10", "3.10"], "4.10"),
    "crouch_heavy_kick": (["3.9", "4.10", "3.10"], "4.10"),
    "air_light_punch": (["5.9", "5.8", "5.9"], "5.8"),
    "air_medium_kick": (["5.9", "5.10", "5.9"], "5.10"),
    "air_heavy_kick": (["5.9", "5.10", "5.9"], "5.10"),
    "special_punch": (["6.9", "6.10", "6.9", "1.1"], "6.10"),
}

IDLE = hold(*[(f"1.{i}", 6) for i in range(1, 8)])
WALK = hold(*[(f"2.{i}", 5) for i in range(1, 8)])
AURA = hold(*[(f"8.{i}", 5) for i in range(1, 7)])

LOOPS = {
    "idle": IDLE,
    "intro": AURA,
    "walk_forward": WALK,
    "walk_back": list(reversed(WALK)),
    "crouch_loop": ["3.10"],
    "block_high": ["4.8"],
    "block_low": ["3.9"],
    "hitstun_high": hold(("6.8", 40)),
    "hitstun_low": hold(("6.8", 40)),
    "win_pose": AURA,
    "lose_pose": ["8.8"],
}
FIXED = {
    "crouch": ["3.8", "3.9", "3.10"],
    "jump_up": hold(("3.8", 4), ("5.8", 6), ("5.9", 26), ("5.8", 5)),
    "jump_land": ["3.8", "3.8", "3.8", "1.1"],
    "knockdown": hold(("6.8", 8), ("8.8", 28), ("8.9", 8), ("8.10", 6), ("8.11", 5)),
}
FIXED["jump_forward"] = FIXED["jump_up"]
FIXED["jump_back"] = FIXED["jump_up"]


# ---------------------------------------------------------------------------
def extract(source: Path) -> dict[str, Image.Image]:
    rgba = np.asarray(Image.open(source).convert("RGBA")).copy()
    solid = rgba[..., 3] >= ALPHA_CUT
    rgba[..., 3] = np.where(solid, 255, 0)
    rgba[~solid, :3] = 0

    labels, count = ndimage.label(solid, structure=np.ones((3, 3)))
    sizes = ndimage.sum_labels(np.ones_like(labels), labels, index=np.arange(1, count + 1))
    rows: dict[int, list[tuple[int, int]]] = {}
    for index, region in enumerate(ndimage.find_objects(labels), start=1):
        if region is None or sizes[index - 1] < MIN_PIECE:
            continue
        bottom = region[0].stop
        row = next(r for r, limit in enumerate(ROW_BOTTOMS, start=1) if bottom < limit)
        rows.setdefault(row, []).append((region[1].start, index))

    groups: dict[str, list[int]] = {}
    for row, pieces in rows.items():
        col = 0
        for raw_col, (_x, index) in enumerate(sorted(pieces), start=1):
            if (row, raw_col) in MERGE_INTO_PREVIOUS:
                groups[f"{row}.{col}"].append(index)
                continue
            col += 1
            groups[f"{row}.{col}"] = [index]

    frames: dict[str, Image.Image] = {}
    for frame_id, indices in groups.items():
        mask = np.isin(labels, indices)
        ys, xs = np.nonzero(mask)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        crop = rgba[y0:y1, x0:x1].copy()
        crop[~mask[y0:y1, x0:x1]] = 0
        frames[frame_id] = Image.fromarray(crop, "RGBA")
    return frames


def attack_timeline(name: str) -> list[str]:
    startup, active, recovery = PHASES[name]
    sequence, peak = ATTACKS[name]
    p = sequence.index(peak)
    before = sequence[:p] or [peak]
    after = sequence[p + 1:] or ["1.1"]
    return spread(before, startup) + [peak] * active + spread(after, recovery)


def write_portrait(frame: Image.Image) -> None:
    """Menu portrait: idle frame on a transparent 320x320 canvas, feet at y=312."""
    factor = 288 / frame.height
    big = frame.resize((round(frame.width * factor), 288), Image.NEAREST)
    canvas = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
    canvas.alpha_composite(big, ((320 - big.width) // 2, 312 - big.height))
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    canvas.save(OUT_DIR / "portrait.png")


def frame_key(frame_id: str) -> tuple[int, ...]:
    return tuple(int(p) for p in frame_id.split("."))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=SOURCE)
    parser.add_argument("--preview", type=Path, default=None)
    args = parser.parse_args()

    frames = extract(args.source)
    write_portrait(frames["1.1"])
    factor = TARGET_IDLE_HEIGHT / frames["1.1"].height
    frames = {k: scale(v, factor) for k, v in frames.items()}
    anchors = {k: feet_anchor(v) for k, v in frames.items()}

    timelines: dict[str, list[str]] = {}
    timelines.update(LOOPS)
    timelines.update(FIXED)
    for name in ATTACKS:
        timelines[name] = attack_timeline(name)

    if args.preview:
        thumbs = sorted(frames, key=frame_key)
        used_preview = {f for t in timelines.values() for f in t}
        tile, cols = 150, 11
        rows_p = (len(thumbs) + cols - 1) // cols
        preview = Image.new("RGBA", (cols * tile, rows_p * (tile + 16)), (52, 46, 70, 255))
        draw = ImageDraw.Draw(preview)
        for i, frame_id in enumerate(thumbs):
            img = frames[frame_id].copy()
            img.thumbnail((tile - 6, tile - 6))
            x, y = (i % cols) * tile, (i // cols) * (tile + 16)
            preview.alpha_composite(img, (x + (tile - img.width) // 2, y + 16 + tile - 6 - img.height))
            draw.text((x + 4, y + 2), frame_id + (" *" if frame_id in used_preview else ""), fill=(255, 230, 0))
        preview.save(args.preview)

    used = sorted({f for t in timelines.values() for f in t}, key=frame_key)
    missing = [f for f in used if f not in frames]
    if missing:
        raise SystemExit(f"missing source frames: {missing}")

    half_w = max(max(anchors[f][0], frames[f].width - anchors[f][0]) for f in used) + 2
    above = max(anchors[f][1] for f in used) + 2
    cell_w, cell_h = half_w * 2, above + FEET_PAD
    columns = 10
    rows = (len(used) + columns - 1) // columns
    sheet = Image.new("RGBA", (cell_w * columns, cell_h * rows), (0, 0, 0, 0))
    index_of: dict[str, int] = {}
    for i, frame_id in enumerate(used):
        index_of[frame_id] = i
        ax, ay = anchors[frame_id]
        sheet.alpha_composite(frames[frame_id],
                              ((i % columns) * cell_w + half_w - ax, (i // columns) * cell_h + above - ay))
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT_DIR / "spritesheet.png")

    lines = [
        '[gd_resource type="Resource" script_class="FighterVisualConfig" load_steps=3 format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/fighter/visual/fighter_visual_config.gd" id="1_cfg"]',
        f'[ext_resource type="Texture2D" path="{RES_DIR}/spritesheet.png" id="2_sheet"]',
        "",
        "[resource]",
        'script = ExtResource("1_cfg")',
        "mode = 1",
        'sprite_sheet = ExtResource("2_sheet")',
        f"hframes = {columns}",
        f"vframes = {rows}",
        "frame_map = {",
        ",\n".join(
            f'"{name}": PackedInt32Array({", ".join(str(index_of[f]) for f in timelines[name])})'
            for name in sorted(timelines)
        ),
        "}",
        f"sheet_offset = Vector2(0, {-(cell_h / 2.0 - FEET_PAD):g})",
    ]
    (OUT_DIR / "visual_config.tres").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"frames: {len(frames)}  used: {len(used)}  cell: {cell_w}x{cell_h}  sheet: {sheet.size}  scale: {factor:.3f}")


if __name__ == "__main__":
    main()
