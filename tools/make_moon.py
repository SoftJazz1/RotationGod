"""The five pieces of the combo point arc, and the dark shape behind them. Units: half the big icon.
A circle's arc left of the icon, thicker in the middle. Canvas: x -1.95 to -0.45, y -1.5 to 1.5. Run: python tools/make_moon.py"""
import math, os
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'RotationGod', 'Media')
W, H, S = 128, 256, 6
CX, R, HALF, GAP, THICK, THIN, DARK = 0.44, 1.8, 46.0, 1.9, 0.20, 0.10, 0.055
def alpha(x, y, piece):
    """How far a point is inside the shape, in units (negative outside)."""
    dx, dy = CX - x, y; r = math.hypot(dx, dy); a = math.degrees(math.atan2(dy, dx))
    t = THIN + (THICK - THIN) * max(0.0, math.cos(math.radians(a / HALF * 90))) if abs(a) < HALF else THIN
    grow = DARK if piece is None else 0
    span = 2 * HALF / 5
    lo, hi = (-HALF, HALF) if piece is None else (-HALF + span * piece, -HALF + span * (piece + 1))
    if piece is not None: lo, hi = lo + (GAP / 2 if piece else 0), hi - (GAP / 2 if piece < 4 else 0)
    side = min(a - lo, hi - a) * math.pi / 180 * r + grow
    ring = min(r - R + grow, R + t + grow - r)
    round_ = 0.035 + grow / 2                       # rounded corners
    if side < round_ and ring < round_: return round_ - math.hypot(round_ - side, round_ - ring)
    return min(side, ring)
px = 3.0 / H
for name, piece in [('moon_back', None)] + [('moon%d' % (i + 1), i) for i in range(5)]:
    img = Image.new('RGBA', (W, H), (255, 255, 255, 0)); p = img.load()
    for j in range(H):
        for i in range(W):
            d = alpha(-1.95 + (i + .5) * px, 1.5 - (j + .5) * px, piece)
            v = max(0.0, min(1.0, d / px + .5))
            if v: p[i, j] = (255, 255, 255, round(v * 255))
    img.save(os.path.join(OUT, name + '.tga'), compression=None)
