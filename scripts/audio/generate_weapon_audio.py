"""Generate original VANTA FRONT ARC-7 and footstep audio sources.

Every sound is synthesized from sine partials, swept oscillators and
deterministic pseudo-noise. No samples, recordings or third-party audio are
used. Outputs are 48 kHz mono 16-bit WAV files under assets/audio/weapons/,
peak-normalized to about -3 dBFS so several voices can mix without clipping.

These are source assets only. Nothing is uploaded to Roblox until the owner
approves them; asset IDs stay 0 in src/client/GameAudio.luau and the game is
honestly silent until they are registered.

Run from the repository root:
  python scripts/audio/generate_weapon_audio.py
"""

from __future__ import annotations

import hashlib
import json
import math
import os
import struct
import wave

RATE = 48000
PEAK = 0.7  # about -3.1 dBFS, leaves headroom for concurrent voices
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "weapons")
TAU = math.pi * 2


def noise_stream(seed: int):
    """Deterministic value in [-1, 1] (LCG, stable across Python versions)."""
    state = seed & 0x7FFFFFFF
    while True:
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        yield state / 0x3FFFFFFF - 1.0


class LowPass:
    def __init__(self, cutoff: float) -> None:
        self.a = 1.0 - math.exp(-TAU * cutoff / RATE)
        self.y = 0.0

    def __call__(self, x: float) -> float:
        self.y += (x - self.y) * self.a
        return self.y


def env(t: float, attack: float, tau: float) -> float:
    if t < 0:
        return 0.0
    rise = min(1.0, t / attack) if attack > 0 else 1.0
    return rise * math.exp(-t / tau)


def write(path: str, samples: list[float]) -> dict:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max((abs(v) for v in samples), default=0.0)
    scale = PEAK / peak if peak > 0 else 1.0
    frames = bytearray()
    for value in samples:
        frames += struct.pack("<h", int(max(-1.0, min(1.0, value * scale)) * 32767))
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(bytes(frames))
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    record = {
        "path": os.path.relpath(path, ROOT).replace("\\", "/"),
        "seconds": round(len(samples) / RATE, 3),
        "rawPeak": round(peak, 4),
        "sha256": digest,
    }
    print(f"wrote {record['path']}  {record['seconds']:.2f}s  peak={peak:.3f}")
    return record


# --- ARC-7 weapon cues -------------------------------------------------------


def shot(seed: int, world: bool) -> list[float]:
    duration = 0.66 if world else 0.5
    count = int(RATE * duration)
    noise = noise_stream(seed)
    texture = LowPass(820 if world else 2100)
    tail = LowPass(620 if world else 1350)
    out: list[float] = []
    body_phase = 0.0
    sub_phase = 0.0
    harm_phase = 0.0
    for i in range(count):
        t = i / RATE
        x = next(noise)
        transient = x * env(t, 0.0004, 0.0055) * (0.55 if world else 1.0)
        ping = math.sin(TAU * (1450 if world else 2450) * t) * env(t, 0.0005, 0.014) * (0.22 if world else 0.4)
        freq = 62 + 108 * math.exp(-t * 6.5)
        body_phase += TAU * freq / RATE
        sub_phase += TAU * 52 / RATE
        harm_phase += TAU * (freq * 2.03) / RATE
        body = math.sin(body_phase) * env(t, 0.0008, 0.085) * 0.9
        body += math.sin(harm_phase + 0.6) * env(t, 0.001, 0.05) * 0.26
        body += math.sin(sub_phase) * env(t, 0.001, 0.13) * 0.34
        tex = texture(x) * env(t, 0.001, 0.032) * 0.55
        space = tail(x) * env(t, 0.002, 0.17 if world else 0.105) * (0.65 if world else 0.5)
        out.append(transient + ping + body + tex + space)
    # Short tail fade to avoid a click at the end of the file.
    fade = int(RATE * 0.012)
    for i in range(fade):
        out[-1 - i] *= i / fade
    return out


