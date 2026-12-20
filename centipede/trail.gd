extends RefCounted

# The axis of a tiny rotation can underflow on almost level triangles.
static func blend(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b,t) if a.dot(b)>0.9995 else a.slerp(b,t)

# Find the next point one chord behind the leader on the recorded route.
# A single monotone walk covers the whole chain, even on tight turns.
static func follow(cells: Array, trail: Array, spacing: float, trim := true):
	var j := 1
	cells[0].sample = trail[0]
	for i in range(1,cells.size()):
		var center: Vector3 = cells[i-1].sample.p
		while j<trail.size()-1 and center.distance_to(trail[j].p)<spacing-0.00001:
			j += 1
		var a: Dictionary = trail[j-1]
		var b: Dictionary = trail[j]
		var d: Vector3 = b.p-a.p
		var v: Vector3 = center-a.p
		var u := v.dot(d.normalized())
		var dist := u+sqrt(maxf(0,spacing*spacing-v.length_squared()+u*u))
		var t := clampf(dist/maxf(0.00001,d.length()),0,1)
		var frame: Dictionary = (a if t<0.5 else b).duplicate()
		frame.p = a.p.lerp(b.p,t)
		frame.n = blend(a.n,b.n,t).normalized()
		frame.f = blend(a.f,b.f,t).slide(frame.n).normalized()
		if a.mode==b.mode and a.has("angle"):
			frame.angle = lerpf(a.angle,b.angle,t)
		cells[i].sample = frame
		cells[i].cursor = j
	if trim:
		trim_tail(cells,trail)

# Keep enough old route for the tail when lateral avoidance shortens a bend.
static func trim_tail(cells: Array, trail: Array):
	var j: int = cells.back().cursor
	var extra := 0.0
	while j<trail.size()-1 and extra<1.4:
		extra += trail[j].p.distance_to(trail[j+1].p)
		j += 1
	trail.resize(j+1)
