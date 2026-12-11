"""Contact sheets of the tour captures, for review. Not part of the game."""
import sys
from pathlib import Path
from PIL import Image

SHOTS = Path(__file__).resolve().parent.parent / "tour_shots"


def sheet(prefix: str, out: str, cols: int = 2, cell_w: int = 760) -> None:
    files = sorted(p for p in SHOTS.glob(f"{prefix}*.png") if not p.name.startswith("_"))
    if not files:
        print("none for", prefix)
        return
    ims = [Image.open(p).convert("RGB") for p in files]
    cell_h = int(cell_w * ims[0].height / ims[0].width)
    rows = (len(ims) + cols - 1) // cols
    canvas = Image.new("RGB", (cols * cell_w, rows * cell_h), (0, 0, 0))
    for i, im in enumerate(ims):
        canvas.paste(im.resize((cell_w, cell_h), Image.LANCZOS), ((i % cols) * cell_w, (i // cols) * cell_h))
    canvas.save(SHOTS / out, quality=90)
    print(out, [p.name for p in files])


if __name__ == "__main__":
    tag = sys.argv[1] if len(sys.argv) > 1 else "r1"
    for name in ["title", "conservatory", "descent", "glade", "tombs", "bridge", "pear", "act", "phone"]:
        sheet(name + "_", f"_{tag}_{name}.jpg")
    sheet("title", f"_{tag}_title.jpg", 1, 1100)
