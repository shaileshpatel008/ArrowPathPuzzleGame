"""Builds the 512x512 Google Play Games achievement and leaderboard icons.

    python3 tool/store_assets/make_play_games_icons.py <path to MaterialIcons-Regular.otf>

The font ships with Flutter: <flutter>/bin/cache/artifacts/material_fonts/.
Output: store_listing/play_games/*.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'store_listing', 'play_games')

# name, Material icon codepoint, glyph colour, soft tint (as in the app)
ICONS = [
    ('ach_first_picture', 0xf80d, (46, 75, 255), (232, 236, 255)),
    ('ach_flawless_10', 0xf03c0, (224, 161, 0), (255, 246, 219)),
    ('ach_week_streak', 0xf86b, (232, 89, 12), (255, 237, 226)),
    ('ach_zen_master', 0xf01ad, (14, 159, 142), (227, 246, 243)),
    ('ach_speedster', 0xf5ca, (229, 72, 77), (253, 236, 236)),
    ('ach_collector', 0xf657, (124, 58, 237), (241, 232, 255)),
    ('ach_century', 0xf707, (185, 130, 0), (255, 246, 219)),
    ('ach_big_thinker', 0xf7c3, (28, 126, 214), (230, 244, 255)),
    ('lb_weekly_star_cup', 0xf707, (245, 183, 0), (46, 75, 255)),
    ('lb_endless_best_run', 0xf55c, (255, 255, 255), (16, 19, 28)),
]


def make(font_path, name, cp, ink, tint):
    size = 512
    img = Image.new('RGB', (size, size), tint)
    d = ImageDraw.Draw(img)
    # Darker ring so the badge reads well on light and dark screens.
    ring = tuple(int(t + (i - t) * .35) for t, i in zip(tint, ink))
    d.ellipse([28, 28, size - 28, size - 28], outline=ring, width=14)
    font = ImageFont.truetype(font_path, 300)
    glyph = chr(cp)
    box = d.textbbox((0, 0), glyph, font=font)
    w, h = box[2] - box[0], box[3] - box[1]
    d.text(((size - w) / 2 - box[0], (size - h) / 2 - box[1]), glyph, font=font, fill=ink)
    img.save(os.path.join(OUT, name + '.png'), optimize=True)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    os.makedirs(OUT, exist_ok=True)
    for name, cp, ink, tint in ICONS:
        make(sys.argv[1], name, cp, ink, tint)
    print('Created', len(ICONS), 'icons in', OUT)


if __name__ == '__main__':
    main()
