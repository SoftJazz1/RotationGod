"""Builds dist/RotationGod-X.Y.Z.zip: the addon and the double-click installer."""
import os, re, zipfile
R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); toc = open(R + '/RotationGod/RotationGod.toc', encoding='utf8').read()
v = re.search(r'## Version: (\S+)', toc)[1]; assert 'RG.VERSION = "%s"' % v in open(R + '/RotationGod/Core.lua', encoding='utf8').read(); assert '## ' + v in open(R + '/CHANGELOG.md', encoding='utf8').read()
for line in toc.splitlines():
    if line and line[0] != '#': assert os.path.exists(R + '/RotationGod/' + line.replace('\\', '/')), line
os.makedirs(R + '/dist', exist_ok=True); out = R + '/dist/RotationGod-%s.zip' % v
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(R + '/installer/Install RotationGod.cmd', 'Install RotationGod.cmd')
    for p, _, fs in os.walk(R + '/RotationGod'):
        for f in sorted(fs): z.write(os.path.join(p, f), os.path.relpath(os.path.join(p, f), R).replace('\\', '/'))
print(out, os.path.getsize(out))
