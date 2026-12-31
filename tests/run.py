"""Runs test_rotationgod.py in parts at the same time: every check, once. Run: python tests/run.py [picture folder]
A part is a section of the file (they start with a comment line). Sections that use each other's values stay together."""
import ast, os, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = open(os.path.join(HERE, 'test_rotationgod.py'), encoding='utf8').read()
def plan():
    heads = [i + 1 for i, l in enumerate(SRC.split('\n')) if l.startswith('# ')]
    shared, secs = [], {}
    for node in ast.parse(SRC).body:
        at = max([h for h in heads if h <= node.lineno], default=0)
        const = isinstance(node, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() and len(t.id) > 2 for t in node.targets)
        if at == 0 or const or isinstance(node, ast.FunctionDef): shared.append(node)
        else: secs.setdefault(at, []).append(node)
    base = {n.id for s in shared for n in ast.walk(s) if isinstance(n, ast.Name)}; root = {k: k for k in secs}; owner = {}
    def find(k):
        while root[k] != k: k = root[k]
        return k
    for at, nodes in secs.items():
        have = set()
        for node in nodes:
            names = [n for n in ast.walk(node) if isinstance(n, ast.Name)]; stored = {n.id for n in names if isinstance(n.ctx, ast.Store)}
            for n in names:
                if isinstance(n.ctx, ast.Load) and n.id not in have and n.id in owner and (n.id not in stored or isinstance(node, ast.AugAssign)): root[find(at)] = find(owner[n.id])
            have |= stored
        for v in have: owner[v] = at
    groups = {}
    for at, nodes in secs.items(): groups.setdefault(find(at), []).extend(nodes)
    return shared, list(groups.values())
shared, groups = plan()
if len(sys.argv) > 2 and sys.argv[1] == '--part':
    nodes = groups[int(sys.argv[2])]; sys.argv = [sys.argv[0]] + sys.argv[3:]
    sys.path.insert(0, HERE); g = {'__name__': '__main__', '__file__': os.path.join(HERE, 'test_rotationgod.py')}
    order = sorted(shared + nodes, key=lambda n: n.lineno)
    order = [n for n in order if 'sys.exit' not in ast.get_source_segment(SRC, n)]
    exec(compile(ast.Module(order, []), 'test_rotationgod.py', 'exec'), g); print('%d passed, %d failed' % (g['passed'], g['failed'])); sys.exit(g['failed'] > 0)
low = {'creationflags': 0x4000} if os.name == 'nt' else {}
jobs = [subprocess.Popen([sys.executable, os.path.abspath(__file__), '--part', str(i)] + sys.argv[1:], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf8', errors='replace', **low) for i in range(len(groups))]
good = bad = 0
for i, j in enumerate(jobs):
    out = j.communicate()[0]; m = re.search(r'(\d+) passed, (\d+) failed\s*$', out)
    if m: good += int(m[1]); bad += int(m[2])
    if not m or int(m[2]): bad += not m; print('part %d:' % i, '\n'.join(l for l in out.splitlines() if l.startswith('FAILED')), out[-2500:])
print('%d passed, %d failed, in %d parts' % (good, bad, len(groups))); sys.exit(bad > 0)
