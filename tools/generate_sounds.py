#!/usr/bin/env python3
"""Makes every sound of the game by synthesis (nothing is downloaded).

Usage:   python3 tools/generate_sounds.py
Result:  .wav files in the sounds/ folder (Godot imports them by itself).

The looping sounds (music, wind, fire, drones, hums...) are built to join up
perfectly, and they hold a "smpl" chunk that tells Godot where the loop is.
"""
import os
import struct

import numpy as np

SR = 22050  # sample rate
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")
rng = np.random.default_rng(1225)


# --- Tools ------------------------------------------------------------------

def times(duration):
    return np.arange(int(duration * SR)) / SR


def noise(duration):
    return rng.uniform(-1.0, 1.0, int(duration * SR))


def band(x, lo=None, hi=None):
    """A soft band-pass filter, by FFT (circular: ideal for loops)."""
    spectrum = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    gain = np.ones_like(f)
    if lo:
        gain *= 1 / (1 + (lo / np.maximum(f, 1e-3)) ** 4)
    if hi:
        gain *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(spectrum * gain, n=len(x))


def decay(n, tau):
    return np.exp(-np.arange(n) / SR / tau)


def midi(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def normalize(x, peak=0.9):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def add(buf, sound, start, circular=False):
    """Adds a sound into a buffer (wrapping around if circular)."""
    start = int(start)
    if circular:
        idx = (start + np.arange(len(sound))) % len(buf)
        np.add.at(buf, idx, sound)
    else:
        end = min(len(buf), start + len(sound))
        if end > start:
            buf[start:end] += sound[: end - start]


def write_wav(name, x, loop=False):
    os.makedirs(OUT, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    chunks = struct.pack("<4sIHHIIHH", b"fmt ", 16, 1, 1, SR, SR * 2, 2, 16)
    chunks += struct.pack("<4sI", b"data", len(pcm)) + pcm
    if loop:
        frames = len(x)
        smpl = struct.pack("<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<6I", 0, 0, 0, frames - 1, 0, 0)
        chunks += struct.pack("<4sI", b"smpl", len(smpl)) + smpl
    data = b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks
    path = os.path.join(OUT, name + ".wav")
    with open(path, "wb") as f:
        f.write(data)
    print(f"  {name}.wav  {len(x) / SR:5.2f} s{'  (loop)' if loop else ''}")


def bell(freq, duration, tau=1.0, partials=((1, 1.0, 1.0), (2.76, 0.35, 0.35), (5.4, 0.15, 0.12))):
    """A bell: partials (frequency ratio, amplitude, relative duration)."""
    t = times(duration)
    out = np.zeros_like(t)
    for ratio, amp, rel in partials:
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t / (tau * rel))
    attack = np.minimum(1.0, t / 0.002)
    return out * attack


def music_box_note(freq, duration=1.6):
    t = times(duration)
    tine = (np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.9)
            + 0.3 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t / 0.35)
            + 0.12 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t / 0.06))
    click = band(noise(duration), lo=3000) * np.exp(-t / 0.003) * 0.15
    return (tine + click) * np.minimum(1.0, t / 0.001)


# --- Interface --------------------------------------------------------------

def make_click():
    t = times(0.06)
    x = np.sin(2 * np.pi * 1500 * t) * np.exp(-t / 0.012) + 0.4 * np.sin(2 * np.pi * 3100 * t) * np.exp(-t / 0.006)
    write_wav("click", normalize(x, 0.5))


def make_type():
    t = times(0.04)
    x = band(noise(0.04), lo=2500) * np.exp(-t / 0.004) + 0.5 * np.sin(2 * np.pi * 1800 * t) * np.exp(-t / 0.006)
    write_wav("type", normalize(x, 0.5))


# --- Cube -------------------------------------------------------------------

def make_twist():
    t = times(0.12)
    clack = band(noise(0.12), lo=1500, hi=5000) * np.exp(-t / 0.012)
    body = np.sin(2 * np.pi * 420 * t) * np.exp(-t / 0.02) * 0.6
    x = clack + body
    second = band(noise(0.12), lo=2000, hi=6000) * np.exp(-t / 0.008) * 0.5
    add(x, second, 0.032 * SR)
    write_wav("twist", normalize(x, 0.7))


def make_solved():
    out = np.zeros(int(2.2 * SR))
    for i, note in enumerate([84, 88, 91, 96]):
        add(out, bell(midi(note), 1.6, tau=1.0) * (0.8 if i < 3 else 1.0), i * 0.11 * SR)
    for note in [84, 88, 91]:
        add(out, bell(midi(note), 1.6, tau=1.2) * 0.4, 0.5 * SR)
    write_wav("solved", normalize(out, 0.8))


def sleigh_bells(duration, hits, start=0.0, spread=None):
    out = np.zeros(int(duration * SR))
    spread = spread or duration
    for _ in range(hits):
        f = rng.uniform(2400, 4200)
        b = bell(f, 0.3, tau=0.12, partials=((1, 1.0, 1.0), (2.3, 0.5, 0.6), (3.7, 0.3, 0.4)))
        add(out, b * rng.uniform(0.3, 1.0), (start + rng.uniform(0, spread)) * SR)
    return out


def make_send():
    d = 2.0
    t = times(d)
    raw = noise(d)
    low, mid, high = band(raw, hi=300), band(raw, lo=300, hi=1500), band(raw, lo=1500, hi=6000)
    sweep = np.clip(t / 1.0, 0, 1)
    whoosh = low * (1 - sweep) + mid * np.sin(np.pi * sweep) + high * sweep ** 2
    env = np.sin(np.pi * np.clip(t / 1.4, 0, 1)) ** 2
    x = whoosh * env * 1.5 + sleigh_bells(d, 28, start=0.2, spread=1.3) * 0.5
    write_wav("send", normalize(x, 0.8))


