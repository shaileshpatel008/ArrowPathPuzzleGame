"""Checks every translation against en_us.dart: same keys, same @placeholders.

    python3 tool/i18n/check_translations.py
"""
import glob
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
DIR = os.path.join(ROOT, 'lib', 'app', 'core', 'translations')
ENTRY = re.compile(r"'([A-Za-z0-9_]+)'\s*:\s*(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")", re.S)
PH = re.compile(r'@[a-z]+')


def load(path):
    text = open(path, encoding='utf-8').read()
    return {m.group(1): (m.group(2) if m.group(2) is not None else m.group(3)) for m in ENTRY.finditer(text)}


def main():
    en = load(os.path.join(DIR, 'en_us.dart'))
    ok = True
    for path in sorted(glob.glob(os.path.join(DIR, '*.dart'))):
        name = os.path.basename(path)
        if name in ('en_us.dart', 'app_translations.dart'):
            continue
        tr = load(path)
        missing = sorted(set(en) - set(tr))
        extra = sorted(set(tr) - set(en))
        bad = [k for k in en if k in tr and sorted(PH.findall(en[k])) != sorted(PH.findall(tr[k]))]
        status = 'OK' if not (missing or extra or bad) else 'PROBLEMS'
        print(f'{name}: {len(tr)}/{len(en)} keys {status}')
        for label, items in (('missing', missing), ('extra', extra), ('placeholders', bad)):
            if items:
                ok = False
                print(f'  {label}: {items}')
    sys.exit(0 if ok else 1)


if __name__ == '__main__':
    main()
