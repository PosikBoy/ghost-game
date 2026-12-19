"""Synthesize short original cues and a looping rain bed without external packages."""
from __future__ import annotations

import argparse
import math
import random
import sys
import wave
from array import array
from pathlib import Path

RATE = 44100
DURATION = {"lamp": 0.18, "knock": 0.48, "spoon": 0.74, "radio": 0.65, "echo": 1.65, "rain": 8.0}


def write_wav(path: Path, samples: array, peak_db: float) -> None:
    if path.suffix.lower() != ".wav":
        raise ValueError("Expected a .wav output path")
    peak = max(map(abs, samples))
    if not math.isfinite(peak) or peak <= 0:
        raise ValueError("Invalid signal")
    gain = 32767 * 10 ** (peak_db / 20) / peak
    pcm = array("h", (round(value * gain) for value in samples))
    if sys.byteorder != "little":
        pcm.byteswap()
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("xb") as file, wave.open(file, "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(pcm.tobytes())
    print(f"{path}  {len(samples) / RATE:.3f}s  peak {peak_db:g} dBFS  mono PCM16 {RATE} Hz")


def add_tone(output: array, start: float, length: float, hz: float, level: float,
             attack: float, decay: float) -> None:
    """Fold tails over the loop boundary. Each partial starts and ends at zero."""
    offset = round(start * RATE)
    count = round(length * RATE)
    fade = min(count // 3, round(0.06 * RATE))
    step = math.tau * hz / RATE
    for i in range(count):
        t = i / RATE
        amp = min(1.0, t / attack, (count - 1 - i) / fade) * math.exp(-t / decay)
        output[(offset + i) % len(output)] += level * amp * math.sin(step * i)


def cue(name: str, seed: int) -> array:
    rng = random.Random(seed)
    duration = DURATION[name]
    out = array("f", [0.0]) * round(duration * RATE)
    pitch = rng.uniform(0.975, 1.025)

    def tone(start: float, length: float, hz: float, level: float, decay: float) -> None:
        add_tone(out, start, length, hz * pitch, level, 0.0015, decay)

    if name == "lamp":
        tone(0, 0.06, 1350, 0.6, 0.009)
        tone(0.023, 0.11, 610, 0.45, 0.022)
    elif name == "knock":
        for hz, level, decay in [(188, 1, 0.058), (371, 0.6, 0.045), (925, 0.22, 0.11)]:
            tone(0, duration, hz, level, decay)
    elif name == "spoon":
        for hz, level in [(1150, 0.6), (1765, 0.32), (2848, 0.14)]:
            tone(0, duration, hz, level, 0.15)
    elif name == "echo":
        for i in range(3):
            hz = (523.25, 659.25, 783.99)[i] * pitch
            add_tone(out, i * 0.19, 1.1, hz, 0.72 ** i, 0.016, 0.25)
    elif name == "radio":
        tone(0.13, 0.39, 681, 0.085, 0.23)
    else:
        for _ in range(175):
            tone(rng.random() * duration, 0.075, rng.uniform(620, 2500),
                 rng.uniform(0.01, 0.12), 0.012)

    if name in ("rain", "radio", "lamp", "knock"):
        # Circular FIR filtering also covers the join in the rain loop.
        noise = [rng.uniform(-1, 1) for _ in out]
        for i in range(len(out)):
            t = i / RATE
            filtered = (noise[i] + 2 * noise[i - 1] + noise[i - 2]) / 4
            if name == "rain":
                level = 0.12 * (1 + 0.17 * math.cos(math.tau * t / duration))
            elif name == "radio":
                level = 0.35 * math.sin(math.pi * t / duration) ** 2
                filtered -= noise[i - 4] * 0.45
            else:
                level = 0.8 * min(1, t / 0.001) * math.exp(-t / 0.008)
            out[i] += filtered * level
    return out


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cue", choices=DURATION)
    parser.add_argument("output", type=Path)
    parser.add_argument("--seed", type=int, default=17)
    args = parser.parse_args()
    try:
        write_wav(args.output, cue(args.cue, args.seed), -15 if args.cue == "rain" else -6)
    except (OSError, ValueError) as error:
        parser.error(str(error))
