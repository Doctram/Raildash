class_name Sculpt
extends RefCounted
# A digital lump of clay. You add shapes (balls, limbs, boxes), they melt together where they touch,
# and bake() wraps a skin of triangles round the result. Spikes, teeth and metal are added as plain
# triangles on top, because those need sharp edges.
#
# Every point of the skin gets a colour, and the colour's 4th number (alpha) says how much it glows:
# 0 = plain rock, 1 = white-hot lava. The game turns that number into light.

const FAR := 1000.0          # "nothing here yet": the value every spot in the clay starts with

enum { BALL, LIMB, BOX, STONE }

var shapes: Array = []       # the clay shapes, in the order they were added
var verts := PackedVector3Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()

# ---- clay shapes ----
# melt = how far the shape blends into its neighbours, in metres (0 = hard join). carve = cut it away instead.
func ball(pos: Vector3, radius: Vector3, col: Color, melt := 0.3, rot := Vector3.ZERO, carve := false) -> void:
	_shape(BALL, Transform3D(Basis.from_euler(rot), pos), radius, 0.0, 0.0, col, melt, carve, radius.length())

func limb(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, melt := 0.3, carve := false) -> void:
	shapes.append({kind = LIMB, a = a, ab = b - a, l2 = maxf((b - a).length_squared(), 1e-6), ra = ra, rb = rb,
		col = col, melt = melt, carve = carve,
		lo = a.min(b) - Vector3.ONE * maxf(ra, rb), hi = a.max(b) + Vector3.ONE * maxf(ra, rb)})

func box(pos: Vector3, half: Vector3, edge: float, col: Color, melt := 0.2, rot := Vector3.ZERO, carve := false) -> void:
	_shape(BOX, Transform3D(Basis.from_euler(rot), pos), half, edge, 0.0, col, melt, carve, half.length())

# a boulder: a ball with flat sides chiselled off it. cuts = how many flat sides
func stone(pos: Vector3, radius: Vector3, col: Color, melt := 0.1, rot := Vector3.ZERO, cuts := 16) -> void:
	_shape(STONE, Transform3D(Basis.from_euler(rot), pos), radius, 0.0, 0.0, col, melt, false, radius.length())
	var dirs := PackedVector3Array()
	var spin := hash(pos) % 628 / 100.0
	for i in cuts:                                   # spread the cuts evenly over the ball, starting at a random turn
		var y := 1.0 - 2.0 * (i + 0.5) / cuts
		var a := i * 2.39996 + spin
		dirs.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	shapes.back().dirs = dirs

func _shape(kind: int, xf: Transform3D, size: Vector3, ra: float, rb: float, col: Color, melt: float, carve: bool, reach: float) -> void:
	var r := Vector3.ONE * reach
	shapes.append({kind = kind, inv = xf.affine_inverse(), size = size, ra = ra, rb = rb, col = col, melt = melt,
		carve = carve, lo = xf.origin - r, hi = xf.origin + r})

# how far point p is from the surface of one shape (negative = inside it)
static func dist(s: Dictionary, p: Vector3) -> float:
	match s.kind:
		LIMB:
			var pa: Vector3 = p - s.a
			var t: float = clampf(pa.dot(s.ab) / s.l2, 0.0, 1.0)
			return (pa - s.ab * t).length() - lerpf(s.ra, s.rb, t)
		BALL:
			var q: Vector3 = s.inv * p
			var a: Vector3 = q / s.size
			var k1: float = (a / s.size).length()
			if k1 < 1e-5: return -minf(s.size.x, minf(s.size.y, s.size.z))
			var k0 := a.length()
			return k0 * (k0 - 1.0) / k1
		STONE:
			var q: Vector3 = (s.inv * p) / s.size
			var far := -1e9
			for d: Vector3 in s.dirs: far = maxf(far, d.dot(q))
			return (far - 0.87) * minf(s.size.x, minf(s.size.y, s.size.z))
		_:
			var q: Vector3 = (s.inv * p).abs() - s.size + Vector3.ONE * s.ra
			return q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - s.ra

static func melt_min(a: float, b: float, k: float) -> float:
	if k <= 0.0: return minf(a, b)
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25

