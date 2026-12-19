"""Generate original VANTA FRONT menu audio sources (MENU-07).

All sounds are synthesized from sine partials and deterministic pseudo-noise.
No samples, recordings or third-party audio are used. Outputs are 22050 Hz
mono 16-bit WAV files under assets/audio/menu/. They are source assets only:
nothing is uploaded to Roblox until the owner approves them and asset IDs are
added to src/shared/Config/BrandAssets.luau and docs/ASSET_REGISTER.csv.

Run from the repository root:
  python scripts/audio/generate_menu_audio.py
"""

from __future__ import annotations

import math
import os
import struct
import wave

RATE = 22050
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "menu")

TAU = math.pi * 2


def noise(seed: int) -> float:
    """Deterministic value in [-1, 1] (LCG, stable across Python versions)."""
    seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
    return (seed / 0x3FFFFFFF) - 1.0


def env(t: float, duration: float, attack: float, release: float) -> float:
    if t < 0 or t > duration:
        return 0.0
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = min(1.0, (duration - t) / release) if release > 0 else 1.0
    return a * r


def write(name: str, duration: float, fn) -> None:
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    frames = int(RATE * duration)
    peak = 0.0
    samples = []
    for i in range(frames):
        t = i / RATE
        value = fn(t, duration, i)
        samples.append(value)
        peak = max(peak, abs(value))
    scale = 0.86 / peak if peak > 0 else 1.0
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v * scale)) * 32767)) for v in samples)
        handle.writeframes(data)
    print(f"wrote {os.path.relpath(path, ROOT)}  {duration:.2f}s  peak={peak:.3f}")


def intro(t: float, d: float, i: int) -> float:
    # Original two-note studio signature: low pulse, rising fifth, shimmer tail.
    rise = min(1.0, t / 0.9)
    root = 110.0 * (1.0 + 0.5 * rise * rise)
    fifth = root * 1.5
    third = root * 2.0
    body = math.sin(TAU * root * t) * 0.45
    body += math.sin(TAU * fifth * t) * 0.28 * env(t, d, 0.4, 0.7)
    body += math.sin(TAU * third * t + 0.6) * 0.16 * env(t, d, 0.6, 0.8)
    shimmer = math.sin(TAU * 880.0 * t + math.sin(TAU * 3.1 * t) * 0.5) * 0.06 * env(t, d, 0.2, 1.0)
    thump = math.sin(TAU * 55.0 * t) * 0.55 * math.exp(-t * 7.0)
    return (body + shimmer + thump) * env(t, d, 0.06, 0.55)


def ambience(t: float, d: float, i: int) -> float:
    # Loopable low facility drone: whole-cycle partials over 6 s plus airy noise.
    n = noise(i + 77)
    drone = math.sin(TAU * 55.0 * t) * 0.32
    drone += math.sin(TAU * 82.5 * t + 0.4) * 0.16
    drone += math.sin(TAU * 110.0 * t + math.sin(TAU * (1 / d) * t) * 0.8) * 0.1
    air = n * 0.03 * (0.6 + 0.4 * math.sin(TAU * 2 * t / d))
    hum = math.sin(TAU * 220.0 * t) * 0.03 * (0.5 + 0.5 * math.sin(TAU * 3 * t / d))
    return drone + air + hum


def hover(t: float, d: float, i: int) -> float:
    return math.sin(TAU * 1320.0 * t) * 0.5 * env(t, d, 0.004, 0.045) + noise(i + 5) * 0.05 * env(t, d, 0.001, 0.03)


def confirm(t: float, d: float, i: int) -> float:
    a = math.sin(TAU * 660.0 * t) * 0.45
    b = math.sin(TAU * 990.0 * t) * 0.35 * env(t - 0.06, d, 0.01, 0.09)
    return (a + b) * env(t, d, 0.008, 0.07)


def back(t: float, d: float, i: int) -> float:
    return (math.sin(TAU * 520.0 * t) * 0.4 + math.sin(TAU * 390.0 * t) * 0.3 * env(t - 0.05, d, 0.01, 0.08)) * env(t, d, 0.008, 0.06)


def queue(t: float, d: float, i: int) -> float:
    pulse = (1.0 if (t % 0.16) < 0.05 else 0.0)
    return math.sin(TAU * 740.0 * t) * 0.35 * pulse * env(t, d, 0.01, 0.1)


def deploy(t: float, d: float, i: int) -> float:
    # Riser into a soft low thump for match deployment.
    u = min(1.0, t / 0.8)
    f = 180.0 + 520.0 * u * u
    riser = math.sin(TAU * f * t) * 0.25 * u
    air = noise(i + 11) * 0.08 * u
    thump = math.sin(TAU * 70.0 * (t - 0.82)) * 0.7 * math.exp(-max(0.0, t - 0.82) * 9.0) if t >= 0.82 else 0.0
    return (riser + air + thump) * env(t, d, 0.03, 0.25)


def main() -> None:
    write("intro_signature.wav", 2.0, intro)
    write("menu_ambience.wav", 6.0, ambience)
    write("ui_hover.wav", 0.07, hover)
    write("ui_confirm.wav", 0.2, confirm)
    write("ui_back.wav", 0.16, back)
    write("queue_pulse.wav", 0.5, queue)
    write("deploy_riser.wav", 1.25, deploy)


if __name__ == "__main__":
    main()
