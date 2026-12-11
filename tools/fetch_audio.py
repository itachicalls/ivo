"""Download the free-licensed recordings the game's sound is cut from.

Every entry names its author, its licence and the page it came from. The raw
downloads are kept outside the project (they are large and are not shipped);
tools/cut_audio.py turns them into the files under assets/audio and writes
assets/audio/credits.json, which the game reads for its credits screen.

    python tools/fetch_audio.py            download whatever is missing
    python tools/fetch_audio.py --list     list the archive contents
"""
import io
import json
import sys
import zipfile
from pathlib import Path

import requests

CACHE = Path(r"C:\Users\smyde\.cursor\projects\c-Users-smyde-mobile-game\assets\audio_src")
HEAD = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) asset fetch for a personal game project"}

BUCKLEY = "https://www.scottbuckley.com.au/library"
OGA = "https://opengameart.org"

SOURCES = [
    # --- music: Scott Buckley, Creative Commons Attribution 4.0 -----------------------------
    {"id": "buckley_moment", "title": "In This Moment", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/in-this-moment/", "url": f"{BUCKLEY}/wp-content/uploads/2026/08/InThisMoment.mp3"},
    {"id": "buckley_penumbra", "title": "Penumbra", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/penumbra/", "url": f"{BUCKLEY}/wp-content/uploads/2025/07/Penumbra.mp3"},
    {"id": "buckley_unraveling", "title": "Unraveling", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/unraveling/", "url": f"{BUCKLEY}/wp-content/uploads/2026/05/Unraveling.mp3"},
    {"id": "buckley_rest", "title": "And Then We Rest", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/and-then-we-rest/", "url": f"{BUCKLEY}/wp-content/uploads/2026/11/AndThenWeRest.mp3"},
    {"id": "buckley_hands", "title": "With These Hands", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/with-these-hands/", "url": f"{BUCKLEY}/wp-content/uploads/2026/06/WithTheseHands.mp3"},
    {"id": "buckley_stone", "title": "Memories Of Stone", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/memories-of-stone/", "url": f"{BUCKLEY}/wp-content/uploads/2026/02/MemoriesOfStone.mp3"},
    {"id": "buckley_katabasis", "title": "The Weight of Air - Katabasis I", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/katabasis-i/", "url": f"{BUCKLEY}/wp-content/uploads/2026/09/Katabasis_I.mp3"},
    {"id": "buckley_anabasis", "title": "The Weight of Air - Anabasis I", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/anabasis-i/", "url": f"{BUCKLEY}/wp-content/uploads/2026/09/Anabasis_I.mp3"},
    {"id": "buckley_wildflowers", "title": "Wildflowers", "author": "Scott Buckley", "licence": "CC BY 4.0",
     "page": f"{BUCKLEY}/wildflowers/", "url": f"{BUCKLEY}/wp-content/uploads/2025/12/Wildflowers.mp3"},

    # --- effects and ambience: all CC0 (public domain dedication) ---------------------------
    {"id": "duck_break", "title": "75 CC0 breaking / falling / hit sfx", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/75-cc0-breaking-falling-hit-sfx", "url": f"{OGA}/sites/default/files/sfx_breaking_and_falling.zip"},
    {"id": "duck_creature", "title": "80 CC0 creature SFX", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/80-cc0-creature-sfx", "url": f"{OGA}/sites/default/files/80-CC0-creature-SFX_0.zip"},
    {"id": "duck_water", "title": "40 CC0 water / splash / slime SFX", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/40-cc0-water-splash-slime-sfx", "url": f"{OGA}/sites/default/files/water-splash-slime-sfx.zip"},
    {"id": "duck_rpg", "title": "80 CC0 RPG SFX", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/80-cc0-rpg-sfx", "url": f"{OGA}/sites/default/files/80-CC0-RPG-SFX_0.zip"},
    {"id": "duck_100", "title": "100 CC0 SFX", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/100-cc0-sfx", "url": f"{OGA}/sites/default/files/100-CC0-SFX_0.zip"},
    {"id": "duck_100b", "title": "100 CC0 SFX #2", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/100-cc0-sfx-2", "url": f"{OGA}/sites/default/files/sfx_100_v2.zip"},
    {"id": "duck_metal", "title": "100 CC0 metal and wood SFX", "author": "rubberduck", "licence": "CC0",
     "page": f"{OGA}/content/100-cc0-metal-and-wood-sfx", "url": f"{OGA}/sites/default/files/100-CC0-wood-metal-SFX.zip"},
    {"id": "dude_rpg", "title": "RPG Sound Pack", "author": "artisticdude", "licence": "CC0",
     "page": f"{OGA}/content/rpg-sound-pack", "url": f"{OGA}/sites/default/files/rpg_sound_pack.zip"},
    {"id": "dude_swish", "title": "Swishes Sound Pack", "author": "artisticdude", "licence": "CC0",
     "page": f"{OGA}/content/swishes-sound-pack", "url": f"{OGA}/sites/default/files/swishes.zip"},
    {"id": "kenney_rpg", "title": "50 RPG sound effects", "author": "Kenney", "licence": "CC0",
     "page": f"{OGA}/content/50-rpg-sound-effects", "url": f"{OGA}/sites/default/files/RPGsounds_Kenney.zip"},
    {"id": "hael_steps", "title": "Footsteps Leather, Cloth, Armor", "author": "HaelDB", "licence": "CC0",
     "page": f"{OGA}/content/footsteps-leather-cloth-armor", "url": f"{OGA}/sites/default/files/footsteps.zip"},
    {"id": "antum_wings", "title": "Large Wings Flap", "author": "AntumDeluge", "licence": "CC0",
     "page": f"{OGA}/content/large-wings-flap", "url": f"{OGA}/sites/default/files/wings_flap_large.zip"},
    {"id": "tiny_forest", "title": "Forest Ambience", "author": "TinyWorlds", "licence": "CC0",
     "page": f"{OGA}/content/forest-ambience", "url": f"{OGA}/sites/default/files/Forest_Ambience.mp3"},
    {"id": "wolf_crickets", "title": "Crickets Ambient Noise - loopable", "author": "Wolfgang_", "licence": "CC0",
     "page": f"{OGA}/content/crickets-ambient-noise-loopable", "url": f"{OGA}/sites/default/files/crickets_1.mp3"},
    {"id": "jagged_dungeon", "title": "Loopable Dungeon Ambience", "author": "JaggedStone", "licence": "CC0",
     "page": f"{OGA}/content/loopable-dungeon-ambience", "url": f"{OGA}/sites/default/files/dungeon_ambient_1_0.ogg"},
    {"id": "indep_drip", "title": "Dripping water loop", "author": "Independent.nu", "licence": "CC0",
     "page": f"{OGA}/content/dripping-water-loop", "url": f"{OGA}/sites/default/files/atmosbasement.mp3_.flac"},
    {"id": "sketch_wind", "title": "wind whoosh loop", "author": "SketchMan3", "licence": "CC0",
     "page": f"{OGA}/content/wind-whoosh-loop", "url": f"{OGA}/sites/default/files/wind%20woosh%20loop.ogg"},
    {"id": "bart_heart", "title": "Heartbeat sounds", "author": "bart", "licence": "CC0",
     "page": f"{OGA}/content/heartbeat-sounds", "url": f"{OGA}/sites/default/files/heartbeat_slow_0.wav"},
    {"id": "bmac_bubbles", "title": "Bubble Sound Effects", "author": "BMacZero", "licence": "CC0",
     "page": f"{OGA}/content/bubble-sound-effects", "url": f"{OGA}/sites/default/files/bubbles-loop1-amp.wav"},
    {"id": "jcp_water", "title": "Skippy Fish Water Sound Collection", "author": "jcpmcdonald", "licence": "CC0",
     "page": f"{OGA}/content/skippy-fish-water-sound-collection", "url": f"{OGA}/sites/default/files/water.wav"},
    {"id": "jcp_reentry", "title": "Skippy Fish Water Sound Collection", "author": "jcpmcdonald", "licence": "CC0",
     "page": f"{OGA}/content/skippy-fish-water-sound-collection", "url": f"{OGA}/sites/default/files/waterReentry.wav"},
]

for n in range(1, 5):
    SOURCES.append({"id": f"pwl_bell{n}", "title": "Bell dings/chimes", "author": "PWL", "licence": "CC0",
                    "page": f"{OGA}/content/bell-dingschimes", "url": f"{OGA}/sites/default/files/bell_ding{n}.wav"})

for stem in ("Seagull%20Ambient%201", "Seagull%20Ambient%203", "Seagull%20Ambient%205", "Seagull%20Big%20Ambient",
             "Seagull%20Hit%202", "Seagull%20Hit%203", "Seagull%20Death%201", "Seagull%20Death%203", "Seagull%20Big%20Hit"):
    SOURCES.append({"id": "gull_" + stem.replace("Seagull%20", "").replace("%20", "_").lower(),
                    "title": "Solo Seagull Sound Effects", "author": "Rango Mango", "licence": "CC0",
                    "page": f"{OGA}/content/solo-seagull-sound-effects", "url": f"{OGA}/sites/default/files/{stem}.wav"})


def target(src: dict) -> Path:
    ext = src["url"].rsplit(".", 1)[-1].lower()
    if ext == "zip":
        return CACHE / src["id"]
    return CACHE / f"{src['id']}.{ext}"


def fetch(src: dict) -> str:
    out = target(src)
    if out.exists():
        return "have"
    reply = requests.get(src["url"], headers=HEAD, timeout=300)
    if reply.status_code != 200:
        return f"HTTP {reply.status_code}"
    if src["url"].lower().endswith(".zip"):
        out.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(io.BytesIO(reply.content)) as pack:
            pack.extractall(out)
        return f"unpacked {len(reply.content) // 1024} KB"
    out.write_bytes(reply.content)
    return f"{len(reply.content) // 1024} KB"


def main() -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    if "--list" in sys.argv:
        for src in SOURCES:
            out = target(src)
            if out.is_dir():
                print(f"[{src['id']}]")
                for f in sorted(out.rglob("*")):
                    if f.is_file():
                        print("   ", f.relative_to(out).as_posix(), f.stat().st_size // 1024, "KB")
        return
    for src in SOURCES:
        try:
            print(f"{src['id']:22s} {fetch(src)}")
        except Exception as err:  # noqa: BLE001
            print(f"{src['id']:22s} FAILED {err}")
    (CACHE / "sources.json").write_text(json.dumps(SOURCES, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
