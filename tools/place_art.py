"""Cut a new painting from its key ground and put it where the game looks for it.

    python tools/place_art.py tile   <source stem> <props name>
    python tools/place_art.py edge   <source stem> <props name> <walk row of its tile>
    python tools/place_art.py cut    <source stem> <folder/name> [normal]
    python tools/place_art.py plate  <source stem> <folder/name>

"tile" and "edge" are terrain, 1280 by 720. Add "air" as a last word when the mass
has open gaps in it (hanging roots), so every bit of key colour goes, not only the sky.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from finish_art import PAINT, defringe, feather_left, find, key_ground, key_magenta, normals  # noqa: E402

W, H = 1280, 720


def open_src(stem: str) -> Image.Image:
    src = find(stem)
    if src is None:
        raise SystemExit(f"no source painting called {stem}")
    return Image.open(src)


def walk_row(alpha: np.ndarray) -> int:
    """The first row that is floor nearly all the way across the part that has floor."""
    solid = alpha > 128
    cols = solid.any(axis=0)
    span = np.where(cols)[0]
    x0, x1 = int(span.min()), int(span.max())
    inner = solid[:, x0 + (x1 - x0) // 10: x0 + (x1 - x0) * 6 // 10]
    share = inner.mean(axis=1)
    return int(np.argmax(share > 0.92))


def save(im: Image.Image, rel: str) -> None:
    path = PAINT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, "PNG")
    print("wrote", rel, im.size)


def key_outside(im: Image.Image, reach: float = 44.0) -> Image.Image:
    """Remove the key ground that touches the border, and any pocket that is plainly the same colour."""
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    h, w = rgb.shape[:2]
    rim = np.concatenate([rgb[:12].reshape(-1, 3), rgb[-12:].reshape(-1, 3), rgb[:, :12].reshape(-1, 3), rgb[:, -12:].reshape(-1, 3)])
    bg = np.median(rim, axis=0)
    dist = np.linalg.norm(rgb - bg, axis=2)
    cand = dist < reach
    lab, n = ndimage.label(cand)
    seeds = set(np.unique(lab[0, :]).tolist()) | set(np.unique(lab[-1, :]).tolist())
    seeds |= set(np.unique(lab[:, 0]).tolist()) | set(np.unique(lab[:, -1]).tolist())
    seeds.discard(0)
    air = np.isin(lab, list(seeds))
    if n > 0:
        means = ndimage.mean(dist, lab, range(1, n + 1))
        sizes = ndimage.sum(cand, lab, range(1, n + 1))
        for i in range(n):
            if means[i] < 20.0 and sizes[i] > 30:
                air |= lab == (i + 1)
    alpha = np.where(air, np.clip((dist - reach * 0.62) / (reach * 0.4), 0.0, 1.0), 1.0) * 255.0
    alpha = np.asarray(Image.fromarray(alpha.astype(np.uint8), "L").filter(ImageFilter.MinFilter(3))).astype(np.float32)
    rgb = defringe(rgb, alpha)
    if bg[1] > bg[0] + 30.0 and bg[1] > bg[2] + 30.0:
        # A green ground leaves green in the soft edge. The edge takes the paint's own hue back.
        gap = np.asarray(Image.fromarray(((alpha < 128) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(3.0))).astype(np.float32)
        band = (gap > 4.0) | (alpha < 250)
        cap = np.maximum(rgb[:, :, 0], rgb[:, :, 2])
        # Ground caught between bars and wires never touches the border. It is as green as the rest.
        chroma = rgb[:, :, 1] - cap
        alpha = alpha * (1.0 - np.clip((chroma - 40.0) / 60.0, 0.0, 1.0))
        band = band | (chroma > 40.0)
        rgb[:, :, 1] = np.where(band, np.minimum(rgb[:, :, 1], cap), rgb[:, :, 1])
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8), "RGBA")


def crop(im: Image.Image, pad: int = 4) -> Image.Image:
    box = im.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    if not box:
        return im
    return im.crop((max(0, box[0] - pad), max(0, box[1] - pad), min(im.width, box[2] + pad), min(im.height, box[3] + pad)))


def terrain(stem: str, edge: bool, air: bool) -> Image.Image:
    src = open_src(stem).convert("RGB").resize((W, H), Image.Resampling.LANCZOS)
    return key_magenta(src) if air else key_ground(src, edge)


def main() -> None:
    kind = sys.argv[1]
    stem = sys.argv[2]
    name = sys.argv[3]
    air = sys.argv[-1] == "air"
    if kind == "tile":
        keyed = terrain(stem, False, air)
        alpha = np.asarray(keyed)[:, :, 3]
        print(f"  {name}: walk {walk_row(alpha)}")
        save(keyed, f"props/{name}.png")
        save(normals(keyed), f"props/{name}_n.png")
    elif kind == "edge":
        want = int(sys.argv[4])
        keyed = terrain(stem, True, air)
        alpha = np.asarray(keyed)[:, :, 3]
        row = walk_row(alpha)
        shift = want - row
        moved = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        moved.paste(keyed, (0, shift))
        if shift < 0:
            # The foot of the cliff is carried down so the face has no hole under it.
            tail = keyed.crop((0, H + shift - 2, W, H + shift)).resize((W, -shift), Image.Resampling.BILINEAR)
            moved.paste(tail, (0, H + shift))
        alpha = np.asarray(moved)[:, :, 3]
        solid = alpha > 128
        lip = int(np.where(solid[want + 6])[0].max())
        print(f"  {name}: walk was {row}, moved {shift}, lip {lip / W:.4f}")
        moved = feather_left(moved, 0.13)
        save(moved, f"props/{name}.png")
        save(normals(moved), f"props/{name}_n.png")
    elif kind == "cut":
        keyed = crop(key_outside(open_src(stem)))
        alpha = np.asarray(keyed)[:, :, 3]
        print(f"  {name}: clear {(alpha < 8).mean():.3f}")
        save(keyed, f"{name}.png")
        if "normal" in sys.argv[4:]:
            save(normals(keyed), f"{name}_n.png")
    elif kind == "plate":
        plate = open_src(stem).convert("RGB")
        save(plate, f"{name}.png")
    else:
        raise SystemExit("tile, edge, cut or plate")


if __name__ == "__main__":
    main()
