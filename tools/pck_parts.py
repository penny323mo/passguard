"""Where one file of the game's package ends and the next begins, with a short fingerprint of each, so that an update fetches only what changed (PG-REQ-212)."""
import hashlib, struct

def parts(path):
    b = open(path, 'rb').read(); assert b[:4] == b'GDPC', 'not a package'
    base, d = struct.unpack('<QQ', b[24:40]); n, = struct.unpack('<I', b[d:d + 4]); o = d + 4; at = {0, len(b), d}
    for _ in range(n):
        l, = struct.unpack('<I', b[o:o + 4]); o += 4 + l; f, s = struct.unpack('<QQ', b[o:o + 16]); o += 36; at |= {base + f, base + f + s}
    at = sorted(at); assert at[-1] == len(b), 'package shorter than its list'
    return [[z - a, hashlib.sha256(b[a:z]).hexdigest()[:16]] for a, z in zip(at, at[1:])]