def make_letter():
    d = 0.7
    t = times(d)
    rustle = band(noise(d), lo=2000, hi=9000)
    env = np.zeros_like(t)
    for c in [0.05, 0.18, 0.3, 0.45]:
        env += np.exp(-((t - c) / 0.04) ** 2) * rng.uniform(0.5, 1.0)
    write_wav("letter", normalize(rustle * env, 0.6))


# --- Cutscene ---------------------------------------------------------------

def make_stamp():
    t = times(0.4)
    f = 150 * np.exp(-t / 0.1) + 60
    thud = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.08)
    slap = band(noise(0.4), lo=800, hi=4000) * np.exp(-t / 0.02) * 0.6
    write_wav("stamp", normalize(thud + slap, 0.9))


def make_boom():
    d = 3.2
    t = times(d)
    f = 70 * np.exp(-t / 0.5) + 35
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 1.0)
    hit = band(noise(d), hi=400) * np.exp(-t / 0.25) * 1.5
    x = np.tanh((sub + hit) * 2.0)
    write_wav("boom", normalize(x, 0.95))


def make_drone():
    """A dark drone (the intro). Two close tones beat slowly, but one is much softer than
    the other: a gentle swell, not a throb pressing on the ears. Nothing below 30 Hz."""
    d = 8.0  # every frequency makes a whole number of cycles in 8 s
    t = times(d)
    x = (np.sin(2 * np.pi * 55.0 * t) + 0.25 * np.sin(2 * np.pi * 55.5 * t)
         + 0.5 * np.sin(2 * np.pi * 82.5 * t) + 0.25 * np.sin(2 * np.pi * 110.25 * t))
    x *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.25 * t)
    x += band(noise(d), lo=30, hi=200) * 2.0
    write_wav("drone", normalize(x, 0.7), loop=True)


# --- Footsteps --------------------------------------------------------------

def make_steps():
    for i in range(1, 4):
        # Wood: a dull "knock". The game no longer uses it (the warehouse floor is
        # concrete), but it is still computed so that the random numbers, and so
        # every other sound, stay exactly the same.
        d = 0.2
        t = times(d)
        f0 = rng.uniform(95, 130)
        f = f0 * (1 + 0.6 * np.exp(-t / 0.02))
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.05)
        x += band(noise(d), lo=300, hi=1800) * np.exp(-t / 0.015) * 0.5
        # Snow: lots of little crunches
        d = 0.3
        x = np.zeros(int(d * SR))
        grain_t = times(0.008)
        for _ in range(45):
            grain = band(noise(0.008), lo=1000, hi=6000) * np.sin(np.pi * grain_t / 0.008)
            add(x, grain * rng.uniform(0.2, 1.0), rng.uniform(0, 0.19) * SR)
        x += band(noise(d), lo=200, hi=900) * np.exp(-times(d) / 0.05) * 0.4
        x *= np.minimum(1.0, times(d) / 0.01) * np.exp(-times(d) / 0.12)
        write_wav(f"step_snow_{i}", normalize(x, 0.6))


# --- Ambient loops ----------------------------------------------------------

def make_fire():
    d = 6.0
    n = int(d * SR)
    t = times(d)
    rumble = band(noise(d), lo=40, hi=400) * (0.8 + 0.2 * np.sin(2 * np.pi * t / 3.0))
    x = normalize(rumble, 0.25)
    for _ in range(int(d * 12)):
        length = rng.uniform(0.002, 0.012)
        crack = band(noise(0.03), lo=1500) * np.exp(-times(0.03) / length)
        add(x, crack * rng.uniform(0.05, 0.5), rng.uniform(0, n), circular=True)
    for _ in range(int(d * 1.5)):
        pop = np.sin(2 * np.pi * 90 * times(0.05)) * np.exp(-times(0.05) / 0.015)
        add(x, pop * rng.uniform(0.1, 0.3), rng.uniform(0, n), circular=True)
    write_wav("fire", normalize(x, 0.7), loop=True)


def make_wind():
    d = 12.0
    t = times(d)
    raw = noise(d)
    low = band(raw, lo=80, hi=350)
    mid = band(raw, lo=350, hi=1100)
    whistle = band(noise(d), lo=650, hi=800)
    w = 2 * np.pi / d  # periodic modulations over the length of the loop
    x = (normalize(low) * (0.6 + 0.4 * np.sin(w * t + 1.0))
         + normalize(mid) * 0.5 * (0.5 + 0.5 * np.sin(2 * w * t + 2.0)) ** 2
         + normalize(whistle) * 0.25 * np.clip(np.sin(3 * w * t), 0, 1) ** 3)
    write_wav("wind", normalize(x, 0.6), loop=True)


# --- Music: "Jingle Bells" (public domain) on a music box --------------------

def make_music_box():
    bpm = 132
    beat = 60 / bpm
    line1 = [(71, 1), (71, 1), (71, 2), (71, 1), (71, 1), (71, 2), (71, 1), (74, 1), (67, 1.5), (69, 0.5), (71, 4)]
    line2 = [(72, 1), (72, 1), (72, 1.5), (72, 0.5), (72, 1), (71, 1), (71, 1), (71, 0.5), (71, 0.5),
             (71, 1), (69, 1), (69, 1), (71, 1), (69, 2), (74, 2)]
    line4 = [(72, 1), (72, 1), (72, 1.5), (72, 0.5), (72, 1), (71, 1), (71, 1), (71, 0.5), (71, 0.5),
             (74, 1), (74, 1), (72, 1), (69, 1), (67, 4)]
    melody = line1 + line2 + line1 + line4
    chords = [55, 55, 55, 55, 48, 55, 57, 50, 55, 55, 55, 55, 48, 55, 50, 55]  # one root note per bar
    total_beats = sum(d for _, d in melody)
    buf = np.zeros(int(total_beats * beat * SR))
    pos = 0.0
    for note, dur in melody:
        add(buf, music_box_note(midi(note + 12)) * 0.8, pos * beat * SR, circular=True)
        pos += dur
    for bar, root in enumerate(chords):
        for b, (offset, amp) in enumerate([(0, 0.45), (7, 0.25), (12, 0.3), (7, 0.25)]):
            add(buf, music_box_note(midi(root + 12 + offset), 1.2) * amp,
                (bar * 4 + b) * beat * SR, circular=True)
    write_wav("music_box", normalize(buf, 0.6), loop=True)


