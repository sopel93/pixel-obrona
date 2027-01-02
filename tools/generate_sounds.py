#!/usr/bin/env python3
"""Proceduralna synteza dźwięków Pixel Obrony (bez cudzych utworów).

Generuje pliki WAV (16-bit mono, 22050 Hz) do assets/audio/:
strzały wież, trafienia, śmierć wrogów, błyskawica, UI, fanfary
i zapętloną muzykę w tle (delikatna harfa + pad, Am-F-C-G).

Użycie: python3 tools/generate_sounds.py
Skrypt wypisuje tabelę: długość, peak i RMS każdego pliku.
Każdy dźwięk ma krótkie fade-in/out (brak trzasków) i jest
normalizowany do docelowego peaku poniżej 0 dBFS.
"""
import math
import os
import struct
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(20261231)


def t_axis(seconds):
    return np.arange(int(SR * seconds)) / SR


def env_exp(n, decay):
    return np.exp(-np.arange(n) / (SR * decay))


def fade(x, ms=4.0):
    n = min(int(SR * ms / 1000.0), len(x) // 2)
    if n > 0:
        ramp = np.linspace(0.0, 1.0, n)
        x[:n] *= ramp
        x[-n:] *= ramp[::-1]
    return x


def lowpass(x, alpha):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def sweep(f0, f1, seconds, kind="sine"):
    t = t_axis(seconds)
    freq = f0 * (f1 / f0) ** (t / seconds)
    phase = 2 * np.pi * np.cumsum(freq) / SR
    if kind == "sine":
        return np.sin(phase)
    if kind == "triangle":
        return 2 * np.abs(2 * (phase / (2 * np.pi) % 1.0) - 1) - 1
    if kind == "saw":
        return 2 * (phase / (2 * np.pi) % 1.0) - 1
    raise ValueError(kind)


def noise(seconds):
    return rng.standard_normal(int(SR * seconds))


def note(freq, seconds, decay=0.25, harmonics=(1.0, 0.45, 0.18, 0.06)):
    """Miękki ton w stylu harfy/pianina: harmoniczne z zanikiem."""
    t = t_axis(seconds)
    x = np.zeros_like(t)
    for i, amp in enumerate(harmonics, start=1):
        x += amp * np.sin(2 * np.pi * freq * i * t) * np.exp(-t / (decay / i))
    return x


def mix_at(buffer, sound, start_sec, gain=1.0):
    start = int(start_sec * SR)
    end = min(len(buffer), start + len(sound))
    if end > start:
        buffer[start:end] += gain * sound[: end - start]


# ------------------------------------------------------------------ efekty

def shoot_archer():
    x = np.zeros(int(SR * 0.14))
    mix_at(x, lowpass(noise(0.14), 0.35) * env_exp(int(SR * 0.14), 0.045), 0.0, 0.8)
    mix_at(x, sweep(950, 320, 0.12) * env_exp(int(SR * 0.12), 0.05), 0.0, 0.35)
    return x


def shoot_cannon():
    n = int(SR * 0.38)
    x = sweep(130, 42, 0.38) * env_exp(n, 0.13)
    x += lowpass(noise(0.38), 0.08) * env_exp(n, 0.09) * 1.4
    return x


def explosion():
    n = int(SR * 0.45)
    x = lowpass(noise(0.45), 0.06) * env_exp(n, 0.16) * 1.6
    x += sweep(95, 36, 0.45) * env_exp(n, 0.18) * 0.9
    return x


def shoot_frost():
    x = note(1568, 0.3, decay=0.11, harmonics=(1.0, 0.6, 0.35, 0.2))
    mix_at(x, note(2093, 0.25, decay=0.09, harmonics=(1.0, 0.5, 0.25)), 0.03, 0.7)
    mix_at(x, lowpass(noise(0.2), 0.5) * env_exp(int(SR * 0.2), 0.06), 0.0, 0.12)
    return x


def shoot_bolt():
    n = int(SR * 0.32)
    crackle = noise(0.32) * (rng.random(n) > 0.55)
    x = crackle * env_exp(n, 0.1) * 0.9
    mix_at(x, sweep(3200, 240, 0.28, "saw") * env_exp(int(SR * 0.28), 0.07), 0.0, 0.28)
    mix_at(x, sweep(180, 60, 0.3) * env_exp(int(SR * 0.3), 0.12), 0.0, 0.5)
    return x


def hit():
    n = int(SR * 0.08)
    x = lowpass(noise(0.08), 0.25) * env_exp(n, 0.025)
    x += sweep(240, 130, 0.08) * env_exp(n, 0.03) * 0.7
    return x


def enemy_die():
    x = np.zeros(int(SR * 0.2))
    mix_at(x, sweep(620, 140, 0.2, "triangle") * env_exp(int(SR * 0.2), 0.09), 0.0)
    mix_at(x, lowpass(noise(0.15), 0.2) * env_exp(int(SR * 0.15), 0.05), 0.0, 0.4)
    return x


def boss_die():
    x = np.zeros(int(SR * 0.85))
    mix_at(x, sweep(320, 55, 0.8, "triangle") * env_exp(int(SR * 0.8), 0.3), 0.0)
    mix_at(x, explosion(), 0.05, 0.9)
    mix_at(x, note(196, 0.7, decay=0.35), 0.1, 0.6)
    return x


def leak():
    x = np.zeros(int(SR * 0.45))
    for start in (0.0, 0.16):
        mix_at(x, sweep(392, 311, 0.16, "triangle") * env_exp(int(SR * 0.16), 0.1), start, 0.9)
    mix_at(x, sweep(110, 55, 0.4) * env_exp(int(SR * 0.4), 0.15), 0.0, 0.8)
    return x


def place():
    n = int(SR * 0.18)
    x = sweep(150, 70, 0.18) * env_exp(n, 0.07)
    mix_at(x, lowpass(noise(0.1), 0.15) * env_exp(int(SR * 0.1), 0.035), 0.0, 0.8)
    return x


def upgrade():
    x = np.zeros(int(SR * 0.45))
    for i, f in enumerate((523.25, 659.25, 783.99)):
        mix_at(x, note(f, 0.35, decay=0.16), i * 0.09, 0.85)
    return x


def spec_choose():
    x = np.zeros(int(SR * 0.7))
    for i, f in enumerate((659.25, 783.99, 987.77, 1318.5)):
        mix_at(x, note(f, 0.5, decay=0.22), i * 0.1, 0.8)
    return x


def sell():
    x = np.zeros(int(SR * 0.3))
    mix_at(x, note(987.77, 0.22, decay=0.09), 0.0, 0.8)
    mix_at(x, note(1318.5, 0.25, decay=0.12), 0.08, 0.8)
    return x


def wave_start():
    x = np.zeros(int(SR * 0.75))
    for f, gain in ((392.0, 0.55), (523.25, 0.4), (196.0, 0.5)):
        t = t_axis(0.7)
        horn = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t)
                + 0.12 * np.sin(6 * np.pi * f * t))
        swell = np.minimum(t / 0.12, 1.0) * np.exp(-np.maximum(t - 0.35, 0) / 0.18)
        mix_at(x, horn * swell, 0.0, gain)
    return x


