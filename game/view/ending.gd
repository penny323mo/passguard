class_name Ending extends RefCounted
## The seconds after a battle is decided. Only what is seen: the result, the score and the replay are already settled, and nothing here counts as a kill.
## The gate gave way: those who stormed it pour through, those who held it go down. It held: the defenders cheer and what is left of the attackers runs.
static func step(s: Sim, age: float, arch := false) -> void: # arch: they must all pass one gateway, otherwise they come over the whole width
	var broke := s.gate_hp <= 0; s.tick += 1; s.bolts.clear()
	for p: Dictionary in s.proj: p.t = minf(p.t + Sim.DT, p.dur)
	s.proj = s.proj.filter(func(p: Dictionary) -> bool: return p.t < p.dur)
	for i in s.n:
		if not s.used[i]: continue
		s.px[i] = s.x[i]; s.pd[i] = s.d[i]; s.pyaw[i] = s.yaw[i]; s.flash[i] = maxf(0.0, s.flash[i] - Sim.DT * 6.5); s.st_t[i] += Sim.DT
		if not s.alive[i]:
			if s.st_t[i] > Sim.CORPSE + 0.6: s._release(i)
			continue
		var own := float((i * 73 + s.gen[i] * 37) % 97) / 97.0; var k := s.kind[i]
		if k == Sim.Kind.CATAPULT: continue
		if s.foe[i]:
			if s.st[i] != Sim.St.MOVE: s._state(i, Sim.St.MOVE)
			var pace: float = float(s.K[k].speed) * (2.2 if k < Sim.Kind.GIANT else 1.7); s.spd[i] = pace; var way := Vector2(0.0, 1.0)
			if broke: way = Vector2(0.0, -1.0)
			if broke and arch: way = Vector2(clampf(((own - 0.5) * 0.7 - s.x[i]) * 2.0, -1.0, 1.0) * clampf(2.0 - s.d[i] * 0.3, 0.3, 1.8), -1.0).normalized()
			s.x[i] += way.x * pace * Sim.DT; s.d[i] += way.y * pace * Sim.DT; s.yaw[i] = lerp_angle(s.yaw[i], atan2(way.x, -way.y), 0.12)
			if s.d[i] < -1.5 or s.d[i] > 21.0: s._release(i)
		elif broke:
			if age > 0.15 + own * 1.3: s.alive[i] = 0; s._state(i, Sim.St.DEAD)
		elif s.st[i] != Sim.St.IDLE: s._state(i, Sim.St.IDLE)
