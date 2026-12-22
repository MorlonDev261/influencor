"""Builds Influencor's notification sounds ("Cristal": clear glass bells).
Original and synthesised, so there are no rights to clear.

Usage: python tools/make_notification_sounds.py  (needs numpy and ffmpeg)

Android reads them from res/raw, by channel (see NotificationChannels.kt). A
channel keeps the sound it was created with: to change a sound on phones that
already have the app, give its channel a new id.
"""
import pathlib
import subprocess

import numpy as np

RATE = 44100
OUT = (pathlib.Path(__file__).resolve().parent.parent
       / "android" / "app" / "src" / "main" / "res" / "raw")

# Partials of the bell: ratio, gain, decay.
BELL = ((.5, .2, 3), (1, 1, 3.4), (2, .45, 5), (2.4, .22, 7), (3, .2, 8), (4.5, .1, 13))


def bell(start, semitones, gain=1.0, length=1.2):
    """A bell struck at [start], [semitones] above A4 (440 Hz)."""
    freq = 440 * 2 ** (semitones / 12)
    t = np.arange(int(RATE * length)) / RATE
    tone = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * d) for r, a, d in BELL)
    edges = np.minimum(1, t / .002) * np.minimum(1, (length - t) / .06)
    return start, gain * edges * tone


def mix(events, total):
    dry = np.zeros(int(RATE * total))
    for start, sound in events:
        i = int(RATE * start)
        n = min(len(sound), len(dry) - i)
        dry[i:i + n] += sound[:n]
    wet = dry.copy()
    for delay, gain in ((.031, .16), (.047, .12), (.083, .09), (.127, .06)):
        k = int(RATE * delay)
        wet[k:] += gain * dry[:-k]
    wet *= np.minimum(1, np.arange(len(wet))[::-1] / (RATE * .12))
    return wet * (.8 / np.abs(wet).max())


SOUNDS = {
    # New order: three bells going up.
    "influencor_commande": ([bell(0, 12, .7), bell(.13, 16, .8), bell(.26, 19)], 1.5),
    # Order confirmed: one bell, then a settled chord.
    "influencor_validee": ([bell(0, 12, .8), bell(.18, 19), bell(.18, 16, .5)], 1.5),
    # Withdrawal approved or paid: a rising sparkle.
    "influencor_retrait": ([bell(0, 19, .5), bell(.06, 24, .5), bell(.12, 28, .45),
                            bell(.18, 31, .5), bell(.32, 24, .8), bell(.32, 19, .6)], 1.5),
    # Cancelled or refused: two bells going down, calm.
    "influencor_attention": ([bell(0, 7, .9), bell(.24, 3)], 1.4),
    # Anything else: one bell.
    "influencor_info": ([bell(0, 16)], 1.0),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (events, total) in SOUNDS.items():
        pcm = (mix(events, total) * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE),
                        "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                        "-map_metadata", "-1", str(OUT / f"{name}.ogg")], input=pcm, check=True)
        print(name, f"{total:.2f} s")


if __name__ == "__main__":
    main()