# ---- skin the clay ----
# cell: size of one clay grain in metres (smaller = finer detail, more triangles)
# opt: crack = cracks per metre, crack_deep, crack_wide, crack_glow (0..1), rough = bumpiness in metres, rough_f = bumps per metre
func bake(cell: float, opt := {}) -> void:
	if shapes.is_empty(): return
	var lo := Vector3.ONE * 1e9
	var hi := -lo
	for s in shapes:
		if not s.carve:
			lo = lo.min(s.lo); hi = hi.max(s.hi)
	lo -= Vector3.ONE * cell * 3.0; hi += Vector3.ONE * cell * 3.0
	var n := Vector3i(((hi - lo) / cell).ceil()) + Vector3i.ONE
	var f := PackedFloat32Array(); f.resize(n.x * n.y * n.z); f.fill(FAR)
	for s in shapes:
		var pad: float = s.melt + cell * 2.5
		var i0 := Vector3i(((s.lo - Vector3.ONE * pad - lo) / cell).floor()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
		var i1 := Vector3i(((s.hi + Vector3.ONE * pad - lo) / cell).ceil()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
		for z in range(i0.z, i1.z + 1):
			for y in range(i0.y, i1.y + 1):
				var row := (z * n.y + y) * n.x
				for x in range(i0.x, i1.x + 1):
					var d := dist(s, lo + Vector3(x, y, z) * cell)
					var o := f[row + x]
					f[row + x] = -melt_min(-o, d, s.melt) if s.carve else melt_min(o, d, s.melt)
	# roughen the surface and cut the cracks
	var crack_f: float = opt.get("crack", 0.0)
	var deep: float = opt.get("crack_deep", 0.0)
	var wide: float = opt.get("crack_wide", 0.12)
	var rough: float = opt.get("rough", 0.0)
	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	cells.frequency = crack_f; cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	cells.seed = opt.get("seed", 7)
	var bumps := FastNoiseLite.new()
	bumps.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bumps.frequency = opt.get("rough_f", 0.8); bumps.fractal_octaves = 3; bumps.seed = opt.get("seed", 7)
	var band := cell * 2.0 + deep + rough
	if deep > 0.0 or rough > 0.0:
		for z in n.z:
			for y in n.y:
				var row := (z * n.y + y) * n.x
				for x in n.x:
					var o := f[row + x]
					if absf(o) > band: continue
					var p := lo + Vector3(x, y, z) * cell
					if rough > 0.0: o += bumps.get_noise_3dv(p) * rough
					if deep > 0.0: o += deep * _crack(cells, p, wide)
					f[row + x] = o
	# put one skin point in every grid cube the surface passes through, then join neighbours with triangles
	var at := {}
	var first := verts.size()
	var step := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var off := PackedInt32Array()
	for s in step: off.append((s.z * n.y + s.y) * n.x + s.x)
	var v := PackedFloat32Array(); v.resize(8)
	for z in n.z - 1:
		for y in n.y - 1:
			for x in n.x - 1:
				var i := (z * n.y + y) * n.x + x
				var inside := 0
				for k in 8:
					v[k] = f[i + off[k]]
					if v[k] < 0.0: inside += 1
				if inside == 0 or inside == 8: continue
				var sum := Vector3.ZERO
				var cnt := 0
				for e in edges:
					var a := v[e[0]]
					var b := v[e[1]]
					if (a < 0.0) != (b < 0.0):
						sum += Vector3(step[e[0]]).lerp(Vector3(step[e[1]]), a / (a - b)); cnt += 1
				at[i] = verts.size()
				verts.append(lo + (Vector3(x, y, z) + sum / cnt) * cell)
	var sx := 1
	var sy := n.x
	var sz := n.x * n.y
	for z in range(1, n.z - 1):
		for y in range(1, n.y - 1):
			for x in range(1, n.x - 1):
				var i := (z * n.y + y) * n.x + x
				var a := f[i] < 0.0
				if a != (f[i + sx] < 0.0): _quad(at, i, i - sy, i - sy - sz, i - sz, a)
				if a != (f[i + sy] < 0.0): _quad(at, i, i - sz, i - sz - sx, i - sx, a)
				if a != (f[i + sz] < 0.0): _quad(at, i, i - sx, i - sx - sy, i - sy, a)
	# paint it: colour from the nearest shapes, darker in the creases, glowing in the cracks
	var hot: float = opt.get("crack_glow", 0.0)
	var glow_f := FastNoiseLite.new(); glow_f.frequency = 0.35; glow_f.seed = 3
	for i in range(first, verts.size()):
		var p := verts[i]
		var c := Color(0, 0, 0, 0)
		var w := 0.0
		for s in shapes:
			var d := absf(dist(s, p))
			if d > 0.6: continue
			var k := exp(-d / 0.05) + 1e-6
			c += s.col * k; w += k
		c = c / w if w > 0.0 else Color(0.2, 0.2, 0.2, 0)
		var g := Vector3i(((p - lo) / cell).round()).clamp(Vector3i.ONE * 2, n - Vector3i.ONE * 3)
		var gi := (g.z * n.y + g.y) * n.x + g.x
		var nor := Vector3(f[gi + sx] - f[gi - sx], f[gi + sy] - f[gi - sy], f[gi + sz] - f[gi - sz]).normalized()
		var q := Vector3i(((p + nor * cell * 4.0 - lo) / cell).round()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
		var open := clampf(f[(q.z * n.y + q.y) * n.x + q.x] / (cell * 4.0), 0.0, 1.0)   # 1 = open air in front, 0 = deep in a crease
		var shade := lerpf(0.45, 1.05, open) * (1.0 + bumps.get_noise_3dv(p * 2.3) * 0.25)
		var glow := c.a
		if deep > 0.0:
			var cr := _crack(cells, p, wide)
			# some cracks are full of lava, some have gone cold
			glow = maxf(glow, cr * cr * hot * smoothstep(-0.25, 0.25, glow_f.get_noise_3dv(p)))
			shade *= 1.0 - cr * 0.7
		cols.append(Color(c.r * shade, c.g * shade, c.b * shade, glow).clamp())
	shapes.clear()

static func _crack(cells: FastNoiseLite, p: Vector3, wide: float) -> float:
	return 1.0 - smoothstep(0.0, wide, cells.get_noise_3dv(p) + 1.0)

func _quad(at: Dictionary, a: int, b: int, c: int, d: int, flip: bool) -> void:
	if not (at.has(a) and at.has(b) and at.has(c) and at.has(d)): return
	var q := [at[a], at[b], at[c], at[d]]
	if flip: idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	else: idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]])

