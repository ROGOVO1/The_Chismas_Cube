#!/usr/bin/env python3
"""Fabrique tous les sons du jeu par synthèse (aucun fichier téléchargé).

Usage :  python3 tools/generate_sounds.py
Résultat : des fichiers .wav dans le dossier sounds/ (Godot les importe tout seul).

Les sons en boucle (musique, vent, feu, bourdon) sont construits pour se raccorder
parfaitement, et contiennent un bloc « smpl » qui indique la boucle à Godot.
"""
import os
import struct

import numpy as np

SR = 22050  # fréquence d'échantillonnage
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")
rng = np.random.default_rng(1225)


# --- Outils -----------------------------------------------------------------

def times(duration):
    return np.arange(int(duration * SR)) / SR


def noise(duration):
    return rng.uniform(-1.0, 1.0, int(duration * SR))


def band(x, lo=None, hi=None):
    """Filtre passe-bande doux par FFT (circulaire : idéal pour les boucles)."""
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
    """Ajoute un son dans un tampon (en boucle si circular)."""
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
    print(f"  {name}.wav  {len(x) / SR:5.2f} s{'  (boucle)' if loop else ''}")


def bell(freq, duration, tau=1.0, partials=((1, 1.0, 1.0), (2.76, 0.35, 0.35), (5.4, 0.15, 0.12))):
    """Cloche : partiels (rapport de fréquence, amplitude, durée relative)."""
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


# --- Cinématique ------------------------------------------------------------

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
    d = 8.0  # toutes les fréquences font un nombre entier de cycles en 8 s
    t = times(d)
    x = (np.sin(2 * np.pi * 55.0 * t) + np.sin(2 * np.pi * 55.5 * t)
         + 0.5 * np.sin(2 * np.pi * 82.5 * t) + 0.25 * np.sin(2 * np.pi * 110.25 * t))
    x *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.25 * t)
    x += band(noise(d), hi=200) * 2.0
    write_wav("drone", normalize(x, 0.7), loop=True)


# --- Déplacements -----------------------------------------------------------

def make_steps():
    for i in range(1, 4):
        # Bois : un « toc » sourd
        d = 0.2
        t = times(d)
        f0 = rng.uniform(95, 130)
        f = f0 * (1 + 0.6 * np.exp(-t / 0.02))
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.05)
        x += band(noise(d), lo=300, hi=1800) * np.exp(-t / 0.015) * 0.5
        write_wav(f"step_wood_{i}", normalize(x, 0.7))
        # Neige : plein de petits craquements
        d = 0.3
        x = np.zeros(int(d * SR))
        grain_t = times(0.008)
        for _ in range(45):
            grain = band(noise(0.008), lo=1000, hi=6000) * np.sin(np.pi * grain_t / 0.008)
            add(x, grain * rng.uniform(0.2, 1.0), rng.uniform(0, 0.19) * SR)
        x += band(noise(d), lo=200, hi=900) * np.exp(-times(d) / 0.05) * 0.4
        x *= np.minimum(1.0, times(d) / 0.01) * np.exp(-times(d) / 0.12)
        write_wav(f"step_snow_{i}", normalize(x, 0.6))


# --- Ambiances en boucle ----------------------------------------------------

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
    w = 2 * np.pi / d  # modulations périodiques sur la durée de la boucle
    x = (normalize(low) * (0.6 + 0.4 * np.sin(w * t + 1.0))
         + normalize(mid) * 0.5 * (0.5 + 0.5 * np.sin(2 * w * t + 2.0)) ** 2
         + normalize(whistle) * 0.25 * np.clip(np.sin(3 * w * t), 0, 1) ** 3)
    write_wav("wind", normalize(x, 0.6), loop=True)


# --- Musique : « Jingle Bells » (domaine public) en boîte à musique -----------

