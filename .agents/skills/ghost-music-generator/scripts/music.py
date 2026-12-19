"""Render an original eight-bar ambient loop for the kitchen or workshop."""
from __future__ import annotations

import argparse
import random
import sys
from array import array
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "ghost-sfx-generator/scripts"))
from sound import RATE, add_tone, write_wav

# Open voicings leave space for the resident's reply. Numbers are MIDI notes.
CHORDS = {
    "kitchen": [(53, 60, 65, 69), (58, 65, 69, 74), (55, 62, 65, 70), (48, 55, 64, 69)],
    "workshop": [(55, 62, 67, 71), (48, 55, 64, 69), (57, 64, 67, 72), (50, 57, 66, 71)],
}


def render(room: str, bpm: int, seed: int) -> array:
    rng = random.Random(seed)
    out = array("f", [0.0]) * round(32 * 60 * RATE / bpm)
    beat = len(out) / (32 * RATE)
    for bar_pair, chord in enumerate(CHORDS[room]):
        start = 8 * bar_pair * beat
        for voice, midi in enumerate(chord):
            hz = 440 * 2 ** ((midi - 69) / 12)
            offset = start + voice * 0.09
            volume = (0.25, 0.15, 0.1, 0.08)[voice]
            add_tone(out, offset, 11 * beat, hz, volume, 0.25, 1.9)
            add_tone(out, offset, 9 * beat, hz * 2.003, volume * 0.2, 0.5, 1.6)
        for step in (0.0, 1.5, 2.0, 4.0, 5.5, 6.5):
            if step == 4.0 and bar_pair % 2:
                continue
            midi = rng.choice(chord[1:3]) + 12
            hz = 440 * 2 ** ((midi - 69) / 12)
            at = start + step * beat
            add_tone(out, at, 4 * beat, hz, 0.16, 0.012, 0.32)
            ratio = 2 if room == "kitchen" else 2.71
            add_tone(out, at, 1.4 * beat, hz * ratio, 0.032, 0.012, 0.19)
            add_tone(out, at + 0.72 * beat, 3 * beat, hz, 0.032, 0.065, 0.78)
    return out


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("room", choices=CHORDS)
    parser.add_argument("output", type=Path)
    parser.add_argument("--seed", type=int, default=6)
    parser.add_argument("--bpm", type=int, default=88)
    args = parser.parse_args()
    if not 45 <= args.bpm <= 100:
        parser.error("--bpm must be in 45..100")
    try:
        write_wav(args.output, render(args.room, args.bpm, args.seed), -12)
    except (ValueError, OSError) as error:
        parser.error(str(error))
