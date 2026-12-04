"""Builds the Google Play listing graphics from real app screenshots.

1. Render the screens:
     flutter test tool/screenshots/screens_test.dart --update-goldens
2. Build the store assets (needs Python 3 + Pillow: pip install pillow):
     python3 tool/store_assets/make_store_assets.py

Output (store_listing/):
  screenshots/01_*.png ... 08_*.png   1080x1920 phone screenshots (9:16)
  tablet/01_*.png ... 05_*.png        2560x1600 tablet screenshots
  feature_graphic_1024x500.png        feature graphic
  icon_512.png                        app icon (copied from branding)
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SHOTS = os.path.join(ROOT, 'tool', 'screenshots', 'out', 'store_1080x2160')
OUT = os.path.join(ROOT, 'store_listing')
FONT_BOLD = os.path.join(ROOT, 'assets', 'fonts', 'SpaceGrotesk-700.ttf')
FONT_BODY = os.path.join(ROOT, 'assets', 'fonts', 'Inter-500.ttf')

BLUE = (46, 75, 255)
INK = (16, 19, 28)
ORANGE = (232, 89, 12)
TEAL = (14, 159, 142)

# (source screenshot, caption, sub caption, background)
SLIDES = [
    ('04_game', 'Slide the arrows out', 'Each arrow follows its own path', BLUE),
    ('08_cleared', 'Reveal the picture', 'Every board becomes a picture for your album', INK),
    ('22_special_arrows', 'Ice, locks and bombs', 'New arrows keep every level fresh', BLUE),
    ('26_photo_revealed', 'Play your own photo', 'Turn any photo into a puzzle', INK),
    ('23_challenge_won', 'Challenge your friends', 'Race their time, or your own best', BLUE),
    ('09_album', 'Build your Picture World', '80+ pictures and seasonal packs', INK),
    ('03_home', 'Eight ways to play', 'Daily, Zen, Timed, the Weekly Cup and more', BLUE),
    ('27_weekly_report', 'Train your brain', 'A weekly report shows how you improve', INK),
]

# Tablet screenshots (raw 2560x1600 renders, accepted by Play as they are).
TABLET = ['04_game', '03_home', '09_album', '10_profile', '08_cleared']

W, H = 1080, 1920


def wrap(draw, text, font, max_w):
    lines = []
    for para in text.split('\n'):
        words, line = para.split(), ''
        for w in words:
            test = (line + ' ' + w).strip()
            if draw.textlength(test, font=font) <= max_w:
                line = test
            else:
                lines.append(line)
                line = w
        lines.append(line)
    return lines


def rounded(img, radius):
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def slide(src, caption, sub, bg, index):
    canvas = Image.new('RGB', (W, H), bg)
    d = ImageDraw.Draw(canvas)
    # soft decorative tiles
    accent = [(255, 255, 255, 18), (255, 255, 255, 12)]
    deco = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(deco)
    for (x, y, s), c in zip([(60, 80, 90), (900, 220, 120), (40, 1500, 130), (920, 1650, 90)], accent * 2):
        dd.rounded_rectangle([x, y, x + s, y + s], s // 4, fill=c)
    canvas.paste(deco, (0, 0), deco)

    title_font = ImageFont.truetype(FONT_BOLD, 84)
    sub_font = ImageFont.truetype(FONT_BODY, 40)
    y = 120
    for line in wrap(d, caption, title_font, W - 140):
        tw = d.textlength(line, font=title_font)
        d.text(((W - tw) / 2, y), line, font=title_font, fill=(255, 255, 255))
        y += 100
    y += 10
    tw = d.textlength(sub, font=sub_font)
    d.text(((W - tw) / 2, y), sub, font=sub_font, fill=(214, 221, 255) if bg == BLUE else (180, 186, 203))

    shot = Image.open(os.path.join(SHOTS, src + '.png')).convert('RGB')
    phone_h = H - (y + 110) - 60
    phone_w = int(shot.width * phone_h / shot.height)
    shot = shot.resize((phone_w, phone_h), Image.LANCZOS)
    bezel = 16
    frame = Image.new('RGBA', (phone_w + bezel * 2, phone_h + bezel * 2), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle([0, 0, frame.width - 1, frame.height - 1], 64, fill=(11, 13, 20, 255))
    frame.paste(rounded(shot, 50), (bezel, bezel), rounded(shot, 50))
    px = (W - frame.width) // 2
    py = y + 110
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([px + 10, py + 24, px + frame.width + 10, py + frame.height + 24], 64, fill=(0, 0, 0, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(28))
    canvas.paste(shadow, (0, 0), shadow)
    canvas.paste(frame, (px, py), frame)
    name = f'{index:02d}_{src.split("_", 1)[1]}.png'
    canvas.save(os.path.join(OUT, 'screenshots', name), optimize=True)
    return name


def _heart(n):
    cells = set()
    for r in range(n):
        for c in range(n):
            hits = 0
            for dy in (.3, .7):
                for dx in (.3, .7):
                    u = (c + dx) / n * 2 - 1
                    v = (r + dy) / n * 2 - 1
                    x, y = u / .84, -v / .84 + .15
                    a = x * x + y * y - 1
                    if a * a * a - x * x * y * y * y <= 0:
                        hits += 1
            if hits >= 2:
                cells.add((r, c))
    return cells


def feature_graphic():
    fg = Image.new('RGB', (1024, 500), INK)
    d = ImageDraw.Draw(fg)
    tile = (27, 32, 51)
    for x, y, s in [(40, 40, 46), (930, 50, 54), (560, 420, 40)]:
        d.rounded_rectangle([x, y, x + s, y + s], 12, fill=tile)
    # The finished picture, as on the cleared screen.
    card = 300
    cx, cy = 80, 100
    d.rounded_rectangle([cx, cy, cx + card, cy + card], 40, fill=(255, 255, 255))
    n, pad = 14, 26
    cell = (card - pad * 2) / n
    shades = [(255, 143, 163), (242, 80, 107), (229, 72, 77), (194, 37, 92)]
    for (r, c) in _heart(n):
        shine = r < 5 and 2 <= c <= 5
        depth = (r / n + abs(c - 6.5) / n * .4) / 1.2
        col = shades[0] if shine else shades[max(1, min(3, int(depth * 4)))]
        x0 = cx + pad + c * cell + cell * .07
        y0 = cy + pad + r * cell + cell * .07
        d.rounded_rectangle([x0, y0, x0 + cell * .86, y0 + cell * .86], cell * .24, fill=col)
    # A long arrow sliding out, like in the game.
    w = 12
    pts = [(450, 95), (450, 60), (610, 60)]
    d.line(pts, fill=(255, 255, 255), width=w, joint='curve')
    d.polygon([(640, 60), (612, 44), (612, 76)], fill=(255, 255, 255))
    pts = [(820, 450), (970, 450), (970, 400)]
    d.line(pts, fill=(46, 75, 255), width=w, joint='curve')
    d.polygon([(970, 372), (954, 400), (986, 400)], fill=(46, 75, 255))
    big = ImageFont.truetype(FONT_BOLD, 76)
    small = ImageFont.truetype(FONT_BODY, 28)
    d.text((430, 140), 'Arrow Path', font=big, fill=(255, 255, 255))
    d.text((430, 222), 'Puzzle', font=big, fill=(255, 255, 255))
    d.text((434, 325), 'Slide the arrows. Reveal the picture.', font=small, fill=(180, 186, 203))
    fg.save(os.path.join(OUT, 'feature_graphic_1024x500.png'), optimize=True)


def tablet():
    src_dir = os.path.join(ROOT, 'tool', 'screenshots', 'out', 'tablet_1280x800')
    out_dir = os.path.join(OUT, 'tablet')
    os.makedirs(out_dir, exist_ok=True)
    for i, name in enumerate(TABLET, 1):
        Image.open(os.path.join(src_dir, name + '.png')).convert('RGB').save(
            os.path.join(out_dir, f'{i:02d}_{name.split("_", 1)[1]}.png'), optimize=True)


def icon():
    src = Image.open(os.path.join(ROOT, 'assets', 'branding', 'app_icon.png')).convert('RGB')
    src.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, 'icon_512.png'), optimize=True)


def main():
    if not os.path.isdir(SHOTS):
        sys.exit('Run the screenshot test first (see the top of this file).')
    os.makedirs(os.path.join(OUT, 'screenshots'), exist_ok=True)
    names = [slide(s, c, sub, bg, i + 1) for i, (s, c, sub, bg) in enumerate(SLIDES)]
    feature_graphic()
    tablet()
    icon()
    print('Created:', ', '.join(names), '+ feature graphic + icon')


if __name__ == '__main__':
    main()
