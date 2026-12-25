#!/usr/bin/env python3
"""endurance_check.py <endurance folder> : recompute the P02 figures from the raw frame times and the per-second log."""
import array, csv, glob, json, re, sys
b = glob.glob(sys.argv[1] + '/*_frame_ms.f32')[0]; a = array.array('f'); a.frombytes(open(b, 'rb').read()); J = json.load(open(b.replace('_frame_ms.f32', '.json')))
R = [{k: float(v) for k, v in r.items()} for r in csv.DictReader(open(b.replace('_frame_ms.f32', '_per_second.csv')))][:-1]
q = lambda v, p: sorted(v)[int(p * (len(v) - 1))]; tot = sum(a) / 1000
print(f'measured {tot:.1f} s, {len(a)} frames, mean {len(a)/tot:.2f} fps, P50 {q(a,.5):.2f} P95 {q(a,.95):.2f} P99 {q(a,.99):.2f} P99.9 {q(a,.999):.2f} max {max(a):.2f} ms')
mins = []; t = 0; cur = []
for v in a:
    t += v; cur.append(v)
    if t >= 60000: mins.append(cur); cur = []; t = 0
fps = [1000 * len(m) / sum(m) for m in mins]
print('minute | fps | P95 | P99 | max ms | >50 ms | RAM MB | live min | enemies min | heavy min | arrows min | blasts/s min | friends min')
t0 = R[0]['t_s']
for i, m in enumerate(mins):
    r = [x for x in R if i * 60 <= x['t_s'] - t0 < (i + 1) * 60]; g = lambda k, f=min: f(x[k] for x in r)
    print(f"{i+1} | {fps[i]:.1f} | {q(m,.95):.2f} | {q(m,.99):.2f} | {max(m):.1f} | {sum(v>50 for v in m)} | {r[-1]['static_mem_mb']:.1f} | {g('live_min'):.0f} | {g('foe_min'):.0f} | {g('heavy_min'):.0f} | {g('arrows_min'):.0f} | {min([x['blasts_last_1s'] for x in r if x['t_s']-t0>3]):.0f} | {g('friend_min'):.0f}")
f5 = 1000 * sum(len(m) for m in mins[:5]) / sum(map(sum, mins[:5])); l5 = 1000 * sum(len(m) for m in mins[-5:]) / sum(map(sum, mins[-5:]))
L = J['load_min']; late = [r for r in R if r['t_s'] - t0 > 3]
C = [('duration >= 20 min', tot >= 1200, f'{tot:.1f} s'), ('live >= 160 every second', L['live'] >= 160, L['live']), ('enemies >= 128', L['foe'] >= 128, L['foe']), ('friends >= 27', L['friend'] >= 27, L['friend']), ('heavy >= 20', L['heavy'] >= 20, L['heavy']), ('arrows >= 48', L['arrows'] >= 48, L['arrows']), ('two blasts every second', min(r['blasts_last_1s'] for r in late) >= 2, min(r['blasts_last_1s'] for r in late)), ('corpses present', min(r['corpses'] for r in late[30:]) > 0, f"min {min(r['corpses'] for r in late[30:]):.0f} mean {J['corpses_mean']:.0f}"),
     ('P95 <= 18 ms', q(a, .95) <= 18, ''), ('P99 <= 33.5 ms', q(a, .99) <= 33.5, ''), ('>50 ms at most once a minute', all(sum(v > 50 for v in m) <= 1 for m in mins), sum(v > 50 for v in a)), ('>25 ms <= 0.5 %', sum(v > 25 for v in a) / len(a) <= .005, sum(v > 25 for v in a)), ('last 5 min >= 57 fps', l5 >= 57, f'{l5:.1f}'), ('first/last 5 min within 5 %', abs(l5 - f5) / f5 <= .05, f'{f5:.1f} -> {l5:.1f}'), ('touch P95 <= 83 ms', J['touch_to_frame_submit_ms']['p95'] <= 83, f"{J['touch_to_frame_submit_ms']['p95']:.1f} n={J['touch_n']}")]
for n, ok, v in C: print('MET ' if ok else 'MISS', n, v)
print('friends max-min per second', min(r['friend_min'] for r in R), max(r['friend_min'] for r in R), '| memory first/last', R[10]['static_mem_mb'], R[-1]['static_mem_mb'], 'max', max(r['static_mem_mb'] for r in R), '| engaged mean', round(J['attacking_or_engaged_mean']), '| kills', J['kills'], '| real arrows max', J.get('x', max(r['arrows_real_max'] for r in R)))
