#!/usr/bin/env python3
"""Film the promo videos from the real app, with the game's own sounds.

    python3 tool/promo/make_promos.py            # all 8
    python3 tool/promo/make_promos.py 01 05      # just some (id prefixes)

Needs flutter, ffmpeg and numpy (plus fonts-noto-core / -color-emoji on Linux
for the emoji). Output: marketing/promo/<id>.mp4 + <id>.cover.png (not in git).
Captions for every platform: marketing/PROMO_VIDEOS.md.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tool', 'reels'))
from make_reels import RATE, mix  # noqa: E402

OUT = os.path.join(ROOT, 'marketing', 'promo')


def main():
    src = open(os.path.join(ROOT, 'tool', 'promo', 'promo_test.dart')).read()
    ids = re.findall(r"^  '(\d\d_[a-z_]+)': \(", src, re.M)
    wanted = sys.argv[1:]
    if wanted:
        ids = [i for i in ids if any(i.startswith(w) for w in wanted)]
    if not ids:
        sys.exit('No videos match ' + ' '.join(wanted))
    os.makedirs(OUT, exist_ok=True)
    work = tempfile.mkdtemp(prefix='promo_')
    env = dict(os.environ, PROMO_OUT=work, PROMO_IDS=','.join(ids))
    subprocess.run(['flutter', 'test', '--no-pub', 'tool/promo/promo_test.dart',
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
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error',
                        '-i', os.path.join(work, i + '.video.mp4'), '-i', wav,
                        '-c:v', 'copy', '-c:a', 'aac', '-b:a', '160k', '-shortest',
                        '-movflags', '+faststart', os.path.join(OUT, i + '.mp4')],
                       check=True)
        shutil.copy(os.path.join(work, i + '.cover.png'), os.path.join(OUT, i + '.cover.png'))
        print('✓', os.path.join('marketing', 'promo', i + '.mp4'))
    shutil.rmtree(work, ignore_errors=True)


if __name__ == '__main__':
    main()
