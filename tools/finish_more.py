"""The second book of paintings: the Drowned Aviary, new creatures, story panels, painted light.

Uses the same knives as finish_art.py. Run with stems to redo only those:
    python tools/finish_more.py mask_gull heron
"""
import sys

import numpy as np
from PIL import Image

from finish_art import (
    crop_soft,
    feather_left,
    feather_top,
    find,
    key_ground,
    key_magenta,
    normals,
    save,
)

KEYED = {
    "mask_gull": "characters/mask_gull.png",
    "heron": "characters/heron.png",
    "chorister": "characters/chorister.png",
    "verger": "characters/verger.png",
    "bell_jelly": "characters/bell_jelly.png",
    "snuff_beetle": "characters/snuff_beetle.png",
    "husk_moth": "characters/husk_moth.png",
    "cage": "props/cage.png",
    "perch_ring": "props/perch_ring.png",
    "pane_lamp": "props/pane_lamp.png",
    "pane_keeper": "props/pane_keeper.png",
    "pane_name": "props/pane_name.png",
    "ledge_aviary": "props/ledge_aviary.png",
    "pillar_aviary": "props/pillar_aviary.png",
    "weir_door": "props/weir_door.png",
    "weir_door_open": "props/weir_door_open.png",
    "footprints": "props/footprints.png",
    "aviary_bough": "backgrounds/aviary_bough.png",
}

# Wings the engine bends need empty air above and below them.
WINGED = ("mask_gull", "husk_moth")

# Things the lantern should rake across.
RAKED = ("ledge_aviary", "pillar_aviary", "verger", "cage", "weir_door", "weir_door_open", "chorister", "heron", "snuff_beetle", "pane_lamp", "pane_keeper", "pane_name")

# Light painted on black. The black becomes air.
LIGHTS = {
    "fx_burst": "fx/burst.png",
    "fx_ward": "fx/ward.png",
    "fx_ring": "fx/ring.png",
    "fx_slash": "fx/slash.png",
}

GROUND = {
    "ground_aviary": False,
    "ground_aviary_edge": True,
}

FEATHERED = ("aviary_stair", "aviary_loft", "aviary_choir", "aviary_nave")

PLAIN = {
    "sky_aviary": "backgrounds/sky_aviary.png",
    "aviary_stair": "backgrounds/aviary_stair.png",
    "aviary_loft": "backgrounds/aviary_loft.png",
    "aviary_choir": "backgrounds/aviary_choir.png",
    "aviary_nave": "backgrounds/aviary_nave.png",
    "water_aviary": "backgrounds/water_aviary.png",
    "panel_field": "panels/field.png",
    "panel_keepers": "panels/keepers.png",
    "panel_lantern": "panels/lantern.png",
    "panel_crack": "panels/crack.png",
}


def pad_wings(im: Image.Image, frac: float) -> Image.Image:
    extra = int(im.height * frac)
    out = Image.new("RGBA", (im.width, im.height + extra * 2), (0, 0, 0, 0))
    out.paste(im, (0, extra))
    return out


def light_from_black(im: Image.Image) -> Image.Image:
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    peak = rgb.max(axis=2)
    alpha = np.clip((peak - 10.0) / 150.0, 0.0, 1.0)
    alpha = alpha * alpha * (3.0 - 2.0 * alpha)
    hue = rgb / np.maximum(peak[..., None], 1.0) * 255.0
    lift = np.clip(peak / 255.0, 0.0, 1.0)[..., None]
    colour = hue * (0.4 + 0.6 * lift)
    h, w = alpha.shape
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / (0.06 * min(w, h))
    alpha *= np.clip(edge, 0.0, 1.0)
    return Image.fromarray(np.dstack([np.clip(colour, 0, 255), alpha * 255.0]).astype(np.uint8), "RGBA")