# ---- sharp-edged pieces, made straight from triangles ----
func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var n := verts.size()
	verts.append_array([a, b, c]); cols.append_array([ca, cb, cc]); idx.append_array([n, n + 1, n + 2])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := verts.size()
	verts.append_array([a, b, c, d]); cols.append_array([col, col, col, col])
	idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

# a tube that follows a list of points and changes thickness along the way: horns, claws, pipes, bones.
# hard = true gives it flat faces like cut stone
func tube(pts: Array, radii: Array, sides: int, c0: Color, c1: Color, hard := false, squash := 1.0) -> void:
	var rings := []
	var up := Vector3.ZERO
	for i in pts.size():
		var dir: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if up == Vector3.ZERO: up = Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.UP
		var u := (up - dir * up.dot(dir)).normalized()
		up = u
		var w := dir.cross(u)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(pts[i] + (u * cos(a) + w * sin(a) * squash) * radii[i])
		rings.append(ring)
	var last := pts.size() - 1
	if hard:
		for i in last:
			for k in sides:
				var c := c0.lerp(c1, (i + 0.5) / last) * (0.88 + 0.12 * ((k * 7) % 3))
				c.a = c0.lerp(c1, (i + 0.5) / last).a
				var k2 := (k + 1) % sides
				if radii[i + 1] < 0.002: tri(rings[i][k], rings[i][k2], rings[i + 1][k], c, c, c)
				else: quad(rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k], c)
	else:
		var n := verts.size()
		for i in pts.size():
			for k in sides:
				verts.append(rings[i][k]); cols.append(c0.lerp(c1, float(i) / last))
		for i in last:
			for k in sides:
				var k2 := (k + 1) % sides
				var a := n + i * sides
				idx.append_array([a + k, a + k2, a + sides + k2, a + k, a + sides + k2, a + sides + k])
	for e in [0, last]:
		if radii[e] < 0.002: continue
		var c := c0 if e == 0 else c1
		for k in sides:
			var k2 := (k + 1) % sides
			if e == 0: tri(pts[e], rings[e][k2], rings[e][k], c, c, c)
			else: tri(pts[e], rings[e][k], rings[e][k2], c, c, c)

