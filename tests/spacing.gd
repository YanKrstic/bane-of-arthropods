extends RefCounted

static func depth(arena) -> float:
	var volumes = arena.get_node("Occupancy").volumes
	var worst := 0.0
	for i in volumes.size():
		var a = volumes[i]
		for j in range(i):
			var b = volumes[j]
			if a.actor==b.actor and absi(a.index-b.index)<=1:
				continue
			var overlap: float = a.radius+b.radius-a.part.global_position.distance_to(b.part.global_position)
			worst = maxf(worst,overlap)
	return worst
