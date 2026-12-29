#!/usr/bin/env python3
"""Finds `if a: if b: x` followed by an elif/else on the next line of the same depth: GDScript gives that branch to the INNER if."""
import glob, re, sys
def strip(l): return re.sub(r'"(\\.|[^"\\])*"', '""', l).split('#')[0].rstrip()
bad = []
for f in glob.glob('game/**/*.gd', recursive=True):
    L = [strip(l) for l in open(f)]; code = [(n, l) for n, l in enumerate(L, 1) if l.strip()]
    for (n, l), (m, nx) in zip(code, code[1:]):
        ind = len(l) - len(l.lstrip('\t'))
        if not re.match(r'\t*(elif|else)\b', nx) or len(nx) - len(nx.lstrip('\t')) != ind: continue
        if re.match(r'\t*(if|elif|for|while)\b', l) and re.search(r':\s.*?\bif\b[^:]*:\s', re.sub(r'^\t*(if|elif|for|while)\b', '', l)): bad.append(f'{f}:{n}: {l.strip()[:150]}\n    -> line {m}: {nx.strip()[:90]}')
print('\n'.join(bad)); print('PASS' if not bad else 'FAIL', 'dangling elif/else', len(bad)); sys.exit(bool(bad))
