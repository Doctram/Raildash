extends RefCounted
# THE CONDUCTOR, the Railyard Wrecker: a rusted engine with a robot bolted on top and a traffic light for a face.
# It is all metal, so almost everything here is plates, pipes and rings instead of clay.
# -z is the front (the plow). You mostly see it from behind (+z), where its core is.

const RUST := Color(0.50, 0.20, 0.10, 0)
const RUST_DARK := Color(0.29, 0.11, 0.065, 0)
const IRON := Color(0.13, 0.13, 0.15, 0)
const IRON_DARK := Color(0.055, 0.055, 0.065, 0)
const STEEL := Color(0.42, 0.42, 0.45, 0)
const BRASS := Color(0.72, 0.48, 0.14, 0)
const YELLOW := Color(0.88, 0.60, 0.05, 0)
const BLACK := Color(0.045, 0.04, 0.045, 0)
const RED := Color(0.50, 0.05, 0.05, 0)
const WHITE := Color(0.75, 0.70, 0.62, 0)
const FIRE := Color(1.0, 0.45, 0.10, 1)
const NAVY := Color(0.07, 0.09, 0.20, 0)

static func build() -> Dictionary:
	return {chassis = _chassis, wheel = _wheel, core = _core, corecap = _corecap, torso = _torso, upper = _upper, fore = _fore,
		lever = _lever, hook = _hook, head = _head}

static func _at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), Vector3(x, y, z))

static func _pipe(s: Sculpt, a: Vector3, b: Vector3, r: float, col: Color, sides := 10) -> void:
	s.tube([a, b], [r, r], sides, col, col, true)

static func _bolt(s: Sculpt, at: Vector3, out: Vector3, r := 0.045) -> void:
	s.tube([at, at + out * r, at + out * r * 1.5], [r, r * 0.8, 0.0], 6, STEEL, STEEL, true)

# yellow and black warning blocks in a row from a to b
static func _hazard(s: Sculpt, a: Vector3, b: Vector3, size: Vector3, n: int, turn := Vector3.ZERO) -> void:
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		s.plate(Transform3D(Basis.from_euler(turn), p), size, 0.015, YELLOW if i % 2 == 0 else BLACK)

