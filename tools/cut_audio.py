"""Cut the game's sound out of the free-licensed recordings fetched by tools/fetch_audio.py.

Nothing here is synthesised: every sound is a recording (or several, layered), trimmed,
tuned, placed in a room and levelled. The reverbs are ordinary processing of those recordings.

    python tools/cut_audio.py              everything
    python tools/cut_audio.py sfx          effects only   (assets/audio/sfx/<id>_<n>.wav)
    python tools/cut_audio.py air          loops only     (assets/audio/air/<id>.ogg)
    python tools/cut_audio.py music        music only     (assets/audio/music/<id>.ogg)

Also writes assets/audio/credits.json: every recording that ended up in the game, with its
author, licence and page, and which of the game's sounds it is in. The game reads that file
for its credits screen.
"""
import json
import subprocess
import sys
from fractions import Fraction
from pathlib import Path

import imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy import signal

sys.path.insert(0, str(Path(__file__).parent))
import fetch_audio  # noqa: E402

RATE = 44100
CACHE = fetch_audio.CACHE
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio"
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SOURCES = {s["id"]: s for s in fetch_audio.SOURCES}

USED: dict[str, set[str]] = {}
NOW = ""


# --- reading ---------------------------------------------------------------------------------

def _read(path: Path, mono: bool) -> np.ndarray:
    data, rate = sf.read(str(path), dtype="float32", always_2d=True)
    if mono:
        data = data.mean(axis=1)
    elif data.shape[1] == 1:
        data = np.repeat(data, 2, axis=1)
    if rate != RATE:
        frac = Fraction(RATE, rate).limit_denominator(1000)
        data = signal.resample_poly(data, frac.numerator, frac.denominator, axis=0).astype(np.float32)
    return data


def _find(source: str, name: str) -> Path:
    base = CACHE / source
    if base.is_dir():
        hits = [p for p in base.rglob(name) if "__MACOSX" not in p.parts]
        if not hits:
            raise FileNotFoundError(f"{source}/{name}")
        return hits[0]
    for ext in ("wav", "ogg", "flac", "mp3"):
        p = CACHE / f"{source}.{ext}"
        if p.exists():
            return p
    raise FileNotFoundError(source)


def S(source: str, name: str = "", mono: bool = True) -> np.ndarray:
    """A recording, by the id it has in fetch_audio.SOURCES (and the file inside, for packs)."""
    USED.setdefault(source, set()).add(NOW)
    return _read(_find(source, name), mono)


# --- shaping ---------------------------------------------------------------------------------

def db(v: float) -> float:
    return float(10.0 ** (v / 20.0))


def trim(x: np.ndarray, floor: float = -46.0, pad: float = 0.004) -> np.ndarray:
    level = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
    loud = np.where(level > level.max() * db(floor))[0]
    if loud.size == 0:
        return x
    a = max(0, loud[0] - int(pad * RATE))
    b = min(len(x), loud[-1] + int(0.03 * RATE))
    return x[a:b]


def fade(x: np.ndarray, a: float = 0.003, r: float = 0.03) -> np.ndarray:
    x = x.copy()
    na, nr = min(len(x), int(a * RATE)), min(len(x), int(r * RATE))
    ramp_in = np.linspace(0.0, 1.0, na, dtype=np.float32) if na else None
    ramp_out = (np.cos(np.linspace(0.0, np.pi / 2, nr)) ** 2).astype(np.float32) if nr else None
    if x.ndim == 2:
        ramp_in = ramp_in[:, None] if na else None
        ramp_out = ramp_out[:, None] if nr else None
    if na:
        x[:na] *= ramp_in
    if nr:
        x[-nr:] *= ramp_out
    return x


def pitch(x: np.ndarray, semis: float) -> np.ndarray:
    """Tune by playing faster or slower, as a tape would."""
    if abs(semis) < 0.01:
        return x
    frac = Fraction(2.0 ** (-semis / 12.0)).limit_denominator(64)
    return signal.resample_poly(x, frac.numerator, frac.denominator, axis=0).astype(np.float32)


def _filt(x: np.ndarray, hz: float, kind: str, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, min(hz, RATE * 0.45), kind, fs=RATE, output="sos")
    return signal.sosfiltfilt(sos, x, axis=0).astype(np.float32)


