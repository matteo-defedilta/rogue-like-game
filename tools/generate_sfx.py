#!/usr/bin/env python3
"""Genera gli effetti sonori placeholder del prototipo (sintesi procedurale).

Uso:  python3 tools/generate_sfx.py
Scrive file .wav in assets/audio/sfx/. Serve solo numpy.

I suoni sono creati da zero con rumore filtrato e oscillatori: nessun campione
esterno, quindi nessun vincolo di licenza (li rilasciamo come CC0, vedi CREDITS.md).
Per cambiare un suono, modifica la sua funzione e rilancia lo script.
"""
import os
import wave

import numpy as np

RATE = 44100
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = np.random.default_rng(1234)


def t(duration):
    return np.arange(int(RATE * duration)) / RATE


def env(duration, attack=0.005, decay_power=2.0):
    x = t(duration)
    a = np.clip(x / max(attack, 1e-4), 0, 1)
    d = (1 - x / duration) ** decay_power
    return a * d


def noise(duration):
    return rng.uniform(-1, 1, int(RATE * duration))


def lowpass(signal, cutoff):
    """Filtro passa-basso a un polo; cutoff può essere un array (filtro che si apre/chiude)."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), signal.shape)
    alpha = 1 - np.exp(-2 * np.pi * cutoff / RATE)
    out = np.empty_like(signal)
    acc = 0.0
    for i in range(len(signal)):
        acc += alpha[i] * (signal[i] - acc)
        out[i] = acc
    return out


def highpass(signal, cutoff):
    return signal - lowpass(signal, cutoff)


def sweep(f0, f1, duration, shape="sine"):
    x = t(duration)
    freq = np.geomspace(f0, f1, len(x))
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    if shape == "square":
        return np.sign(np.sin(phase))
    if shape == "saw":
        return 2 * ((phase / (2 * np.pi)) % 1) - 1
    if shape == "tri":
        return 2 * np.abs(2 * ((phase / (2 * np.pi)) % 1) - 1) - 1
    return np.sin(phase)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def pad(signal, start):
    return np.concatenate([np.zeros(int(RATE * start)), signal])


def normalize(signal, peak=0.9):
    m = np.max(np.abs(signal))
    return signal / m * peak if m > 0 else signal


def save(name, signal, peak=0.9):
    signal = normalize(signal, peak)
    # Micro dissolvenza finale per evitare "click".
    fade = min(len(signal), int(RATE * 0.01))
    signal[-fade:] *= np.linspace(1, 0, fade)
    data = (signal * 32767).astype("<i2")
    path = os.path.join(OUT_DIR, name + ".wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())
    print("scritto", path)


# --- Suoni -------------------------------------------------------------------

def whoosh(duration, f0, f1, gain=1.0):
    n = noise(duration)
    cut = np.geomspace(f0, f1, len(n))
    e = np.sin(np.pi * np.clip(t(duration) / duration, 0, 1)) ** 1.5
    return bandish(n, cut) * e * gain


def bandish(signal, cutoff):
    return highpass(lowpass(signal, cutoff), np.asarray(cutoff) * 0.35)


def thud(duration, f0, f1, noise_cut=1800.0):
    body = sweep(f0, f1, duration) * env(duration, 0.002, 3)
    crack = lowpass(noise(0.06), noise_cut) * env(0.06, 0.001, 2)
    return mix(body, crack * 0.8)


def build():
    os.makedirs(OUT_DIR, exist_ok=True)
    save("swing", whoosh(0.22, 600, 3500))
    save("swing_heavy", mix(whoosh(0.35, 300, 2500), sweep(120, 60, 0.35) * env(0.35, 0.05) * 0.3))
    save("hit", thud(0.18, 220, 70, 2500))
    save("hit_heavy", mix(thud(0.35, 160, 40, 1600), lowpass(noise(0.3), 600) * env(0.3, 0.002, 2) * 0.8))
    crunch = mix(*[pad(lowpass(noise(0.05), 3000) * env(0.05, 0.001), i * 0.045) for i in range(6)])
    save("part_break", mix(crunch, thud(0.5, 140, 35, 1200), pad(sweep(900, 300, 0.25, "tri") * env(0.25) * 0.25, 0.02)))
    save("dodge", whoosh(0.2, 1200, 5000, 0.8))
    chime = mix(*[pad(sweep(f, f, 0.5) * env(0.5, 0.003, 3), i * 0.06) for i, f in enumerate([880, 1320, 1760])])
    save("perfect_dodge", mix(chime, whoosh(0.2, 2000, 7000, 0.5)), 0.7)
    for level, f in [(1, 330), (2, 440), (3, 660)]:
        blip = sweep(f, f * 1.5, 0.16, "tri") * env(0.16, 0.005, 1.5)
        if level == 3:
            blip = mix(blip, pad(sweep(f * 1.5, f * 2, 0.2, "tri") * env(0.2) * 0.8, 0.08))
        save("charge_%d" % level, blip, 0.55)
    growl_t = t(1.3)
    growl = sweep(110, 70, 1.3, "saw") * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * growl_t))
    growl = lowpass(growl + noise(1.3) * 0.5, np.geomspace(900, 400, len(growl_t))) * env(1.3, 0.15, 1.2)
    save("roar", growl)
    save("snort", lowpass(noise(0.3), 700) * env(0.3, 0.01, 2) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t(0.3))))
    save("charge_start", mix(lowpass(noise(0.5), np.geomspace(300, 1200, int(RATE * 0.5))) * env(0.5, 0.05, 1.5), sweep(90, 140, 0.5, "saw") * env(0.5, 0.05) * 0.3))
    save("crash", mix(thud(0.8, 90, 30, 900), lowpass(noise(0.7), 1500) * env(0.7, 0.002, 2.5), pad(crunch * 0.6, 0.03)))
    save("swipe", mix(whoosh(0.3, 400, 2500), sweep(200, 80, 0.3, "saw") * env(0.3) * 0.15))
    save("dig", mix(*[pad(lowpass(noise(0.08), 900) * env(0.08, 0.005), i * 0.12) for i in range(4)]))
    save("eruption", mix(thud(0.3, 100, 40, 1000), lowpass(noise(0.35), 2200) * env(0.35, 0.003, 2) * 0.6), 0.8)
    save("player_hurt", mix(thud(0.2, 300, 120, 3000), sweep(500, 250, 0.15, "square") * env(0.15) * 0.15), 0.8)
    save("drink", mix(*[pad(sweep(300 + 60 * i, 500 + 60 * i, 0.07) * env(0.07, 0.005), i * 0.16) for i in range(4)]), 0.6)
    save("heal", mix(*[pad(sweep(f, f, 0.35, "tri") * env(0.35, 0.01, 2), i * 0.07) for i, f in enumerate([523, 659, 784])]), 0.55)
    save("denied", sweep(180, 150, 0.15, "square") * env(0.15, 0.005, 1) * 0.5, 0.4)
    save("pickup", mix(sweep(1200, 1200, 0.1, "tri") * env(0.1), pad(sweep(1800, 1800, 0.18, "tri") * env(0.18), 0.06)), 0.5)
    death = mix(sweep(90, 35, 1.8, "saw") * env(1.8, 0.05, 1.0), lowpass(noise(1.8), np.geomspace(800, 150, int(RATE * 1.8))) * env(1.8, 0.05, 1.5))
    save("death", lowpass(death, 900))
    notes = [523, 659, 784, 1047]
    fanfare = mix(*[pad(mix(sweep(f, f, 0.5, "square") * 0.25, sweep(f, f, 0.5, "tri")) * env(0.5, 0.01, 2), i * 0.14) for i, f in enumerate(notes)])
    save("victory", lowpass(fanfare, 4000), 0.6)
    sad = mix(*[pad(sweep(f, f, 0.6, "tri") * env(0.6, 0.01, 2), i * 0.3) for i, f in enumerate([392, 330, 262])])
    save("defeat", sad, 0.6)
    # Aggiungi i suoni nuovi in fondo: il rumore usa un seed fisso, quindi inserirli
    # prima cambierebbe tutti i suoni successivi.
    ring = mix(*[sweep(f, f * 0.98, 0.45, "tri") * env(0.45, 0.001, 3) * g for f, g in [(1250, 1.0), (1870, 0.6), (2930, 0.4)]])
    save("clang", mix(ring, highpass(noise(0.05), 2500) * env(0.05, 0.001) * 0.8), 0.7)


if __name__ == "__main__":
    build()
