"""Contact sheets of the tour captures, for review. Not part of the game."""
import sys
from pathlib import Path
from PIL import Image

SHOTS = Path(__file__).resolve().parent.parent / "tour_shots"


def landscapes(prefix: str) -> None:
    """One row per room, in walking order. Keep the actual screen aspect."""
    rooms = ("conservatory descent glade tombs bridge pear weir nave loft "
             "choir ink ribs salt nursery canopy").split()
    rows = [sorted(SHOTS.glob(f"{prefix}{room}_*.png"),
                   key=lambda p: int(p.stem.rsplit("_", 1)[1])) for room in rooms]
    for room, files in zip(rooms, rows):
        if not files or any(p.stem != f"{prefix}{room}_{i}" for i, p in enumerate(files)):
            raise SystemExit(f"Incomplete {prefix}{room} captures")
    with Image.open(rows[0][0]) as first:
        size = first.size
    width, height = 320, round(320 * size[1] / size[0])
    board = Image.new("RGB", (max(map(len, rows)) * width, len(rows) * height))
    for y, row in enumerate(rows):
        for x, path in enumerate(row):
            with Image.open(path) as frame:
                if frame.size != size or frame.convert("RGB").getbbox() is None:
                    raise SystemExit(f"Unexpected frame: {path}")
                board.paste(frame.resize((width, height), Image.LANCZOS), (x * width, y * height))
    out = SHOTS / f"_{prefix}atlas.jpg"
    board.save(out, quality=93)
    print(out.name, len(rows), "rooms,", sum(map(len, rows)), "captures at", size)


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
    if tag == "--motion":
        sheet("motion_", "_motion.jpg", 4, 390)
        frames = []
        for i in range(164):
            with Image.open(SHOTS / f"reel_{i:03}.png") as image:
                frames.append(image.convert("RGB"))
        frames[0].save(SHOTS / "ivo_motion.webp", save_all=True, append_images=frames[1:],
                       duration=[33, 34, 33] * 54 + [33, 34], loop=0, quality=90, method=3)
        sys.exit()
    if tag == "--landscapes":
        landscapes("place_")
        landscapes("phone_place_")
        sys.exit()
    for name in ["title", "conservatory", "descent", "glade", "tombs", "bridge", "pear", "act", "phone"]:
        sheet(name + "_", f"_{tag}_{name}.jpg")
    sheet("title", f"_{tag}_title.jpg", 1, 1100)