func spike(base: Vector3, tip: Vector3, r: float, sides: int, c0: Color, c1: Color, hard := true) -> void:
	tube([base, base.lerp(tip, 0.45), tip], [r, r * 0.72, 0.0], sides, c0, c1, hard)

# a metal box with cut-off edges, so the light catches them
func plate(xf: Transform3D, size: Vector3, bevel: float, col: Color) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	var lite := col.lightened(0.18); lite.a = col.a
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3]
		var v: Vector3 = ax[(i + 2) % 3]
		for s in [-1.0, 1.0]:
			var c: Vector3 = ax[i] * h[i] * s
			var U := u * (h[(i + 1) % 3] - b)
			var V := v * (h[(i + 2) % 3] - b)
			_face(xf, [c - U - V, c + U - V, c + U + V, c - U + V], ax[i] * s, col)
		for su in [-1.0, 1.0]:           # the 12 cut edges
			for sv in [-1.0, 1.0]:
				var U: Vector3 = u * su
				var V: Vector3 = v * sv
				var hu: float = h[(i + 1) % 3]
				var hv: float = h[(i + 2) % 3]
				var L: Vector3 = ax[i] * (h[i] - b)
				_face(xf, [U * hu + V * (hv - b) - L, U * (hu - b) + V * hv - L, U * (hu - b) + V * hv + L, U * hu + V * (hv - b) + L], U + V, lite)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var S := Vector3(sx, sy, sz)
				var a := Vector3(h.x, h.y - b, h.z - b) * S
				var c := Vector3(h.x - b, h.y, h.z - b) * S
				var d := Vector3(h.x - b, h.y - b, h.z) * S
				if (c - a).cross(d - a).dot(S) < 0.0: tri(xf * a, xf * d, xf * c, lite, lite, lite)
				else: tri(xf * a, xf * c, xf * d, lite, lite, lite)

func _face(xf: Transform3D, p: Array, out: Vector3, col: Color) -> void:
	if ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(out) < 0.0: p.reverse()
	quad(xf * p[0], xf * p[1], xf * p[2], xf * p[3], col)

# a ring (torus), hard-edged
func ring(centre: Vector3, axis: Vector3, r: float, thick: float, sides: int, col: Color, col2 := Color(0, 0, 0, -1), arc := TAU) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var B := col2 if col2.a >= 0.0 else col
	for i in sides:
		var a0 := arc * i / sides
		var a1 := arc * (i + 1) / sides
		var p0 := centre + (u * cos(a0) + v * sin(a0)) * r
		var p1 := centre + (u * cos(a1) + v * sin(a1)) * r
		var c := col if i % 2 == 0 else B
		tube([p0, p1], [thick, thick], 6, c, c, true)

# ---- hand it over ----
func mirrored() -> Sculpt:
	var m := Sculpt.new()
	for v in verts: m.verts.append(Vector3(-v.x, v.y, v.z))
	m.cols = cols.duplicate(); m.idx = idx.duplicate(); m.idx.reverse()
	return m

func to_mesh() -> ArrayMesh:
	bake_check()
	var flipped := idx.duplicate(); flipped.reverse()      # Godot goes round a triangle the other way from the browser
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_COLOR] = cols; arr[Mesh.ARRAY_INDEX] = flipped
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func bake_check() -> void:
	if verts.size() != cols.size(): push_error("Sculpt: %d points but %d colours" % [verts.size(), cols.size()])
	if verts.size() > 65535: push_error("Sculpt: too many points for one part (%d)" % verts.size())
