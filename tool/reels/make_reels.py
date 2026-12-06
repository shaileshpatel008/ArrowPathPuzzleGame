#!/usr/bin/env python3
"""Render the Instagram reels with the game's own sounds.

    python3 tool/reels/make_reels.py              # all 30
    python3 tool/reels/make_reels.py 01 05 07     # just some (id prefixes)
    python3 tool/reels/make_reels.py launch       # the two launch reels

Needs flutter, ffmpeg and numpy. For the Hindi hooks and the hand emoji install
fonts-noto-core and fonts-noto-color-emoji (Linux) first.
Output: marketing/reels/<id>.mp4 plus <id>.cover.png (not committed).
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
AUDIO = os.path.join(ROOT, 'assets', 'audio')
OUT = os.path.join(ROOT, 'marketing', 'reels')
RATE = 44100
LAUNCH = ['launch_en', 'launch_hi']


def load(name):
    with wave.open(os.path.join(AUDIO, name + '.wav')) as w:
        rate, ch, width = w.getframerate(), w.getnchannels(), w.getsampwidth()
        data = np.frombuffer(w.readframes(w.getnframes()), dtype='<i2')
    data = data.astype(np.float32) / 32768
    if ch > 1:
        data = data.reshape(-1, ch).mean(axis=1)
    if rate != RATE:
        n = int(len(data) * RATE / rate)
        data = np.interp(np.linspace(0, len(data) - 1, n), np.arange(len(data)), data)
    return data.astype(np.float32)


def mix(cues, length):
    n = int((length + .3) * RATE)
    out = np.zeros(n, np.float32)
    cache = {}
    # Soft music bed, faded in and out.
    music = load('music_loop')
    bed = np.tile(music, n // len(music) + 1)[:n] * .22
    fade = int(.6 * RATE)
    bed[:fade] *= np.linspace(0, 1, fade)
    bed[-fade * 2:] *= np.linspace(1, 0, fade * 2)
    out += bed
    for cue in cues:
        s = cache.setdefault(cue['file'], load(cue['file']))
        at = max(0, int(cue['t'] * RATE))
        end = min(n, at + len(s))
        out[at:end] += s[:end - at] * cue['vol']
    peak = np.abs(out).max()
    if peak > .95:
        out *= .95 / peak
    return (out * 32767).astype('<i2')


def main():
    wanted = sys.argv[1:]
    specs = open(os.path.join(ROOT, 'tool', 'reels', 'reel_specs.dart')).read()
    import re
    daily = re.findall(r"ReelSpec\(\s*'([0-9a-z_]+)'", specs)
    groups = {'tool/reels/reels_test.dart': daily,
              'tool/reels/launch_test.dart': LAUNCH}
    if wanted:
        groups = {f: [i for i in g if any(i.startswith(w) for w in wanted)]
                  for f, g in groups.items()}
    else:
        groups['tool/reels/launch_test.dart'] = []
    ids = [i for g in groups.values() for i in g]
    if not ids:
        sys.exit('No reels match ' + ' '.join(wanted))
    os.makedirs(OUT, exist_ok=True)
    work = tempfile.mkdtemp(prefix='reels_')
    for test, group in groups.items():
        if not group:
            continue
        env = dict(os.environ, REEL_OUT=work, REEL_IDS=','.join(group))
        subprocess.run(
            ['flutter', 'test', '--no-pub', test,
             '--concurrency=1', '-r', 'expanded'],
            cwd=ROOT, env=env, check=True)
    for i in ids:
        info = json.load(open(os.path.join(work, i + '.json')))
        wav = os.path.join(work, i + '.wav')
        with wave.open(wav, 'wb') as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(mix(info['sounds'], info['length']).tobytes())
        subprocess.run(
            ['ffmpeg', '-y', '-loglevel', 'error',
             '-i', os.path.join(work, i + '.video.mp4'), '-i', wav,
             '-c:v', 'copy', '-c:a', 'aac', '-b:a', '160k', '-shortest',
             '-movflags', '+faststart', os.path.join(OUT, i + '.mp4')],
            check=True)
        shutil.copy(os.path.join(work, i + '.cover.png'), os.path.join(OUT, i + '.cover.png'))
        print('✓', os.path.join('marketing', 'reels', i + '.mp4'))
    shutil.rmtree(work, ignore_errors=True)


if __name__ == '__main__':
    main()
