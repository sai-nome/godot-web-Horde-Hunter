"""Generate replaceable, original placeholder WAV cues without external samples."""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).parent / 'sfx'
OUT.mkdir(exist_ok=True)
RATE = 22050
# name: duration, pitch start/end, noise, waveform/chord
PROFILES = {
    'attack': (.10, 1250, 240, .42, 'sine'),
    'kill': (.09, 600, 300, .12, 'triangle'),
    'explosion': (.32, 120, 35, .65, 'sine'),
    'chain': (.20, 220, 80, .48, 'sine'),
    'mass30': (.22, 320, 450, .07, 'chord'),
    'mass50': (.32, 300, 520, .10, 'chord'),
    'mass100': (.48, 350, 620, .08, 'chord'),
    'mass150': (.65, 280, 720, .12, 'chord'),
    'hit': (.18, 230, 65, .35, 'triangle'),
    'level': (.34, 360, 700, .02, 'chord'),
    'select': (.13, 420, 650, .02, 'sine'),
    'horde': (.42, 150, 300, .18, 'chord'),
    'final': (.48, 220, 480, .15, 'chord'),
    'timeout': (.55, 340, 540, .02, 'chord'),
    'gameover': (.55, 300, 90, .08, 'triangle'),
}
for index, (name, (duration, f0, f1, noise, shape)) in enumerate(PROFILES.items()):
    rng = random.Random(index)
    n = int(duration * RATE)
    phase = 0.0
    samples = []
    for i in range(n):
        t = i / max(1, n - 1)
        frequency = f0 * ((f1 / f0) ** t)
        phase += 2 * math.pi * frequency / RATE
        if shape == 'chord':
            tonal = (math.sin(phase) + .42 * math.sin(phase * 1.25) + .3 * math.sin(phase * 1.5)) / 1.72
        elif shape == 'triangle':
            tonal = 2 / math.pi * math.asin(math.sin(phase))
        else:
            tonal = math.sin(phase)
        envelope = min(1.0, t * 80) * (1 - t) ** (1.3 if shape == 'chord' else 2.1)
        # Four simultaneous voices remain below full scale even at 100% bus volume.
        samples.append(max(-1.0, min(1.0, ((1 - noise) * tonal + noise * rng.uniform(-1, 1)) * envelope)) * .20)
    with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b''.join(struct.pack('<h', round(x * 32767)) for x in samples))
