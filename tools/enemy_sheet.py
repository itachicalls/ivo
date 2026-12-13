"""Inspect source plate silhouettes or captured poses without changing game assets."""
from pathlib import Path
import sys

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / "tour_shots"
SHOTS.mkdir(exist_ok=True)
NAMES = ("wickling ink_blot margin_hound snuff_beetle heron mantis "
         "husk_moth ink_moth mask_gull chorister bell_jelly pear "
         "borrower salt_mannequin auditor draft_daughter rehearsal registrar").split()

def review():
    """A compact excerpt of four consecutive cues, cropped around each actor."""
    rows = (0, 4, 5, 8, 9, 15)
    strip = Image.new("RGB", (4 * 280, len(rows) * 180), "#393342")
    for row, index in enumerate(rows):
        with Image.open(SHOTS / f"enemy_pose_{index // 6}.png") as frame:
            for col in range(4):
                x, y = col * 320 + 20, index % 6 * 180
                strip.paste(frame.crop((x, y, x + 280, y + 180)), (col * 280, row * 180))
    strip.save(SHOTS / "enemy_review.jpg", quality=95)


if __name__ == "__main__":
    if "--review" in sys.argv:
        review()
        sys.exit()
    files = [ROOT / "assets" / "paintings" / "characters" / f"{name}.png" for name in NAMES]
    cols, width, height = 4, 340, 268
    sheet = Image.new("RGB", (cols * width, ((len(files) + cols - 1) // cols) * height), "#393342")
    draw = ImageDraw.Draw(sheet)
    for i, path in enumerate(files):
        x, y = (i % cols) * width, (i // cols) * height
        with Image.open(path) as source:
            img = source.convert("RGBA")
            if "--bounds" in sys.argv:
                alpha = img.getchannel("A").point(lambda a: 255 if a > 75 else 0)
                bounds = alpha.getbbox()
                print(path.stem, tuple(round(n / source.size[j % 2], 2) for j, n in enumerate(bounds)))
                for y_frac in (0.72, 0.80, 0.86, 0.91):
                    row = alpha.crop((0, int(y_frac * alpha.height), alpha.width, int(y_frac * alpha.height) + 1))
                    edges = [round(i / row.width, 2) for i in range(1, row.width)
                             if row.getpixel((i - 1, 0)) != row.getpixel((i, 0))]
                    print(y_frac, edges)
            img.thumbnail((width, height - 20), Image.Resampling.LANCZOS)
            sheet.paste(img, (x + (width - img.width) // 2, y), img)
            draw.text((x + 8, y + height - 18), f"{path.stem} {source.size}", fill="white")
    sheet.save(SHOTS / "enemy_plates.jpg", quality=95)
