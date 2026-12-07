"""Generate the upgrade selection stinger, without changing other effects."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
DURATION = 0.55
rng = random.Random(708)
samples = []
for i in range(round(RATE * DURATION)):
    t = i / RATE
    signal = 0.0
    for onset, frequency in [(0.0, 523.25), (0.075, 659.25), (0.15, 783.99), (0.23, 1046.5)]:
        local = t - onset
        if local >= 0:
            envelope = min(1.0, local / 0.008) * math.exp(-local * 7.0)
            signal += envelope * (math.sin(2 * math.pi * frequency * local) + 0.24 * math.sin(4 * math.pi * frequency * local)) * 0.14
    sparkle = rng.uniform(-1, 1) * math.exp(-t * 24) * 0.035
    fade = min(1.0, (DURATION - t) / 0.04)
    samples.append(max(-0.8, min(0.8, (signal + sparkle) * fade)))
out = Path(__file__).parent / 'sfx' / 'select.wav'
with wave.open(str(out), 'wb') as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(b''.join(struct.pack('<h', round(x * 32767)) for x in samples))
print('Generated', out)
