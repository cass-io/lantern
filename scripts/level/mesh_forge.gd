class_name MeshForge
extends RefCounted
## Builds the hero woodland meshes: fluted redwood trunks, drooping bough
## clusters, standing stones, and river ribbons. Gameplay collision stays
## on simple shapes; these meshes are visual only.


static func redwood_trunk(seed: int = 1) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var buf := _Buf.new()
	var rings := 18
	var sides := 14
	for r in rings:
		var t := float(r) / float(rings - 1)
		# Stop short of the full height so the crown covers the tip.
		var y := t * 0.9
		var taper := lerpf(1.0, 0.42, pow(t, 0.85))
		var flare := 1.0 + (1.0 - t) * (1.0 - t) * 0.55
		var radius := 0.5 * taper * flare
		for s in sides + 1:
			var u := float(s) / float(sides)
			var ang := u * TAU
			var flute := 1.0 + 0.07 * sin(ang * 7.0 + t * 3.0) + 0.035 * sin(ang * 13.0)
			var rr := radius * flute
			var pos := Vector3(cos(ang) * rr, y, sin(ang) * rr)
			var n := Vector3(cos(ang), 0.12 * (1.0 - t), sin(ang)).normalized()
			buf.vert(pos, n, Vector2(u * 2.0, t * 3.4))
	for r in rings - 1:
		for s in sides:
			var i := r * (sides + 1) + s
			var j := i + sides + 1
			buf.tri(i, j, i + 1)
			buf.tri(i + 1, j, j + 1)
	for k in 6:
		var ang := float(k) / 6.0 * TAU + rng.randf() * 0.2
		_root(buf, ang, 0.52 + rng.randf() * 0.12)
	return buf.commit()


static func redwood_boughs(seed: int = 2) -> ArrayMesh:
	# Authored in meters for a 20 m reference tree. Callers scale uniformly.
	# Redwoods keep a tall bare bole and a columnar hanging canopy, not a cone.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var buf := _Buf.new()
	var layers := 16
	for layer in layers:
		var t := float(layer) / float(layers - 1)
		var y := lerpf(6.4, 19.2, t)
		var reach := lerpf(4.6, 1.45, pow(t, 0.72))
		var hang := lerpf(2.8, 0.7, t)
		var count := 8 + (layer % 4)
		for i in count:
			var ang := float(i) / float(count) * TAU + t * 0.62 + rng.randf() * 0.24
			var local_reach := reach * (0.72 + rng.randf() * 0.42)
			var local_hang := hang * (0.7 + rng.randf() * 0.55)
			var origin := Vector3(cos(ang) * 0.5, y, sin(ang) * 0.5)
			var tip := Vector3(cos(ang) * local_reach, y - local_hang, sin(ang) * local_reach)
			_bough_branch(buf, origin, tip, lerpf(1.65, 0.85, t), rng)
	for k in 8:
		var ang := float(k) / 8.0 * TAU + rng.randf() * 0.35
		var y := 5.6 + rng.randf() * 1.8
		var reach := 2.4 + rng.randf() * 1.15
		var origin := Vector3(cos(ang) * 0.52, y, sin(ang) * 0.52)
		var tip := Vector3(cos(ang) * reach, y - 1.9 - rng.randf() * 0.4, sin(ang) * reach)
		_bough_branch(buf, origin, tip, 1.15, rng)
	buf.recompute_normals()
	return buf.commit()