static func _chassis() -> Sculpt:
	var s := Sculpt.new()
	# frame and body
	s.plate(_at(0, 0.72, 0), Vector3(2.0, 0.45, 5.9), 0.06, IRON)
	s.plate(_at(0, 1.18, 0.15), Vector3(2.4, 0.66, 5.5), 0.08, RUST)
	s.plate(_at(0, 1.55, 0.1), Vector3(2.62, 0.1, 5.9), 0.03, STEEL)
	for sd in [-1.0, 1.0]:
		for k in 4:                                                       # patched side panels with bolts in the corners
			var z := -1.95 + k * 1.4
			s.plate(_at(sd * 1.21, 1.2, z), Vector3(0.07, 0.52, 1.18), 0.025, [RUST_DARK, RUST, RUST, RUST_DARK][k])
			for dy in [-0.18, 0.18]:
				for dz in [-0.48, 0.48]: _bolt(s, Vector3(sd * 1.245, 1.2 + dy, z + dz), Vector3(sd, 0, 0))
		_hazard(s, Vector3(sd * 1.3, 1.5, -2.7), Vector3(sd * 1.3, 1.5, 2.95), Vector3(0.06, 0.13, 0.33), 16)
		_pipe(s, Vector3(sd * 1.05, 1.72, -0.7), Vector3(sd * 1.05, 1.72, 2.6), 0.08, BRASS)                 # steam pipes on deck
		s.plate(_at(sd * 0.85, 0.42, 2.95), Vector3(0.3, 0.3, 0.3), 0.04, IRON_DARK)                       # buffers at the back
		_pipe(s, Vector3(sd * 0.85, 0.42, 3.05), Vector3(sd * 0.85, 0.42, 3.35), 0.08, STEEL)
		_pipe(s, Vector3(sd * 0.85, 0.42, 3.33), Vector3(sd * 0.85, 0.42, 3.43), 0.24, IRON, 12)
		# twin exhausts at the back corners, still burning inside
		s.tube([Vector3(sd * 0.98, 1.5, 2.45), Vector3(sd * 1.0, 2.1, 2.55), Vector3(sd * 1.12, 2.55, 2.85)], [0.15, 0.15, 0.2], 9, IRON, IRON_DARK, true)
		s.tube([Vector3(sd * 1.12, 2.55, 2.85), Vector3(sd * 1.13, 2.58, 2.87)], [0.15, 0.13], 9, FIRE, FIRE, true)
	# the boiler and smokestack at the front
	s.tube([Vector3(0, 1.95, -0.35), Vector3(0, 1.95, -2.75), Vector3(0, 1.95, -2.95)], [0.68, 0.68, 0.5], 14, RUST_DARK, RUST_DARK, true)
	for z in [-0.75, -1.55, -2.35]: s.tube([Vector3(0, 1.95, z - 0.06), Vector3(0, 1.95, z + 0.06)], [0.73, 0.73], 14, STEEL, STEEL, true)
	s.tube([Vector3(0.7, 1.7, -2.3), Vector3(0.7, 2.25, -2.3), Vector3(0.7, 2.42, -2.3), Vector3(0.7, 2.6, -2.3)], [0.24, 0.24, 0.42, 0.38], 12, IRON, IRON, true)
	s.tube([Vector3(0.7, 2.6, -2.3), Vector3(0.7, 2.61, -2.3)], [0.3, 0.28], 12, FIRE, FIRE, true)
	s.tube([Vector3(-0.35, 2.5, -1.2), Vector3(-0.35, 2.75, -1.2), Vector3(-0.35, 2.92, -1.2)], [0.26, 0.24, 0.0], 12, BRASS, BRASS, true)   # steam dome
	# a face on the smokebox door: slit eyes and a grin of bolted bars, so it glares when it charges past
	s.ring(Vector3(0, 1.95, -2.95), Vector3.BACK, 0.5, 0.06, 14, BRASS)
	for sd in [-1.0, 1.0]:
		s.plate(_at(sd * 0.2, 2.1, -2.96, 0, 0, sd * 0.38), Vector3(0.26, 0.09, 0.05), 0.015, FIRE)
		s.plate(_at(sd * 0.21, 2.2, -2.98, 0, 0, sd * 0.38), Vector3(0.34, 0.07, 0.12), 0.02, IRON)
	s.plate(_at(0, 1.76, -2.96), Vector3(0.6, 0.18, 0.05), 0.015, FIRE)
	for k in 6: s.plate(_at(-0.25 + k * 0.1, 1.76, -2.99), Vector3(0.045, 0.24, 0.05), 0.012, IRON)
	# cowcatcher: a wedge of iron teeth, with a yellow lip
	for k in 9:
		var x := -1.32 + k * 0.33
		var reach := -4.25 + absf(x) * 0.5
		s.tube([Vector3(x * 0.8, 1.25, -3.0), Vector3(x, 0.55, (reach - 3.0) * 0.5 - 0.1), Vector3(x * 1.04, 0.14, reach)], [0.1, 0.12, 0.06], 5, YELLOW if k % 2 == 0 else BLACK, YELLOW if k % 2 == 0 else BLACK, true)
	s.plate(_at(0, 1.2, -3.02), Vector3(2.5, 0.3, 0.24), 0.05, IRON)
	s.plate(_at(0, 0.55, -3.0), Vector3(2.5, 0.22, 0.3), 0.05, IRON)
	for sd in [-1.0, 1.0]:                                                # headlamps
		_pipe(s, Vector3(sd * 0.8, 1.55, -2.85), Vector3(sd * 0.8, 1.55, -3.2), 0.22, BRASS, 12)
		_pipe(s, Vector3(sd * 0.8, 1.55, -3.2), Vector3(sd * 0.8, 1.55, -3.22), 0.17, FIRE, 12)
	# back wall round the core: armour plate, warning stripes, bolts
	s.plate(_at(0, 1.05, 2.93), Vector3(2.3, 1.0, 0.12), 0.04, RUST_DARK)
	_hazard(s, Vector3(-1.15, 0.62, 3.0), Vector3(1.15, 0.62, 3.0), Vector3(0.2, 0.13, 0.05), 11, Vector3(0, 0, 0.0))
	for sd in [-1.0, 1.0]:
		for y in [0.82, 1.1, 1.38]: _bolt(s, Vector3(sd * 1.03, y, 2.99), Vector3.BACK, 0.05)
		s.tube([Vector3(sd * 0.95, 1.6, 2.7), Vector3(sd * 0.9, 1.5, 3.12), Vector3(sd * 0.62, 1.32, 3.12)], [0.07, 0.07, 0.07], 8, BRASS, BRASS)   # hoses into the core
	return s

