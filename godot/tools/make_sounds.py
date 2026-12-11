"""Makes the game's sound effects (the user, 2026-12-10: minimal and warm,
in the spirit of Stardew Valley's soft plucks, Balatro's counting notes and
The Bazaar's weighty rewards). All synthesised here, so they're ours and the
count's notes sit on one scale (C major pentatonic from C5; the game pitches
them per step). Writes 16-bit mono WAVs to godot/assets/sounds/ and nothing
else; data/sounds.json says how each plays.

    python godot/tools/make_sounds.py
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
rng = np.random.default_rng(7)  # the same files every run


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.003, decay=8.0):
    """A soft attack, then an exponential fall (decay: per second)."""
    x = np.arange(n) / SR
    a = np.clip(x / attack, 0, 1) if attack > 0 else 1
    return a * np.exp(-decay * x)


def lowpass(x, cut):
    """A gentle one-pole low-pass (soft highs)."""
    k = np.exp(-2 * np.pi * cut / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - k) * v + k * acc
        y[i] = acc
    return y


def highpass(x, cut):
    return x - lowpass(x, cut)


def band(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def noise(sec):
    return rng.uniform(-1, 1, int(SR * sec))


def marimba(f, sec=0.5, decay=9.0):
    """A wooden bar: the note, its 4x partial (quick), a little 10x knock."""
    x = t(sec)
    s = np.sin(2 * np.pi * f * x) * np.exp(-decay * x)
    s += 0.35 * np.sin(2 * np.pi * f * 3.93 * x) * np.exp(-decay * 3 * x)
    s += 0.12 * np.sin(2 * np.pi * f * 9.8 * x) * np.exp(-decay * 8 * x)
    return s * np.clip(x / 0.002, 0, 1)


def bell(f, sec=0.9, decay=4.5):
    """Glassy: inharmonic partials, the high ones gone first."""
    x = t(sec)
    s = np.zeros_like(x)
    for ratio, amp, d in [(1, 1, 1), (2.76, 0.45, 1.6), (5.4, 0.25, 2.6), (8.93, 0.12, 4)]:
        s += amp * np.sin(2 * np.pi * f * ratio * x) * np.exp(-decay * d * x)
    return s * np.clip(x / 0.002, 0, 1)


def pop(f0, f1, sec=0.09):
    """A bubble: a sine sliding f0 -> f1."""
    x = t(sec)
    f = np.geomspace(f0, f1, x.size)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    return s * env(x.size, 0.002, 38)


def mix(*parts):
    n = max(p.size for _, p in parts)
    out = np.zeros(n)
    for at, p in parts:
        i = int(at * SR)
        out[i:i + p.size] += p[:max(0, n - i)]
    return out


def save(name, x, peak=0.9):
    x = np.concatenate([x, np.zeros(int(SR * 0.01))])
    x[-int(SR * 0.004):] *= np.linspace(1, 0, int(SR * 0.004))  # no click at the end
    x = x / (np.abs(x).max() or 1) * peak
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def tap(seed_f):
    """A soft wooden tick: a short knock and a breath of filtered noise."""
    k = marimba(seed_f, 0.07, 60)
    n = band(noise(0.03), 900, 3500) * env(int(SR * 0.03), 0.001, 160) * 0.5
    return mix((0, k), (0, n))


def paper(sec, lo, hi, attack, decay, sweep=None):
    n = noise(sec)
    if sweep:  # a slide: the band moving
        half = n.size // 2
        n = np.concatenate([band(n[:half], *sweep[0]), band(n[half:], *sweep[1])])
    else:
        n = band(n, lo, hi)
    return n * env(n.size, attack, decay)


def main():
    # Taps: three takes, slightly different woods.
    for i, f in enumerate([1180, 1250, 1320]):
        save(f"tap{i + 1}", tap(f), 0.7)
    # Windows: a soft pop in, a lower one out.
    save("pop_in", pop(420, 900), 0.6)
    save("pop_out", pop(700, 320), 0.5)
    # Cards (paper): dealt (a flick), picked (a slide up), played (set down
    # on felt), discarded (a swish).
    for i in range(3):
        save(f"deal{i + 1}", paper(0.07, 1800 + 300 * i, 7000, 0.001, 70), 0.55)
    save("pick", paper(0.09, 0, 0, 0.01, 30, sweep=((900, 3000), (1800, 6000))), 0.45)
    thud = lowpass(noise(0.12), 380) * env(int(SR * 0.12), 0.002, 45)
    for i in range(2):
        save(f"play{i + 1}", mix((0, thud * 1.6), (0.004, paper(0.06, 1500 + 400 * i, 6000, 0.001, 90))), 0.75)
    save("discard", paper(0.18, 0, 0, 0.02, 18, sweep=((2500, 7000), (700, 2500))), 0.45)
    # The count: one marimba note (C5), pitched up the scale by the game; the
    # multiplier a brighter bell (G5); the total a soft whoosh into a thunk.
    save("note", marimba(523.25, 0.45, 8), 0.8)
    save("mult", bell(783.99, 0.7, 5), 0.6)
    whoosh = paper(0.22, 0, 0, 0.15, 6, sweep=((300, 1200), (900, 4000)))
    save("total", mix((0, whoosh * 0.6), (0.2, thud * 2.2), (0.2, marimba(261.63, 0.5, 7))), 0.85)
    # Gather: a high plink per element (pitched up as they land).
    save("plink", mix((0, bell(1567.98, 0.3, 9) * 0.6), (0, marimba(1567.98, 0.2, 18))), 0.55)
    # Rewards: Take (a coin chime), a pack torn open, a capstone's stamp, a
    # reward window's two-note chime, and the fanfare (a station beaten).
    save("coin", mix((0, bell(1975.53, 0.45, 7)), (0.06, bell(2637.02, 0.5, 7))), 0.5)
    tear = noise(0.32)
    crackle = (rng.random(tear.size) < 0.02) * rng.uniform(-1, 1, tear.size)
    save("tear", band(tear * 0.4 + crackle * 3, 1200, 7500) * env(tear.size, 0.02, 9), 0.55)
    save("stamp", mix((0, lowpass(noise(0.25), 220) * env(int(SR * 0.25), 0.002, 22) * 2.5),
                      (0, marimba(130.81, 0.5, 6)), (0.01, tap(900) * 0.6)), 0.9)
    save("chime", mix((0, marimba(659.25, 0.6, 6)), (0.09, marimba(987.77, 0.8, 5)),
                      (0.09, bell(987.77, 0.8, 5) * 0.3)), 0.7)
    notes = [523.25, 659.25, 783.99, 1046.5]
    fan = mix(*[(0.11 * i, marimba(f, 0.7, 5) * (0.8 + 0.1 * i)) for i, f in enumerate(notes)],
              (0.33, bell(1046.5, 1.2, 2.5) * 0.5), (0.33, bell(1318.51, 1.2, 2.5) * 0.3))
    save("fanfare", fan, 0.8)
    print("sounds:", ", ".join(sorted(p.stem for p in OUT.glob("*.wav"))))


if __name__ == "__main__":
    main()
