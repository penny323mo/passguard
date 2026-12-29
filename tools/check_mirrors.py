#!/usr/bin/env python3
"""check_mirrors.py : downloads every file from the first public address and the small ones from the second and compares it with version.json and with the other address."""
import hashlib, json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
U = ['https://penny323mo.github.io/passguard/', 'https://passguard-dun-xi.vercel.app/']
if '--pages' in sys.argv: U = U[:1] # the second address is out of use for now (DEC-024)
def get(u, tries=3): # a slow network is tried again; a wrong file is not
    for k in range(tries):
        try: return urllib.request.urlopen(urllib.request.Request(u, headers={'Cache-Control': 'no-cache'}), timeout=60).read()
        except OSError:
            if k == tries - 1: raise
V = [json.loads(get(u + 'version.json')) for u in U]; bad = 0
print([v['version'] for v in V])
if V[0] != V[-1]: bad += 1; print('FAIL the two addresses serve different builds')
whole = '--all' in sys.argv # the second host has a monthly allowance of traffic: its large files are named by the same version.json and are fetched again only when asked
def one(a):
    u, f = a; return u, f['path'], hashlib.sha256(get(u + f['path'])).hexdigest() == f['sha256']
with ThreadPoolExecutor(6) as ex:
    for u, p, ok in ex.map(one, [(u, f) for u, v in zip(U, V) for f in v['files'] if u == U[0] or f['size'] < 1e6 or whole]):
        if not ok: bad += 1; print('FAIL', u, p)
print('addresses', len(U), 'files', len(V[0]['files']), 'large files of the second address', 'checked' if whole and len(U) > 1 else 'not checked', 'FAILED', bad); sys.exit(bad > 0)
