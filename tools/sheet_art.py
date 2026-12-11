"""Lay finished paintings on dusk, side by side, to check their edges. Not part of the game.

    python tools/sheet_art.py out_name 4 characters/mask_gull.png props/cage.png ...
"""
import sys
from pathlib import Path

from PIL import Image

GAME = Path(__file__).resolve().parents[1]
PAINT = GAME / "assets" / "paintings"
SHOTS = GAME / "tour_shots"


def main() -> None:
    out = sys.argv[1]
    cols = int(sys.argv[2])
    rels = sys.argv[3:]
    cell = 380
    rows = (len(rels) + cols - 1) // cols
    canvas = Image.new("RGB", (cols * cell, rows * cell), (16, 30, 40))
    for i, rel in enumerate(rels):
        im = Image.open(PAINT / rel).convert("RGBA")
        scale = min((cell - 16) / im.width, (cell - 16) / im.height)
        im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS)
        ground = (16, 30, 40) if (i + i // cols) % 2 == 0 else (58, 34, 66)
        tile = Image.new("RGB", (cell, cell), ground)
        tile.paste(im, ((cell - im.width) // 2, (cell - im.height) // 2), im)
        canvas.paste(tile, ((i % cols) * cell, (i // cols) * cell))
    SHOTS.mkdir(exist_ok=True)
    canvas.save(SHOTS / f"_{out}.jpg", quality=90)
    print("sheet", out, len(rels))


if __name__ == "__main__":
    main()
