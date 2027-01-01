"""Runs the real addon files in Lua 5.1 over a stand-in client, and draws what they put on screen. A simulation, not the game.
Needs: pip install lupa pillow."""
import os, re
from functools import lru_cache
from lupa.lua51 import LuaRuntime
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); ADDON = os.path.join(HERE, '..', 'RotationGod'); K = 2
def local(p): return os.path.join(ADDON, p.replace('\\', '/').split('AddOns/RotationGod/')[1])
@lru_cache(None)
def font(name, px): return ImageFont.truetype(local(name), px)
def measure(text, name, size, width, spacing):
    f = font(name or 'Interface/AddOns/RotationGod/Media/Fonts/Inter-Regular.ttf', max(4, round((size or 12) * 8))); lines = text.split('\n')
    return max(f.getlength(l) / 8 for l in lines), len(lines) * (size or 12) * 1.21
COSTS = {}
def boot(setup='', game='rogue'):
    lua = LuaRuntime(unpack_returned_tuples=True); g = lua.globals(); g.Measure = measure; g.MediaExists = lambda p: os.path.exists(local(p)); g.Costs = lua.table()
    lua.execute(open(HERE + '/wow_mock.lua', encoding='utf8').read()); [lua.execute(open(HERE + '/' + part + '_game.lua', encoding='utf8').read()) for part in (('caster',) if game in ('mage', 'shaman', 'paladin') else ()) + (game,)]; lua.execute(setup)
    ns = lua.eval('{}'); run = lua.eval('function(s,n,t) local f,e=loadstring(s,"@"..n) if not f then error(e) end f("RotationGod",t) end')
    for line in open(ADDON + '/RotationGod.toc', encoding='utf8'):
        line = line.strip()
        if line and line[0] != '#': run(open(ADDON + '/' + line.replace('\\', '/'), encoding='utf8').read(), line, ns)
    g.RG = ns; lua.execute('Sim.Fire("PLAYER_LOGIN")'); return lua
ICONS = {}
def shot(lua, path, crop, icons={}):
    img = Image.new('RGBA', (1280 * K, 800 * K), (62, 74, 58, 255)); d = ImageDraw.Draw(img)
    for i, c in enumerate([(98, 120, 140), (84, 104, 92), (62, 80, 52), (48, 64, 42)]): d.rectangle([0, i * 400, 2560, 1600], fill=c + (255,))
    img = img.filter(ImageFilter.GaussianBlur(90))
    for o in lua.globals().DrawList().values():
        x1, y1, x2, y2 = [round(v * K) for v in (o.l, o.t, o.r, o.b)]; col = [o.color[i] for i in (1, 2, 3, 4)]
        if x2 <= x1 or y2 <= y1 or x1 < 0 or y1 < 0: continue
        if o.kind == 'tex':
            if 'WHITE8X8' in o.file: mask = Image.new('L', (x2 - x1, y2 - y1), 255)
            else:
                t = Image.open(local(o.file)).convert('RGBA').getchannel('A'); w, h = t.size
                if o.uv and o.uv[1] > o.uv[2]: t = t.transpose(Image.FLIP_LEFT_RIGHT); o.uv[1], o.uv[2] = 1 - o.uv[1], 1 - o.uv[2]
                if o.uv: t = t.crop([round(o.uv[1] * w), round(o.uv[3] * h), round(o.uv[2] * w), round(o.uv[4] * h)])
                mask = t.resize((x2 - x1, y2 - y1), Image.LANCZOS)
            layer = Image.new('RGBA', mask.size, tuple(round(c * 255) for c in col[:3]) + (0,)); layer.putalpha(mask.point(lambda v: round(v * col[3])))
        else:
            f = font(o.font, max(4, round(o.size * K))); layer = Image.new('RGBA', (x2 - x1 + 8, y2 - y1 + 12), (0, 0, 0, 0))
            ImageDraw.Draw(layer).text((0, 0), o.text, font=f, fill=tuple(round(c * 255) for c in col[:3]) + (255,))
        img.alpha_composite(layer, (x1, y1))
    img.crop([v * K for v in crop]).convert('RGB').save(path)