# a spoked iron wheel, turning round x
static func _wheel() -> Sculpt:
	var s := Sculpt.new()
	s.ring(Vector3.ZERO, Vector3.RIGHT, 0.385, 0.068, 18, IRON)
	for sd in [-1.0, 1.0]: s.ring(Vector3(sd * 0.09, 0, 0), Vector3.RIGHT, 0.38, 0.05, 18, STEEL)
	s.tube([Vector3(-0.19, 0, 0), Vector3(0.19, 0, 0)], [0.12, 0.12], 10, RUST, RUST, true)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(0, cos(a), sin(a))
		s.tube([d * 0.08, d * 0.37], [0.075, 0.06], 4, RUST, RUST, true)
	s.plate(_at(0, -0.24, 0), Vector3(0.13, 0.17, 0.36), 0.03, RUST)      # counterweight, so you can see it spin
	return s

# the housing round the core. The core itself, its glow and its cap belong to the game
static func _core() -> Sculpt:
	var s := Sculpt.new()
	s.tube([Vector3(0, 0, -0.1), Vector3(0, 0, 0.1), Vector3(0, 0, 0.16)], [0.7, 0.7, 0.6], 16, IRON, IRON, true)
	s.ring(Vector3(0, 0, 0.12), Vector3.BACK, 0.6, 0.1, 16, YELLOW, BLACK)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		_bolt(s, Vector3(cos(a) * 0.6, sin(a) * 0.6, 0.2), Vector3.BACK, 0.045)
	return s

# the iron cap that slides up off the core. It lies along y because the game tips it over
static func _corecap() -> Sculpt:
	var s := Sculpt.new()
	s.tube([Vector3(0, -0.11, 0), Vector3(0, 0.08, 0), Vector3(0, 0.15, 0)], [0.5, 0.5, 0.38], 16, STEEL, STEEL, true)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		s.tube([Vector3(0, 0.17, 0), Vector3(cos(a) * 0.4, 0.13, sin(a) * 0.4)], [0.07, 0.05], 4, RUST_DARK, RUST_DARK, true)
	s.tube([Vector3(0, 0.12, 0), Vector3(0, 0.24, 0)], [0.13, 0.1], 8, RED, RED, true)
	return s

static func _torso() -> Sculpt:
	var s := Sculpt.new()
	# a turntable, then a barrel chest like an upright boiler
	s.tube([Vector3(0, -0.06, 0), Vector3(0, 0.1, 0)], [0.8, 0.72], 16, STEEL, IRON, true)
	s.tube([Vector3(0, 0.08, 0), Vector3(0, 0.35, 0), Vector3(0, 0.95, 0), Vector3(0, 1.3, 0), Vector3(0, 1.5, 0)], [0.62, 0.88, 0.98, 0.84, 0.42], 14, RUST, RUST, true, 0.78)
	for y in [0.4, 0.95]:
		var r := 0.93 if y < 0.5 else 1.02
		s.tube([Vector3(0, y - 0.05, 0), Vector3(0, y + 0.05, 0)], [r, r], 14, IRON, IRON, true, 0.78)
		for k in 14:
			var a := TAU * (k + 0.5) / 14.0
			_bolt(s, Vector3(cos(a) * r * 0.77, y, sin(a) * r * 0.98), Vector3(cos(a), 0, sin(a)), 0.035)
	# furnace door in its back, facing you, burning behind the bars
	s.plate(_at(0, 0.67, 0.98), Vector3(0.95, 0.66, 0.16), 0.05, IRON)
	s.plate(_at(0, 0.67, 1.03), Vector3(0.74, 0.46, 0.09), 0.02, FIRE)
	for k in 5: s.plate(_at(-0.3 + k * 0.15, 0.67, 1.09), Vector3(0.055, 0.5, 0.07), 0.02, IRON_DARK)
	s.plate(_at(0, 0.67, -1.0), Vector3(0.9, 0.55, 0.1), 0.04, RUST_DARK)
	# pressure gauge, needle deep in the red
	s.tube([Vector3(0.52, 1.22, 0.62), Vector3(0.56, 1.26, 0.78)], [0.17, 0.17], 12, BRASS, BRASS, true)
	s.tube([Vector3(0.56, 1.26, 0.78), Vector3(0.562, 1.262, 0.79)], [0.135, 0.13], 12, WHITE, WHITE, true)
	s.tube([Vector3(0.565, 1.24, 0.8), Vector3(0.65, 1.31, 0.79)], [0.02, 0.008], 4, RED, RED, true)
	for sd in [-1.0, 1.0]:
		var z: float = sd * 0.3                                            # its arms are set one forward, one back
		s.tube([Vector3(sd * 0.7, 1.12, z * 0.6), Vector3(sd * 1.12, 1.15, z)], [0.24, 0.2], 9, IRON, IRON, true)
		# shoulder armour: three overlapping plates and a spike
		for k in 3: s.plate(_at(sd * (0.95 + k * 0.17), 1.52 - k * 0.12, z, 0, 0, sd * -(0.25 + k * 0.32)), Vector3(0.42, 0.09, 0.78 - k * 0.08), 0.03, [RUST, RUST_DARK, RUST][k])
		s.spike(Vector3(sd * 1.0, 1.52, z), Vector3(sd * 1.2, 2.0, z), 0.11, 6, STEEL, STEEL)
		s.tube([Vector3(sd * 0.45, 0.25, 0.68), Vector3(sd * 0.75, 0.55, 0.9), Vector3(sd * 0.66, 1.1, 0.72)], [0.06, 0.06, 0.06], 8, BRASS, BRASS)
	# neck: a mast with a coiled cable
	s.tube([Vector3(0.12, 1.4, -0.05), Vector3(0.2, 2.5, -0.1)], [0.17, 0.12], 8, IRON, IRON, true)
	for k in 5: s.ring(Vector3(0.13 + k * 0.014, 1.6 + k * 0.17, -0.06), Vector3(0.1, 1, 0), 0.19 - k * 0.01, 0.035, 9, RED)
	return s