def lp(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    return _filt(x, hz, "low", order)


def hp(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    return _filt(x, hz, "high", order)


def gain(x: np.ndarray, v: float) -> np.ndarray:
    return (x * db(v)).astype(np.float32)


def rev(x: np.ndarray) -> np.ndarray:
    return x[::-1].copy()


def cut(x: np.ndarray, a: float, b: float) -> np.ndarray:
    return x[int(a * RATE): int(b * RATE)]


def norm(x: np.ndarray, peak: float = -3.0) -> np.ndarray:
    top = float(np.abs(x).max())
    return x if top < 1e-6 else (x * (db(peak) / top)).astype(np.float32)


def room(x: np.ndarray, seconds: float = 1.2, wet: float = 0.25, bright: float = 5500.0, seed: int = 7,
         dry: float = 1.0) -> np.ndarray:
    """Put a sound in a room: early wall slaps, then a tail that dies away."""
    rng = np.random.default_rng(seed)
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    tail = rng.standard_normal(n).astype(np.float32) * np.exp(-6.9 * t / seconds).astype(np.float32)
    tail = lp(tail, bright)
    pre = int(0.014 * RATE)
    tail = np.concatenate([np.zeros(pre, np.float32), tail])
    for at, level in ((0.019, 0.5), (0.031, 0.38), (0.047, 0.3)):
        tail[int(at * RATE)] += level
    tail /= float(np.sqrt((tail ** 2).sum()))
    wet_part = signal.fftconvolve(x, tail).astype(np.float32)
    out = wet_part * wet
    out[: len(x)] += x * dry
    return out


def mix(first: np.ndarray, *layers: tuple) -> np.ndarray:
    """Layer recordings: (sound, seconds in, gain in dB)."""
    parts = [(first, 0.0, 0.0)] + list(layers)
    length = max(int(at * RATE) + len(x) for x, at, _ in parts)
    out = np.zeros(length, np.float32)
    for x, at, g in parts:
        a = int(at * RATE)
        out[a: a + len(x)] += x * db(g)
    return out


def one(x: np.ndarray, peak: float = -3.0) -> np.ndarray:
    """A finished one-shot: silence trimmed, both ends eased, levelled."""
    return norm(fade(trim(x)), peak)


def loudest(x: np.ndarray, count: int, width: float) -> list[np.ndarray]:
    """The loudest separate moments of a recording (wing-beats out of a run of them)."""
    hop = int(0.01 * RATE)
    frames = x[: len(x) // hop * hop].reshape(-1, hop)
    level = np.sqrt((frames ** 2).mean(axis=1))
    level = np.convolve(level, np.ones(5) / 5, mode="same")
    out, taken = [], []
    for i in np.argsort(level)[::-1]:
        t = i * hop / RATE
        if all(abs(t - u) > width for u in taken):
            taken.append(t)
            a = max(0, int((t - width * 0.45) * RATE))
            out.append(fade(x[a: a + int(width * RATE)], 0.02, 0.08))
            if len(out) == count:
                break
    return out


def looped(x: np.ndarray, cross: float) -> np.ndarray:
    """Make a recording loop without a seam: its end dissolves into its own beginning."""
    n = int(cross * RATE)
    body = x[n:].copy()
    k = np.linspace(0.0, np.pi / 2, n, dtype=np.float32)
    fo, fi = np.cos(k), np.sin(k)
    if x.ndim == 2:
        fo, fi = fo[:, None], fi[:, None]
    body[-n:] = body[-n:] * fo + x[:n] * fi
    return body


def tiled(x: np.ndarray, samples: int, cross: float, start: float = 0.0) -> np.ndarray:
    loop = looped(x, min(cross, len(x) / RATE * 0.3))
    shift = int(start * len(loop))
    loop = np.roll(loop, -shift, axis=0)
    reps = samples // len(loop) + 2
    return np.concatenate([loop] * reps, axis=0)[:samples]


def held(x: np.ndarray, seconds: float, hall: float = 4.0, seed: int = 3) -> np.ndarray:
    """Hold a struck note open: its ring smeared through a long hall and kept level, so it can loop."""
    wet = room(x, hall, 1.0, 7000.0, seed, dry=0.0)
    a = int(0.5 * RATE)
    seg = wet[a: a + int((seconds + 0.8) * RATE)]
    power = lp(seg ** 2, 3.0)
    level = np.sqrt(np.maximum(power, 1e-10))
    flat = seg / np.maximum(level, level.max() * 0.02)
    return norm(looped(flat.astype(np.float32), 0.8), -8.0)


# --- writing ---------------------------------------------------------------------------------

def write_wav(path: Path, x: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    sf.write(str(path), np.clip(x, -1.0, 1.0), RATE, subtype="PCM_16")


def write_ogg(path: Path, x: np.ndarray, quality: int = 5) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(".tmp.wav")
    sf.write(str(temp), np.clip(x, -1.0, 1.0), RATE, subtype="PCM_16")
    subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-i", str(temp), "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)
    temp.unlink()


def measure(x: np.ndarray) -> str:
    mono = x if x.ndim == 1 else x.mean(axis=1)
    peak = 20 * np.log10(max(float(np.abs(mono).max()), 1e-9))
    rms = 20 * np.log10(max(float(np.sqrt((mono ** 2).mean())), 1e-9))
    take = mono[: RATE * 20]
    spec = np.abs(np.fft.rfft(take * np.hanning(len(take))))
    freq = np.fft.rfftfreq(len(take), 1.0 / RATE)
    bright = float((spec * freq).sum() / max(spec.sum(), 1e-9))
    return f"{len(mono) / RATE:6.2f}s  peak {peak:6.1f}  rms {rms:6.1f}  bright {bright:5.0f} Hz"


# --- the effects -----------------------------------------------------------------------------

RECIPES: dict = {}


def sound(name: str):
    def wrap(fn):
        RECIPES[name] = fn
        return fn
    return wrap


def bell(n: int) -> np.ndarray:
    return trim(S(f"pwl_bell{n}"))


def wingbeats(count: int = 3) -> list[np.ndarray]:
    return loudest(S("antum_wings", "wings_flap_large.flac"), count, 0.42)


# ---- Ivo

@sound("step_soil")
def _():
    return [one(lp(S("kenney_rpg", f"footstep0{n}.ogg"), 3000), -6) for n in (4, 9, 2, 6)]


@sound("step_stone")
def _():
    a = [one(hp(S("kenney_rpg", f"footstep0{n}.ogg"), 160), -6) for n in (0, 7)]
    b = [one(hp(S("duck_100b", f"sfx100v2_footstep_0{n}.ogg"), 160), -6) for n in (1, 2)]
    return a + b


@sound("step_wet")
def _():
    out = [one(S("duck_100b", f"sfx100v2_footstep_wet_0{n}.ogg"), -6) for n in (1, 2, 3)]
    out.append(one(pitch(S("duck_100b", "sfx100v2_footstep_wet_02.ogg"), -2), -6))
    return out


@sound("step_wood")
def _():
    return [one(S("duck_100b", f"sfx100v2_footstep_wood_0{n}.ogg"), -6) for n in (1, 2, 3, 4)]


@sound("jump")
def _():
    a = mix(trim(S("kenney_rpg", "cloth2.ogg")), (pitch(S("dude_swish", "swish-8.wav"), -5), 0.0, -8))
    b = mix(trim(S("kenney_rpg", "cloth3.ogg")), (pitch(S("dude_swish", "swish-2.wav"), -5), 0.0, -8))
    return [one(a), one(b)]


@sound("land")
def _():
    a = mix(trim(S("kenney_rpg", "dropLeather.ogg")), (lp(trim(S("duck_break", "bfh1_wood_hit_02.ogg")), 900), 0.0, -3))
    b = mix(pitch(lp(trim(S("kenney_rpg", "footstep04.ogg")), 1500), -4), (lp(trim(S("duck_break", "bfh1_wood_hit_01.ogg")), 1200), 0.0, -4))
    return [one(a), one(b)]


@sound("strike_1")
def _():
    return [one(mix(S("dude_swish", "swish-7.wav"), (hp(pitch(trim(S("duck_rpg", "item_gem_02.ogg")), 5), 2000), 0.03, -14)))]


@sound("strike_2")
def _():
    return [one(mix(pitch(S("dude_swish", "swish-9.wav"), 1), (hp(pitch(trim(S("duck_rpg", "item_gem_02.ogg")), 8), 2000), 0.03, -14)))]


@sound("strike_3")
def _():
    heavy = mix(pitch(S("dude_swish", "swish-3.wav"), -3), (S("dude_rpg", "swing.wav"), 0.02, -3),
                (lp(trim(S("dude_rpg", "magic1.wav")), 6000), 0.04, -15))
    return [one(heavy)]


@sound("hit")
def _():
    pairs = (("duck_break", "bfh1_glass_hit_01.ogg", "bfh1_hit_10.ogg"), ("duck_break", "bfh1_glass_hit_02.ogg", "bfh1_hit_08.ogg"))
    out = [one(mix(trim(S(p, g)), (lp(trim(S("duck_break", h)), 2500), 0.0, -3))) for p, g, h in pairs]
    out.append(one(mix(trim(S("duck_100b", "sfx100v2_glass_04.ogg")), (lp(trim(S("duck_break", "bfh1_hit_13.ogg")), 2500), 0.0, -3))))
    return out


@sound("shatter")
def _():
    sets = (("bfh1_glass_breaking_02.ogg", "bfh1_glass_falling_01.ogg", 0.12), ("bfh1_glass_breaking_05.ogg", "bfh1_glass_falling_03.ogg", 0.10),
            ("bfh1_glass_breaking_01.ogg", "bfh1_glass_falling_04.ogg", 0.20))
    return [one(room(mix(trim(S("duck_break", a)), (trim(S("duck_break", b)), at, -6)), 0.7, 0.12)) for a, b, at in sets]


@sound("clang")
def _():
    ring = trim(S("dude_rpg", "metal-ringing.wav"))
    a = mix(trim(S("duck_break", "bfh1_metal_hit_02.ogg")), (ring, 0.0, -8))
    b = mix(trim(S("duck_break", "bfh1_metal_hit_04.ogg")), (pitch(ring, -3), 0.0, -8))
    return [one(a), one(b)]


@sound("pogo")
def _():
    return [one(mix(pitch(trim(S("duck_rpg", "item_gem_01.ogg")), 7), (S("dude_swish", "swish-12.wav"), 0.0, -6),
                    (pitch(trim(S("duck_break", "bfh1_glass_hit_01.ogg")), 4), 0.0, -8)))]


@sound("hurt")
def _():
    low = lp(trim(S("duck_break", "bfh1_hit_02.ogg")), 1800)
    body = trim(S("duck_break", "bfh1_hit_07.ogg"))
    a = mix(low, (pitch(trim(S("duck_100", "glass_02.ogg")), -5), 0.0, -6), (body, 0.0, -4))
    b = mix(low, (pitch(trim(S("duck_100", "glass_01.ogg")), -7), 0.0, -6), (body, 0.0, -4))
    return [one(a), one(b)]


@sound("guard_up")
def _():
    return [one(mix(trim(S("dude_rpg", "cloth-heavy.wav")), (pitch(wingbeats(1)[0], 7), 0.0, -10)))]


@sound("guard_block")
def _():
    cloth = trim(S("dude_rpg", "cloth-heavy.wav"))
    a = mix(trim(S("duck_break", "bfh1_metal_hit_05.ogg")), (trim(S("duck_100b", "sfx100v2_glass_01.ogg")), 0.0, -9), (cloth, 0.02, -8))
    b = mix(trim(S("duck_break", "bfh1_metal_hit_06.ogg")), (trim(S("duck_100b", "sfx100v2_glass_06.ogg")), 0.0, -9), (cloth, 0.02, -8))
    return [one(a), one(b)]


@sound("throw")
def _():
    return [one(mix(S("dude_swish", "swish-12.wav"), (pitch(S("dude_swish", "swish-13.wav"), 4), 0.03, -3)))]


@sound("shard_hit")
def _():
    return [one(pitch(trim(S("duck_100b", "sfx100v2_glass_04.ogg")), 3)), one(pitch(trim(S("duck_break", "bfh1_glass_hit_02.ogg")), 5))]


@sound("shard_take")
def _():
    return [one(trim(S("duck_rpg", "item_gem_03.ogg")))]


@sound("beam_on")
def _():
    note = fade(cut(pitch(bell(1), 7), 0.0, 1.1), 0.06, 0.5)
    return [one(room(note, 1.6, 0.4), -6)]


@sound("burst")
def _():
    wings = pitch(trim(S("antum_wings", "wings_flap_large.flac")), 9)
    lift = mix(wings, (trim(S("dude_rpg", "magic1.wav")), 0.0, -4), (cut(pitch(bell(2), 12), 0.0, 0.9), 0.05, -10))
    return [one(room(lift, 1.1, 0.2))]


@sound("flutter")
def _():
    return [one(pitch(w, 12), -6) for w in wingbeats(3)]


@sound("vine_catch")
def _():
    return [one(mix(trim(S("kenney_rpg", "creak1.ogg")), (trim(S("kenney_rpg", "cloth1.ogg")), 0.0, -4),
                    (lp(trim(S("duck_break", "bfh1_wood_hit_03.ogg")), 2000), 0.0, -8)))]


@sound("vine_let")
def _():
    return [one(mix(pitch(S("dude_swish", "swish-4.wav"), -4), (trim(S("kenney_rpg", "cloth4.ogg")), 0.0, -3)))]


@sound("glint")
def _():
    return [one(room(mix(trim(S("duck_rpg", "item_gem_04.ogg")), (fade(cut(pitch(bell(2), 12), 0.0, 0.6), 0.002, 0.3), 0.03, -8)), 0.9, 0.2))]


@sound("bell")
def _():
    chord = mix(bell(3), (pitch(bell(2), 7), 0.16, -5), (pitch(bell(1), 12), 0.32, -8))
    return [one(room(chord, 2.2, 0.3))]


@sound("calm")
def _():
    return [one(room(mix(pitch(bell(1), 5), (pitch(bell(4), 12), 0.12, -4)), 1.7, 0.35))]


@sound("fruit")
def _():
    return [one(room(mix(pitch(bell(2), 12), (trim(S("duck_100", "glass_03.ogg")), 0.0, -8)), 1.3, 0.3))]


@sound("mirror")
def _():
    ring = mix(trim(S("duck_100", "bell_01.ogg")), (trim(S("duck_100", "glass_05.ogg")), 0.0, -6), (pitch(bell(3), 7), 0.05, -6))
    return [one(room(ring, 1.6, 0.3))]


@sound("revise")
def _():
    swell = rev(room(trim(S("duck_break", "bfh1_glass_breaking_04.ogg")), 1.3, 0.6))
    swell = fade(swell, 0.25, 0.01)
    whole = mix(swell, (pitch(bell(2), 5), len(swell) / RATE - 0.04, -5))
    return [one(room(whole, 1.2, 0.2))]


@sound("birth")
def _():
    heart = norm(lp(S("bart_heart"), 220), -4)
    swell = fade(rev(room(trim(S("duck_break", "bfh1_glass_breaking_06.ogg")), 2.0, 0.7)), 0.6, 0.01)
    crack_at = 3.0
    chord = mix(bell(3), (pitch(bell(2), 7), 0.1, -4), (pitch(bell(1), 12), 0.22, -6), (pitch(bell(4), 16), 0.36, -6))
    whole = mix(heart, (heart, 1.5, 1.5), (swell, crack_at - len(swell) / RATE, -4),
                (trim(S("duck_break", "bfh1_glass_breaking_02.ogg")), crack_at, -2), (room(chord, 3.2, 0.45), crack_at + 0.05, -3))
    return [one(whole)]


@sound("gate")
def _():
    grind = mix(pitch(trim(S("duck_rpg", "stones_03.ogg")), -7), (norm(lp(trim(S("duck_100", "door_01.ogg")), 3000), -6), 0.1, 0.0),
                (pitch(trim(S("duck_break", "bfh1_rock_falling_01.ogg")), -5), 0.6, -6))
    return [one(room(grind, 1.4, 0.2))]


@sound("door")
def _():
    swing = mix(norm(trim(S("duck_100", "door_02.ogg")), -4), (trim(S("duck_metal", "metal_open_01.ogg")), 0.0, -7),
                (trim(S("duck_rpg", "chain_03.ogg")), 0.35, -11))
    return [one(room(swing, 1.8, 0.25))]


@sound("seed")
def _():
    heart = norm(lp(S("bart_heart"), 220), -4)
    return [one(room(mix(heart, (trim(S("duck_rpg", "item_gem_01.ogg")), 0.3, -8), (pitch(bell(4), 7), 0.3, -5)), 1.6, 0.3))]


@sound("span")
def _():
    grow = fade(rev(room(trim(S("duck_break", "bfh1_glass_falling_04.ogg")), 0.9, 0.5)), 0.2, 0.01)
    return [one(room(mix(grow, (pitch(bell(2), 9), len(grow) / RATE - 0.03, -5)), 1.2, 0.25))]


@sound("page")
def _():
    return [one(trim(S("kenney_rpg", "bookFlip2.ogg")), -8), one(trim(S("kenney_rpg", "bookFlip3.ogg")), -8), one(trim(S("duck_100", "paper_01.ogg")), -8)]


@sound("ui_move")
def _():
    return [one(lp(trim(S("kenney_rpg", "metalClick.ogg")), 5000), -8)]


@sound("ui_ok")
def _():
    return [one(room(fade(cut(pitch(bell(2), 19), 0.0, 0.5), 0.002, 0.3), 0.8, 0.2), -6)]


@sound("ui_back")
def _():
    return [one(trim(S("kenney_rpg", "bookClose.ogg")), -8)]


@sound("whisper")
def _():
    breath = lp(trim(S("duck_100b", "sfx100v2_air_03.ogg")), 3500)
    return [one(mix(breath, (rev(fade(cut(pitch(bell(1), 12), 0.0, 0.5), 0.002, 0.3)), 0.0, -9)), -8)]


@sound("letter")
def _():
    return [one(mix(trim(S("duck_100", "paper_02.ogg")), (trim(S("duck_100", "paper_04.ogg")), 0.3, -2)), -8)]


@sound("coat")
def _():
    return [one(trim(S("dude_rpg", "cloth.wav")), -8)]


@sound("flower")
def _():
    note = bell(2)
    run = mix(note, (pitch(note, 4), 0.14, -1), (pitch(note, 7), 0.28, -2), (pitch(note, 12), 0.42, -3))
    return [one(room(run, 2.2, 0.35))]


# ---- water and the Aviary's workings

@sound("splash")
def _():
    a = mix(trim(S("duck_water", "splash_04.ogg")), (trim(S("jcp_reentry")), 0.02, -6))
    b = mix(trim(S("duck_water", "splash_08.ogg")), (trim(S("jcp_water")), 0.02, -6))
    return [one(a), one(b)]


@sound("freeze")
def _():
    draw = fade(rev(trim(S("duck_break", "bfh1_glass_falling_01.ogg"))), 0.1, 0.01)
    t = len(draw) / RATE - 0.02
    return [one(room(mix(draw, (trim(S("duck_100", "plop_01.ogg")), t, -4), (fade(cut(pitch(bell(2), 14), 0.0, 0.45), 0.002, 0.3), t, -7)), 0.9, 0.2))]


@sound("thaw")
def _():
    return [one(mix(trim(S("duck_water", "bubble_01.ogg")), (trim(S("duck_100", "plop_02.ogg")), 0.05, -4)), -6)]


@sound("ring_catch")
def _():
    return [one(mix(trim(S("duck_rpg", "chain_01.ogg")), (trim(S("dude_rpg", "metal-ringing.wav")), 0.02, -6),
                    (fade(cut(pitch(bell(2), 7), 0.0, 0.8), 0.002, 0.4), 0.02, -8)))]


@sound("ring_let")
def _():
    return [one(mix(trim(S("duck_rpg", "chain_02.ogg")), (S("dude_swish", "swish-4.wav"), 0.0, -6)), -6)]


@sound("pane_dark")
def _():
    toll = pitch(trim(S("duck_100", "gong_02.ogg")), -7)
    drawn = fade(rev(room(trim(S("duck_100", "glass_04.ogg")), 1.0, 0.5)), 0.2, 0.01)
    return [one(room(mix(drawn, (toll, len(drawn) / RATE - 0.05, 2.0)), 2.6, 0.4))]


@sound("pane_listen")
def _():
    return [one(room(pitch(bell(4), 5), 1.8, 0.4), -6)]


@sound("verger_bell")
def _():
    return [one(fade(cut(pitch(bell(2), 3), 0.0, 1.1), 0.002, 0.5), -6)]


# ---- creatures

@sound("wick_voice")
def _():
    return [one(pitch(trim(S("duck_creature", n)), s), -6) for n, s in (("cute_01.ogg", 5), ("cute_07.ogg", 5), ("cute_08.ogg", 4))]


@sound("wick_spit")
def _():
    return [one(trim(S("duck_creature", "spit_01.ogg"))), one(trim(S("duck_creature", "spit_03.ogg")))]


@sound("wick_pounce")
def _():
    return [one(pitch(trim(S("duck_creature", "cute_04.ogg")), -2)), one(pitch(trim(S("duck_creature", "grunt_05.ogg")), 6))]


@sound("wick_hurt")
def _():
    return [one(pitch(trim(S("duck_creature", "hurt_01.ogg")), 4)), one(pitch(trim(S("duck_rpg", "creature_hurt_02.ogg")), 5))]


@sound("mantis_voice")
def _():
    return [one(room(trim(S("duck_creature", n)), 1.0, 0.2)) for n in ("alien_02.ogg", "alien_03.ogg")]


@sound("mantis_swing")
def _():
    a = mix(trim(S("duck_rpg", "blade_01.ogg")), (S("dude_swish", "swish-5.wav"), 0.0, -3))
    b = mix(trim(S("duck_rpg", "blade_03.ogg")), (S("dude_swish", "swish-6.wav"), 0.0, -3))
    return [one(a), one(b)]


@sound("mantis_die")
def _():
    return [one(room(mix(pitch(trim(S("duck_creature", "scream_02.ogg")), -4), (trim(S("duck_break", "bfh1_glass_breaking_06.ogg")), 0.1, -3)), 1.5, 0.3))]


@sound("pear_groan")
def _():
    return [one(room(pitch(trim(S(p, n)), s), 2.0, 0.3, 2500)) for p, n, s in
            (("duck_creature", "monster_04.ogg", -3), ("duck_creature", "monster_07.ogg", -4), ("duck_rpg", "creature_die_01.ogg", -2))]


@sound("pear_root")
def _():
    thud = lp(trim(S("duck_break", "bfh1_wood_hit_02.ogg")), 600)
    a = mix(trim(S("duck_break", "bfh1_rock_falling_01.ogg")), (trim(S("duck_metal", "wood_cracking_01.ogg")), 0.0, -3), (thud, 0.2, 0.0))
    b = mix(trim(S("duck_break", "bfh1_rock_breaking_02.ogg")), (trim(S("duck_metal", "wood_cracking_03.ogg")), 0.0, -3), (thud, 0.25, 0.0))
    return [one(room(a, 1.0, 0.15)), one(room(b, 1.0, 0.15))]


@sound("pear_hit")
def _():
    return [one(room(mix(pitch(trim(S("duck_100", "gong_01.ogg")), -7), (pitch(trim(S("duck_creature", "scream_01.ogg")), -9), 0.05, -8)), 2.2, 0.35))]


@sound("glass_fall")
def _():
    return [one(trim(S("duck_break", "bfh1_glass_falling_02.ogg"))), one(trim(S("duck_break", "bfh1_glass_falling_04.ogg")))]


@sound("beetle_voice")
def _():
    return [one(pitch(trim(S("duck_creature", n)), -7)) for n in ("bug_01.ogg", "bug_02.ogg")]


@sound("beetle_charge")
def _():
    return [one(mix(trim(S("duck_creature", "grunt_02.ogg")), (pitch(trim(S("duck_creature", "bug_04.ogg")), -5), 0.0, -6)))]


@sound("beetle_flip")
def _():
    return [one(mix(trim(S("duck_break", "bfh1_wood_hit_02.ogg")), (trim(S("dude_rpg", "bite-small.wav")), 0.05, -6)))]


@sound("moth_voice")
def _():
    return [one(pitch(trim(S("duck_creature", n)), 10), -8) for n in ("cute_06.ogg", "cute_10.ogg")]


@sound("gull_cry")
def _():
    return [one(trim(S(n))) for n in ("gull_ambient_3", "gull_ambient_5", "gull_big_ambient")]


@sound("gull_dive")
def _():
    return [one(mix(trim(S("gull_hit_3")), (trim(S("duck_100b", "sfx100v2_air_02.ogg")), 0.0, -5)))]


@sound("gull_die")
def _():
    return [one(trim(S("gull_death_1"))), one(trim(S("gull_death_3")))]


@sound("gull_far")
def _():
    far = room(lp(trim(S("gull_ambient_1")), 2500), 2.6, 0.7, 3000)
    return [one(far, -8), one(pitch(far, -2), -8)]


@sound("wing")
def _():
    return [one(w, -6) for w in wingbeats(3)]


@sound("heron_voice")
def _():
    return [one(pitch(trim(S("duck_creature", "troll_01.ogg")), 4)), one(pitch(trim(S("duck_creature", "grunt_03.ogg")), 2))]


@sound("heron_thrust")
def _():
    return [one(mix(trim(S("duck_rpg", "blade_02.ogg")), (S("dude_swish", "swish-3.wav"), 0.0, -2),
                    (trim(S("dude_rpg", "sword-unsheathe2.wav")), 0.0, -10)))]


@sound("bell_ring")
def _():
    bubbles = trim(S("duck_water", "bubble_02.ogg"))
    a = mix(pitch(trim(S("duck_100", "bell_01.ogg")), -7), (bubbles, 0.05, -8))
    b = mix(pitch(bell(3), -5), (bubbles, 0.05, -8))
    c = mix(pitch(trim(S("duck_100", "bell_03.ogg")), -9), (bubbles, 0.05, -8))
    return [one(room(x, 2.2, 0.35)) for x in (a, b, c)]


@sound("chor_song")
def _():
    lines = (("shade8.wav", -5), ("shade9.wav", 0), ("shade12.wav", 3), ("shade13.wav", -2))
    return [one(room(pitch(trim(S("dude_rpg", n)), s), 3.2, 0.6, 4500, seed=11 + i)) for i, (n, s) in enumerate(lines)]


@sound("chor_cry")
def _():
    return [one(room(pitch(trim(S("duck_creature", "scream_01.ogg")), -8), 3.0, 0.5, 4000))]


@sound("chor_gust")
def _():
    wind = norm(S("sketch_wind"), -6)
    return [one(mix(trim(S("duck_100b", "sfx100v2_air_01.ogg")), (fade(cut(wind, 0.5, 2.6), 0.3, 0.8), 0.0, -2)))]


@sound("chor_shard")
def _():
    return [one(mix(trim(S("duck_rpg", "spell_01.ogg")), (trim(S("duck_100b", "sfx100v2_glass_05.ogg")), 0.05, -5)))]


def cut_sfx() -> None:
    global NOW
    folder = OUT / "sfx"
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.wav"):
        old.unlink()
    for name, fn in RECIPES.items():
        NOW = name
        for i, x in enumerate(fn(), 1):
            write_wav(folder / f"{name}_{i}.wav", x)
            print(f"sfx  {name + '_' + str(i):18s} {measure(x)}")


# --- the air of each place --------------------------------------------------------------------

def stereo_bed(seconds: float, layers: list) -> np.ndarray:
    """Layers of (recording, gain dB, low-pass Hz or 0). Left and right start at different places in each."""
    n = int((seconds + 3.0) * RATE)
    out = np.zeros((n, 2), np.float32)
    for i, (x, g, low) in enumerate(layers):
        if x.ndim == 2:
            x = x.mean(axis=1)
        if low:
            x = lp(x, low)
        for ch, start in ((0, 0.0), (1, 0.37 + 0.11 * i)):
            out[:, ch] += tiled(x, n, 1.5, start) * db(g)
    return looped(out, 3.0)


def level(x: np.ndarray, rms: float) -> np.ndarray:
    """Bring a recording's steady loudness to a given level."""
    now = float(np.sqrt((x ** 2).mean()))
    return x if now < 1e-9 else (x * (db(rms) / now)).astype(np.float32)


def cut_air() -> None:
    global NOW
    beds = {}

    NOW = "air_orchard"
    forest = level(trim(S("tiny_forest"), -60), -30)
    crickets = level(S("wolf_crickets"), -36)
    wind = level(S("sketch_wind"), -34)
    beds["air_orchard"] = stereo_bed(88.0, [(forest, 0.0, 0), (hp(crickets, 1500), 0.0, 0), (wind, 0.0, 900)])

    NOW = "air_hall"
    beds["air_hall"] = stereo_bed(64.0, [(level(S("sketch_wind"), -31), 0.0, 700), (level(S("wolf_crickets"), -44), 0.0, 3000),
                                         (level(trim(S("tiny_forest"), -60), -38), 0.0, 2500)])

    NOW = "air_tombs"
    cave = level(S("jagged_dungeon"), -30)
    drip = norm(S("indep_drip"), -10)
    beds["air_tombs"] = stereo_bed(92.0, [(cave, 0.0, 0), (drip, 0.0, 0)])

    NOW = "air_aviary"
    lap = level(S("duck_water", "loop_water_02.ogg"), -33)
    lap2 = level(S("duck_100b", "sfx100v2_loop_water_02.ogg"), -36)
    beds["air_aviary"] = stereo_bed(90.0, [(lap, 0.0, 0), (lap2, 0.0, 5000), (norm(S("indep_drip"), -12), 0.0, 0),
                                           (level(S("jagged_dungeon"), -36), 0.0, 1800), (level(S("sketch_wind"), -36), 0.0, 800)])

    for name, x in beds.items():
        write_ogg(OUT / "air" / f"{name}.ogg", x)
        print(f"air  {name:18s} {measure(x)}")

    NOW = "tension"
    heart = fade(norm(lp(S("bart_heart"), 240), -6), 0.01, 0.05)
    write_ogg(OUT / "air" / "tension.ogg", heart)
    print(f"air  {'tension':18s} {measure(heart)}")

    NOW = "beam_loop"
    hum = held(pitch(bell(3), 12), 3.2)
    write_ogg(OUT / "air" / "beam_loop.ogg", hum)
    print(f"air  {'beam_loop':18s} {measure(hum)}")

    NOW = "song_loop"
    voices = mix(pitch(trim(S("dude_rpg", "shade12.wav")), -5), (pitch(trim(S("dude_rpg", "shade8.wav")), 2), 0.4, -2),
                 (pitch(trim(S("dude_rpg", "shade13.wav")), -9), 0.9, -2))
    song = held(voices, 9.0, 6.0, seed=21)
    write_ogg(OUT / "air" / "song_loop.ogg", song)
    print(f"air  {'song_loop':18s} {measure(song)}")


# --- music ------------------------------------------------------------------------------------

MUSIC = {
    "moment": "buckley_moment",        # the conservatory, the title
    "penumbra": "buckley_penumbra",    # the orchard at night
    "stone": "buckley_stone",          # the fruit tombs
    "unraveling": "buckley_unraveling",  # the memory bridge
    "katabasis": "buckley_katabasis",  # the Mourning Pear
    "hands": "buckley_hands",          # the walk home
    "rest": "buckley_rest",            # the Drowned Aviary
    "anabasis": "buckley_anabasis",    # the Chorister
    "wildflowers": "buckley_wildflowers",  # credits
}
MUSIC_LOUDNESS = -19.0


def loudness(path: Path) -> tuple[float, float]:
    run = subprocess.run([FFMPEG, "-hide_banner", "-nostats", "-i", str(path), "-af", "loudnorm=print_format=json", "-f", "null", "-"],
                         capture_output=True, text=True, encoding="utf-8", errors="replace")
    text = run.stderr
    block = json.loads(text[text.rindex("{"): text.rindex("}") + 1])
    return float(block["input_i"]), float(block["input_tp"])


def cut_music() -> None:
    global NOW
    folder = OUT / "music"
    folder.mkdir(parents=True, exist_ok=True)
    for name, source in MUSIC.items():
        NOW = "music_" + name
        USED.setdefault(source, set()).add(NOW)
        path = _find(source, "")
        loud, peak = loudness(path)
        lift = min(MUSIC_LOUDNESS - loud, -1.0 - peak)
        out = folder / f"{name}.ogg"
        subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-i", str(path), "-vn", "-af", f"volume={lift:.2f}dB", "-ar", str(RATE),
                        "-c:a", "libvorbis", "-q:a", "4", str(out)], check=True)
        print(f"music {name:12s} was {loud:6.1f} LUFS, peak {peak:5.1f} dBTP; moved {lift:+5.1f} dB; {out.stat().st_size // 1024} KB")


# --- credits ----------------------------------------------------------------------------------

def write_credits() -> None:
    path = OUT / "credits.json"
    before = {}
    if path.exists():
        for entry in json.loads(path.read_text(encoding="utf-8")).get("recordings", []):
            before[entry["id"]] = entry
    for source, sounds in USED.items():
        info = SOURCES[source]
        old = set(before.get(source, {}).get("used_in", []))
        before[source] = {"id": source, "title": info["title"], "author": info["author"], "licence": info["licence"],
                          "page": info["page"], "file": info["url"], "used_in": sorted(old | sounds)}
    music = [e for e in before.values() if e["licence"].startswith("CC BY")]
    rest = [e for e in before.values() if not e["licence"].startswith("CC BY")]
    doc = {
        "note": "Every recording in the game. Music is Creative Commons Attribution 4.0 (credit required); effects and ambience are CC0.",
        "music_attribution": [f"'{e['title']}' by {e['author']} - released under CC-BY 4.0. www.scottbuckley.com.au" for e in sorted(music, key=lambda e: e["title"])],
        "recordings": sorted(music, key=lambda e: e["title"]) + sorted(rest, key=lambda e: (e["author"].lower(), e["title"])),
    }
    path.write_text(json.dumps(doc, indent=1), encoding="utf-8")
    print(f"credits: {len(doc['recordings'])} recordings")


def main() -> None:
    what = sys.argv[1:] or ["sfx", "air", "music"]
    if "sfx" in what:
        cut_sfx()
    if "air" in what:
        cut_air()
    if "music" in what:
        cut_music()
    write_credits()


if __name__ == "__main__":
    main()
