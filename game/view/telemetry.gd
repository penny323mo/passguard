class_name Telemetry extends RefCounted
## One line of performance data per second of normal play. It stays on the device; the page keeps it and the player may share it.
var last := 0; var ms: Array[float] = []; var acc := {"sim": 0.0, "steps": 0, "anim": 0.0, "write": 0.0, "cpu": 0.0}; var began := Time.get_ticks_msec()
## Returns the finished second, or an empty dictionary.
func frame(sim_us: float, steps: int, anim_us: float, write_us: float, vp: Viewport) -> Dictionary:
	var u := Time.get_ticks_usec()
	if last > 0: ms.append((u - last) / 1000.0)
	last = u; acc.sim += sim_us; acc.steps += steps; acc.anim += anim_us; acc.write += write_us; acc.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
	var sum := 0.0; for v in ms: sum += v
	if sum < 1000.0: return {}
	ms.sort(); var n := ms.size(); var r := func(v: float) -> float: return snappedf(v, 0.01)
	var o := {"t": snappedf((Time.get_ticks_msec() - began) / 1000.0, 0.1), "fps": snappedf(n * 1000.0 / sum, 0.1), "p50": r.call(ms[n / 2]), "p95": r.call(ms[int(0.95 * (n - 1))]), "p99": r.call(ms[int(0.99 * (n - 1))]), "max": r.call(ms[n - 1]), "sim": r.call(acc.sim / 1000.0 / maxi(acc.steps, 1)), "steps": acc.steps, "anim": r.call(acc.anim / 1000.0 / n), "write": r.call(acc.write / 1000.0 / n), "cpu": r.call(acc.cpu / n),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), "prims": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), "vmem": roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), "scale": snappedf(vp.scaling_3d_scale, 0.01)}
	ms.clear(); acc = {"sim": 0.0, "steps": 0, "anim": 0.0, "write": 0.0, "cpu": 0.0}; return o