# upper arm: hangs 1.3 down from the shoulder
static func _upper() -> Sculpt:
	var s := Sculpt.new()
	s.tube([Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0)], [0.25, 0.25], 10, STEEL, STEEL, true)
	s.plate(_at(0, -0.5, 0), Vector3(0.28, 0.75, 0.32), 0.06, RUST)
	_pipe(s, Vector3(0, -0.8, 0), Vector3(0, -1.3, 0), 0.1, STEEL, 8)
	for sd in [-1.0, 1.0]:
		_pipe(s, Vector3(sd * 0.19, -0.2, 0.05), Vector3(sd * 0.19, -0.75, 0.05), 0.06, IRON, 7)
		_pipe(s, Vector3(sd * 0.19, -0.7, 0.05), Vector3(sd * 0.16, -1.25, 0), 0.035, STEEL, 6)
	return s

# forearm: hangs 1.1 down from the elbow
static func _fore() -> Sculpt:
	var s := Sculpt.new()
	s.tube([Vector3(-0.21, 0, 0), Vector3(0.21, 0, 0)], [0.2, 0.2], 10, YELLOW, YELLOW, true)
	s.tube([Vector3(0, -0.05, 0), Vector3(0, -0.35, 0), Vector3(0, -0.8, 0), Vector3(0, -1.05, 0)], [0.13, 0.22, 0.17, 0.13], 8, RUST_DARK, IRON, true)
	s.ring(Vector3(0, -0.4, 0), Vector3.UP, 0.21, 0.04, 8, STEEL)
	s.ring(Vector3(0, -0.85, 0), Vector3.UP, 0.17, 0.04, 8, STEEL)
	return s

# a railway switch lever, gripped in a clamp
static func _lever() -> Sculpt:
	var s := Sculpt.new()
	s.plate(_at(0, 0, 0), Vector3(0.34, 0.24, 0.34), 0.05, IRON)
	for k in 6: s.plate(_at(0, -0.62 + k * 0.24, 0), Vector3(0.14, 0.24, 0.14), 0.02, RED if k % 2 == 0 else WHITE)
	s.tube([Vector3(0, 0.78, 0), Vector3(0, 0.95, 0)], [0.13, 0.13], 8, RED, RED, true)
	s.plate(_at(0, -0.82, 0), Vector3(0.36, 0.18, 0.2), 0.05, STEEL)
	return s

