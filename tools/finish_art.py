"""Key flat magenta grounds, pull silverpoint underdrawings, and build light normals."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

GAME = Path(__file__).resolve().parents[1]
SRC = Path(r"C:\Users\smyde\.cursor\projects\c-Users-smyde-mobile-game\assets")
PAINT = GAME / "assets" / "paintings"

KEYED = {
    "ivo": "characters/ivo.png",
    "maren": "characters/maren.png",
    "cinder": "characters/cinder.png",
    "wickling": "characters/wickling.png",
    "mantis": "characters/mantis.png",
    "pear": "characters/pear.png",
    "loom_moth": "characters/loom_moth.png",
    "lantern": "characters/lantern.png",
    "moth": "characters/moth.png",
    "bough": "backgrounds/bough.png",
    "grass_bank": "props/grass_bank.png",
    "stone_bank": "props/stone_bank.png",
    "cliff_bank": "props/cliff_bank.png",
    "ledge_root": "props/ledge_root.png",
    "ledge_stone": "props/ledge_stone.png",
    "arch": "props/arch.png",
    "span": "props/span.png",
    "fruit": "props/fruit.png",
    "fruit_dark": "props/fruit_dark.png",
    "vine": "props/vine.png",
    "mirror": "props/mirror.png",
    "pedestal": "props/pedestal.png",
    "mural": "props/mural.png",
    "flower": "props/flower.png",
    "shard": "props/shard.png",
    "coat": "props/coat.png",
    "letter": "props/letter.png",
    "gate": "props/gate.png",
    "root": "props/root.png",
    "beam": "props/beam.png",
    "rune_ring": "ui/rune_ring.png",
    "rune_jump": "ui/rune_jump.png",
    "rune_lantern": "ui/rune_lantern.png",
    "rune_burst": "ui/rune_burst.png",
    "rune_strike": "ui/rune_strike.png",
    "mask": "ui/mask.png",
    "cracks": "ui/cracks.png",
    "tree_orchard": "props/tree_orchard.png",
    "tree_orchard_b": "props/tree_orchard_b.png",
    "tree_orchard_c": "props/tree_orchard_c.png",
}

GROUND = {
    "ground_orchard": (False, 268),
    "ground_conservatory": (False, 196),
    "ground_cliff": (False, 262),
    "ground_orchard_edge": (True, 268),
    "ground_cliff_edge": (True, 262),
}

FEATHERED = ("conservatory", "descent", "glade", "tombs", "bridge", "pear_room")

PLAIN = {
    "sky_dusk": "backgrounds/sky_dusk.png",
    "conservatory": "backgrounds/conservatory.png",
    "descent": "backgrounds/descent.png",
    "glade": "backgrounds/glade.png",
    "tombs": "backgrounds/tombs.png",
    "bridge": "backgrounds/bridge.png",
    "pear_room": "backgrounds/pear_room.png",
    "fog": "backgrounds/fog.png",
    "paper": "ui/paper.png",
}


def find(stem: str) -> Path | None:
    for ext in (".jpg", ".jpeg", ".png", ".webp"):
        path = SRC / f"{stem}{ext}"
        if path.exists():
            return path
    return None


def key_magenta(im: Image.Image) -> Image.Image:
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    q = (rgb // 12.0).astype(np.int32)
    packed = q[:, :, 0] * 4096 + q[:, :, 1] * 64 + q[:, :, 2]
    vals, counts = np.unique(packed, return_counts=True)
    mode = int(vals[counts.argmax()])
    share = float(counts.max()) / float(packed.size)
    br = (mode // 4096) * 12 + 6
    bgc = ((mode // 64) % 64) * 12 + 6
    bb = (mode % 64) * 12 + 6
    pink = br > 150 and bgc < 90 and bb > 70
    if share < 0.12 or not pink:
        opaque = np.dstack([rgb, np.full(rgb.shape[:2], 255.0)])
        return Image.fromarray(opaque.astype(np.uint8), "RGBA")
    bg = np.array([br, bgc, bb], dtype=np.float32)
    dist = np.linalg.norm(rgb - bg, axis=2)
    alpha = np.clip((dist - 42.0) / 22.0, 0.0, 1.0)
    alpha_img = Image.fromarray((alpha * 255.0).astype(np.uint8), "L").filter(ImageFilter.MinFilter(3))
    alpha = np.asarray(alpha_img).astype(np.float32)
    rgb = defringe(rgb, alpha)
    out = np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def blur_f(arr: np.ndarray, radius: float) -> np.ndarray:
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "L")
    return np.asarray(im.filter(ImageFilter.GaussianBlur(radius))).astype(np.float32)


def defringe(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    """Paint the soft edge with the pigment beside it, so no key colour survives."""
    near_gap = blur_f((alpha < 128) * 255.0, 2.5) > 6.0
    pinkish = (np.minimum(rgb[:, :, 0], rgb[:, :, 2]) - rgb[:, :, 1]) > 34.0
    fringe = (alpha < 250) | (near_gap & pinkish)
    solid = (~fringe).astype(np.float32)
    weight = blur_f(solid * 255.0, 5.0) / 255.0
    out = rgb.copy()
    for c in range(3):
        avg = blur_f(rgb[:, :, c] * solid, 5.0) / np.maximum(weight, 1e-3)
        out[:, :, c] = np.where(fringe & (weight > 0.05), np.clip(avg, 0, 255), rgb[:, :, c])
    return out


def key_ground(im: Image.Image, edge: bool) -> Image.Image:
    """Terrain: only the key colour that touches the open air is removed."""
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    bg = np.median(rgb[:40].reshape(-1, 3), axis=0)
    dist = np.linalg.norm(rgb - bg, axis=2)
    cand = dist < 46.0
    lab, _n = ndimage.label(cand)
    seeds = set(np.unique(lab[0, :]).tolist())
    if edge:
        seeds |= set(np.unique(lab[:, -1]).tolist())
    seeds.discard(0)
    air = np.isin(lab, list(seeds))
    alpha = np.where(air, np.clip((dist - 30.0) / 22.0, 0.0, 1.0), 1.0) * 255.0
    alpha = np.asarray(Image.fromarray(alpha.astype(np.uint8), "L").filter(ImageFilter.MinFilter(3))).astype(np.float32)
    rgb = defringe(rgb, alpha)
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8), "RGBA")


def feather_left(im: Image.Image, frac: float) -> Image.Image:
    a = np.asarray(im).astype(np.float32)
    w = a.shape[1]
    ramp = np.clip(np.arange(w) / (w * frac), 0.0, 1.0)
    ramp = ramp * ramp * (3.0 - 2.0 * ramp)
    a[:, :, 3] *= ramp[None, :]
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def feather_top(im: Image.Image, frac: float) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    h = a.shape[0]
    ramp = np.clip((np.arange(h) - 6.0) / (h * frac), 0.0, 1.0)
    ramp = ramp * ramp * (3.0 - 2.0 * ramp)
    ramp = ramp * ramp
    a[:, :, 3] *= ramp[:, None]
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def tufts(tile: Image.Image, top: int, base: int) -> list[Image.Image]:
    a = np.asarray(tile).astype(np.float32)
    band = a[max(0, top - 8):base + 16]
    h = band.shape[0]
    out = []
    for i in range(6):
        x0 = 20 + i * 205
        piece = band[:, x0:x0 + 200].copy()
        w = piece.shape[1]
        side = np.clip(np.minimum(np.arange(w), w - 1 - np.arange(w)) / 34.0, 0.0, 1.0)
        foot = np.clip((h - 1 - np.arange(h)) / 18.0, 0.0, 1.0)
        piece[:, :, 3] *= side[None, :] * foot[:, None]
        out.append(Image.fromarray(piece.astype(np.uint8), "RGBA"))
    return out


def mist_from(fog: Image.Image) -> Image.Image:
    rgb = np.asarray(fog.convert("RGB")).astype(np.float32)
    lum = (rgb[:, :, 0] * 0.3 + rgb[:, :, 1] * 0.59 + rgb[:, :, 2] * 0.11) / 255.0
    lum = blur_f(lum * 255.0, 6.0) / 255.0
    h = rgb.shape[0]
    bell = np.sin(np.pi * (np.arange(h) + 0.5) / h) ** 1.6
    alpha = np.clip((lum - 0.16) / 0.42, 0.0, 1.0) ** 1.25 * bell[:, None]
    pale = rgb * 0.55 + np.array([196.0, 184.0, 224.0]) * 0.45
    return Image.fromarray(np.dstack([np.clip(pale, 0, 255), alpha * 255.0]).astype(np.uint8), "RGBA")


def mist_pool(fog: Image.Image) -> Image.Image:
    """The same fog, gathered into a pool that thins out on every side."""
    base = np.asarray(mist_from(fog)).astype(np.float32)
    h, w = base.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    rx = (x - (w - 1) * 0.5) / (w * 0.5)
    ry = (y - (h - 1) * 0.5) / (h * 0.5)
    r = np.sqrt(rx * rx + ry * ry)
    fall = np.clip(1.0 - r, 0.0, 1.0)
    fall = fall * fall * (3.0 - 2.0 * fall)
    lum = base[:, :, 3] / 255.0
    base[:, :, 3] = np.clip(fall * (0.55 + 0.75 * lum), 0.0, 1.0) * 255.0
    return Image.fromarray(base.astype(np.uint8), "RGBA")


def crop_soft(im: Image.Image, box: tuple[float, float, float, float], fade: tuple[bool, bool, bool, bool], blur: float) -> Image.Image:
    """box in fractions (l, t, r, b). fade = which sides (l, t, r, b) dissolve."""
    w, h = im.size
    piece = im.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))
    a = np.asarray(piece).astype(np.float32)
    ph, pw = a.shape[:2]
    xs = np.arange(pw)
    ys = np.arange(ph)
    fx = np.ones(pw)
    fy = np.ones(ph)
    if fade[0]:
        fx *= np.clip(xs / (pw * 0.12), 0, 1)
    if fade[2]:
        fx *= np.clip((pw - 1 - xs) / (pw * 0.12), 0, 1)
    if fade[1]:
        fy *= np.clip(ys / (ph * 0.12), 0, 1)
    if fade[3]:
        fy *= np.clip((ph - 1 - ys) / (ph * 0.12), 0, 1)
    a[:, :, 3] *= fx[None, :] * fy[:, None]
    out = Image.fromarray(a.astype(np.uint8), "RGBA")
    if blur > 0:
        pre = np.asarray(out).astype(np.float32)
        al = pre[:, :, 3:4] / 255.0
        prem = Image.fromarray(np.dstack([pre[:, :, :3] * al, pre[:, :, 3:4]]).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(blur))
        p = np.asarray(prem).astype(np.float32)
        al2 = np.maximum(p[:, :, 3:4] / 255.0, 1e-3)
        out = Image.fromarray(np.dstack([np.clip(p[:, :, :3] / al2, 0, 255), p[:, :, 3:4]]).astype(np.uint8), "RGBA")
    return out


def tight(im: Image.Image, height: int) -> Image.Image:
    box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    piece = im.crop(box)
    width = max(1, round(piece.width * height / piece.height))
    return piece.resize((width, height), Image.Resampling.LANCZOS)


def split_ivo(im: Image.Image) -> tuple[Image.Image, Image.Image, tuple[int, int, int, int]]:
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    rgb = a[:, :, :3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1.0)
    lum = rgb[:, :, 0] * 0.3 + rgb[:, :, 1] * 0.59 + rgb[:, :, 2] * 0.11
    rows = np.arange(h)[:, None]
    cols = np.arange(w)[None, :]
    zone = (rows > h * 0.83) & (cols > w * 0.395) & (cols < w * 0.61)
    mask = zone & (sat < 0.3) & (lum > 46) & (lum < 235) & (a[:, :, 3] > 128)
    mask = ndimage.binary_opening(mask, iterations=1)
    mask = ndimage.binary_closing(mask, iterations=5)
    mask = ndimage.binary_fill_holes(mask)
    lab, n = ndimage.label(mask)
    if n > 0:
        sizes = ndimage.sum(mask, lab, range(1, n + 1))
        mask = lab == (int(np.argmax(sizes)) + 1)
    mask = ndimage.binary_dilation(mask, iterations=2) & zone & (a[:, :, 3] > 20)
    ys, xs = np.where(mask)
    box = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))
    wide = ndimage.binary_dilation(mask, iterations=9) & zone & (rows > box[1] + 26)
    cloak = a.copy()
    cloak[:, :, 3] = np.where(mask | wide, 0.0, a[:, :, 3])
    boots = a.copy()
    boots[:, :, 3] = np.where(mask, a[:, :, 3], 0.0)
    boots_img = Image.fromarray(boots.astype(np.uint8), "RGBA").crop((box[0], box[1], box[2] + 1, box[3] + 1))
    return Image.fromarray(cloak.astype(np.uint8), "RGBA"), boots_img, box


def mote() -> Image.Image:
    y, x = np.mgrid[0:64, 0:64]
    r = np.sqrt((x - 31.5) ** 2 + (y - 31.5) ** 2) / 31.5
    fall = np.clip(1.0 - r, 0.0, 1.0) ** 2.4
    return Image.fromarray(np.dstack([np.full_like(fall, 255.0), np.full_like(fall, 255.0), np.full_like(fall, 255.0), fall * 255.0]).astype(np.uint8), "RGBA")


def silverpoint(im: Image.Image) -> Image.Image:
    rgba = np.asarray(im.convert("RGBA")).astype(np.float32)
    rgb = rgba[:, :, :3]
    alpha = rgba[:, :, 3:4]
    lum = rgb[:, :, 0] * 0.3 + rgb[:, :, 1] * 0.59 + rgb[:, :, 2] * 0.11
    blur = np.asarray(Image.fromarray(lum.astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2.2))).astype(np.float32)
    edges = np.abs(lum - blur) / 255.0
    ink = np.clip(edges * 3.2 + (1.0 - lum / 255.0) * 0.42, 0.0, 1.0)
    paper = np.array([217.0, 208.0, 196.0])
    pencil = np.array([46.0, 58.0, 92.0])
    drawn = paper * (1.0 - ink[..., None]) + pencil * ink[..., None]
    rng = np.random.default_rng(7)
    drawn += rng.normal(0, 3.0, drawn.shape)
    drawn = np.clip(drawn, 0, 255)
    out = np.dstack([drawn, alpha]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def normals(im: Image.Image) -> Image.Image:
    rgba = np.asarray(im.convert("RGBA")).astype(np.float32)
    lum = rgba[:, :, 0] * 0.3 + rgba[:, :, 1] * 0.59 + rgba[:, :, 2] * 0.11
    dx = np.zeros_like(lum)
    dy = np.zeros_like(lum)
    dx[:, 1:-1] = lum[:, 2:] - lum[:, :-2]
    dy[1:-1, :] = lum[2:, :] - lum[:-2, :]
    z = np.full_like(lum, 55.0)
    length = np.sqrt(dx * dx + dy * dy + z * z) + 1e-5
    nx, ny, nz = -dx / length, -dy / length, z / length
    rgb = np.dstack([(nx * 0.5 + 0.5) * 255, (ny * 0.5 + 0.5) * 255, (nz * 0.5 + 0.5) * 255])
    alpha = rgba[:, :, 3]
    flat = alpha < 8
    rgb[flat] = (128, 128, 255)
    out = np.dstack([rgb, alpha]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def cookie_from(im: Image.Image) -> Image.Image:
    src = np.asarray(im.convert("L").resize((512, 512), Image.Resampling.LANCZOS)).astype(np.float32) / 255.0
    y, x = np.mgrid[0:512, 0:512]
    radius = np.sqrt((x - 255.5) ** 2 + (y - 255.5) ** 2) / 248.0
    wobble = (src - float(src.mean())) * 0.12
    fall = np.clip(1.0 - radius + wobble, 0.0, 1.0) ** 1.65
    fall = np.where(radius > 1.0, 0.0, fall)
    warm = np.dstack([
        np.full_like(fall, 255.0),
        188.0 + fall * 48.0,
        140.0 + fall * 36.0,
        fall * 255.0,
    ])
    return Image.fromarray(warm.astype(np.uint8), "RGBA")


def save(im: Image.Image, rel: str) -> None:
    path = PAINT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, "PNG")
    print("wrote", rel)


def main() -> None:
    for stem, rel in PLAIN.items():
        src = find(stem)
        if src:
            plate = Image.open(src).convert("RGBA")
            if stem in FEATHERED:
                plate = feather_top(plate, 0.2)
            save(plate, rel)
    for stem, (edge, walk) in GROUND.items():
        src = find(stem)
        if not src:
            continue
        keyed = key_ground(Image.open(src), edge)
        alpha = np.asarray(keyed)[:, :, 3]
        if edge:
            solid = alpha > 128
            lip = int(np.where(solid[walk + 6])[0].max())
            reach = [int(np.where(solid[r])[0].max()) for r in range(walk + 6, alpha.shape[0]) if solid[r].any()]
            print(f"  {stem}: lip {lip / alpha.shape[1]:.4f} inmost {min(reach) / alpha.shape[1]:.4f} outmost {max(reach) / alpha.shape[1]:.4f}")
            keyed = feather_left(keyed, 0.2)
        save(keyed, f"props/{stem}.png")
        save(normals(keyed), f"props/{stem}_n.png")
        if stem == "ground_orchard":
            top = int(np.argmax((alpha > 128).mean(axis=1) > 0.02))
            for i, piece in enumerate(tufts(keyed, top, walk)):
                save(piece, f"props/tuft_{i}.png")
    fog = find("fog")
    if fog:
        save(mist_from(Image.open(fog)), "backgrounds/mist.png")
        save(mist_pool(Image.open(fog)), "backgrounds/mist_pool.png")
    save(mote(), "ui/mote.png")
    for stem, rel in KEYED.items():
        src = find(stem)
        if not src:
            continue
        keyed = key_magenta(Image.open(src))
        whole = keyed
        if stem != "ivo" and (rel.startswith("characters/") or rel.startswith("props/")):
            box = keyed.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
            if box:
                pad = 6
                keyed = keyed.crop((max(0, box[0] - pad), max(0, box[1] - pad), min(keyed.width, box[2] + pad), min(keyed.height, box[3] + pad)))
        save(keyed, rel)
        if stem in ("arch", "span", "fruit", "ledge_root", "ledge_stone", "ivo", "maren", "cinder", "pear", "mantis"):
            normal_rel = rel.replace(".png", "_n.png")
            save(normals(keyed), normal_rel)
        if stem == "arch":
            save(silverpoint(keyed), "props/arch_sketch.png")
        if stem == "span":
            save(silverpoint(keyed), "props/span_sketch.png")
        if stem == "ivo":
            cloak, boots, box = split_ivo(keyed)
            print(f"  ivo boots box {box} of {keyed.size}")
            save(cloak, "characters/ivo_cloak.png")
            save(boots, "characters/ivo_boots.png")
        if stem == "moth":
            save(tight(keyed, 96), "characters/moth_small.png")
        if stem == "shard":
            save(tight(keyed, 96), "props/glint.png")
        if stem == "bough":
            save(crop_soft(keyed, (0.0, 0.0, 0.5, 0.52), (False, False, True, True), 1.6), "backgrounds/fg_leaves_a.png")
            save(crop_soft(keyed, (0.5, 0.0, 1.0, 0.52), (True, False, False, True), 1.6), "backgrounds/fg_leaves_b.png")
            save(crop_soft(keyed, (0.0, 0.42, 0.48, 1.0), (False, True, True, False), 1.6), "backgrounds/fg_grass_a.png")
            save(crop_soft(keyed, (0.5, 0.44, 1.0, 1.0), (True, True, False, False), 1.6), "backgrounds/fg_grass_b.png")
    src = find("cookie")
    if src:
        save(cookie_from(Image.open(src)), "ui/cookie.png")
    else:
        # A painted falloff made from the lantern itself, so the light has brushwork.
        lantern = find("lantern")
        if lantern:
            save(cookie_from(Image.open(lantern)), "ui/cookie.png")


if __name__ == "__main__":
    main()
