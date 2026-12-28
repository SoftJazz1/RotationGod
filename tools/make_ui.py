"""Draws the settings window's shapes at exact pixel sizes, one set for each scale the window can have, so nothing is stretched. White, tinted in game.
Run: python tools/make_ui.py"""
import os
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'RotationGod', 'Media'); SS = 8
def save(name, size, draw):
    n = 16
    while n < size: n *= 2
    m = Image.new('L', (size * SS, size * SS), 0); draw(ImageDraw.Draw(m)); m = m.resize((size, size), Image.BOX)
    a = Image.new('L', (n, n), 0); a.paste(m, (0, 0)); img = Image.new('RGBA', (n, n), (255, 255, 255, 0)); img.putalpha(a); img.save(os.path.join(OUT, name + '.tga'), compression=None)
for scale in (1, 1.5, 2, 3):
    tag, line = str(int(scale * 10)), int(scale)
    for name, r in (('round', 10), ('soft', 6)):
        c = int(r * scale); size = 2 * c + 2; e = size * SS - 1
        save('ui_%s_fill_%s' % (name, tag), size, lambda d: d.rounded_rectangle([0, 0, e, e], c * SS, fill=255))
        save('ui_%s_edge_%s' % (name, tag), size, lambda d: (d.rounded_rectangle([0, 0, e, e], c * SS, fill=255), d.rounded_rectangle([line * SS, line * SS, e - line * SS, e - line * SS], (c - line) * SS, fill=0)))
    s = int(12 * scale); save('ui_knob_' + tag, s, lambda d: d.ellipse([0, 0, s * SS - 1, s * SS - 1], fill=255))
    s = int(8 * scale); save('ui_dot_' + tag, s, lambda d: d.ellipse([0, 0, s * SS - 1, s * SS - 1], fill=255))
    s = int(12 * scale); b = 4 if scale == 3 else 2; lo, hi, top = (s - b) // 2 * SS, (s + b) // 2 * SS - 1, s * SS - 1
    save('ui_minus_' + tag, s, lambda d: d.rectangle([0, lo, top, hi], fill=255)); save('ui_plus_' + tag, s, lambda d: (d.rectangle([0, lo, top, hi], fill=255), d.rectangle([lo, 0, hi, top], fill=255)))
    s = int(24 * scale); n = 16
    while n < s: n *= 2
    a = Image.new('L', (n, n), 0); a.paste(Image.open(os.path.join(OUT, 'logo.tga')).getchannel('A').resize((s, s), Image.LANCZOS), (0, 0)); img = Image.new('RGBA', (n, n), (255, 255, 255, 0)); img.putalpha(a); img.save(os.path.join(OUT, 'ui_logo_%s.tga' % tag), compression=None)
    s = int(12 * scale); k = s * SS; w = int(1.6 * scale * SS); i = int(1.2 * scale * SS); save('ui_close_' + tag, s, lambda d: (d.line([i, i, k - i, k - i], fill=255, width=w), d.line([k - i, i, i, k - i], fill=255, width=w)))