# --- Arriving at the warehouse: car, gate, code keypad ------------------------

def make_engine():
    d = 4.0  # 40 Hz and 0.5 Hz make a whole number of cycles in 4 s: a perfect loop
    t = times(d)
    f0 = 40.0
    x = np.zeros_like(t)
    for k, amp in enumerate([1.0, 0.7, 0.5, 0.35, 0.25, 0.15], start=1):
        x += amp * np.sin(2 * np.pi * f0 * k * t + k)
    x = np.tanh(x * 0.8)
    x += band(noise(d), lo=60, hi=500) * 1.2
    x *= 0.85 + 0.15 * np.sin(2 * np.pi * 0.5 * t)
    write_wav("engine", normalize(x, 0.6), loop=True)


def make_door():
    d = 0.5
    t = times(d)
    f = 90 * np.exp(-t / 0.05) + 55
    thud = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.09)
    latch = band(noise(d), lo=1500, hi=6000) * np.exp(-np.maximum(t - 0.02, 0) / 0.01) * (t > 0.02) * 0.5
    write_wav("door", normalize(thud + latch, 0.9))


def make_gate():
    d = 3.2
    n = int(d * SR)
    t = times(d)
    x = np.zeros(n)
    # Creaking: little metallic "snags", further and further apart
    pos = 0.0
    while pos < 2.4:
        rate = 35 + 25 * np.sin(pos * 2.3) + rng.uniform(-5, 5)
        grain = band(noise(0.02), lo=500, hi=2600) * np.exp(-times(0.02) / 0.004)
        add(x, grain * (0.6 + 0.4 * np.sin(pos * 1.7)), pos * SR)
        pos += 1.0 / rate
    x = band(x, lo=400, hi=3000)
    x *= np.minimum(1.0, t / 0.2) * np.clip((2.5 - t) / 0.3, 0, 1)
    # The gate leaf hits its stop: "clang"
    clang = np.zeros(n)
    hit = bell(180, 1.2, tau=0.5, partials=((1, 1.0, 1.0), (2.4, 0.6, 0.5), (4.1, 0.4, 0.3), (6.3, 0.2, 0.2)))
    add(clang, hit, 2.45 * SR)
    write_wav("gate", normalize(normalize(x, 0.6) + clang * 0.5, 0.8))


def make_beep():
    t = times(0.09)
    x = np.sin(2 * np.pi * 1250 * t) * np.minimum(1.0, t / 0.004) * np.clip((0.09 - t) / 0.02, 0, 1)
    write_wav("beep", normalize(x, 0.45))


def make_error():
    d = 0.5
    t = times(d)
    square = np.sign(np.sin(2 * np.pi * 140 * t))
    gate = ((t % 0.25) < 0.18).astype(float)
    x = band(square, hi=2500) * gate
    write_wav("error", normalize(x, 0.5))


def make_unlock():
    out = np.zeros(int(0.9 * SR))
    for i, note in enumerate([79, 84]):
        t = times(0.12)
        beep = np.sin(2 * np.pi * midi(note) * t) * np.clip((0.12 - t) / 0.03, 0, 1)
        add(out, beep * 0.6, i * 0.13 * SR)
    t = times(0.4)
    f = 120 * np.exp(-t / 0.05) + 70
    clunk = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.07)
    clunk += band(noise(0.4), lo=1000, hi=5000) * np.exp(-t / 0.015) * 0.6
    add(out, clunk, 0.32 * SR)
    write_wav("unlock", normalize(out, 0.8))


def make_mat():
    d = 0.8
    t = times(d)
    swish = band(noise(d), lo=250, hi=2500)
    env = np.sin(np.pi * np.clip(t / 0.65, 0, 1)) ** 1.5
    grit = band(noise(d), lo=2500, hi=7000) * (rng.uniform(0, 1, len(t)) > 0.985) * 2.0
    write_wav("mat", normalize((swish + grit) * env, 0.6))


# --- The reindeer drives away (cartoon style) ---------------------------------

def make_honk():
    """Beep! A little two-note horn, a bit nasal."""
    d = 0.24
    t = times(d)
    x = np.zeros_like(t)
    for f0 in (415.0, 523.0):
        for k in (1, 3, 5, 7):
            x += np.sin(2 * np.pi * f0 * k * t) / k
    env = np.minimum(1.0, t / 0.01) * np.clip((d - t) / 0.04, 0, 1)
    write_wav("honk", normalize(np.tanh(x * 1.5) * env, 0.6))


def make_boing():
    """Boing! A spring that goes up, wobbling."""
    d = 0.7
    t = times(d)
    f = 140 + 360 * (1 - np.exp(-t / 0.12)) + 45 * np.sin(2 * np.pi * 14 * t) * np.exp(-t / 0.35)
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(phase) + 0.3 * np.sin(2 * phase)
    env = np.minimum(1.0, t / 0.005) * np.exp(-t / 0.28)
    write_wav("boing", normalize(x * env, 0.7))


def make_zoom():
    """Zoom! A whistle that rises, with a rush of air."""
    d = 1.4
    t = times(d)
    f = 260 * (2200 / 260) ** (t / d)
    phase = 2 * np.pi * np.cumsum(f) / SR
    whistle = 0.5 * np.sin(phase) + 0.15 * np.sin(2 * phase)
    air = band(noise(d), lo=600, hi=5000) * 0.6 * (t / d)
    env = np.minimum(1.0, t / 0.05) * np.clip((d - t) / 0.5, 0, 1)
    write_wav("zoom", normalize((whistle + air) * env, 0.6))


