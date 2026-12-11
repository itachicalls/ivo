"""Measure recordings, because the one doing the choosing cannot listen to them.

    python tools/audio_look.py <file or folder> [...]         one line per file
    python tools/audio_look.py --env <file> [...]             loudness over time, 10 s per column

Per file: length, peak, loudness, where the brightness sits (spectral centroid), how fast it
speaks (time to the loudest 20 ms), and how long it rings (time for the level to fall 30 dB).
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

KINDS = {".wav", ".ogg", ".flac", ".mp3"}
BARS = " .:-=+*#%@"


def load(path: Path) -> tuple[np.ndarray, int]:
    data, rate = sf.read(str(path), dtype="float32", always_2d=True)
    return data.mean(axis=1), rate


def db(x: float) -> float:
    return 20.0 * np.log10(max(x, 1e-9))


def look(path: Path) -> str:
    try:
        mono, rate = load(path)
    except Exception as err:  # noqa: BLE001
        return f"{path.name:40s} unreadable: {err}"
    if mono.size == 0:
        return f"{path.name:40s} empty"
    length = mono.size / rate
    peak = float(np.abs(mono).max())
    rms = float(np.sqrt(np.mean(mono ** 2)))
    hop = max(1, int(rate * 0.02))
    frames = mono[: mono.size // hop * hop].reshape(-1, hop)
    level = np.sqrt((frames ** 2).mean(axis=1)) if frames.size else np.array([rms])
    top = int(level.argmax())
    after = np.where(level[top:] < level[top] * 0.0316)[0]
    ring = (after[0] * hop / rate) if after.size else (level.size - top) * hop / rate
    take = mono[: min(mono.size, rate * 30)]
    spec = np.abs(np.fft.rfft(take * np.hanning(take.size)))
    freq = np.fft.rfftfreq(take.size, 1.0 / rate)
    centroid = float((spec * freq).sum() / max(spec.sum(), 1e-9))
    return (f"{path.name:40s} {length:7.2f}s  peak {db(peak):6.1f}  rms {db(rms):6.1f}  "
            f"bright {centroid:6.0f} Hz  speaks {top * hop / rate:5.2f}s  rings {ring:5.2f}s")


def envelope(path: Path, step: float = 10.0) -> str:
    mono, rate = load(path)
    hop = int(rate * step)
    count = max(1, mono.size // hop)
    level = np.array([np.sqrt(np.mean(mono[i * hop:(i + 1) * hop] ** 2)) for i in range(count)])
    lv = np.array([db(v) for v in level])
    lo, hi = -50.0, max(-6.0, float(lv.max()))
    row = "".join(BARS[int(np.clip((v - lo) / (hi - lo), 0, 0.999) * len(BARS))] for v in lv)
    return f"{path.name:28s} {mono.size / rate / 60:5.2f} min  loudest {lv.max():6.1f} dB at {int(lv.argmax()) * step:5.0f}s\n   |{row}|"


def main() -> None:
    args = sys.argv[1:]
    env = "--env" in args
    args = [a for a in args if a != "--env"]
    for arg in args:
        p = Path(arg)
        files = sorted(f for f in p.rglob("*") if f.suffix.lower() in KINDS and not f.name.startswith("._")) if p.is_dir() else [p]
        for f in files:
            print(envelope(f) if env else look(f))


if __name__ == "__main__":
    main()
