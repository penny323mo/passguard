"""Reorder triangles and vertices of the baked unit meshes so the GPU can reuse vertex work (Forsyth's method). The shape is unchanged and that is checked.
Usage: reorder.py <file.mesh.bin> ...   Run after units.py, horse.py or midlod.py."""
import struct, sys, math
import numpy as np
CACHE = 32
def score(pos, live):
    if live == 0: return -1.0
    s = 0.0 if pos < 0 else (0.75 if pos < 3 else (1 - (pos - 3) / (CACHE - 3)) ** 1.5)
    return s + 2.0 / math.sqrt(live)
def forsyth(T, nv):
    adj = [[] for _ in range(nv)]
    for t, f in enumerate(T):
        for v in f: adj[v].append(t)
    pos = [-1] * nv; vs = [score(-1, len(a)) for a in adj]; ts = [sum(vs[v] for v in f) for f in T]; done = [False] * len(T); out = []; cache = []; best = max(range(len(T)), key=ts.__getitem__)
    while True:
        if best < 0:
            left = [t for t in range(len(T)) if not done[t]]
            if not left: return out
            best = max(left, key=ts.__getitem__)
        done[best] = True; f = T[best]; out.append(f)
        for v in f: adj[v].remove(best)
        new = list(f) + [v for v in cache if v not in f]; drop = new[CACHE:]; cache = new[:CACHE]; touched = set()
        for v in drop: pos[v] = -1
        for i, v in enumerate(cache): pos[v] = i
        for v in cache + drop:
            s = score(pos[v], len(adj[v])); d = s - vs[v]; vs[v] = s
            for t in adj[v]: ts[t] += d; touched.add(t)
        best = max(touched, key=ts.__getitem__) if touched else -1
def misses(ix, size=16):
    c = []; m = 0
    for i in ix:
        if i not in c:
            m += 1; c.append(i)
            if len(c) > size: c.pop(0)
    return m / (len(ix) / 3)
def shape(R, ix): # every triangle with all its vertex data, starting corner and order removed
    F = R[ix].reshape(-1, 3, R.shape[1]); K = []
    for f in F: b = [v.tobytes() for v in f]; k = b.index(min(b)); K.append(b''.join(b[k:] + b[:k]))
    return sorted(K)
for p in sys.argv[1:]:
    raw = open(p, 'rb').read(); nv, ni = struct.unpack('<II', raw[:8]); o = 8; P = []
    for w in (12, 4, 4): P.append(np.frombuffer(raw, '<u4', nv * w, o).reshape(nv, w)); o += nv * w * 4
    ix = np.frombuffer(raw, '<u4', ni, o); assert o + ni * 4 == len(raw), p
    R = np.hstack(P); U, inv = np.unique(R, axis=0, return_inverse=True); T = [tuple(int(v) for v in t) for t in inv.reshape(-1)[ix].reshape(-1, 3)]
    new = np.array(forsyth(T, len(U))).ravel(); first = {}; 
    for v in new: first.setdefault(int(v), len(first))
    order = np.array(list(first)); V = U[order]; ni2 = np.array([first[int(v)] for v in new], '<u4')
    assert shape(R, ix) == shape(V, ni2), p
    with open(p, 'wb') as f: f.write(struct.pack('<II', len(V), ni) + V[:, :12].tobytes() + V[:, 12:16].tobytes() + V[:, 16:].tobytes() + ni2.tobytes())
    print(p.split('/')[-1], 'verts', nv, '->', len(V), 'work per triangle %.2f -> %.2f' % (misses(ix.tolist()), misses(ni2.tolist())))