def make_twinkle():
    """Ting! Four little bells going up: the twinkling star."""
    buf = np.zeros(int(1.2 * SR))
    for i, note in enumerate((84, 88, 91, 96)):
        add(buf, bell(midi(note), 0.9, tau=0.35, partials=((1, 1.0, 1.0), (2.76, 0.3, 0.3))), i * 0.07 * SR)
    write_wav("twinkle", normalize(buf, 0.5))


# --- The warehouse ----------------------------------------------------------

def make_hum():
    """The warehouse hums: a soft mains hum and a deep rumble (loop). It is heard all the
    time inside, so it stays easy on the ears: no strong pure tone at 50 Hz throbbing
    with its neighbour (two close tones of the same strength make the air "pump" every
    2 s: a pressure on the ears), no high whine (around 3 kHz, the ear is at its most
    sensitive: a thin steady whistle there tires it within minutes), nothing below 40 Hz."""
    d = 6.0  # every frequency makes a whole number of cycles in 6 s
    t = times(d)
    x = (0.45 * np.sin(2 * np.pi * 50.0 * t) + 0.1 * np.sin(2 * np.pi * 50.5 * t)
         + 0.6 * np.sin(2 * np.pi * 100.0 * t) + 0.3 * np.sin(2 * np.pi * 150.0 * t))
    x = np.tanh(x * 0.7)
    x += band(noise(d), lo=40, hi=180) * 3.0
    x *= 0.9 + 0.1 * np.sin(2 * np.pi * t / d)
    write_wav("hum", normalize(x, 0.6), loop=True)


def make_conveyor():
    """A running conveyor belt: motor whine, rumble and the clack of the rollers (loop)."""
    d = 2.0
    n = int(d * SR)
    t = times(d)
    motor = np.tanh(np.sin(2 * np.pi * 120.0 * t) + 0.5 * np.sin(2 * np.pi * 240.0 * t)
                    + 0.3 * np.sin(2 * np.pi * 37.5 * t))
    x = normalize(motor, 0.35) + normalize(band(noise(d), lo=60, hi=500), 0.35)
    for k in range(8):  # a roller clacks every quarter of a second
        clack = band(noise(0.04), lo=900, hi=5000) * np.exp(-times(0.04) / 0.006)
        add(x, clack * rng.uniform(0.25, 0.45), (k * 0.25 + rng.uniform(-0.01, 0.01)) * SR, circular=True)
        thump = np.sin(2 * np.pi * 70 * times(0.06)) * np.exp(-times(0.06) / 0.015)
        add(x, thump * 0.3, (k * 0.25 + 0.12) * SR, circular=True)
    assert len(x) == n
    write_wav("conveyor", normalize(x, 0.6), loop=True)


def make_concrete_steps():
    """Footsteps on concrete: a short, hard tap with a little grit."""
    for i in range(1, 4):
        d = 0.18
        t = times(d)
        tap = band(noise(d), lo=500, hi=4500) * np.exp(-t / rng.uniform(0.008, 0.014))
        f0 = rng.uniform(70, 95)
        thud = np.sin(2 * np.pi * f0 * t) * np.exp(-t / 0.025) * 0.8
        grit = band(noise(d), lo=3000, hi=8000) * (rng.uniform(0, 1, len(t)) > 0.97) * np.exp(-t / 0.05)
        x = (tap + thud + grit * 0.6) * np.minimum(1.0, t / 0.001)
        write_wav(f"step_concrete_{i}", normalize(x, 0.6))


def make_hatch():
    """The rubber strips of a hatch flap as a cube goes through."""
    d = 1.3
    t = times(d)
    x = band(noise(d), lo=80, hi=600) * np.exp(-((t - 0.25) / 0.25) ** 2) * 0.4  # a rush of air
    for k in range(9):
        start = 0.03 + k * 0.09 + rng.uniform(0, 0.05)
        slap = band(noise(0.08), lo=150, hi=1800) * np.exp(-times(0.08) / 0.015)
        add(x, slap * rng.uniform(0.5, 1.0) * np.exp(-start / 0.5), start * SR)
    write_wav("hatch", normalize(x, 0.7))


def make_scrap():
    """A cube crashes into the steel scrap bin, among the broken ones."""
    d = 1.4
    x = np.zeros(int(d * SR))
    metal = ((1, 1.0, 1.0), (2.32, 0.6, 0.5), (3.71, 0.4, 0.35), (5.13, 0.25, 0.2))
    for k, start in enumerate([0.0, 0.07, 0.15, 0.26, 0.4]):
        hit = bell(rng.uniform(260, 900), d - start, tau=rng.uniform(0.15, 0.45), partials=metal)
        add(x, hit * (1.0 if k == 0 else rng.uniform(0.3, 0.6)), start * SR)
        crunch = band(noise(0.12), lo=800, hi=7000) * np.exp(-times(0.12) / 0.02)
        add(x, crunch * rng.uniform(0.4, 0.9), start * SR)
    thud = np.sin(2 * np.pi * 60 * times(0.3)) * np.exp(-times(0.3) / 0.08)
    add(x, thud * 1.2, 0)
    x *= np.minimum(1.0, (d - times(d)) / 0.25)  # the ringing fades out before the end
    write_wav("scrap", normalize(x, 0.85))


def make_buzz():
    """A failing lamp buzzes and crackles."""
    d = 0.9
    t = times(d)
    x = np.zeros_like(t)
    for k, amp in enumerate([1.0, 0.8, 0.6, 0.5, 0.35, 0.25], start=1):
        x += amp * np.sin(2 * np.pi * 100.0 * k * t)
    x = np.tanh(x * 2.0)
    gate = np.zeros_like(t)  # it cuts in and out
    pos = 0.0
    while pos < d:
        length = rng.uniform(0.02, 0.12)
        if rng.uniform() < 0.65:
            gate[(t >= pos) & (t < pos + length)] = rng.uniform(0.5, 1.0)
        pos += length
    gate = np.convolve(gate, np.ones(40) / 40, mode="same")
    crackle = band(noise(d), lo=2000) * (rng.uniform(0, 1, len(t)) > 0.995) * 3.0
    x = x * gate + crackle * gate
    x *= np.minimum(1.0, t / 0.01) * np.minimum(1.0, (d - t) / 0.05)
    write_wav("buzz", normalize(x, 0.5))