def victory():
    x = np.zeros(int(SR * 1.5))
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        mix_at(x, note(f, 0.9, decay=0.4), i * 0.16, 0.9)
    for f in (523.25, 659.25, 783.99):
        mix_at(x, note(f, 0.9, decay=0.5), 0.64, 0.45)
    return x


def defeat():
    x = np.zeros(int(SR * 1.5))
    for i, f in enumerate((440.0, 349.23, 293.66, 220.0)):
        mix_at(x, note(f, 0.8, decay=0.38, harmonics=(1.0, 0.35, 0.1)), i * 0.24, 0.9)
    return x


def ui_click():
    return note(880, 0.07, decay=0.03, harmonics=(1.0, 0.3))


def error():
    n = int(SR * 0.18)
    x = sweep(175, 147, 0.18, "triangle") * np.minimum(np.arange(n) / (SR * 0.01), 1.0)
    return x * np.exp(-np.arange(n) / (SR * 0.12))


# ------------------------------------------------------------------ muzyka

def music_loop():
    """16 s pętli: harfa + pad, Am-F-C-G, 2 takty na akord (60 BPM ćwierćnuta=1 s).

    Renderujemy 32 s i bierzemy drugą połowę, żeby ogony nut
    przechodziły przez granicę pętli bez kliknięcia.
    """
    chords = [
        ([220.0, 261.63, 329.63], 110.0),   # Am
        ([174.61, 220.0, 261.63], 87.31),   # F
        ([196.0, 261.63, 329.63], 130.81),  # C
        ([196.0, 246.94, 293.66], 98.0),    # G
    ]
    melody = [440.0, 523.25, 659.25, 523.25, 440.0, 349.23, 440.0, 523.25,
              523.25, 659.25, 783.99, 659.25, 587.33, 493.88, 587.33, 783.99]
    total = 32.0
    x = np.zeros(int(SR * total))
    for bar in range(8):  # 8 taktów po 4 s = 32 s (2 obiegi progresji)
        chord, bass = chords[bar % 4]
        start = bar * 4.0
        # Pad: miękkie trójdźwięki z powolnym atakiem.
        t = t_axis(4.2)
        swell = np.minimum(t / 0.9, 1.0) * np.exp(-np.maximum(t - 3.2, 0) / 0.7)
        for f in chord:
            pad = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t)
            mix_at(x, pad * swell, start, 0.16)
        mix_at(x, note(bass, 3.6, decay=1.4, harmonics=(1.0, 0.3)), start, 0.55)
        mix_at(x, note(bass * 2, 2.0, decay=0.8, harmonics=(1.0, 0.25)), start + 2.0, 0.3)
        # Arpeggio harfy co 0,5 s.
        pattern = [chord[0] * 2, chord[1] * 2, chord[2] * 2, chord[1] * 2,
                   chord[0] * 2, chord[2] * 2, chord[1] * 2, chord[2] * 2]
        for i, f in enumerate(pattern):
            mix_at(x, note(f, 1.4, decay=0.45), start + i * 0.5, 0.34)
        # Melodia: jedna nuta na sekundę, oktawa wyżej, ciszej.
        for i in range(4):
            f = melody[(bar * 4 + i) % len(melody)]
            mix_at(x, note(f, 1.8, decay=0.7), start + i * 1.0, 0.30)
    loop = x[int(SR * 16):]
    # Mikro-crossfade na styku pętli dla pewności.
    n = int(SR * 0.01)
    loop[:n] = loop[:n] * np.linspace(0.85, 1.0, n) + loop[-n:] * np.linspace(0.15, 0.0, n)
    return loop


