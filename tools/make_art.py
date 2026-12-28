"""Draws RotationGod's own logo: two arrows chasing each other around a bolt. White, tinted in game. Run: python tools/make_art.py"""
import math, os
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'RotationGod', 'Media'); N, SS = 64, 8; k = N * SS / 24
m = Image.new('L', (N * SS, N * SS), 0); d = ImageDraw.Draw(m)
P = lambda x, y: (x * k, y * k)
for start in (200, 20):
    d.arc([*P(3, 3), *P(21, 21)], start, start + 125, fill=255, width=int(2.2 * k))
    a = math.radians(start + 125); x, y = 12 + 7.9 * math.cos(a), 12 + 7.9 * math.sin(a); t = a + math.pi / 2
    d.polygon([P(x + 4.4 * math.cos(t), y + 4.4 * math.sin(t)), P(x + 3.3 * math.cos(a), y + 3.3 * math.sin(a)), P(x - 3.3 * math.cos(a), y - 3.3 * math.sin(a))], fill=255)
d.polygon([P(13.6, 6.4), P(8.6, 12.9), P(11.6, 12.9), P(10.4, 17.6), P(15.4, 11.1), P(12.4, 11.1)], fill=255)
img = Image.new('RGBA', (N, N), (255, 255, 255, 0)); img.putalpha(m.resize((N, N), Image.LANCZOS)); img.save(os.path.join(OUT, 'logo.tga'), compression=None)

# The reset arrow: most of a circle with a head on its end.
m = Image.new('L', (N * SS, N * SS), 0); d = ImageDraw.Draw(m)
d.arc([*P(3.5, 3.5), *P(20.5, 20.5)], -20, 270, fill=255, width=int(2.4 * k))
d.polygon([P(12, 0.4), P(18.2, 4.7), P(12, 9)], fill=255)
img = Image.new('RGBA', (N, N), (255, 255, 255, 0)); img.putalpha(m.resize((N, N), Image.LANCZOS)); img.save(os.path.join(OUT, 'reset.tga'), compression=None)

# Play, for a paused gold session.
m = Image.new('L', (N * SS, N * SS), 0); ImageDraw.Draw(m).polygon([P(5, 2), P(21, 12), P(5, 22)], fill=255)
img = Image.new('RGBA', (N, N), (255, 255, 255, 0)); img.putalpha(m.resize((N, N), Image.LANCZOS)); img.save(os.path.join(OUT, 'play.tga'), compression=None)