def make_order():
    """The terminal accepts an order: three beeps, then an old printer chatters."""
    d = 1.2
    x = np.zeros(int(d * SR))
    for k, f in enumerate([880, 1175, 1760]):
        bt = times(0.07)
        beep = np.sign(np.sin(2 * np.pi * f * bt)) * 0.3 * np.minimum(1.0, (0.07 - bt) / 0.01)
        add(x, beep, k * 0.09 * SR)
    for k in range(int(0.6 * 38)):  # 38 pin strikes a second
        strike = band(noise(0.012), lo=1500, hi=7000) * np.exp(-times(0.012) / 0.003)
        add(x, strike * rng.uniform(0.4, 0.8), (0.4 + k / 38) * SR)
    motor = band(noise(0.65), lo=150, hi=900) * 0.15
    add(x, motor * np.sin(np.pi * times(0.65) / 0.65), 0.38 * SR)
    write_wav("order", normalize(x, 0.6))


def make_vent():
    """A big exhaust fan: a heavy, slow "whoom" (4 blades at 0.6 turns a second), a deep
    rumble, the motor's drone and a loose panel that rattles once a turn (loop)."""
    d = 5.0  # 3 turns of the fan: every frequency makes a whole number of cycles in 5 s
    t = times(d)
    whoom = (0.5 + 0.5 * np.sin(2 * np.pi * 2.4 * t)) ** 2  # a blade goes by 2.4 times a second
    rumble = band(noise(d), lo=30, hi=90) * (0.55 + 0.45 * whoom)  # (nothing below 30 Hz)
    air = band(noise(d), lo=120, hi=700) * (0.25 + 0.75 * whoom)
    # (the motor's two close tones: one much softer, so they do not throb)
    motor = (np.sin(2 * np.pi * 47.0 * t) + 0.2 * np.sin(2 * np.pi * 47.4 * t)
             + 0.5 * np.sin(2 * np.pi * 94.0 * t) + 0.2 * np.sin(2 * np.pi * 141.0 * t))
    x = normalize(rumble, 1.0) + normalize(air, 0.5) + normalize(np.tanh(motor * 0.8), 0.15)
    for k in range(3):  # the loose panel
        rattle = band(noise(0.12), lo=300, hi=2500) * np.exp(-times(0.12) / 0.025)
        add(x, rattle * 0.25, (k / 0.6 + 0.4) * SR, circular=True)
    x = np.tanh(x * 1.2)
    write_wav("vent", normalize(x, 0.7), loop=True)


def make_clunk():
    """A heavy metal clunk: the dying fan jerks back into motion."""
    d = 1.0
    t = times(d)
    knock = band(noise(d), lo=200, hi=2500) * np.exp(-t / 0.012)
    body = np.sin(2 * np.pi * 52.0 * t) * np.exp(-t / 0.22)
    ring = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / tau)
               for f, a, tau in ((173.0, 0.5, 0.18), (419.0, 0.25, 0.3), (733.0, 0.12, 0.25)))
    x = (knock * 0.8 + body + ring) * np.minimum(1.0, t / 0.002) * np.minimum(1.0, (d - t) / 0.1)
    write_wav("clunk", normalize(x, 0.8))


def make_hammer():
    """An elf's little hammer taps a cube on a wooden bench."""
    d = 0.3
    t = times(d)
    knock = band(noise(d), lo=900, hi=6000) * np.exp(-t / 0.004)
    ring = (np.sin(2 * np.pi * 1870.0 * t) + 0.6 * np.sin(2 * np.pi * 2960.0 * t)) * np.exp(-t / 0.035)
    wood = np.sin(2 * np.pi * 190.0 * t) * np.exp(-t / 0.02)
    x = (knock + ring * 0.35 + wood * 0.6) * np.minimum(1.0, t / 0.0005) * np.minimum(1.0, (d - t) / 0.05)
    write_wav("hammer", normalize(x, 0.6))


def make_whisper():
    """An elf whispers something nobody can understand: breathy syllables (each with
    its own two "vowel" bands and, now and then, a hiss)... played backwards."""
    d = 2.0
    x = np.zeros(int(d * SR))
    pos = 0.15
    while pos < d - 0.3:
        length = rng.uniform(0.12, 0.26)
        st = times(length)
        f1, f2 = rng.uniform(350, 800), rng.uniform(1000, 2300)
        breath = band(noise(length), lo=f1 * 0.8, hi=f1 * 1.25) + 0.7 * band(noise(length), lo=f2 * 0.85, hi=f2 * 1.2)
        syllable = breath * np.sin(np.pi * st / length) ** 1.5
        if rng.uniform() < 0.35:
            syllable += band(noise(length), lo=4000, hi=9000) * 0.8 * np.exp(-st / 0.05)
        add(x, syllable * rng.uniform(0.6, 1.0), pos * SR)
        pos += length + rng.uniform(0.02, 0.12)
    x = band(x, hi=8000)[::-1]
    t = times(d)
    x *= np.minimum(1.0, t / 0.05) * np.minimum(1.0, (d - t) / 0.1)
    write_wav("whisper", normalize(x, 0.6))


