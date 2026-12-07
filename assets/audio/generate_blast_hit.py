"""Generate the enemy-hit blast without changing the other sound effects."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
DURATION = 0.32
rng = random.Random(284)
low_noise = 0.0
phase = 0.0
samples = []
for i in range(round(RATE * DURATION)):
    t = i / RATE
    noise = rng.uniform(-1, 1)
    low_noise += 0.14 * (noise - low_noise)
    frequency = 48 + 95 * math.exp(-t * 20)
    phase += 2 * math.pi * frequency / RATE
    thump = math.sin(phase) * math.exp(-t * 13)
    crack = noise * math.exp(-t * 32)
    rumble = low_noise * math.exp(-t * 9)
    fade = min(1.0, t / 0.003) * min(1.0, (DURATION - t) / 0.025)
    value = (0.52 * thump + 0.22 * crack + 0.60 * rumble) * fade * 0.38
    samples.append(max(-1.0, min(1.0, value)))
out = Path(__file__).parent / 'sfx' / 'kill.wav'
with wave.open(str(out), 'wb') as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(b''.join(struct.pack('<h', round(x * 32767)) for x in samples))
print('Generated', out)
