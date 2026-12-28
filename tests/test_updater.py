"""The installer and updater against a stand-in for GitHub on this computer, in throwaway folders. Windows only. Run: python tests/test_updater.py [picture folder]"""
import sys, os, io, re, json, shutil, hashlib, zipfile, threading, subprocess, tempfile, http.server
HERE = os.path.dirname(os.path.abspath(__file__)); ADDON = os.path.normpath(os.path.join(HERE, '..', 'RotationGod')); CMD = os.path.join(HERE, '..', 'installer', 'Install RotationGod.cmd')
PICS = sys.argv[1] if len(sys.argv) > 1 else None; passed, failed = 0, []
def check(name, ok, more=''):
    global passed
    if ok: passed += 1
    else: failed.append(name); print('FAILED:', name, more)
root = tempfile.mkdtemp(prefix='rotation god '); files = {}
class Web(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        b = files.get(self.path); self.send_response(200 if b else 404)
        if b and self.path.endswith('latest'): self.send_header('Content-Type', 'application/json')
        self.end_headers(); self.wfile.write(b or b'')
    def log_message(self, *a): pass
web = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Web); threading.Thread(target=web.serve_forever, daemon=True).start()
OFF = 'http://127.0.0.1:1/latest'
def made(version, change=lambda d: None):
    d = {'Install RotationGod.cmd': open(CMD, 'rb').read()}
    for p, _, fs in os.walk(ADDON):
        for f in fs: full = os.path.join(p, f); d['RotationGod/' + os.path.relpath(full, ADDON).replace('\\', '/')] = open(full, 'rb').read()
    d['RotationGod/RotationGod.toc'] = re.sub(rb'## Version: \S+', b'## Version: ' + version.encode(), d['RotationGod/RotationGod.toc']); change(d); return d
def newer(d): d['RotationGod/Core.lua'] += b'\n-- newer\n'; d['RotationGod/Brand/New.lua'] = b'-- new\n'
def changed(d): d['RotationGod/Core.lua'] += b'\n-- newer\n'
def release(name, version, d, digest=None, url=None):
    b = io.BytesIO()
    with zipfile.ZipFile(b, 'w', zipfile.ZIP_DEFLATED) as z:
        for k, v in d.items(): z.writestr(k, v)
    b = b.getvalue(); base = f'http://127.0.0.1:{web.server_port}/{name}/'; files[f'/{name}/r.zip'] = b
    files[f'/{name}/latest'] = json.dumps(dict(tag_name='v' + version, assets=[dict(name=f'RotationGod-{version}.zip', size=len(b), digest=digest or 'sha256:' + hashlib.sha256(b).hexdigest(), browser_download_url=url or base + 'r.zip')])).encode()
    return base + 'latest'
def write(folder, d):
    for k, v in d.items(): f = os.path.join(folder, k.replace('/', os.sep)); os.makedirs(os.path.dirname(f), exist_ok=True); open(f, 'wb').write(v)
def game(name, d=None):
    a = os.path.join(root, name, 'World of Warcraft', '_forever_', 'Interface', 'AddOns'); os.makedirs(a)
    write(a, {'Other/Other.toc': b'x'})
    if d: write(a, {k: v for k, v in d.items() if '/' in k})
    return a
