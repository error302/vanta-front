"""Undertow. Render the original 24-bar Vanta Front lobby audition offline."""
from pathlib import Path
import wave

import numpy as np
from scipy import signal


SR = 44100
BEAT = 0.75
N = 72 * SR
TAU = np.pi * 2
OUT = Path(__file__).resolve().parents[2] / "docs/evidence/MENU-AUDIO-51"


def time(seconds):
    return np.arange(round(seconds * SR), dtype=np.float64) / SR


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def envelope(t, attack, decay, fade=0.12):
    return (1 - np.exp(-t / attack)) * np.exp(-t / decay) * np.minimum(1, (t[-1] - t) / fade) ** 2


def filter_audio(x, cutoff, kind="low"):
    return signal.sosfilt(signal.butter(2, cutoff, kind, fs=SR, output="sos"), x, axis=0)


def add(track, beat, sound, level, pan=0):
    """Circular placement including anticipation, delay and resonant tails."""
    start = round(beat * BEAT * SR) % N
    samples = sound[:, None] * level * np.sqrt([1 - pan, 1 + pan])
    count = min(len(sound), N - start)
    track[start:start + count] += samples[:count]
    track[:len(sound) - count] += samples[count:]


def render():
    rng = np.random.default_rng(30251)
    bed, bass, mallet, drums, returns = [np.zeros((N, 2), np.float32) for _ in range(5)]

    def air(t, low, high):
        x = filter_audio(rng.normal(size=len(t)), [low, high], "band")
        return x / x.std()

    # The open fifth holds while the upper line slips down a semitone.
    # Long attacks straddle the chord change, including the end of the file.
    voicings = [(42, 49, 56, 61), (42, 49, 55, 59), (38, 45, 52, 56),
                (40, 47, 54, 59), (42, 49, 57, 61), (42, 49, 55, 61)]
    for i in range(12):
        start = 8 * i
        for j, note in enumerate(voicings[i % 6]):
            t = time(9.0)
            f = hz(note)
            swell = np.sin(np.pi * t / t[-1]) ** 1.35
            for side in (-1, 1):
                phase = TAU * f * t * (1 + side * 0.0017) + rng.uniform(0, TAU)
                phase += 0.29 * np.sin(t * (2.8 + j * 0.35))
                tone = np.sin(phase + (0.24 + 0.23 * swell) * np.sin(2 * phase))
                tone += 0.32 * np.sin(2 * phase) + 0.13 * np.sin(5 * phase)
                tone += 0.16 * air(t, 1.92 * f, 2.14 * f)
                add(bed, start - 2, tone * swell, [0.071, 0.052, 0.031, 0.025][j], side * 0.79)

    # A distant breath of filtered noise rises into each change of density.
    for beat in [0, 16, 31.5, 48, 64, 80]:
        t = time(4.9)
        for side in (-1, 1):
            wash = air(t, 190, 570) + 0.22 * air(t, 1600, 4300)
            add(bed, beat - 4.5, wash * np.exp(-abs(t - 3.375) * 1.7)
                * np.sin(np.pi * t / t[-1]), 0.047, side * 0.88)

    # A muted, bowed metal motif. Leave gaps for lobby cues and voices.
    phrase = [(0, 61, 1), (1.5, 55, 0.79), (2, 54, 0.94), (5.75, 49, 0.59)]
    for start, strength in [(0, 0.92), (16, 0.83), (32, 1), (48, 0.66), (64, 1), (80, 0.82)]:
        notes = list(phrase)
        if start in (16, 64):
            notes += [(8.5, 64, 0.7), (10, 61, 0.86), (12.75, 59, 0.46)]
        elif start == 32:
            notes += [(8, 66, 0.57), (9.5, 64, 0.48), (10.5, 61, 0.7)]
        for off, note, weight in notes:
            t = time(3.8)
            phase = TAU * hz(note) * t + 0.22 * np.sin(29 * t) * (1 - np.exp(-1.3 * t))
            body = np.sin(phase + np.exp(-5 * t) * 1.17 * np.sin(phase * 2.005))
            body += 0.42 * np.sin(phase * 1.996) + 0.17 * np.sin(phase * 3.009)
            edge = (0.29 * np.sin(phase * 4.17) + 0.22 * air(t, 800, 2900)) * np.exp(-13 * t)
            sound = (body + edge) * envelope(t, 0.012, 0.76)
            add(mallet, start + off, sound, 0.144 * strength * weight, -0.13 if off == 0 else 0.12)

    for bar in range(24):
        root = [30, 30, 26, 28, 30, 30][bar // 2 % 6]
        intensity = [0.72, 0.9, 1, 0.58, 1, 0.77][bar // 4]
        # F# pedal with subtle overdrive for small speakers. Shift the second
        # accent across the bar rather than playing a continuous arpeggio.
        pulses = [0, 1.5, 2.75] if bar % 2 == 0 else [0, 0.75, 2.5, 3.5]
        if bar in (3, 11, 12, 15, 23):
            pulses = [0, 1.5] if bar != 23 else [0]
        for i, off in enumerate(pulses):
            t = time(0.84 if i == 0 else 0.45)
            phase = TAU * hz(root) * t
            grain = 0.38 * np.sin(phase * 2.01 + 0.26) + 0.24 * np.sin(phase * 3.005)
            pulse = np.tanh(1.64 * (np.sin(phase) + grain + 0.12 * air(t, 90, 330)))
            pulse += 0.27 * np.sin(4 * phase) * np.exp(-8 * t)
            add(bass, bar * 4 + off, pulse * envelope(t, 0.022, 0.56, 0.19),
                intensity * (0.32 if not i else 0.218))
        # Subdued floor drums with staggered, asymmetric metal responses.
        for off, force, pitch in [(0, 1, 52), (2.27, 0.52, 78), (3.02, 0.31, 96)]:
            if off and (bar < 4 or bar in (11, 12, 13, 22, 23) or (off > 3 and bar % 2 == 0)):
                continue
            t = time(1.1)
            phase = TAU * (pitch * t + 1.58 * (1 - np.exp(-52 * t)))
            drum = (np.sin(phase) + 0.42 * np.sin(phase * 1.517) + 0.19 * np.sin(phase * 2.72))
            drum += (air(t, 410, 1160) * 0.39 + air(t, 2700, 6200) * 0.1) * np.exp(-28 * t)
            add(drums, bar * 4 + off, np.tanh(drum) * envelope(t, 0.0018, 0.247),
                force * intensity * 0.52, 0 if not off else rng.uniform(-0.34, 0.34))
        if 4 <= bar < 22 and bar not in (11, 12, 13):
            for off in ([1, 1.75, 3.5] if bar % 2 else [0.75, 2, 2.75]):
                t = time(0.28)
                click = air(t, 1800, 6500) + 0.8 * np.sin(TAU * 847 * t)
                add(drums, bar * 4 + off + rng.uniform(-0.012, 0.012),
                    click * envelope(t, 0.001, 0.036), rng.uniform(0.031, 0.067), rng.uniform(-0.7, 0.7))

    for lag, gain in [(0.75, 0.27), (1.5, 0.15), (2.25, 0.08)]:
        returns += gain * np.roll(mallet[:, ::-1], round(lag * BEAT * SR), axis=0)
    send = mallet + returns * 0.42 + drums * 0.29 + bed * 0.23
    t = time(4.6)
    for ch in range(2):
        impulse = air(t, 230, 4100) * np.exp(-t * 1.72) * (t > 0.048)
        impulse /= np.linalg.norm(impulse)
        room = signal.fftconvolve(send[:, ch], impulse)
        returns[:, ch] += 0.49 * room[:N]
        returns[:len(room) - N, ch] += 0.49 * room[N:]
    mix = bass + bed + drums + mallet + returns
    # Warm up both filters with the tail. This preserves the phase of the
    # ambience and delayed notes as playback rolls back to the first beat.
    mix = filter_audio(np.vstack((mix[-SR:], mix)), 28, "high")
    mix = filter_audio(mix, 12800)[SR:]
    return np.tanh(mix * 1.38) * 0.76


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    pcm = np.rint(render() * 32767).astype("<i2")
    assert pcm.shape == (N, 2)
    with wave.open(str(OUT / "Undertow.wav"), "wb") as file:
        file.setparams((2, 2, SR, N, "NONE", "none"))
        file.writeframes(pcm.tobytes())