def make_scare():
    """Benji's jumpscare (benji.gd): the click of a revolver's hammer, then everything at
    once: a cluster of clashing strings, a screech climbing on top, a hit in the chest."""
    d = 1.8
    t = times(d)
    x = np.zeros(len(t))
    # The strings: sawtooth waves a semitone apart, trembling, fading fast
    for f in [233.1, 246.9, 261.6, 277.2, 349.2, 370.0, 466.2, 493.9]:
        wobble = 1 + 0.004 * np.sin(2 * np.pi * rng.uniform(5.0, 7.0) * t + rng.uniform(0, 6.3))
        phase = np.cumsum(f * wobble) / SR
        x += (2 * (phase % 1.0) - 1) * 0.25
    x = band(x, hi=5000) * np.exp(-t / 0.55)
    # The screech: a rising, scraping tone and a hiss
    f = 1700 + 900 * (1 - np.exp(-t / 0.3))
    scrape = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.5
    x += band(scrape, lo=1200, hi=7000) * np.exp(-t / 0.4) * 0.8
    x += band(noise(d), lo=2500, hi=6500) * np.exp(-t / 0.3) * 0.9
    # The hit: a deep thump
    low = 60 * np.exp(-t / 0.2) + 40
    x += np.sin(2 * np.pi * np.cumsum(low) / SR) * np.exp(-t / 0.35) * 1.6
    x *= np.minimum(1.0, t / 0.004)
    x = np.tanh(x * 1.6)
    # The hammer's click, just before
    click = band(noise(0.03), lo=2500, hi=8000) * decay(int(0.03 * SR), 0.004)
    out = np.zeros(len(t) + int(0.09 * SR))
    add(out, click * 0.7, 0)
    add(out, x, int(0.09 * SR))
    out *= np.minimum(1.0, (len(out) / SR - times(len(out) / SR)) / 0.2)
    write_wav("scare", normalize(out, 0.95))



# --- The break corner (a 90s party) and its arcade game ---------------------

def make_party():
    """An original 90s dance loop: four-on-the-floor kick, offbeat open hats, claps,
    a bouncy bass and a bright synth stab chord progression (8 bars, 126 BPM)."""
    bpm = 126.0
    beat = 60.0 / bpm
    bars = 8
    buf = np.zeros(int(bars * 4 * beat * SR))
    t_kick = times(0.28)
    kick = np.sin(2 * np.pi * (45 + 110 * np.exp(-t_kick * 28)) * t_kick) * np.exp(-t_kick * 9)
    clap = band(noise(0.18), 900, 5000) * decay(int(0.18 * SR), 0.05)
    hat = band(noise(0.09), 6000, None) * decay(int(0.09 * SR), 0.03)
    # Chords (root notes in MIDI): Am - F - C - G, one bar each, twice
    roots = [57, 53, 48, 55, 57, 53, 48, 55]
    for bar in range(bars):
        root = roots[bar]
        for b in range(4):
            start = (bar * 4 + b) * beat * SR
            add(buf, kick * 0.9, start, circular=True)
            add(buf, hat * 0.25, start + beat / 2 * SR, circular=True)
            if b in (1, 3):
                add(buf, clap * 0.35, start, circular=True)
            # The bass: octave jumps on eighth notes
            for e in range(2):
                f = midi(root - 12 + (12 if e == 1 else 0))
                tb = times(beat / 2 * 0.9)
                note = np.sign(np.sin(2 * np.pi * f * tb)) * 0.5 + np.sin(2 * np.pi * f * tb) * 0.5
                note *= np.exp(-tb * 6)
                add(buf, band(note, None, 900) * 0.35, start + e * beat / 2 * SR, circular=True)
        # Synth stabs: the chord on the offbeats of beats 2 and 4, then a little lift
        third = 3 if root in (57,) else 4
        chord = [root + 12, root + 12 + third, root + 19]
        for when in (1.5, 3.5, 3.75):
            ts = times(beat * 0.35)
            stab = sum(np.sign(np.sin(2 * np.pi * midi(n) * ts)) + 0.5 * np.sin(2 * np.pi * midi(n) * 1.005 * ts)
                       for n in chord)
            stab *= np.exp(-ts * 10)
            add(buf, band(stab, 200, 4000) * 0.08, (bar * 4 + when) * beat * SR, circular=True)
    write_wav("party", normalize(np.tanh(buf * 1.2), 0.7), loop=True)


def make_coin():
    t = times(0.18)
    f = np.where(t < 0.06, midi(83), midi(88))
    x = np.sign(np.sin(2 * np.pi * f * t)) * np.exp(-t * 14)
    write_wav("coin", normalize(band(x, None, 6000), 0.4))


def make_jump():
    t = times(0.22)
    f = 300 + 900 * t / 0.22
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sign(np.sin(phase)) * np.exp(-t * 9)
    write_wav("jump", normalize(band(x, None, 5000), 0.4))


def make_crash():
    t = times(0.7)
    f = 400 * np.exp(-t * 4) + 60
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sign(np.sin(phase)) * 0.5 + band(noise(0.7), 200, 3000) * 0.8
    x *= np.exp(-t * 4.5)
    write_wav("crash", normalize(x, 0.7))

# --- Day 1: someone sprints at the elf. Day 2: an elf collapses, a call to Santa ------

def make_run_steps():
    """Someone sprinting in the snow (runner.gd): a hard strike, a crunch all at once, the
    thud of the weight landing, a spray of snow."""
    for i in range(1, 4):
        d = 0.28
        t = times(d)
        x = np.zeros(len(t))
        grain_t = times(0.006)
        for _ in range(70):
            grain = band(noise(0.006), lo=900, hi=5500) * np.sin(np.pi * grain_t / 0.006)
            add(x, grain * rng.uniform(0.3, 1.0), rng.uniform(0, 0.09) * SR)
        f = rng.uniform(55, 75) * (1 + 0.8 * np.exp(-t / 0.015))
        x += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.05) * 1.4
        x += band(noise(d), lo=2500, hi=7000) * np.exp(-np.maximum(t - 0.05, 0) / 0.06) * (t > 0.04) * 0.25
        x *= np.minimum(1.0, t / 0.003) * np.exp(-t / 0.12)
        write_wav(f"run_snow_{i}", normalize(x, 0.8))