def make_music_box():
    bpm = 132
    beat = 60 / bpm
    line1 = [(71, 1), (71, 1), (71, 2), (71, 1), (71, 1), (71, 2), (71, 1), (74, 1), (67, 1.5), (69, 0.5), (71, 4)]
    line2 = [(72, 1), (72, 1), (72, 1.5), (72, 0.5), (72, 1), (71, 1), (71, 1), (71, 0.5), (71, 0.5),
             (71, 1), (69, 1), (69, 1), (71, 1), (69, 2), (74, 2)]
    line4 = [(72, 1), (72, 1), (72, 1.5), (72, 0.5), (72, 1), (71, 1), (71, 1), (71, 0.5), (71, 0.5),
             (74, 1), (74, 1), (72, 1), (69, 1), (67, 4)]
    melody = line1 + line2 + line1 + line4
    chords = [55, 55, 55, 55, 48, 55, 57, 50, 55, 55, 55, 55, 48, 55, 50, 55]  # une fondamentale par mesure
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


# --- Arrivée à l'usine : voiture, portail, clavier à code ---------------------

def make_engine():
    d = 4.0  # 40 Hz et 0.5 Hz font un nombre entier de cycles en 4 s : boucle parfaite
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
    # Grincement : des petits « accrocs » métalliques de plus en plus espacés
    pos = 0.0
    while pos < 2.4:
        rate = 35 + 25 * np.sin(pos * 2.3) + rng.uniform(-5, 5)
        grain = band(noise(0.02), lo=500, hi=2600) * np.exp(-times(0.02) / 0.004)
        add(x, grain * (0.6 + 0.4 * np.sin(pos * 1.7)), pos * SR)
        pos += 1.0 / rate
    x = band(x, lo=400, hi=3000)
    x *= np.minimum(1.0, t / 0.2) * np.clip((2.5 - t) / 0.3, 0, 1)
    # Le battant arrive en butée : « clang »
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


# --- Le départ du renne (façon dessin animé) ----------------------------------

def make_honk():
    """Bip ! Un petit klaxon à deux notes, un peu nasillard."""
    d = 0.24
    t = times(d)
    x = np.zeros_like(t)
    for f0 in (415.0, 523.0):
        for k in (1, 3, 5, 7):
            x += np.sin(2 * np.pi * f0 * k * t) / k
    env = np.minimum(1.0, t / 0.01) * np.clip((d - t) / 0.04, 0, 1)
    write_wav("honk", normalize(np.tanh(x * 1.5) * env, 0.6))


def make_boing():
    """Boing ! Un ressort qui monte en tremblant."""
    d = 0.7
    t = times(d)
    f = 140 + 360 * (1 - np.exp(-t / 0.12)) + 45 * np.sin(2 * np.pi * 14 * t) * np.exp(-t / 0.35)
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(phase) + 0.3 * np.sin(2 * phase)
    env = np.minimum(1.0, t / 0.005) * np.exp(-t / 0.28)
    write_wav("boing", normalize(x * env, 0.7))


def make_zoom():
    """Zoum ! Un sifflement qui monte, avec un souffle d'air."""
    d = 1.4
    t = times(d)
    f = 260 * (2200 / 260) ** (t / d)
    phase = 2 * np.pi * np.cumsum(f) / SR
    whistle = 0.5 * np.sin(phase) + 0.15 * np.sin(2 * phase)
    air = band(noise(d), lo=600, hi=5000) * 0.6 * (t / d)
    env = np.minimum(1.0, t / 0.05) * np.clip((d - t) / 0.5, 0, 1)
    write_wav("zoom", normalize((whistle + air) * env, 0.6))


def make_twinkle():
    """Ting ! Quatre petites clochettes qui montent : l'étoile qui scintille."""
    buf = np.zeros(int(1.2 * SR))
    for i, note in enumerate((84, 88, 91, 96)):
        add(buf, bell(midi(note), 0.9, tau=0.35, partials=((1, 1.0, 1.0), (2.76, 0.3, 0.3))), i * 0.07 * SR)
    write_wav("twinkle", normalize(buf, 0.5))


if __name__ == "__main__":
    print("Génération des sons dans", os.path.normpath(OUT))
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
    # (à la fin : les sons d'avant restent identiques)
    make_honk()
    make_boing()
    make_zoom()
    make_twinkle()
