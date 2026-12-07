"""Create the original battle loop. Requires numpy and soundfile only to regenerate."""
from pathlib import Path
import numpy as np
import soundfile as sf

RATE = 44100
BPM = 120
BEAT = 60.0 / BPM
LENGTH = 16 * BEAT  # Four bars, exactly eight seconds.
COUNT = round(RATE * LENGTH)
rng = np.random.default_rng(2026)
mix = np.zeros(COUNT, dtype=np.float64)


def add(start, samples):
    indices = (round(start * RATE) + np.arange(len(samples))) % COUNT
    np.add.at(mix, indices, samples)


def note(beat, midi, duration, volume, voice):
    t = np.arange(round(duration * RATE)) / RATE
    frequency = 440.0 * 2.0 ** ((midi - 69) / 12.0)
    phase = 2.0 * np.pi * frequency * t
    attack = np.minimum(1.0, t / 0.012)
    release = np.minimum(1.0, (duration - t) / 0.065)
    envelope = attack * release * np.exp(-t * (3.8 if voice == 'lead' else 2.1))
    if voice == 'lead':
        wave = 0.75 * np.sin(phase) + 0.2 * np.sin(phase * 2) + 0.05 * np.sin(phase * 3)
    else:
        wave = 0.85 * np.sin(phase) + 0.15 * np.sin(phase * 2)
    add(beat * BEAT, volume * envelope * wave)


def guitar(beat, midi, duration, volume):
    """A short plucked-string tone, synthesized without samples."""
    frequency = 440.0 * 2.0 ** ((midi - 69) / 12.0)
    period = max(2, round(RATE / frequency))
    excitation = rng.uniform(-1.0, 1.0, period)
    signal = np.empty(round(duration * RATE), dtype=np.float64)
    signal[:period] = excitation
    for i in range(period, len(signal)):
        signal[i] = 0.993 * (signal[i - period] + signal[i - period + 1]) * 0.5
    t = np.arange(len(signal)) / RATE
    envelope = np.minimum(1.0, t / 0.006) * np.minimum(1.0, (duration - t) / 0.07)
    add(beat * BEAT, volume * signal * envelope)


def drum(beat, kind):
    duration = {'kick': 0.23, 'snare': 0.13, 'hat': 0.045}[kind]
    t = np.arange(round(duration * RATE)) / RATE
    if kind == 'kick':
        phase = 2 * np.pi * (48 * t + 16 * (1 - np.exp(-28 * t)) / 28)
        samples = 0.48 * np.sin(phase) * np.exp(-t * 16)
        samples += 0.08 * rng.standard_normal(len(t)) * np.exp(-t * 110)
    elif kind == 'snare':
        samples = 0.10 * rng.standard_normal(len(t)) * np.exp(-t * 28)
        samples += 0.08 * np.sin(2 * np.pi * 185 * t) * np.exp(-t * 30)
    else:
        noise = rng.standard_normal(len(t))
        samples = 0.045 * np.concatenate(([0.0], np.diff(noise))) * np.exp(-t * 90)
    add(beat * BEAT, samples)


# A small, repeated minor-key hook; the last bar answers the first three.
hook = [(0, 76), (0.5, 79), (1, 81), (1.5, 79), (2, 76), (3, 74), (3.5, 76)]
for bar in range(4):
    for offset, pitch in hook:
        if bar == 3 and offset == 3.5:
            pitch = 71
        guitar(bar * 4 + offset, pitch, 0.34, 0.30)
    root = [40, 36, 38, 35][bar]
    for offset in [0, 1.5, 2, 3.5]:
        note(bar * 4 + offset, root + (7 if offset == 3.5 else 0), 0.27, 0.18, 'bass')
    # Syncopated guitar chords accompany the guitar melody.
    for offset in [0.5, 1.5, 2.5, 3.5]:
        for string_index, interval in enumerate([12, 19, 24]):
            guitar(bar * 4 + offset + string_index * 0.025, root + interval, 0.30, 0.11)
    for offset in [0, 1, 2, 3]:
        drum(bar * 4 + offset, 'kick')
    for offset in [1, 3]:
        drum(bar * 4 + offset, 'snare')
    for offset in np.arange(0, 4, 0.5):
        drum(bar * 4 + float(offset), 'hat')

# Leave generous headroom for the existing sound effects.
mix *= 0.58 / max(0.58, float(np.max(np.abs(mix))))
out = Path(__file__).parent / 'bgm' / 'battle.ogg'
sf.write(out, mix, RATE, format='OGG', subtype='VORBIS')
print(f'{out}: {LENGTH:.1f}s, peak {np.max(np.abs(mix)):.3f}, {out.stat().st_size} bytes')
