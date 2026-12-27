"""No simplified soldier may stretch where the full one does not: plays every animation on every mesh and compares the longest pull on an edge.
python3 tests/check_mesh.py [units dir]   (needs numpy; Blender's own python has it)"""
import json, struct, sys, glob, os, numpy as np
D = sys.argv[1] if len(sys.argv) > 1 else 'game/assets/units'; bad = 0
def mesh(p):
    b = open(p, 'rb').read(); nv, ni = struct.unpack('<II', b[:8]); o = 8
    R = np.frombuffer(b, '<f4', nv * 12, o).reshape(nv, 12); o += nv * 48; I = np.frombuffer(b, '<f4', nv * 4, o).reshape(nv, 4).astype(int); o += nv * 16
    W = np.frombuffer(b, '<f4', nv * 4, o).reshape(nv, 4); o += nv * 16; T = np.frombuffer(b, '<i4', ni, o).reshape(-1, 3); return R[:, :3], I, W, T
for f in sorted(glob.glob(D + '/*_anim.bin')):
    n = os.path.basename(f)[:-9]; b = open(f, 'rb').read(); rows, nb = struct.unpack('<II', b[:8]); A = np.frombuffer(b, '<f4', rows * nb * 12, 8).reshape(rows, nb, 3, 4); worst = {}
    for lod in ('lod0', 'lod1', 'lod2', 'lod3', 'shadow'):
        p = f'{D}/{n}_{lod}.mesh.bin'
        if not os.path.exists(p): continue
        P, I, W, T = mesh(p); assert I.min() >= 0 and I.max() < nb, (n, lod, 'names a bone that does not exist'); H = np.c_[P, np.ones(len(P))]; E = np.unique(np.sort(np.r_[T[:, :2], T[:, 1:], T[:, ::2]], 1), axis=0); L0 = np.linalg.norm(P[E[:, 0]] - P[E[:, 1]], axis=1); w = 0.0
        for r in range(0, rows, 4):
            Q = np.einsum('vk,vkij,vj->vi', W, A[r][I], H); w = max(w, float((np.linalg.norm(Q[E[:, 0]] - Q[E[:, 1]], axis=1) - L0).max()))
        worst[lod] = w
    # lod2 and the shadow have one triangle where the full skirt has ten, so a fallen man's parted legs pull it further: they are allowed more
    ok = all(v <= worst['lod0'] + (0.30 if k in ('lod2', 'shadow') else 0.12) for k, v in worst.items()); bad += not ok
    print('PASS' if ok else 'FAIL', 'mesh', n, ' '.join(f'{k} {v:.2f}' for k, v in worst.items()))
print('MESH FAILED', bad); sys.exit(bad > 0)
