"""Makes assets/audio/note_00.wav .. note_14.wav: a soft marimba tone on a
C major pentatonic scale (C D E G A, three octaves from C4). Any order of
these notes sounds pleasant, so clearing arrows plays a little tune.

    python3 tool/audio/make_notes.py
"""
import math, struct, wave, pathlib

RATE = 22050
SECONDS = 0.55
OUT = pathlib.Path(__file__).resolve().parents[2] / 'assets' / 'audio'
STEPS = [0, 2, 4, 7, 9]  # semitones above C


def freq(i):
    octave, step = divmod(i, 5)
    midi = 60 + 12 * octave + STEPS[step]
    return 440.0 * 2 ** ((midi - 69) / 12)


def note(f):
    n = int(RATE * SECONDS)
    out = []
    for k in range(n):
        t = k / RATE
        attack = min(1.0, t / 0.004)
        body = math.exp(-t * 7.5) * math.sin(2 * math.pi * f * t)
        bar = 0.28 * math.exp(-t * 22) * math.sin(2 * math.pi * f * 4.0 * t)
        ping = 0.10 * math.exp(-t * 45) * math.sin(2 * math.pi * f * 9.9 * t)
        fade = min(1.0, (SECONDS - t) / 0.05)
        out.append(attack * fade * (body + bar + ping))
    peak = max(abs(v) for v in out)
    return [v / peak * 0.8 for v in out]


for i in range(15):
    samples = note(freq(i))
    with wave.open(str(OUT / f'note_{i:02d}.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(v * 32767)) for v in samples))
print('ok', OUT)