# a crane hook. The game turns this piece a quarter turn round y
static func _hook() -> Sculpt:
	var s := Sculpt.new()
	s.plate(_at(0, 0.02, 0), Vector3(0.24, 0.26, 0.3), 0.05, YELLOW)
	var pts := []
	for k in 9:
		var a := PI * 0.5 - k * PI * 1.35 / 8.0
		pts.append(Vector3(cos(a) * 0.36, -0.42 + sin(a) * 0.36, 0))
	s.tube(pts, [0.07, 0.1, 0.12, 0.13, 0.13, 0.12, 0.1, 0.06, 0.0], 7, STEEL, STEEL, true)
	return s

# the traffic light. The three lamps belong to the game: they sit at y = 1.3, 0.8 and 0.3, facing +z
static func _head() -> Sculpt:
	var s := Sculpt.new()
	s.plate(_at(0, 0.8, 0), Vector3(1.0, 1.66, 0.7), 0.08, IRON_DARK)
	s.plate(_at(0, 0.8, -0.05), Vector3(1.36, 1.86, 0.1), 0.04, IRON)     # back board with a warning border
	for sd in [-1.0, 1.0]:
		_hazard(s, Vector3(sd * 0.63, -0.08, 0.02), Vector3(sd * 0.63, 1.68, 0.02), Vector3(0.1, 0.2, 0.05), 9)
		s.tube([Vector3(sd * 0.5, 1.45, -0.3), Vector3(sd * 0.95, 1.5, -0.3), Vector3(sd * 1.0, 1.75, -0.3)], [0.07, 0.07, 0.13], 8, BRASS, BRASS, true)   # horns that blow steam
	for i in 3:
		var y := 1.3 - i * 0.5
		s.ring(Vector3(0, y, 0.36), Vector3.BACK, 0.25, 0.04, 14, STEEL)
		for k in 7:                                                       # a curved hood over each lamp
			var a := PI * (0.08 + 0.84 * (k + 0.5) / 7.0)
			s.plate(_at(cos(a) * 0.29, y + sin(a) * 0.29, 0.5, 0, 0, a - PI * 0.5), Vector3(0.12, 0.035, 0.36), 0.01, IRON_DARK)
	# the conductor's cap: navy cloth, gold band, badge and a shiny peak
	s.tube([Vector3(0, 1.62, -0.02), Vector3(0, 1.86, -0.02)], [0.6, 0.6], 16, NAVY, NAVY, true, 0.8)
	s.tube([Vector3(0, 1.68, -0.02), Vector3(0, 1.76, -0.02)], [0.625, 0.625], 16, BRASS, BRASS, true, 0.8)
	s.tube([Vector3(0, 1.86, -0.02), Vector3(0, 2.05, -0.07), Vector3(0, 2.14, -0.09)], [0.6, 0.8, 0.7], 16, NAVY, NAVY, true, 0.82)
	s.tube([Vector3(0, 1.9, 0.52), Vector3(0, 1.93, 0.6)], [0.13, 0.1], 6, BRASS, BRASS, true)
	for k in 7:                                                           # the peak, tipped down over its "eyes"
		var x := -0.42 + k * 0.14
		s.plate(_at(x, 1.67 - absf(x) * 0.12, 0.62 - x * x * 0.8, 0.32, 0, x * -0.25), Vector3(0.15, 0.04, 0.36), 0.012, BLACK)
	return s

# where each part goes when it is put together. The numbers match the joints in the game
static func pose() -> Array:
	var P := [["chassis", Transform3D()], ["core", _at(0, 1, 3)], ["corecap", _at(0, 1, 3.22, PI / 2)], ["torso", _at(0, 1.6, 0.5)], ["head", _at(0.2, 4.1, 0.4)]]
	for sd in [-1.0, 1.0]:
		for z in [-2.1, -0.7, 0.7, 2.1]: P.append(["wheel", _at(sd * 1.3, 0.45, z)])
		var sh := _at(sd * 1.15, 2.75, 0.5 + sd * 0.3, -0.3)
		var el := sh * _at(0, -1.3, 0, -0.5)
		P.append(["upper", sh]); P.append(["fore", el]); P.append(["lever" if sd > 0 else "hook", el * _at(0, -1.1, 0, 0, 0.0 if sd > 0 else PI / 2)])
	for i in 3: P.append(["*lamp%d" % i, Vector3(0.2, 5.4 - i * 0.5, 0.78), 0.24])
	return P
