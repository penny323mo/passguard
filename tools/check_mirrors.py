#!/usr/bin/env python3
"""check_mirrors.py : downloads every file from both public addresses and compares it with version.json and with the other address."""
import hashlib, json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
U = ['https://penny323mo.github.io/passguard/', 'https://passguard-dun-xi.vercel.app/']
def get(u, tries=3): # a slow network is tried again; a wrong file is not
    for k in range(tries):
        try: return urllib.request.urlopen(urllib.request.Request(u, headers={'Cache-Control': 'no-cache'}), timeout=60).read()
        except OSError:
            if k == tries - 1: raise
V = [json.loads(get(u + 'version.json')) for u in U]; bad = 0
print([v['version'] for v in V])
if V[0] != V[1]: bad += 1; print('FAIL the two addresses serve different builds')
def one(a):
    u, f = a; return u, f['path'], hashlib.sha256(get(u + f['path'])).hexdigest() == f['sha256']
with ThreadPoolExecutor(6) as ex:
    for u, p, ok in ex.map(one, [(u, f) for u, v in zip(U, V) for f in v['files']]):
        if not ok: bad += 1; print('FAIL', u, p)
print('files per address', len(V[0]['files']), 'FAILED', bad); sys.exit(bad > 0)
