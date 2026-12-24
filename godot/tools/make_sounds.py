"""Makes the game's sound effects (the user, 2026-12-12: Stardew Valley's
little pops and clicks: warm, woody, bubbly, close, short). All synthesised
here, so they're ours, and all from the same few voices, so they belong
together:

  wood    a struck wooden bar or box: taps, cards, the count's notes
  bubble  a soft round pop, sliding up or down: windows, pickups
  brush   a breath of soft noise: paper and cards, never bright

Always on the low end: oaky and woody, little treble, never tinny (the user,
2026-12-13, for every sound in the game): save() takes the top off them all.

Tonal sounds sit on C major pentatonic (the game pitches some up that scale:
Sfx.STEPS). Everyday ones last 40-250 ms; only rewards are longer.

Every file is saved equally loud to the ear (LOUD), so the "db" in
data/sounds.json is the real balance between them. Writes 16-bit mono WAVs to
godot/assets/sounds/ and nothing else.

    python godot/tools/make_sounds.py
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
TOP = 2600  # Hz: where every sound's treble starts to go
LOUD = -22.0  # dB, A-weighted, the loudest 50 ms
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
rng = np.random.default_rng(7)  # the same files every run

G4, C5, D5, E5, G5, A5, C6, E6 = 392.0, 523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1318.51


def t(sec):
    return np.arange(int(SR * sec)) / SR


def rise(x, sec):
    """A rounded attack: half a cosine, not a click."""
    return 0.5 - 0.5 * np.cos(np.pi * np.clip(x / sec, 0, 1))


def lowpass(x, cut):
    """A gentle one-pole low-pass (soft highs)."""
    k = np.exp(-2 * np.pi * cut / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - k) * v + k * acc
        y[i] = acc
    return y


def brush(sec, lo, hi, attack, decay):
    """Soft noise between lo and hi, gone at `decay` per second."""
    n = rng.uniform(-1, 1, int(SR * sec))
    n = lowpass(lowpass(n, hi), hi)
    n = n - lowpass(n, lo)
    x = t(sec)[:n.size]
    return n / (np.abs(n).max() or 1) * rise(x, attack) * np.exp(-decay * x)


def wood(f, sec, decay, knock=0.2, hollow=0.0):
    """A wooden bar: the note (a touch sharp as it's struck), two quick
    overtones, a soft knock; hollow: a box's second, unrelated ring."""
    x = t(sec)
    turn = 2 * np.pi * np.cumsum(f * (1 + 0.05 * np.exp(-x / 0.005))) / SR
    s = np.sin(turn) * np.exp(-decay * x)
    s += 0.16 * np.sin(2 * turn) * np.exp(-decay * 1.8 * x)
    s += 0.26 * np.sin(3.93 * turn) * np.exp(-decay * 3.5 * x)
    s += hollow * np.sin(1.58 * turn) * np.exp(-decay * 1.5 * x)
    s += knock * brush(sec, 500, 2400, 0.001, 260)
    return s * rise(x, 0.002)


def bubble(f0, f1, sec=0.08, decay=45.0):
    """A soft pop: a round note sliding f0 -> f1, most of it at once."""
    x = t(sec)
    f = f1 + (f0 - f1) * np.exp(-x / (sec * 0.28))
    turn = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(turn) + 0.2 * np.sin(2 * turn) + 0.06 * np.sin(3 * turn)
    return s * rise(x, 0.003) * np.exp(-decay * x)


def twinkle(f, sec=0.12, decay=34.0):
    """A pickup's tiny second tick: a small, round, high note."""
    x = t(sec)
    return np.sin(2 * np.pi * f * x) * rise(x, 0.003) * np.exp(-decay * x)


def mix(*parts):
    """(at, how much, sound)..."""
    n = max(int(at * SR) + p.size for at, _, p in parts)
    out = np.zeros(n)
    for at, k, p in parts:
        i = int(at * SR)
        out[i:i + p.size] += p * k
    return out


def loudness(x):
    """Roughly how loud it is to the ear: A-weighted, its loudest 50 ms."""
    n = int(SR * 0.05)
    x = np.pad(x, (0, n))
    f2 = np.fft.rfftfreq(x.size, 1 / SR) ** 2
    a = 1.2589 * 12194 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    y = np.fft.irfft(np.fft.rfft(x) * a, x.size) ** 2
    return 10 * np.log10(np.convolve(y, np.ones(n) / n, "valid").max() + 1e-12)


def save(name, x):
    x = lowpass(x, TOP)  # nothing harsh or tinny, whatever the voice
    fade = int(SR * 0.008)
    x[-fade:] *= np.linspace(1, 0, fade)  # no click at the end
    x *= 10 ** ((LOUD - loudness(x)) / 20)
    peak = np.abs(x).max()
    assert peak < 0.98, f"{name} clips ({peak:.2f}): lower LOUD or soften its attack"
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def main():
    # A button: pressed, a fingertip on a small hollow box; let go, a lighter,
    # higher tick.
    for i, f in enumerate([554, 587, 622, 659]):
        save(f"tap{i + 1}", wood(f, 0.075, 48, 0.3, hollow=0.3))
    for i, f in enumerate([831, 880, 932]):
        save(f"release{i + 1}", wood(f, 0.045, 85, 0.25, hollow=0.2))
    # Windows: a bubble up, a bubble down.
    for i, k in enumerate([1.0, 1.06]):
        save(f"pop_in{i + 1}", mix((0, 1, bubble(330 * k, 700 * k, 0.1, 36)), (0, 0.25, wood(350 * k, 0.06, 60))))
        save(f"pop_out{i + 1}", mix((0, 1, bubble(680 * k, 400 * k, 0.09, 42)), (0, 0.2, wood(400 * k, 0.05, 70))))
    # Cards. Dealt: a soft flick with a little wood in it. Picked: a low,
    # muffled touch, barely there; put back: a lower one. Played: set
    # down on a wooden table. Discarded: brushed away.
    for i, f in enumerate([466, 494, 523, 554]):
        save(f"deal{i + 1}", mix((0, 0.8, brush(0.05, 700, 3000 + 250 * i, 0.003, 75)), (0.006, 0.5, wood(f, 0.05, 80, 0))))
    for i, f in enumerate([262, 277]):
        save(f"pick{i + 1}", lowpass(wood(f, 0.08, 45, 0.1), 900))
    save("unpick", lowpass(wood(220, 0.08, 48, 0.1), 900))
    for i, f in enumerate([247, 262, 277]):
        save(f"play{i + 1}", mix((0, 0.35, brush(0.04, 600, 2600, 0.002, 110)),
                                 (0.004, 1, wood(f, 0.14, 30, 0.35, hollow=0.3)), (0.004, 0.9, wood(f * 2, 0.1, 42, 0))))
    for i in range(2):
        save(f"discard{i + 1}", mix((0, 1, brush(0.15, 450, 2300 + 300 * i, 0.03, 20)), (0.02, 0.4, bubble(620, 330, 0.09, 36))))
    # Dice on wood: three quick knocks, each softer.
    for i, f in enumerate([440, 494, 466]):
        save(f"die{i + 1}", mix((0, 1, wood(f, 0.05, 80, 0.4, hollow=0.4)), (0.055, 0.6, wood(f * 1.19, 0.045, 90, 0.4, hollow=0.4)),
                                (0.1, 0.4, wood(f * 1.06, 0.05, 85, 0.4, hollow=0.4))))
    # Setting off for a station: two footsteps on a boardwalk, going up.
    save("travel", mix((0, 0.8, wood(330, 0.09, 42, 0.4, hollow=0.3)), (0.11, 1, wood(440, 0.11, 36, 0.4, hollow=0.3))))
    # A pickup (an element landing): a pop, its note, a tiny tick above. The
    # game climbs the scale with each one, so a handful plays a little tune.
    for i, hi in enumerate([4, 3]):
        save(f"plink{i + 1}", mix((0, 0.7, bubble(C5 * 0.55, C5, 0.06, 55)), (0.014, 1, wood(C5, 0.2, 21, 0.1)),
                                  (0.05, 0.16, twinkle(C5 * hi))))
    # The count: one warm marimba note, pitched up the scale by the game; the
    # multiplier, the same bar with its octave skipping in after it.
    save("note", wood(C5, 0.28, 14, 0.2))
    save("mult", mix((0, 0.8, wood(G5, 0.2, 20, 0.15)), (0.055, 0.8, wood(G5 * 2, 0.2, 22, 0.1))))
    # A card taken: a pop and two notes up.
    for i, hi in enumerate([C6, A5]):
        save(f"coin{i + 1}", mix((0, 0.6, bubble(330, 640, 0.06, 55)), (0.015, 0.9, wood(E5, 0.14, 26, 0.15)),
                                 (0.075, 1, wood(hi, 0.2, 19, 0.1)), (0.12, 0.12, twinkle(hi * 2))))
    # A pack opened: its paper, then a pop.
    save("tear", mix((0, 0.45, brush(0.13, 600, 3200, 0.03, 12)), (0.1, 1, bubble(300, 660, 0.1, 34)), (0.105, 0.5, wood(C5, 0.14, 26))))
    # Hard Mode: a worn-out part snaps.
    save("snap", mix((0, 1, wood(370, 0.07, 60, 0.6, hollow=0.5)), (0.035, 0.8, wood(415, 0.12, 34, 0.5, hollow=0.5)),
                     (0.04, 0.3, brush(0.1, 600, 2600, 0.002, 40))))
    # Rewards, small to large: the pickup's pop and notes, more of them, over
    # more wood. A craft; a capstone activated (a stamp set down); the count's
    # total; a reward window; a station beaten or a capstone made.
    thump = wood(196, 0.2, 22, 0.4, hollow=0.3)
    save("craft", mix((0, 0.6, bubble(330, 700, 0.08, 45)), (0.01, 0.8, wood(C5, 0.2, 20)), (0.075, 0.85, wood(E5, 0.2, 19)),
                      (0.15, 1, wood(G5, 0.3, 14)), (0.2, 0.1, twinkle(G5 * 3))))
    save("stamp", mix((0, 1, thump), (0, 0.6, wood(392, 0.12, 36, 0.3)), (0.09, 0.6, wood(G5, 0.2, 18)), (0.16, 0.7, wood(C6, 0.28, 15))))
    save("total", mix((0, 0.2, brush(0.1, 400, 1800, 0.07, 10)), (0.08, 0.9, thump), (0.08, 0.7, wood(C5, 0.35, 11)),
                      (0.085, 0.5, wood(E5, 0.35, 12)), (0.09, 0.6, wood(G5, 0.35, 12))))
    save("chime", mix((0, 0.5, bubble(330, 640, 0.07, 50)), (0.01, 0.9, wood(G5, 0.25, 15)), (0.1, 1, wood(C6, 0.4, 10)),
                      (0.1, 0.5, wood(C5, 0.4, 10)), (0.16, 0.1, twinkle(C6 * 3))))
    save("fanfare", mix((0, 0.5, thump), (0, 0.9, wood(C5, 0.3, 13)), (0.1, 0.9, wood(G5, 0.3, 13)),
                        (0.22, 0.6, thump), (0.22, 0.8, wood(C5, 0.6, 7)), (0.22, 0.8, wood(C6, 0.6, 7)), (0.22, 0.55, wood(E6, 0.55, 8)),
                        (0.3, 0.12, twinkle(C6 * 2, 0.2, 18)), (0.37, 0.1, twinkle(E6 * 2, 0.2, 18))))
    # The hub's side buttons (the user, 2026-12-13), each a little like what it
    # opens. Market: a block of wood let down, a small bounce. Inventory: a
    # canvas bag's rustle. To-Do List: a swoosh in from the side. Items: a
    # thick book's cover, hollow, and its pages. Draft & Craft's Map: paper
    # crinkling. Draw: a card slid over.
    for i, k in enumerate([1.0, 1.07]):
        save(f"hub_market{i + 1}", mix((0, 1, wood(220 * k, 0.16, 28, 0.35, hollow=0.45)), (0.085, 0.35, wood(247 * k, 0.1, 42, 0.3, hollow=0.4))))
        save(f"hub_bag{i + 1}", lowpass(mix((0, 0.8, brush(0.12, 220, 800 * k, 0.03, 26)), (0.07, 1, brush(0.16, 260, 1000 * k, 0.04, 22)),
                                            (0.15, 0.5, brush(0.1, 220, 700 * k, 0.02, 34))), 1400))
        save(f"hub_list{i + 1}", lowpass(mix((0, 0.7, brush(0.2, 180, 600 * k, 0.09, 16)), (0.05, 1, brush(0.2, 300, 1100 * k, 0.08, 20))), 1500))
        save(f"hub_book{i + 1}", mix((0, 1, lowpass(wood(262 * k, 0.11, 46, 0.2, hollow=0.65), 800)), (0.05, 0.3, brush(0.12, 260, 1000, 0.03, 30))))
        crinkle = [(0.0, 0.7), (0.028, 0.4), (0.047, 1.0), (0.083, 0.5), (0.104, 0.8), (0.15, 0.35), (0.171, 0.5)]
        save(f"hub_map{i + 1}", lowpass(mix(*[(at * k, much, brush(0.035, 400, 1500 + 120 * j, 0.002, 110)) for j, (at, much) in enumerate(crinkle)],
                                            (0, 0.25, brush(0.22, 250, 800, 0.05, 14))), 1800))
        save(f"hub_draw{i + 1}", lowpass(mix((0, 1, brush(0.09, 300, 1200 * k, 0.02, 45)), (0.03, 0.6, wood(294 * k, 0.07, 55, 0))), 1600))
    # A station's whole set: the fanfare's bars, a longer run up to a held chord.
    # (Last: its noise comes after the others', which stay as they were.)
    save("station_set", mix((0, 0.5, thump), *[(i * 0.085, 0.8, wood(f, 0.26, 15)) for i, f in enumerate([C5, E5, G5, A5])],
                            (0.36, 0.7, thump), *[(0.36 + i * 0.012, 0.7, wood(f, 0.95, 4.5)) for i, f in enumerate([C5, G5, C6, E6])],
                            *[(0.46 + i * 0.075, 0.1, twinkle(f * 2, 0.2, 18)) for i, f in enumerate([C6, E6, C6 * 1.5])]))
    print("sounds:", ", ".join(sorted(p.stem for p in OUT.glob("*.wav"))))


if __name__ == "__main__":
    main()