static func standing_stone(seed: int = 3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var buf := _Buf.new()
	var rings := 12
	var sides := 8
	for r in rings:
		var t := float(r) / float(rings - 1)
		var radius := lerpf(0.38, 0.28, t) * (1.0 + 0.08 * sin(t * 7.0 + float(seed)))
		if t > 0.88:
			radius *= lerpf(1.0, 0.62, (t - 0.88) / 0.12)
		for s in sides + 1:
			var u := float(s) / float(sides)
			var ang := u * TAU
			var wobble := 1.0 + 0.12 * sin(ang * 2.0 + float(seed)) + 0.05 * sin(ang * 5.0 + t * 4.0)
			var chip := 0.03 * sin(float(seed) * 1.7 + ang * 2.0 + t * 6.0)
			var pos := Vector3(cos(ang) * radius * wobble * 0.78, t + chip * (1.0 - t), sin(ang) * radius * wobble * 0.42)
			buf.vert(pos, Vector3(cos(ang), 0.12, sin(ang)).normalized(), Vector2(u, t))
	for r in rings - 1:
		for s in sides:
			var i := r * (sides + 1) + s
			var j := i + sides + 1
			buf.tri(i, j, i + 1)
			buf.tri(i + 1, j, j + 1)
	# Cap so the menhir reads as carved stone rather than an open tube.
	var top := 1.0
	var cap := buf.vert(Vector3(0.0, top + 0.02, 0.0), Vector3.UP, Vector2(0.5, 0.5))
	var last := (rings - 1) * (sides + 1)
	for s in sides:
		buf.tri(cap, last + s, last + s + 1)
	buf.recompute_normals()
	return buf.commit()


static func water_sheet(size: Vector2, subdiv: int = 18) -> ArrayMesh:
	var buf := _Buf.new()
	var nx := maxi(subdiv, 2)
	var nz := maxi(subdiv, 2)
	for z in nz + 1:
		for x in nx + 1:
			var u := float(x) / float(nx)
			var v := float(z) / float(nz)
			var pos := Vector3((u - 0.5) * size.x, 0.0, (v - 0.5) * size.y)
			buf.vert(pos, Vector3.UP, Vector2(u, v))
	for z in nz:
		for x in nx:
			var i := z * (nx + 1) + x
			buf.tri(i, i + nx + 1, i + 1)
			buf.tri(i + 1, i + nx + 1, i + nx + 2)
	return buf.commit()


static func river_ribbon(points: PackedVector3Array, width: float, y_of: Callable) -> ArrayMesh:
	var buf := _Buf.new()
	if points.size() < 2:
		return buf.commit()
	var left: PackedVector3Array = PackedVector3Array()
	var right: PackedVector3Array = PackedVector3Array()
	for i in points.size():
		var prev: Vector3 = points[maxi(i - 1, 0)]
		var nxt: Vector3 = points[mini(i + 1, points.size() - 1)]
		var dir := Vector3(nxt.x - prev.x, 0.0, nxt.z - prev.z)
		if dir.length() < 0.001:
			dir = Vector3(0.0, 0.0, 1.0)
		dir = dir.normalized()
		var side := Vector3(-dir.z, 0.0, dir.x) * (width * 0.5)
		var y: float = y_of.call(points[i].x, points[i].z)
		left.append(Vector3(points[i].x, y, points[i].z) - side)
		right.append(Vector3(points[i].x, y, points[i].z) + side)
	var steps := 12
	for i in points.size() - 1:
		for s in steps:
			var t0 := float(s) / float(steps)
			var t1 := float(s + 1) / float(steps)
			var l0 := left[i].lerp(left[i + 1], t0)
			var r0 := right[i].lerp(right[i + 1], t0)
			var l1 := left[i].lerp(left[i + 1], t1)
			var r1 := right[i].lerp(right[i + 1], t1)
			var v0 := (float(i) + t0) * 0.35
			var v1 := (float(i) + t1) * 0.35
			var ia := buf.vert(l0, Vector3.UP, Vector2(0.0, v0))
			var ib := buf.vert(r0, Vector3.UP, Vector2(1.0, v0))
			var ic := buf.vert(l1, Vector3.UP, Vector2(0.0, v1))
			var id := buf.vert(r1, Vector3.UP, Vector2(1.0, v1))
			buf.tri(ia, ic, ib)
			buf.tri(ib, ic, id)
	return buf.commit()


static func gable(width: float, height: float, depth: float) -> ArrayMesh:
	var buf := _Buf.new()
	var hw := width * 0.5
	var hd := depth * 0.5
	var faces := [
		[Vector3(-hw, 0.0, hd), Vector3(hw, 0.0, hd), Vector3(0.0, height, hd)],
		[Vector3(hw, 0.0, -hd), Vector3(-hw, 0.0, -hd), Vector3(0.0, height, -hd)],
		[Vector3(-hw, 0.0, -hd), Vector3(-hw, 0.0, hd), Vector3(0.0, height, hd), Vector3(0.0, height, -hd)],
		[Vector3(hw, 0.0, hd), Vector3(hw, 0.0, -hd), Vector3(0.0, height, -hd), Vector3(0.0, height, hd)],
	]
	for face in faces:
		if face.size() == 3:
			var n: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
			var i0 := buf.vert(face[0], n, Vector2(0, 0))
			var i1 := buf.vert(face[1], n, Vector2(1, 0))
			var i2 := buf.vert(face[2], n, Vector2(0.5, 1))
			buf.tri(i0, i1, i2)
		else:
			var n2: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
			var a := buf.vert(face[0], n2, Vector2(0, 0))
			var b := buf.vert(face[1], n2, Vector2(1, 0))
			var c := buf.vert(face[2], n2, Vector2(1, 1))
			var d := buf.vert(face[3], n2, Vector2(0, 1))
			buf.tri(a, b, c)
			buf.tri(a, c, d)
	buf.recompute_normals()
	return buf.commit()


static func city_gate(width: float = 6.4, height: float = 5.6, depth: float = 1.35) -> ArrayMesh:
	var buf := _Buf.new()
	var pier := 1.15
	var half := width * 0.5
	_box(buf, Vector3(-half + pier * 0.5, height * 0.42, 0.0), Vector3(pier, height * 0.84, depth))
	_box(buf, Vector3(half - pier * 0.5, height * 0.42, 0.0), Vector3(pier, height * 0.84, depth))
	_box(buf, Vector3(0.0, height * 0.84, 0.0), Vector3(width, 0.55, depth + 0.12))
	_box(buf, Vector3(0.0, height * 0.98, 0.0), Vector3(width + 0.35, 0.22, depth + 0.28))
	var arch_r := (width - pier * 2.0) * 0.5
	var segs := 10
	for i in segs:
		var a0 := PI * float(i) / float(segs)
		var a1 := PI * float(i + 1) / float(segs)
		var y0 := height * 0.42 + sin(a0) * arch_r
		var y1 := height * 0.42 + sin(a1) * arch_r
		var x0 := cos(a0) * arch_r
		var x1 := cos(a1) * arch_r
		_beam(buf, Vector3(x0, y0, depth * 0.42), Vector3(x1, y1, depth * 0.42), 0.16)
		_beam(buf, Vector3(x0, y0, -depth * 0.42), Vector3(x1, y1, -depth * 0.42), 0.16)
	for i in 5:
		var x := lerpf(-half + 0.35, half - 0.35, float(i) / 4.0)
		_box(buf, Vector3(x, height * 1.08, 0.0), Vector3(0.38, 0.42, depth + 0.18))
	return buf.commit()


static func gate_tower(height: float = 7.4, radius: float = 1.35) -> ArrayMesh:
	var buf := _Buf.new()
	var rings := 8
	var sides := 10
	for r in rings:
		var t := float(r) / float(rings - 1)
		var y := t * height
		var rad := radius * (1.04 - t * 0.08)
		for s in sides + 1:
			var u := float(s) / float(sides)
			var ang := u * TAU
			var pos := Vector3(cos(ang) * rad, y, sin(ang) * rad)
			buf.vert(pos, Vector3(cos(ang), 0.08, sin(ang)).normalized(), Vector2(u, t * 2.4))
	for r in rings - 1:
		for s in sides:
			var i := r * (sides + 1) + s
			var j := i + sides + 1
			buf.tri(i, j, i + 1)
			buf.tri(i + 1, j, j + 1)
	_box(buf, Vector3(0.0, height + 0.12, 0.0), Vector3(radius * 2.45, 0.28, radius * 2.45))
	_box(buf, Vector3(0.0, 0.18, 0.0), Vector3(radius * 2.35, 0.36, radius * 2.35))
	for i in 8:
		var ang := float(i) / 8.0 * TAU
		_box(buf, Vector3(cos(ang) * radius * 0.92, height + 0.52, sin(ang) * radius * 0.92), Vector3(0.4, 0.58, 0.4))
	# Close the shaft so inverted lighting cannot show a hollow black core.
	var lid := buf.vert(Vector3(0.0, height, 0.0), Vector3.UP, Vector2(0.5, 0.5))
	var top_ring := (rings - 1) * (sides + 1)
	for s in sides:
		buf.tri(lid, top_ring + s, top_ring + s + 1)
	return buf.commit()


static func timber_truss(length: float = 8.0, width: float = 3.2, rise: float = 1.15) -> ArrayMesh:
	var buf := _Buf.new()
	var half_l := length * 0.5
	var half_w := width * 0.5
	var plank_count := maxi(6, int(round(length / 0.55)))
	for i in plank_count:
		var z := lerpf(-half_l + 0.28, half_l - 0.28, float(i) / float(plank_count - 1))
		_box(buf, Vector3(0.0, 0.08, z), Vector3(width - 0.08, 0.12, 0.42))
	_box(buf, Vector3(0.0, -0.06, 0.0), Vector3(width, 0.1, length))
	for side in [-1.0, 1.0]:
		var x: float = side * (half_w - 0.08)
		_box(buf, Vector3(x, 0.72, 0.0), Vector3(0.12, 0.12, length))
		_box(buf, Vector3(x, 0.34, 0.0), Vector3(0.1, 0.1, length))
		var posts := 5
		for i in posts:
			var z := lerpf(-half_l + 0.25, half_l - 0.25, float(i) / float(posts - 1))
			_box(buf, Vector3(x, 0.46, z), Vector3(0.14, 0.92, 0.14))
			if i < posts - 1:
				var z2 := lerpf(-half_l + 0.25, half_l - 0.25, float(i + 1) / float(posts - 1))
				_beam(buf, Vector3(x, 0.14, z), Vector3(x, rise * 0.72, z2), 0.09)
				_beam(buf, Vector3(x, rise * 0.72, z), Vector3(x, 0.14, z2), 0.09)
	_box(buf, Vector3(0.0, -0.18, 0.0), Vector3(width * 0.72, 0.12, length * 0.92))
	return buf.commit()


static func heartwood_bole(seed: int = 9) -> ArrayMesh:
	# A short hollow stump with an open crown, not a dark tapering cone.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var buf := _Buf.new()
	var rings := 8
	var sides := 14
	var height := 1.65
	for r in rings:
		var t := float(r) / float(rings - 1)
		var y := t * height
		var radius := lerpf(1.15, 0.82, t) * (1.0 + 0.05 * sin(t * 7.0))
		if t < 0.2:
			radius += (0.2 - t) * 1.8
		for s in sides + 1:
			var u := float(s) / float(sides)
			var ang := u * TAU
			var flute := 1.0 + 0.09 * sin(ang * 4.0 + t * 3.0) + 0.04 * sin(ang * 9.0)
			var rr := radius * flute
			var pos := Vector3(cos(ang) * rr, y, sin(ang) * rr)
			buf.vert(pos, Vector3(cos(ang), 0.12, sin(ang)).normalized(), Vector2(u * 2.0, t * 1.6))
	for r in rings - 1:
		for s in sides:
			var i := r * (sides + 1) + s
			var j := i + sides + 1
			buf.tri(i, j, i + 1)
			buf.tri(i + 1, j, j + 1)
	var outer_top := (rings - 1) * (sides + 1)
	var inner_start := buf.verts.size()
	for r in rings:
		var t := float(r) / float(rings - 1)
		var y := t * height
		var radius := lerpf(0.38, 0.5, t)
		for s in sides + 1:
			var u := float(s) / float(sides)
			var ang := u * TAU
			var pos := Vector3(cos(ang) * radius, y, sin(ang) * radius)
			buf.vert(pos, Vector3(-cos(ang), 0.05, -sin(ang)).normalized(), Vector2(u * 2.0, t))
	for r in rings - 1:
		for s in sides:
			var i := inner_start + r * (sides + 1) + s
			var j := i + sides + 1
			buf.tri(i, i + 1, j)
			buf.tri(i + 1, j + 1, j)
	for s in sides:
		var a0 := outer_top + s
		var a1 := outer_top + s + 1
		var b0 := inner_start + (rings - 1) * (sides + 1) + s
		var b1 := b0 + 1
		buf.tri(a0, b0, a1)
		buf.tri(a1, b0, b1)
	for k in 8:
		var ang := float(k) / 8.0 * TAU + rng.randf() * 0.2
		_root(buf, ang, 0.85 + rng.randf() * 0.35)
	buf.recompute_normals()
	return buf.commit()


static func log_mesh(length: float = 1.0, radius: float = 0.18) -> ArrayMesh:
	var buf := _Buf.new()
	var sides := 10
	for end in 2:
		var z := (float(end) - 0.5) * length
		for s in sides + 1:
			var u := float(s) / float(sides)
			var ang := u * TAU
			var p := Vector3(cos(ang) * radius, sin(ang) * radius, z)
			buf.vert(p, Vector3(cos(ang), sin(ang), 0.0), Vector2(u, float(end)))
	for s in sides:
		buf.tri(s, s + sides + 1, s + 1)
		buf.tri(s + 1, s + sides + 1, s + sides + 2)
	return buf.commit()


static func mesh_from_scene(packed: PackedScene) -> Mesh:
	var node := packed.instantiate()
	var mesh := _find_mesh(node)
	node.free()
	return mesh


static func material_from_scene(packed: PackedScene) -> Material:
	var node := packed.instantiate()
	var mat := _find_material(node)
	node.free()
	return mat


static func _find_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null


static func _find_material(node: Node) -> Material:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override != null:
			return mi.material_override
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var surf := mi.get_active_material(0)
			if surf != null:
				return surf
	for child in node.get_children():
		var found := _find_material(child)
		if found != null:
			return found
	return null


static func _box(buf: _Buf, center: Vector3, size: Vector3) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var corners := [
		center + Vector3(-hx, -hy, -hz),
		center + Vector3(hx, -hy, -hz),
		center + Vector3(hx, -hy, hz),
		center + Vector3(-hx, -hy, hz),
		center + Vector3(-hx, hy, -hz),
		center + Vector3(hx, hy, -hz),
		center + Vector3(hx, hy, hz),
		center + Vector3(-hx, hy, hz),
	]
	var faces := [
		[0, 1, 2, 3, Vector3.DOWN],
		[4, 7, 6, 5, Vector3.UP],
		[0, 4, 5, 1, Vector3.FORWARD],
		[3, 2, 6, 7, Vector3.BACK],
		[0, 3, 7, 4, Vector3.LEFT],
		[1, 5, 6, 2, Vector3.RIGHT],
	]
	for face in faces:
		var n: Vector3 = face[4]
		var p0: Vector3 = corners[face[0]]
		var p1: Vector3 = corners[face[1]]
		var p2: Vector3 = corners[face[2]]
		var p3: Vector3 = corners[face[3]]
		if (p1 - p0).cross(p2 - p0).dot(n) < 0.0:
			var swap := p1
			p1 = p3
			p3 = swap
		var i0 := buf.vert(p0, n, Vector2(0, 0))
		var i1 := buf.vert(p1, n, Vector2(1, 0))
		var i2 := buf.vert(p2, n, Vector2(1, 1))
		var i3 := buf.vert(p3, n, Vector2(0, 1))
		buf.tri(i0, i1, i2)
		buf.tri(i0, i2, i3)


static func _beam(buf: _Buf, a: Vector3, b: Vector3, radius: float) -> void:
	var along := b - a
	if along.length() < 0.001:
		return
	along = along.normalized()
	var side := along.cross(Vector3.UP)
	if side.length() < 0.05:
		side = Vector3.RIGHT
	side = side.normalized() * radius
	var up := along.cross(side).normalized() * radius
	var i0 := buf.vert(a - side - up, -up, Vector2(0, 0))
	var i1 := buf.vert(a + side - up, -up, Vector2(1, 0))
	var i2 := buf.vert(b + side - up, -up, Vector2(1, 1))
	var i3 := buf.vert(b - side - up, -up, Vector2(0, 1))
	if (b - a).cross(side).dot(-up) < 0.0:
		buf.tri(i0, i2, i1)
		buf.tri(i0, i3, i2)
	else:
		buf.tri(i0, i1, i2)
		buf.tri(i0, i2, i3)
	var j0 := buf.vert(a - side + up, up, Vector2(0, 0))
	var j1 := buf.vert(a + side + up, up, Vector2(1, 0))
	var j2 := buf.vert(b + side + up, up, Vector2(1, 1))
	var j3 := buf.vert(b - side + up, up, Vector2(0, 1))
	if (b - a).cross(side).dot(up) < 0.0:
		buf.tri(j0, j1, j2)
		buf.tri(j0, j2, j3)
	else:
		buf.tri(j0, j2, j1)
		buf.tri(j0, j3, j2)


static func _root(buf: _Buf, ang: float, length: float) -> void:
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var side := Vector3(-dir.z, 0.0, dir.x) * 0.1
	var a := dir * 0.28 + Vector3(0.0, 0.08, 0.0)
	var b := dir * (0.28 + length) + Vector3(0.0, 0.01, 0.0)
	var up := Vector3(0.0, 0.07, 0.0)
	var n := Vector3.UP
	var i0 := buf.vert(a - side, n, Vector2(0, 0))
	var i1 := buf.vert(a + side, n, Vector2(1, 0))
	var i2 := buf.vert(b - side * 0.4, n, Vector2(0, 1))
	var i3 := buf.vert(b + side * 0.4, n, Vector2(1, 1))
	buf.tri(i0, i1, i2)
	buf.tri(i1, i3, i2)
	var j0 := buf.vert(a - side + up, n, Vector2(0, 0))
	var j1 := buf.vert(a + side + up, n, Vector2(1, 0))
	buf.tri(j0, j1, i2)
	buf.tri(j1, i3, i2)


static func _bough_branch(buf: _Buf, origin: Vector3, tip: Vector3, width: float, rng: RandomNumberGenerator) -> void:
	# A puff of small crossed cards, so the canopy reads as needle clusters
	# rather than a few large flat slabs or faceted crown blobs.
	var mid := origin.lerp(tip, 0.58)
	mid.y -= 0.22
	var end := tip
	end.y -= 0.55
	var puff := width * 0.62
	for i in 6:
		var twist := float(i) * PI / 3.0
		_card(buf, mid, end, puff, twist)
	var inner := origin.lerp(tip, 0.22)
	inner.y -= 0.1
	for i in 4:
		var twist := float(i) * PI / 2.0 + 0.4
		_card(buf, inner, mid, puff * 0.72, twist)
	rng.randf()


static func _card(buf: _Buf, origin: Vector3, tip: Vector3, width: float, twist: float) -> void:
	var along := tip - origin
	if along.length() < 0.001:
		return
	along = along.normalized()
	var side := along.cross(Vector3.UP)
	if side.length() < 0.05:
		side = Vector3.RIGHT
	side = side.normalized().rotated(Vector3.UP, twist)
	var hang := Vector3.DOWN * (width * 0.95)
	var n := side.cross(hang).normalized()
	if n.length() < 0.1:
		n = along
	var i0 := buf.vert(origin - side * width * 0.18, n, Vector2(0.2, 0.0))
	var i1 := buf.vert(origin + side * width * 0.18, n, Vector2(0.8, 0.0))
	var i2 := buf.vert(tip - side * width * 0.55 + hang, n, Vector2(0.0, 1.0))
	var i3 := buf.vert(tip + side * width * 0.55 + hang, n, Vector2(1.0, 1.0))
	buf.tri(i0, i2, i1)
	buf.tri(i1, i2, i3)


class _Buf:
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()

	func vert(p: Vector3, n: Vector3, uv: Vector2) -> int:
		var i := verts.size()
		verts.append(p)
		norms.append(n)
		uvs.append(uv)
		return i

	func tri(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func recompute_normals() -> void:
		var acc: Array[Vector3] = []
		acc.resize(verts.size())
		for i in acc.size():
			acc[i] = Vector3.ZERO
		var t := 0
		while t < indices.size():
			var ia := indices[t]
			var ib := indices[t + 1]
			var ic := indices[t + 2]
			var n := (verts[ib] - verts[ia]).cross(verts[ic] - verts[ia])
			acc[ia] += n
			acc[ib] += n
			acc[ic] += n
			t += 3
		for i in norms.size():
			if acc[i].length_squared() > 0.00001:
				norms[i] = acc[i].normalized()
			else:
				norms[i] = Vector3.UP

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		if verts.size() > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