def unpacked(name, d): f = os.path.join(root, name, 'Downloads', 'RotationGod'); write(f, d); return f
def tree(a): return {os.path.relpath(os.path.join(p, f), a): open(os.path.join(p, f), 'rb').read() for p, _, fs in os.walk(a) for f in fs}
def run(script, name, *more, lock=None):
    data = os.path.join(root, name, 'data'); args = ' '.join("'%s'" % m if not m.startswith('-') else m for m in more)
    hold = "$f=[IO.File]::Open('%s','Open','Read','Read');" % lock if lock else ''
    r = subprocess.run(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-Command', f"{hold}& '{script}' -Data '{data}' {args}"], capture_output=True, text=True, timeout=100)
    out = r.stdout.strip()
    return json.loads(out) if out.startswith('{') else dict(ok=None, text=out + r.stderr, kind='')
def tool(folder): return os.path.join(folder, 'RotationGod', 'Updater', 'RotationGod.ps1')
def holds(a, d): t = tree(a); return all(t.get(k.replace('/', '\\')) == v for k, v in d.items() if '/' in k) and t['Other\\Other.toc'] == b'x'

def case_fresh():
    d = made('0.6.0'); src = unpacked('fresh', d); a = game('fresh'); r = run(tool(src), 'fresh', '-Do', 'look', '-AddOns', a, '-Feed', OFF); check('unpacked, offline: ready', r['kind'] == 'install' and tree(a) == {'Other\\Other.toc': b'x'}, r)
    r = run(tool(src), 'fresh', '-Do', 'install', '-AddOns', a, '-Feed', OFF); check('installs from the download, offline too', r['ok'] and holds(a, d) and 'Installed 0.6.0' in r['text'], r)
    check('the .cmd stays out of AddOns', 'Install RotationGod.cmd' not in tree(a))
    r = run(tool(a), 'fresh', '-Do', 'look', '-Feed', release('fresh', '0.6.0', d)); check('started from AddOns it knows the game: newest', r['kind'] == 'same' and '0.6.0' in r['text'], r)
    r = run(tool(src), 'fresh', '-Do', 'install', '-AddOns', a, '-Feed', OFF); check('offline again: says so', r['ok'] is False, r)
def case_newest():
    src = unpacked('newest', made('0.6.0')); a = game('newest'); d = made('0.7.0', newer); r = run(tool(src), 'newest', '-Do', 'install', '-AddOns', a, '-Feed', release('newest', '0.7.0', d)); check('an old download still installs the newest', r['ok'] and holds(a, d) and r['version'] == '0.7.0', r)
def case_update():
    a = game('update', made('0.6.0')); open(a + '\\RotationGod\\mine.txt', 'w').write('x'); d = made('0.7.0', newer); feed = release('update', '0.7.0', d); before = tree(a)
    r = run(tool(a), 'update', '-Do', 'look', '-Feed', feed); check('update available, nothing changed', r['kind'] == 'update' and '0.7.0' in r['text'] and tree(a) == before, r)
    r = run(tool(a), 'update', '-Do', 'install', '-Feed', feed); check('updates, asks for a restart with new files', r['ok'] and holds(a, d) and 'start it again' in r['text'] and tree(a)['RotationGod\\mine.txt'] == b'x', r)
    r = run(tool(a), 'update', '-Do', 'install', '-Feed', release('update2', '0.7.1', made('0.7.1', lambda d: (newer(d), changed(d))))); check('without new files /reload is enough', r['ok'] and '/reload' in r['text'], r)
def same(name, text, feed, **k):
    a = game(name, made('0.6.0')); before = tree(a); k = {x: v(a) for x, v in k.items()}; r = run(tool(a), name, '-Do', 'install', '-Feed', feed, **k); check(name + ': nothing changes', text in r['text'] and tree(a) == before, r)
def case_old(): same('older', 'newer than', release('older', '0.5.0', made('0.5.0')))
def case_bad(): same('damaged', 'damaged', release('damaged', '0.7.0', made('0.7.0'), digest='sha256:' + '0' * 64))
def case_out(): same('outside', 'not part of', release('outside', '0.7.0', made('0.7.0', lambda d: d.update({'RotationGod/../../evil.lua': b'x'}))))
def case_beside(): same('beside', 'not part of', release('beside', '0.7.0', made('0.7.0', lambda d: d.update({'Other/Other.toc': b'evil'}))))
def case_url(): same('elsewhere', 'look right', release('elsewhere', '0.7.0', made('0.7.0'), url='http://127.0.0.1:1/r.zip'))
def case_part(): same('incomplete', 'incomplete', release('incomplete', '0.7.0', made('0.7.0', lambda d: d.pop('RotationGod/Core.lua'))))
def case_off(): same('offline', "didn't answer", OFF)
def case_lock(): same('locked', 'put back', release('locked', '0.7.0', made('0.7.0', newer)), lock=lambda a: a + '\\RotationGod\\Core.lua')
def case_link():
    a = game('link'); real = os.path.join(root, 'link', 'work'); write(real, {k[12:]: v for k, v in made('0.6.0').items() if '/' in k}); subprocess.run(['cmd', '/c', 'mklink', '/J', a + '\\RotationGod', real], capture_output=True); before = tree(real)
    src = unpacked('link', made('0.7.0', newer)); r = run(tool(src), 'link', '-Do', 'install', '-AddOns', a, '-Feed', OFF); check('a linked folder is left alone', r['ok'] is False and 'link' in r['text'] and tree(real) == before, r); os.rmdir(a + '\\RotationGod')
def case_none():
    src = unpacked('none', made('0.6.0')); note = os.path.join(root, 'none', 'data'); os.makedirs(note); a = game('none')
    for part in ('', '_forever_', '_forever_\\Interface\\AddOns'):
        open(note + '\\game.txt', 'w').write(os.path.join(root, 'none', 'World of Warcraft', part)); r = run(tool(src), 'none', '-Do', 'find'); check('finds the game from "%s"' % part, os.path.normcase(r['text']) == os.path.normcase(a), r)
def case_window():
    d = made('0.6.0'); src = unpacked('window', d); a = game('window'); links = os.path.join(root, 'window', 'links'); start = os.path.join(root, 'window', 'start'); os.makedirs(links); os.makedirs(start)
    pics = PICS or os.path.join(root, 'window'); new = made('0.7.0', newer); feed = release('window', '0.7.0', new); ends = ('-Links', links, '-Startup', start)
    r = run(tool(src), 'window', '-AddOns', a, '-Feed', OFF, '-Picture', pics + '\\win_install.png', *ends); check('the window opens, installs nothing by itself', os.path.exists(pics + '\\win_install.png') and 'RotationGod\\Core.lua' not in tree(a), r)
    r = run(tool(src), 'window', '-AddOns', a, '-Feed', OFF, '-Press', '-Picture', pics + '\\win_done.png', *ends); check('its button installs', holds(a, d), r); check('a Start menu shortcut, no autostart', os.listdir(links) == ['RotationGod Updater.lnk'] and os.listdir(start) == [], (os.listdir(links), os.listdir(start), r))
    r = run(tool(a), 'window', '-Feed', feed, '-Picture', pics + '\\win_update.png', *ends); check('shows the update, installs nothing', holds(a, d), r)
    r = run(tool(a), 'window', '-Feed', feed, '-Press', '-Picture', pics + '\\win_updated.png', *ends); check('Update updates', holds(a, new), r)
def case_cmd():
    lone = os.path.join(root, 'lone'); os.makedirs(lone); shutil.copy(CMD, lone); r = subprocess.run(['cmd', '/c', os.path.join(lone, 'Install RotationGod.cmd')], input='\n', capture_output=True, text=True, timeout=30); check('run from inside the zip: says to unzip', r.returncode == 1 and 'Extract All' in r.stdout, r.stdout)
def go(c):
    try: c()
    except Exception as e: check(f'{c.__name__}: {e!r}', False)
ts = [threading.Thread(target=go, args=(c,)) for n, c in list(globals().items()) if n.startswith('case_')]
[t.start() for t in ts]; [t.join() for t in ts]; web.shutdown(); shutil.rmtree(root, ignore_errors=True)
print('%d passed, %d failed' % (passed, len(failed))); sys.exit(bool(failed))
