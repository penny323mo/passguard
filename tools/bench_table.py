#!/usr/bin/env python3
"""Print one line per benchmark JSON in a folder. Frame times are wall-clock."""
import json,glob,sys
for f in sorted(glob.glob(sys.argv[1]+'/*.json')):
    d=json.load(open(f)); r=lambda k,p='p95':round(d[k][p],2); L=d['load_min']
    print(f.split('/')[-1],d['render_px'],'fps',round(d['fps_mean'],1),'frame 50/95/99/99.9/max',*[r('frame_ms',p) for p in('p50','p95','p99','p999','max')],'>25:',d['frames_over_25ms'],'>50:',d['frames_over_50ms'],'of',d['measured_frames'],'| min live',L['live'],'foe',L['foe'],'heavy',L['heavy'],'arrows',L['arrows'],'blasts/s',L['blasts_per_second'],'max live',d['live_max'],'corpses',round(d['corpses_mean']),'engaged',round(d['attacking_or_engaged_mean']),'| sim',r('sim_step_ms','mean'),r('sim_step_ms'),'anim',r('anim_update_ms'),'write',r('instance_write_ms'),'rcpu',r('render_cpu_ms'),'gpu',r('render_gpu_ms'),'draws',d['draw_calls'],'prims',d['primitives'],'touch',d['touch_n'],r('touch_to_frame_submit_ms'))