def make_pant():
    """The runner's breath (loop): four ragged breaths, a short hiss in, a longer breath
    out with a low rasp in it."""
    d = 2.0
    x = np.zeros(int(d * SR))
    for k in range(4):
        start = k * d / 4 + rng.uniform(0, 0.02)
        length = 0.16
        tt = times(length)
        add(x, band(noise(length), lo=1200, hi=4200) * np.sin(np.pi * tt / length) ** 2 * 0.5, start * SR, circular=True)
        length = 0.27
        tt = times(length)
        env = np.minimum(1.0, tt / 0.02) * np.exp(-tt / 0.12)
        phase = np.cumsum(rng.uniform(85, 100) * (1 - 0.15 * tt / length)) / SR
        rasp = band(2 * (phase % 1) - 1, lo=200, hi=1500) * 0.35
        add(x, (band(noise(length), lo=400, hi=2200) + rasp) * env, (start + 0.19) * SR, circular=True)
    write_wav("pant", normalize(band(x, hi=6000), 0.7), loop=True)


def make_breath_close():
    """Right at the elf's ear, out of nowhere: a long, rough breath out, a growl in it."""
    d = 1.3
    t = times(d)
    env = np.minimum(1.0, t / 0.03) * np.exp(-t / 0.4)
    phase = np.cumsum(70 * (1 - 0.2 * t / d)) / SR
    x = band(noise(d), lo=300, hi=3000) + band(2 * (phase % 1) - 1, lo=60, hi=900) * 0.8
    x *= env * (1 + 0.5 * np.sin(2 * np.pi * 23 * t))  # (the rasp)
    x += band(noise(d), lo=5000, hi=9000) * env * 0.2  # (so close: the hiss of it)
    write_wav("breath_close", normalize(x, 0.9))


def make_gasp():
    """An elf's last gasp (collapse.gd): a sharp breath in, a strangled little cry that
    cracks and falls, then two clicks of the throat."""
    d = 1.1
    out = np.zeros(int(d * SR))
    length = 0.35
    tt = times(length)
    add(out, band(noise(length), lo=1500, hi=6000) * np.sin(np.pi * tt / length) ** 0.7 * (0.3 + tt / length) * 0.7, 0)
    length = 0.45
    tt = times(length)
    f = 520 * (1 + 0.15 * np.exp(-tt / 0.05)) * (1 - 0.35 * tt / length) * (1 + 0.03 * np.sin(2 * np.pi * 11 * tt))
    phase = np.cumsum(f) / SR
    voice = band(2 * (phase % 1) - 1, lo=600, hi=3500) + 0.4 * band(noise(length), lo=1000, hi=3000)
    add(out, voice * np.minimum(1.0, tt / 0.02) * np.exp(-tt / 0.18) * 0.8, 0.33 * SR)
    for start in (0.8, 0.92):
        add(out, band(noise(0.04), lo=300, hi=2000) * decay(int(0.04 * SR), 0.008) * 0.6, start * SR)
    write_wav("gasp", normalize(out, 0.85))


def make_thud():
    """A body falls on the concrete: a heavy, dull thump, the cloth, then a smaller knock."""
    d = 0.9
    t = times(d)
    f = 50 + 60 * np.exp(-t / 0.03)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12) * 1.3
    x += band(noise(d), lo=150, hi=1200) * np.exp(-t / 0.05) * 0.6
    x += band(noise(d), lo=1500, hi=5000) * np.exp(-t / 0.15) * 0.08
    kt = times(0.12)
    knock = np.sin(2 * np.pi * 140 * kt) * np.exp(-kt / 0.02) + band(noise(0.12), lo=600, hi=3000) * np.exp(-kt / 0.01) * 0.5
    add(x, knock * 0.35, 0.17 * SR)
    x *= np.minimum(1.0, t / 0.002)
    write_wav("thud", normalize(np.tanh(x * 1.2), 0.9))


def make_heartbeat():
    """One heartbeat, heard from the inside: lub-dub."""
    out = np.zeros(int(0.6 * SR))
    for start, f0, amp in ((0.0, 55, 1.0), (0.17, 70, 0.7)):
        tt = times(0.25)
        f = f0 * (1 + 0.4 * np.exp(-tt / 0.02))
        add(out, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1.0, tt / 0.004) * np.exp(-tt / 0.06) * amp, start * SR)
    write_wav("heartbeat", normalize(band(out, hi=300), 0.95))


def phone_line(x):
    """Through a telephone: only its narrow band."""
    return band(x, lo=330, hi=3300)


def make_dial():
    """The elf dials Santa: S-A-N-T-A on a telephone's keys (7 2 6 8 2)."""
    rows, cols = {"2": 697, "6": 770, "7": 852, "8": 852}, {"2": 1336, "6": 1477, "7": 1209, "8": 1336}
    out = np.zeros(int(0.95 * SR))
    tt = times(0.1)
    env = np.minimum(1.0, tt / 0.005) * np.minimum(1.0, (0.1 - tt) / 0.005)
    for k, key in enumerate("72682"):
        tone = (np.sin(2 * np.pi * rows[key] * tt) + np.sin(2 * np.pi * cols[key] * tt)) * 0.4 * env
        add(out, tone, (0.05 + k * 0.17) * SR)
    write_wav("dial", normalize(phone_line(out), 0.5))


def make_ring():
    """The line rings, in the phone: two tones together, for a second."""
    d = 1.1
    t = times(d)
    x = (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 480 * t)) * np.minimum(1.0, t / 0.02) * np.minimum(1.0, (d - t) / 0.02)
    write_wav("ring", normalize(phone_line(x), 0.45))


