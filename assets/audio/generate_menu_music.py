"""Generate original seamless menu loops with NumPy and FFmpeg."""
from pathlib import Path
import numpy as np
import wave, subprocess, sys
FFMPEG = sys.argv[1] if len(sys.argv) > 1 else "ffmpeg"
RATE = 22050
OUT = Path(__file__).parent / "bgm"
rng = np.random.default_rng(1969)
def render(name, bpm, kind):
    beat = 60 / bpm
    duration = beat * 32
    size = round(duration * RATE)
    mix = np.zeros(size)
    def add(start, samples):
        idx = (round(start * RATE) + np.arange(len(samples))) % size
        np.add.at(mix, idx, samples)
    def tone(b, midi, length, volume, attack=0.02, decay=2):
        t = np.arange(round(length * RATE)) / RATE
        f = 440 * 2 ** ((midi - 69) / 12)
        env = np.minimum(1, t / attack) * np.exp(-t * decay) * np.minimum(1, (length-t)/0.12)
        wave = np.sin(2*np.pi*f*t) + .23*np.sin(4*np.pi*f*t) + .07*np.sin(6*np.pi*f*t)
        add(b*beat, volume * env * wave)
    def drum(b, strength):
        t = np.arange(round(.38 * RATE)) / RATE
        signal = np.sin(2*np.pi*(43*t + 21*(1-np.exp(-20*t))/20))*np.exp(-t*13)
        add(b*beat, strength*signal)
    if kind == "title":
        for bar, root in enumerate([38, 34, 36, 33, 38, 34, 36, 33]):
            b=bar*4
            for interval in [0,7,12]: tone(b, root+interval, 3.8*beat, .06, .32, .35)
            tone(b+1.5, root+24, 1.3*beat, .045, .04, 1.8)
            drum(b, .19)
    else:
        hook=[(0,69),(.5,72),(1,76),(1.5,72),(2,69),(3,67),(3.5,69)]
        for bar, root in enumerate([45,41,43,40,45,41,43,40]):
            b=bar*4
            for offset, pitch in hook: tone(b+offset, pitch, .31, .075, .008, 5)
            for offset in [0,1.5,2,3.5]: tone(b+offset, root, .35, .09, .01, 3.2)
            for offset in [0,1,2,3]: drum(b+offset, .14)
            for offset in [1,3]:
                t=np.arange(round(.09*RATE))/RATE
                add((b+offset)*beat, .045*rng.standard_normal(len(t))*np.exp(-t*32))
    mix *= .65/max(.65,float(np.max(np.abs(mix))))
    wav = OUT/(name+"_temp.wav")
    with wave.open(str(wav), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((np.clip(mix, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run([FFMPEG, "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3", str(OUT/(name+".ogg"))], check=True)
    wav.unlink()
    print(name, duration, "seconds")
render("title", 80, "title")
render("selection", 120, "selection")