def soft_surface(im: Image.Image, rows: int) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    ramp = np.clip(np.arange(a.shape[0]) / float(rows), 0.0, 1.0)
    a[:, :, 3] *= (ramp * ramp * (3.0 - 2.0 * ramp))[:, None]
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def depink(im: Image.Image, clear: bool, rows: int = 0) -> Image.Image:
    """Paint that drank the key colour. Reeds go back to reed; a cage's hollow goes back to air."""
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    d = np.maximum(mx - mn, 1e-3)
    hue = np.where(mx == r, ((g - b) / d) % 6.0, np.where(mx == g, (b - r) / d + 2.0, (r - g) / d + 4.0)) * 60.0
    sat = (mx - mn) / np.maximum(mx, 1.0)
    # Rose, magenta and salmon: everything between violet-red and the first orange.
    top = 12.0 if clear else 26.0
    rosy = np.where(hue >= 300.0, np.clip((hue - 300.0) / 14.0, 0.0, 1.0), np.clip((top - hue) / 6.0, 0.0, 1.0))
    w = rosy * np.clip((sat - 0.16) / 0.14, 0.0, 1.0) * np.clip((mx - 40.0) / 30.0, 0.0, 1.0)
    if rows > 0:
        w[rows:, :] = 0.0
    lum = r * 0.3 + g * 0.59 + b * 0.11
    if clear:
        a[:, :, 3] *= 1.0 - w
        target = np.dstack([lum * 0.75, lum * 0.62, lum * 0.36])
    else:
        target = np.dstack([lum * 0.9, lum * 1.02, lum * 0.8])
    for c in range(3):
        a[:, :, c] = a[:, :, c] * (1.0 - w) + target[:, :, c] * w
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def ground_report(stem: str, keyed: Image.Image, edge: bool) -> None:
    """Where the paint says the floor is, so the engine can agree with it."""
    alpha = np.asarray(keyed)[:, :, 3]
    solid = alpha > 128
    width = solid.shape[1]
    span = solid[:, : int(width * 0.4)] if edge else solid
    fill = span.mean(axis=1)
    first = int(np.argmax(fill > 0.02))
    slab = int(np.argmax(fill > 0.9))
    print(f"  {stem}: first paint row {first}, solid slab row {slab}")
    if edge:
        for row in (slab + 6, slab + 40, slab + 120, 600):
            cols = np.where(solid[row])[0]
            if len(cols):
                print(f"    row {row}: reaches {cols.max() / width:.4f}")
        reach = [int(np.where(solid[r])[0].max()) for r in range(slab + 6, alpha.shape[0]) if solid[r].any()]
        print(f"    inmost {min(reach) / width:.4f} outmost {max(reach) / width:.4f}")


def main() -> None:
    only = set(sys.argv[1:])
    for stem, rel in PLAIN.items():
        if only and stem not in only:
            continue
        src = find(stem)
        if not src:
            print("MISSING", stem)
            continue
        plate = Image.open(src).convert("RGBA")
        if stem in FEATHERED:
            plate = feather_top(plate, 0.2)
        if stem == "water_aviary":
            plate = soft_surface(plate, 30)
        save(plate, rel)
    for stem, rel in LIGHTS.items():
        if only and stem not in only:
            continue
        src = find(stem)
        if not src:
            print("MISSING", stem)
            continue
        save(light_from_black(Image.open(src)), rel)
    for stem, edge in GROUND.items():
        if only and stem not in only:
            continue
        src = find(stem)
        if not src:
            print("MISSING", stem)
            continue
        keyed = depink(key_ground(Image.open(src), edge), False, 262)
        ground_report(stem, keyed, edge)
        if edge:
            cut = int(keyed.width * 0.43)
            keyed.paste(depink(keyed.crop((cut, 0, keyed.width, keyed.height)), True), (cut, 0))
            keyed = feather_left(keyed, 0.2)
        save(keyed, f"props/{stem}.png")
        save(normals(keyed), f"props/{stem}_n.png")
    for stem, rel in KEYED.items():
        if only and stem not in only:
            continue
        src = find(stem)
        if not src:
            print("MISSING", stem)
            continue
        whole = key_magenta(Image.open(src))
        keyed = whole
        if stem != "aviary_bough":
            box = keyed.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
            if box:
                pad = 6
                keyed = keyed.crop((max(0, box[0] - pad), max(0, box[1] - pad), min(keyed.width, box[2] + pad), min(keyed.height, box[3] + pad)))
        if stem == "cage":
            keyed = depink(keyed, True)
        if stem in WINGED:
            keyed = pad_wings(keyed, 0.4)
        save(keyed, rel)
        print(f"  {stem}: {keyed.size}")
        if stem in RAKED:
            save(normals(keyed), rel.replace(".png", "_n.png"))
        if stem == "perch_ring":
            # The hoop hangs by a chain. The engine swings them separately: links, then the ring.
            solid = np.asarray(keyed)[:, :, 3] > 60
            wide = solid.sum(axis=1)
            hoop = int(np.argmax(wide > 140))
            cols = np.where(solid[: hoop - 10].any(axis=0))[0]
            link = keyed.crop((int(cols.min()) - 4, 0, int(cols.max()) + 5, hoop - 10))
            save(link, "props/chain_link.png")
            save(keyed.crop((0, hoop - 26, keyed.width, keyed.height)), "props/ring_gold.png")
            print(f"  chain link {link.size}, hoop starts at row {hoop}")
        if stem == "aviary_bough":
            save(crop_soft(whole, (0.0, 0.0, 0.47, 0.5), (False, False, True, True), 1.6), "backgrounds/fg_chain_a.png")
            save(crop_soft(whole, (0.55, 0.0, 1.0, 0.5), (True, False, False, True), 1.6), "backgrounds/fg_chain_b.png")
            save(crop_soft(whole, (0.0, 0.42, 0.44, 1.0), (False, True, True, False), 1.6), "backgrounds/fg_reed_a.png")
            save(crop_soft(whole, (0.56, 0.44, 1.0, 1.0), (True, True, False, False), 1.6), "backgrounds/fg_reed_b.png")


if __name__ == "__main__":
    main()