def reload_click(seed: int, freq: float, tau: float, duration: float, thump: float = 0.0) -> list[float]:
    count = int(RATE * duration)
    noise = noise_stream(seed)
    band = LowPass(4200)
    out: list[float] = []
    phase = 0.0
    low_phase = 0.0
    for i in range(count):
        t = i / RATE
        x = next(noise)
        phase += TAU * freq / RATE
        low_phase += TAU * 72 / RATE
        click = band(x) * env(t, 0.0003, 0.006) * 0.9
        ring = math.sin(phase) * env(t, 0.0005, tau) * 0.5
        low = math.sin(low_phase) * env(t, 0.001, 0.05) * thump
        out.append(click + ring + low)
    fade = int(RATE * 0.01)
    for i in range(fade):
        out[-1 - i] *= i / fade
    return out


def reload_slide(seed: int, rising: bool, duration: float = 0.2) -> list[float]:
    count = int(RATE * duration)
    noise = noise_stream(seed)
    band = LowPass(2600)
    out: list[float] = []
    for i in range(count):
        t = i / RATE
        u = t / duration
        shape = math.sin(math.pi * u) ** 1.4
        motion = u if rising else 1 - u
        out.append(band(next(noise)) * shape * (0.35 + 0.5 * motion))
    return out


def merge(*layers: list[float]) -> list[float]:
    length = max((len(layer) for layer in layers), default=0)
    out = [0.0] * length
    for layer in layers:
        for i, value in enumerate(layer):
            out[i] += value
    return out


def delayed(layer: list[float], seconds: float, gain: float = 1.0) -> list[float]:
    offset = int(RATE * seconds)
    return [0.0] * offset + [value * gain for value in layer]


def cloth(seed: int, duration: float, cutoff: float) -> list[float]:
    count = int(RATE * duration)
    noise = noise_stream(seed)
    low = LowPass(cutoff)
    out: list[float] = []
    for i in range(count):
        t = i / RATE
        u = t / duration
        out.append(low(next(noise)) * math.sin(math.pi * u) ** 2 * 0.5)
    return out


def equip() -> list[float]:
    return merge(
        cloth(9101, 0.3, 900),
        delayed(reload_click(9102, 1150, 0.02, 0.08), 0.05),
        delayed(reload_click(9103, 720, 0.03, 0.1, 0.4), 0.17),
    )


def aim_in() -> list[float]:
    return merge(cloth(9201, 0.16, 1400), delayed(reload_click(9202, 1600, 0.012, 0.05), 0.09))


def aim_out() -> list[float]:
    return merge(cloth(9211, 0.18, 1100), delayed(reload_click(9212, 900, 0.014, 0.05), 0.03))


def inspect() -> list[float]:
    return merge(
        reload_click(9301, 1300, 0.02, 0.09),
        delayed(cloth(9302, 0.34, 1500), 0.06),
        delayed(reload_click(9303, 980, 0.025, 0.1), 0.32),
        delayed(cloth(9304, 0.26, 1200), 0.44),
        delayed(reload_click(9305, 1750, 0.018, 0.08), 0.72),
        delayed(reload_click(9306, 820, 0.03, 0.12, 0.3), 0.92),
    )


# --- Footsteps --------------------------------------------------------------