def make_hangup():
    """The other end hangs up: a click, then the busy tone, three times."""
    out = np.zeros(int(1.6 * SR))
    add(out, band(noise(0.03), lo=800, hi=5000) * decay(int(0.03 * SR), 0.005) * 0.8, 0)
    tt = times(0.25)
    env = np.minimum(1.0, tt / 0.01) * np.minimum(1.0, (0.25 - tt) / 0.01)
    for k in range(3):
        add(out, (np.sin(2 * np.pi * 480 * tt) + np.sin(2 * np.pi * 620 * tt)) * 0.25 * env, (0.3 + k * 0.5) * SR)
    write_wav("hangup", normalize(phone_line(out), 0.6))


def make_phone_voice():
    """Santa on the telephone: a deep, tired voice nobody could quite make out, squeezed
    into the phone's narrow band, with a little crackle on the line."""
    d = 2.6
    x = np.zeros(int(d * SR))
    pos = 0.05
    while pos < d - 0.3:
        length = rng.uniform(0.12, 0.3)
        tt = times(length)
        phase = np.cumsum(rng.uniform(85, 110) * (1 - 0.12 * tt / length)) / SR
        buzz = 2 * (phase % 1) - 1  # (the throat)
        f1, f2 = rng.uniform(300, 750), rng.uniform(900, 2000)
        syllable = band(buzz, lo=f1 * 0.7, hi=f1 * 1.4) + 0.5 * band(buzz, lo=f2 * 0.8, hi=f2 * 1.25)
        syllable *= np.sin(np.pi * tt / length) ** 1.2
        if rng.uniform() < 0.25:
            syllable += band(noise(length), lo=2500, hi=3400) * 0.3 * np.exp(-tt / 0.04)
        add(x, syllable * rng.uniform(0.6, 1.0), pos * SR)
        pos += length + (rng.uniform(0.15, 0.35) if rng.uniform() < 0.25 else rng.uniform(0.01, 0.06))
    x = phone_line(x) / (np.max(np.abs(x)) + 1e-9)
    x += band(noise(d), lo=1000, hi=3200) * 0.03
    crackle = (rng.uniform(0, 1, len(x)) > 0.9993) * rng.uniform(-1, 1, len(x))
    x += band(crackle, lo=1500, hi=3400) * 0.5
    t = times(d)
    x *= np.minimum(1.0, t / 0.03) * np.minimum(1.0, (d - t) / 0.08)
    write_wav("phone_voice", normalize(x, 0.6))


def make_sob():
    """An elf crying (loop, witness.gd): shuddering little breaths in, then a thin,
    broken wail on the way out, twice, a little differently."""
    d = 3.2
    x = np.zeros(int(d * SR))
    for k, (pitch, length) in enumerate(((700, 0.62), (640, 0.78))):
        start = k * d / 2 + rng.uniform(0, 0.03)
        for i in range(4):  # the hiccups in: short, breathy, a squeak in some
            hl = 0.07 + rng.uniform(0, 0.03)
            tt = times(hl)
            env = np.sin(np.pi * tt / hl) ** 2
            hiss = band(noise(hl), lo=1400, hi=5000) * 0.45
            squeak = np.sin(2 * np.pi * np.cumsum(pitch * 1.3 * (1 + 0.2 * tt / hl) * np.ones_like(tt)) / SR) * 0.25 * (i % 2)
            add(x, (hiss + squeak) * env, (start + i * 0.13) * SR, circular=True)
        tt = times(length)  # the wail out: falls, trembles, breaks
        f = pitch * (1 - 0.3 * tt / length) * (1 + 0.04 * np.sin(2 * np.pi * 7 * tt))
        phase = np.cumsum(f) / SR
        voiced = band(2 * (phase % 1) - 1, lo=500, hi=3200) * 0.55
        breath = band(noise(length), lo=700, hi=3500) * 0.35
        env = np.minimum(1.0, tt / 0.05) * np.exp(-tt / (length * 0.45)) * (1 - 0.6 * (np.sin(2 * np.pi * 5 * tt) > 0.7))
        add(x, (voiced + breath) * env, (start + 0.58) * SR, circular=True)
    write_wav("sob", normalize(band(x, hi=6000), 0.7), loop=True)


def make_sniffle():
    """Two quick, wet sniffs through the nose, and a shaky little breath out."""
    d = 0.9
    out = np.zeros(int(d * SR))
    for start, length in ((0.0, 0.11), (0.17, 0.14)):
        tt = times(length)
        env = np.minimum(1.0, tt / 0.015) * np.exp(-tt / (length * 0.5))
        add(out, band(noise(length), lo=900, hi=4500) * env * 0.8, start * SR)
    length = 0.4
    tt = times(length)
    env = np.sin(np.pi * tt / length) ** 2 * (1 + 0.4 * np.sin(2 * np.pi * 9 * tt))
    add(out, band(noise(length), lo=400, hi=2000) * env * 0.35, 0.42 * SR)
    write_wav("sniffle", normalize(out, 0.8))


if __name__ == "__main__":
    print("Making the sounds in", os.path.normpath(OUT))
    make_click()
    make_type()
    make_twist()
    make_solved()
    make_send()
    make_letter()
    make_stamp()
    make_boom()
    make_drone()
    make_steps()
    make_fire()
    make_wind()
    make_music_box()
    make_engine()
    make_door()
    make_gate()
    make_beep()
    make_error()
    make_unlock()
    make_mat()
    # (new sounds go at the end: the older ones stay exactly the same)
    make_honk()
    make_boing()
    make_zoom()
    make_twinkle()
    make_hum()
    make_conveyor()
    make_concrete_steps()
    make_hatch()
    make_scrap()
    make_buzz()
    make_order()
    make_vent()
    make_clunk()
    make_hammer()
    make_whisper()
    make_scare()
    make_party()
    make_coin()
    make_jump()
    make_crash()
    make_run_steps()
    make_pant()
    make_breath_close()
    make_gasp()
    make_thud()
    make_heartbeat()
    make_dial()
    make_ring()
    make_hangup()
    make_phone_voice()
    make_sob()
    make_sniffle()
