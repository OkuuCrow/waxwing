#!/usr/bin/env python3
"""Makes the small sounds in assets/sounds. Needs numpy.

They're all made from plain waves here, so there's no recording by anybody
else in them and nothing to give credit for.
"""
import os, wave
import numpy as np

RATE = 44100
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/sounds")
os.makedirs(out, exist_ok=True)

def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE

def fade(t, attack, decay):
    """Gets loud quickly and then dies away."""
    return np.minimum(t / attack, 1) * np.exp(-t / decay)

def wood(pitch, seconds=0.25):
    """A soft knock on wood."""
    t = time(seconds)
    return (np.sin(2 * np.pi * pitch * t) + 0.4 * np.sin(2 * np.pi * pitch * 2.76 * t) * np.exp(-t / 0.02)) * fade(t, 0.002, 0.055)

def bell(pitch, seconds=0.9):
    t = time(seconds)
    parts = [(1, 1, 0.35), (2.0, 0.4, 0.2), (3.01, 0.25, 0.12), (4.2, 0.12, 0.06)]
    return sum(loud * np.sin(2 * np.pi * pitch * times * t) * fade(t, 0.003, length) for times, loud, length in parts)

def chirp(seconds=0.34):
    """A waxwing's call: very high, thin, and it trembles."""
    t = time(seconds)
    pitch = 5200 + 260 * np.sin(2 * np.pi * 34 * t) - 500 * t / seconds
    loud = np.sin(np.pi * np.minimum(t / seconds, 1)) ** 0.7 * (0.72 + 0.28 * np.sin(2 * np.pi * 34 * t))
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * loud * 0.4

def after(first, second, wait):
    """Plays the second one a moment after the first."""
    start = int(RATE * wait)
    both = np.zeros(max(len(first), start + len(second)))
    both[:len(first)] += first
    both[start:start + len(second)] += second
    return both

def shutter():
    t = time(0.09)
    noise = np.random.default_rng(4).normal(size=len(t))
    noise = np.convolve(noise, np.ones(6) / 6, "same")
    click = noise * fade(t, 0.001, 0.012)
    return after(click, click * 0.7, 0.075)

sounds = {
    "chirp": after(chirp(), chirp(0.22) * 0.7, 0.4),
    "tick": wood(880, 0.12) * 0.6,
    "plug-in": after(wood(523), wood(784), 0.09),
    "plug-out": after(wood(784), wood(523), 0.09),
    "shutter": shutter(),
    "bell": after(bell(1047), bell(1319), 0.22),
}
for name, sound in sounds.items():
    sound = sound / np.max(np.abs(sound)) * 0.6
    # Fade the last bit, or it ends with a click.
    end = min(len(sound), int(RATE * 0.01))
    sound[-end:] *= np.linspace(1, 0, end)
    with wave.open(os.path.join(out, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((sound * 32767).astype("<i2").tobytes())
print(len(sounds), "sounds in assets/sounds")
