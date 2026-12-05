"""Imports Kaze's hand-made sprite sheet into the game.

Source: gfx/reference/kaze_sheet_source.png (transparent PNG, 8 rows of
irregular cells, figures not on an exact grid).

Pipeline:
  1. Clean alpha: the faint halo (< ALPHA_CUT) becomes fully transparent and
     the body becomes fully opaque, giving crisp pixel-art edges.
  2. Segment every cell: connected components are assigned to the cell that
     contains their centre. Cells 7.6+7.7 and 8.6+8.7 are one wide frame.
  3. Scale every frame by one factor so Kaze matches the cutout rig height,
     and anchor it by the feet (lowest row, centre of the feet).
  4. Pack the unique frames into gfx/characters/kaze/spritesheet.png and
     write visual_config.tres with a per-tick `frame_map` for every engine
     animation. Attack timelines follow the MoveData phases so the most
     extended pose is shown exactly on the active frames.

Usage:
  python tools/import_kaze_sheet.py [--preview out.png]
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "gfx" / "reference" / "kaze_sheet_source.png"
OUT_DIR = ROOT / "gfx" / "characters" / "kaze"

ALPHA_CUT = 128
MIN_PIECE = 150  # pixels; smaller specks and stray bits of other rows are dropped
MIN_PIECE_RATIO = 0.03  # ... as are pieces under 3 % of the cell's main piece
TARGET_IDLE_HEIGHT = 146  # px, matches the cutout rig silhouette
FEET_PAD = 6  # px between the feet and the bottom of a cell

# Source grid (row bands and the left edge of every cell per row).
ROW_EDGES = [0, 138, 260, 382, 500, 620, 745, 856, 1024]
COLS_7 = [0, 140, 280, 420, 563, 707, 850, 990]
COLS_11 = [0, 142, 283, 425, 566, 707, 850, 993, 1132, 1268, 1398, 1536]
# Cells whose figure spans the next cell too: (row, col) -> merged.
MERGED = {(7, 6): (7, 7), (8, 6): (8, 7)}
EMPTY = {(5, 7)}

# ---------------------------------------------------------------------------
# Engine animations. Phases are (startup, active, recovery) ticks.
# ---------------------------------------------------------------------------
PHASES = {
    "light_punch": (4, 2, 7),
    "medium_punch": (7, 3, 12),
    "heavy_punch": (10, 4, 18),
    "light_kick": (4, 2, 7),
    "medium_kick": (7, 3, 12),
    "heavy_kick": (10, 4, 18),
    "crouch_light_punch": (4, 2, 8),
    "crouch_medium_kick": (6, 3, 13),
    "crouch_heavy_kick": (9, 3, 22),
    "air_light_punch": (4, 3, 8),
    "air_medium_kick": (6, 3, 12),
    "air_heavy_kick": (9, 4, 16),
    "special_punch": (8, 4, 20),
}

# Attack source frames. "peak" is the pose shown on the active frames;
# None picks the most extended frame automatically.
ATTACKS = {
    "light_punch": (["4.1", "4.2", "4.3", "4.4", "4.5", "4.6", "4.7"], None),
    "medium_punch": (["4.8", "4.9", "4.10", "4.11"], None),
    # Kaze's heavy standing attack is the high kick (fits its high hitbox).
    "heavy_punch": (["5.1", "5.2", "5.3", "5.4", "5.5", "5.6"], None),
    # The side kick has no chamber frame: start and end from the guard stance.
    "light_kick": (["1.1", "5.8", "5.9", "5.10", "5.11", "1.1"], "5.9"),
    "medium_kick": (["1.1", "5.8", "5.9", "5.10", "5.11", "1.1"], "5.9"),
    "heavy_kick": (["5.1", "5.2", "5.3", "5.4", "5.5", "5.6"], None),
    # Placeholders until crouching / air art exists.
    "crouch_light_punch": (["3.11", "4.7", "3.11"], "4.7"),
    "crouch_medium_kick": (["3.11", "4.7", "3.11"], "4.7"),
    "crouch_heavy_kick": (["3.1", "4.7", "3.1", "3.11"], "4.7"),
    "air_light_punch": (["3.4", "3.5", "3.6"], "3.5"),
    "air_medium_kick": (["3.4", "3.5", "3.6"], "3.5"),
    "air_heavy_kick": (["3.4", "3.5", "3.6"], "3.5"),
    "special_punch": (["7.1", "7.2", "7.3", "7.4", "7.5", "7.6", "7.8"], "7.6"),
}

def hold(*pairs: tuple[str, int]) -> list[str]:
    out: list[str] = []
    for frame_id, ticks in pairs:
        out += [frame_id] * ticks
    return out

IDLE = hold(*[(f"1.{i}", 6) for i in range(1, 8)])
WALK = hold(*[(f"2.{i}", 5) for i in range(1, 8)])

# Looping animations are indexed by an unbounded tick (posmod by length);
# the others are clamped and must have exactly the clip length.
LOOPS = {
    "idle": IDLE,
    "intro": IDLE,
    "walk_forward": WALK,
    "walk_back": list(reversed(WALK)),
    "crouch_loop": ["3.11"],
    "block_high": hold(*[(f"6.{i}", 6) for i in range(1, 7)]),
    "block_low": ["3.8"],
    "hitstun_high": hold(("8.1", 4), ("8.2", 36)),
    "hitstun_low": hold(("8.4", 4), ("8.5", 36)),
    "win_pose": ["8.8"],
    "lose_pose": ["8.6"],
}
FIXED = {
    "crouch": ["3.8", "3.11", "3.11"],
    "jump_up": hold(("3.1", 2), ("3.2", 3), ("3.3", 3), ("3.4", 8), ("3.5", 10), ("3.6", 10), ("3.7", 5)),
    "jump_land": ["3.1", "3.1", "3.7", "1.1"],
    "knockdown": hold(
        ("6.7", 6), ("6.8", 6), ("6.9", 6), ("6.10", 6), ("6.11", 6),
        ("8.10", 15), ("8.9", 6), ("3.8", 4),
    ),
}
FIXED["jump_forward"] = FIXED["jump_up"]
FIXED["jump_back"] = FIXED["jump_up"]


# ---------------------------------------------------------------------------
# Extraction
# ---------------------------------------------------------------------------
def cell_of(row: int, x: float) -> int:
    cols = COLS_7 if row <= 2 else COLS_11
    for col in range(len(cols) - 1):
        if cols[col] <= x < cols[col + 1]:
            return col + 1
    return len(cols) - 1


def extract(source: Path) -> dict[str, Image.Image]:
    rgba = np.asarray(Image.open(source).convert("RGBA")).copy()
    alpha = rgba[..., 3]
    solid = alpha >= ALPHA_CUT
    rgba[..., 3] = np.where(solid, 255, 0)
    rgba[~solid, :3] = 0

    # Label each row band on its own: high kicks touch the heads of the row
    # below, so a global labelling would merge figures of different rows.
    labels = np.zeros(solid.shape, dtype=np.int32)
    next_label = 0
    for r in range(len(ROW_EDGES) - 1):
        band = np.zeros_like(solid)
        band[ROW_EDGES[r]:ROW_EDGES[r + 1]] = solid[ROW_EDGES[r]:ROW_EDGES[r + 1]]
        band_labels, count = ndimage.label(band, structure=np.ones((3, 3)))
        labels[band_labels > 0] = band_labels[band_labels > 0] + next_label
        next_label += count

    groups: dict[str, list[int]] = {}
    for index, region in enumerate(ndimage.find_objects(labels), start=1):
        if region is None:
            continue
        mask = labels[region] == index
        if mask.sum() < MIN_PIECE:
            continue
        cy = (region[0].start + region[0].stop) / 2.0
        cx = (region[1].start + region[1].stop) / 2.0
        row = max(r for r in range(len(ROW_EDGES) - 1) if ROW_EDGES[r] <= cy) + 1
        col = cell_of(row, cx)
        for head, tail in MERGED.items():
            if (row, col) == tail:
                row, col = head
        if (row, col) in EMPTY:
            continue
        groups.setdefault(f"{row}.{col}", []).append(index)

    sizes = ndimage.sum_labels(np.ones_like(labels), labels, index=np.arange(1, next_label + 1))
    for frame_id, indices in groups.items():
        largest = max(sizes[i - 1] for i in indices)
        groups[frame_id] = [i for i in indices if sizes[i - 1] >= largest * MIN_PIECE_RATIO]

    frames: dict[str, Image.Image] = {}
    for frame_id, indices in groups.items():
        mask = np.isin(labels, indices)
        ys, xs = np.nonzero(mask)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        crop = rgba[y0:y1, x0:x1].copy()
        crop[~mask[y0:y1, x0:x1]] = 0
        frames[frame_id] = Image.fromarray(crop, "RGBA")
    return frames


def scale(image: Image.Image, factor: float) -> Image.Image:
    size = (max(1, round(image.width * factor)), max(1, round(image.height * factor)))
    premultiplied = image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
    data = np.asarray(premultiplied).copy()
    solid = data[..., 3] >= ALPHA_CUT
    data[..., 3] = np.where(solid, 255, 0)
    data[~solid, :3] = 0
    return Image.fromarray(data, "RGBA")


def feet_anchor(image: Image.Image) -> tuple[int, int]:
    """(x, y) of the feet: centre of the opaque pixels in the lowest rows."""
    alpha = np.asarray(image)[..., 3] > 0
    ys, xs = np.nonzero(alpha)
    bottom = ys.max()
    band = ys >= bottom - 6
    return int(np.median(xs[band])), int(bottom)


# ---------------------------------------------------------------------------
# Timelines
# ---------------------------------------------------------------------------
def spread(frame_ids: list[str], ticks: int) -> list[str]:
    if ticks <= 0:
        return []
    if not frame_ids:
        return ["1.1"] * ticks
    return [frame_ids[min(len(frame_ids) - 1, i * len(frame_ids) // ticks)] for i in range(ticks)]


def attack_timeline(name: str, reach: dict[str, int]) -> list[str]:
    startup, active, recovery = PHASES[name]
    sequence, peak = ATTACKS[name]
    if peak is None:
        peak = max(sequence, key=lambda f: reach[f])
    p = sequence.index(peak)
    before = sequence[:p]
    after = sequence[p + 1:] or ["1.1"]
    return spread(before or [peak], startup) + [peak] * active + spread(after, recovery)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=SOURCE)
    parser.add_argument("--preview", type=Path, default=None)
    args = parser.parse_args()

    frames = extract(args.source)
    factor = TARGET_IDLE_HEIGHT / frames["1.1"].height
    frames = {k: scale(v, factor) for k, v in frames.items()}
    anchors = {k: feet_anchor(v) for k, v in frames.items()}
    reach = {k: v.width - anchors[k][0] for k, v in frames.items()}

    timelines: dict[str, list[str]] = {}
    timelines.update(LOOPS)
    timelines.update(FIXED)
    for name in ATTACKS:
        timelines[name] = attack_timeline(name, reach)

    used = sorted({f for t in timelines.values() for f in t},
                  key=lambda f: tuple(int(p) for p in f.split(".")))
    missing = [f for f in used if f not in frames]
    if missing:
        raise SystemExit(f"missing source frames: {missing}")

    # Cell: symmetric around the feet so flip_h keeps the feet in place.
    half_w = max(max(anchors[f][0], frames[f].width - anchors[f][0]) for f in used) + 2
    above = max(anchors[f][1] for f in used) + 2
    cell_w = half_w * 2
    cell_h = above + FEET_PAD
    columns = 10
    rows = (len(used) + columns - 1) // columns
    sheet = Image.new("RGBA", (cell_w * columns, cell_h * rows), (0, 0, 0, 0))
    index_of: dict[str, int] = {}
    for i, frame_id in enumerate(used):
        index_of[frame_id] = i
        ax, ay = anchors[frame_id]
        ox = (i % columns) * cell_w + half_w - ax
        oy = (i // columns) * cell_h + above - ay
        sheet.alpha_composite(frames[frame_id], (ox, oy))
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT_DIR / "spritesheet.png")

    offset_y = -(cell_h / 2.0 - FEET_PAD)
    lines = [
        '[gd_resource type="Resource" script_class="FighterVisualConfig" load_steps=3 format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/fighter/visual/fighter_visual_config.gd" id="1_cfg"]',
        '[ext_resource type="Texture2D" path="res://gfx/characters/kaze/spritesheet.png" id="2_sheet"]',
        "",
        "[resource]",
        'script = ExtResource("1_cfg")',
        "mode = 1",
        'sprite_sheet = ExtResource("2_sheet")',
        f"hframes = {columns}",
        f"vframes = {rows}",
        "frame_map = {",
    ]
    entries = []
    for name in sorted(timelines):
        indices = ", ".join(str(index_of[f]) for f in timelines[name])
        entries.append(f'"{name}": PackedInt32Array({indices})')
    lines.append(",\n".join(entries))
    lines.append("}")
    lines.append(f"sheet_offset = Vector2(0, {offset_y:g})")
    (OUT_DIR / "visual_config.tres").write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(f"frames used: {len(used)}  cell: {cell_w}x{cell_h}  sheet: {sheet.size}  scale: {factor:.3f}")
    for name in ATTACKS:
        print(f"  {name}: {''.join('#' if f == timelines[name][PHASES[name][0]] else '.' for f in timelines[name])}  peak={timelines[name][PHASES[name][0]]}")

    if args.preview:
        thumbs = sorted(frames, key=lambda f: tuple(int(p) for p in f.split(".")))
        tile = 150
        cols = 11
        rows_p = (len(thumbs) + cols - 1) // cols
        preview = Image.new("RGBA", (cols * tile, rows_p * (tile + 16)), (52, 46, 70, 255))
        draw = ImageDraw.Draw(preview)
        for i, frame_id in enumerate(thumbs):
            img = frames[frame_id].copy()
            img.thumbnail((tile - 6, tile - 6))
            x = (i % cols) * tile
            y = (i // cols) * (tile + 16)
            preview.alpha_composite(img, (x + (tile - img.width) // 2, y + 16 + tile - 6 - img.height))
            draw.text((x + 4, y + 2), frame_id + (" *" if frame_id in used else ""), fill=(255, 230, 0))
        preview.save(args.preview)


if __name__ == "__main__":
    main()