def footstep(seed: int, surface: str) -> list[float]:
    duration = 0.3 if surface in ("Metal", "Water") else 0.2
    count = int(RATE * duration)
    noise = noise_stream(seed)
    if surface == "Grass":
        low = LowPass(2600)
    elif surface == "Water":
        low = LowPass(5200)
    elif surface == "Metal":
        low = LowPass(3600)
    else:
        low = LowPass(1600)
    out: list[float] = []
    phase = 0.0
    ring_phase = 0.0
    for i in range(count):
        t = i / RATE
        x = next(noise)
        base = 96 if surface in ("Concrete", "Default") else 130
        if surface == "Wood":
            base = 150
        if surface == "Metal":
            base = 210
        phase += TAU * (base * math.exp(-t * 8) + base * 0.55) / RATE
        thud = math.sin(phase) * env(t, 0.0008, 0.045 if surface != "Metal" else 0.07) * 0.85
        grit = low(x) * env(t, 0.001, 0.035 if surface != "Grass" else 0.06) * 0.7
        tone = 0.0
        if surface == "Metal":
            ring_phase += TAU * 1180 / RATE
            tone = (
                math.sin(ring_phase) * env(t, 0.0005, 0.11) * 0.4
                + math.sin(ring_phase * 1.62) * env(t, 0.0005, 0.07) * 0.18
            )
        if surface == "Water":
            splash = low(x) * env(t, 0.001, 0.1) * 0.9
            droplet = math.sin(TAU * (620 + 380 * math.sin(TAU * 9 * t)) * t) * env(t, 0.002, 0.05) * 0.2
            tone = splash + droplet
        out.append(thud + grit + tone)
    fade = int(RATE * 0.01)
    for i in range(fade):
        out[-1 - i] *= i / fade
    return out


def main() -> None:
    records: list[dict] = []

    def save(relative: str, samples: list[float]) -> None:
        records.append(write(os.path.join(OUT, relative), samples))

    for variant in range(1, 4):
        save(f"arc7/vf_sfx_ar_arc7_fire_local_v001_{variant:02d}.wav", shot(1000 + variant * 37, False))
    for variant in range(1, 3):
        save(f"arc7/vf_sfx_ar_arc7_fire_world_v001_{variant:02d}.wav", shot(2000 + variant * 53, True))

    save("arc7/vf_sfx_ar_arc7_reload_start_v001_01.wav", reload_click(3101, 1450, 0.018, 0.07, 0.25))
    save("arc7/vf_sfx_ar_arc7_reload_magout_v001_01.wav", merge(reload_slide(3102, False), reload_click(3103, 900, 0.02, 0.08, 0.3)))
    save("arc7/vf_sfx_ar_arc7_reload_magin_v001_01.wav", merge(reload_slide(3104, True), delayed(reload_click(3105, 1100, 0.02, 0.08), 0.14, 0.7)))
    save("arc7/vf_sfx_ar_arc7_reload_seat_v001_01.wav", merge(reload_click(3106, 760, 0.03, 0.12, 0.6), delayed(reload_click(3107, 1700, 0.01, 0.05), 0.015, 0.5)))

    save("arc7/vf_sfx_ar_arc7_equip_v001_01.wav", equip())
    save("arc7/vf_sfx_ar_arc7_aim_in_v001_01.wav", aim_in())
    save("arc7/vf_sfx_ar_arc7_aim_out_v001_01.wav", aim_out())
    save("arc7/vf_sfx_ar_arc7_inspect_v001_01.wav", inspect())

    for surface in ("Concrete", "Metal", "Grass", "Wood", "Water", "Default"):
        variants = 1 if surface == "Water" else 2
        for variant in range(1, variants + 1):
            save(
                f"footsteps/vf_sfx_step_{surface.lower()}_v001_{variant:02d}.wav",
                footstep(4000 + variant * 71 + len(surface) * 13, surface),
            )

    manifest = {
        "generator": "scripts/audio/generate_weapon_audio.py",
        "owner": "error302 Studios",
        "license": "Original work, generated procedurally by this repository",
        "rate": RATE,
        "channels": 1,
        "peakTarget": PEAK,
        "note": "Source assets only. No Roblox asset IDs exist; the runtime table keeps ids at 0 until upload.",
        "files": records,
    }
    path = os.path.join(OUT, "manifest.json")
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, indent=2)
        handle.write("\n")
    print(f"wrote {os.path.relpath(path, ROOT)}  {len(records)} files")


if __name__ == "__main__":
    main()