SOUNDS = {
    "shoot_archer": (shoot_archer, -10.0),
    "shoot_cannon": (shoot_cannon, -6.0),
    "explosion": (explosion, -7.0),
    "shoot_frost": (shoot_frost, -11.0),
    "shoot_bolt": (shoot_bolt, -8.0),
    "hit": (hit, -16.0),
    "enemy_die": (enemy_die, -12.0),
    "boss_die": (boss_die, -5.0),
    "leak": (leak, -7.0),
    "place": (place, -8.0),
    "upgrade": (upgrade, -8.0),
    "spec_choose": (spec_choose, -8.0),
    "sell": (sell, -10.0),
    "wave_start": (wave_start, -8.0),
    "victory": (victory, -6.0),
    "defeat": (defeat, -7.0),
    "ui_click": (ui_click, -14.0),
    "error": (error, -12.0),
    "music_loop": (music_loop, -13.0),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    print(f"{'plik':<18} {'długość':>8} {'peak dBFS':>10} {'RMS dBFS':>9} {'rozmiar':>9}")
    for name, (fn, target_peak_db) in SOUNDS.items():
        x = fn().astype(np.float64)
        if name != "music_loop":
            x = fade(x)
        peak = np.max(np.abs(x))
        x *= (10 ** (target_peak_db / 20.0)) / peak
        peak_db = 20 * math.log10(np.max(np.abs(x)))
        rms_db = 20 * math.log10(np.sqrt(np.mean(x ** 2)))
        pcm = np.clip(x, -1.0, 1.0)
        frames = struct.pack("<%dh" % len(pcm), *(int(v * 32767) for v in pcm))
        path = os.path.join(OUT, name + ".wav")
        with wave.open(path, "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(SR)
            wav.writeframes(frames)
        print(f"{name + '.wav':<18} {len(x) / SR:>7.2f}s {peak_db:>10.1f} "
              f"{rms_db:>9.1f} {os.path.getsize(path) / 1024:>7.0f}K")


if __name__ == "__main__":
    main()
