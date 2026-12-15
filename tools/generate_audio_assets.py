#!/usr/bin/env python3
"""Generates gentle synthesized WAV audio chimes for Azan preview & short alerts."""

from __future__ import annotations

import math
import pathlib
import struct
import wave

ROOT = pathlib.Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
SAMPLE_RATE = 22050


def write_chime(filename: str, notes: list[tuple[float, float]]) -> None:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    out_path = AUDIO_DIR / filename
    frames = bytearray()

    for freq_hz, duration_s in notes:
        total_samples = int(SAMPLE_RATE * duration_s)
        for i in range(total_samples):
            t = i / SAMPLE_RATE
            attack = min(1.0, t / 0.04)
            decay = math.exp(-3.2 * t / duration_s)
            envelope = attack * decay
            # Soft warm harmonic blend (fundamental + gentle octave)
            sample = 0.72 * math.sin(2.0 * math.pi * freq_hz * t) + 0.18 * math.sin(
                2.0 * math.pi * (freq_hz * 2.0) * t
            )
            pcm = max(-32767, min(32767, int(sample * envelope * 18000)))
            frames.extend(struct.pack("<h", pcm))

    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(frames))


def main() -> None:
    # Serene 2-note short prayer reminder chime (D4 -> A4)
    write_chime("short_alert.wav", [(293.66, 0.55), (440.00, 0.90)])
    # Longer gentle 4-note Azan chime placeholder (D4 -> F#4 -> A4 -> D5)
    write_chime(
        "azan_preview.wav",
        [(293.66, 0.85), (369.99, 0.85), (440.00, 0.95), (587.33, 1.45)],
    )
    print(f"Generated WAV assets in {AUDIO_DIR}")


if __name__ == "__main__":
    main()
