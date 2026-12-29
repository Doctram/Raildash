extends RefCounted
# MOLGRATH, the Molten Titan: a volcano that learned to walk.
# Every part is built around the joint it turns on, using the same measurements as the game, so his old
# animations fit. "arm", "fist" and "leg" are made once, for the +x side; the game mirrors them for the other side.

const ROCK := Color(0.150, 0.120, 0.125, 0)
const ROCK_DARK := Color(0.085, 0.070, 0.080, 0)
const CRUST := Color(0.235, 0.180, 0.170, 0)          # sun-baked outer plates
const OBSIDIAN := Color(0.05, 0.045, 0.06, 0)
const OBSIDIAN_TIP := Color(0.30, 0.20, 0.22, 0)
const LAVA := Color(1.0, 0.45, 0.10, 1)
const EMBER := Color(0.8, 0.2, 0.05, 0.55)
const TOOTH := Color(0.62, 0.50, 0.40, 0)

const CELL := 0.145                                 # clay grain size for the big parts
const SKIN := {crack = 0.5, crack_deep = 0.13, crack_wide = 0.085, crack_glow = 1.0, rough = 0.07, rough_f = 0.9}

# the parts list: a name, and the function that sculpts it
static func build() -> Dictionary:
	return {body = _body, head = _head, jaw = _jaw, arm = _arm, fist = _fist, leg = _leg}

# where the game puts the three chest cores (his weak points)
const CORES := [Vector3(-1.15, 6.35, 1.42), Vector3(1.15, 6.35, 1.42), Vector3(0, 4.75, 1.56)]

# a rocky crater for a core to sit in
static func _core_seat(s: Sculpt, at: Vector3, size: float) -> void:
	s.stone(at + Vector3(0, 0, -0.55) * size, Vector3(1.22, 1.22, 1.0) * size, CRUST, 0.12 * size, Vector3.ZERO, 22)
	s.ball(at + Vector3(0, 0, 0.22) * size, Vector3(0.68, 0.68, 0.6) * size, Color(0.25, 0.08, 0.04, 0.25), 0.06 * size, Vector3.ZERO, true)

# a crown of black stone claws holding the core, so your eye finds it
static func _core_claws(s: Sculpt, at: Vector3, size: float) -> void:
	for k in 9:
		var a := TAU * k / 9.0 + 0.17
		var out := Vector3(cos(a), sin(a), 0)
		s.tube([at + (out * 0.98 + Vector3(0, 0, -0.35)) * size, at + (out * 1.0 + Vector3(0, 0, 0.22)) * size, at + (out * 0.7 + Vector3(0, 0, 0.62)) * size],
			[0.24 * size, 0.19 * size, 0.0], 5, OBSIDIAN, OBSIDIAN_TIP, true)

static func _body() -> Sculpt:
	var s := Sculpt.new()
	s.stone(Vector3(0, 3.35, -0.3), Vector3(1.9, 1.05, 1.35), ROCK_DARK, 0.3)          # hips
	s.stone(Vector3(0, 4.7, -0.35), Vector3(1.95, 1.5, 1.55), ROCK, 0.5)              # belly
	s.stone(Vector3(0, 6.3, -0.55), Vector3(3.0, 1.75, 1.95), ROCK, 0.6)              # ribcage
	s.stone(Vector3(0, 7.7, -1.35), Vector3(2.3, 1.35, 1.6), ROCK_DARK, 0.5)          # hunched back
	for sd in [-1.0, 1.0]:
		s.stone(Vector3(sd * 1.3, 6.55, 0.55), Vector3(1.3, 1.05, 0.95), CRUST, 0.16, Vector3(0.1, sd * 0.3, sd * 0.12))   # chest slabs
		s.stone(Vector3(sd * 0.62, 5.35, 0.98), Vector3(0.62, 0.4, 0.4), CRUST, 0.1)   # stomach plates
		s.stone(Vector3(sd * 0.95, 4.35, 0.92), Vector3(0.62, 0.42, 0.42), CRUST, 0.1)
		s.stone(Vector3(sd * 1.95, 5.0, 0.1), Vector3(0.6, 1.1, 0.95), ROCK_DARK, 0.2, Vector3(0, 0, sd * -0.25))         # ribs at the side
		# shoulders: two small volcanoes with lava in the crater
		s.stone(Vector3(sd * 3.15, 7.2, -0.5), Vector3(1.65, 1.35, 1.55), CRUST, 0.4, Vector3(0, 0, sd * -0.2))
		s.limb(Vector3(sd * 3.2, 7.7, -0.6), Vector3(sd * 3.55, 9.0, -0.75), 1.25, 0.72, ROCK, 0.3)
		s.ball(Vector3(sd * 3.6, 9.45, -0.76), Vector3(0.62, 0.75, 0.62), LAVA, 0.12, Vector3.ZERO, true)
		s.stone(Vector3(sd * 1.55, 7.75, 0.1), Vector3(0.9, 0.6, 0.7), ROCK, 0.3, Vector3(0, 0, sd * 0.3))   # collar
	s.stone(Vector3(0, 7.75, 0.35), Vector3(0.9, 0.75, 0.8), ROCK_DARK, 0.35)          # neck
	s.stone(Vector3(0, 2.75, 0.45), Vector3(0.6, 0.75, 0.45), CRUST, 0.12)             # loin plate
	for c in CORES: _core_seat(s, c, 1.0)
	s.bake(CELL, SKIN)
	for c in CORES: _core_claws(s, c, 1.0)
	# lava running down from the craters
	for sd in [-1.0, 1.0]:
		s.tube([Vector3(sd * 3.55, 8.78, -0.76), Vector3(sd * 3.57, 8.9, -0.76)], [0.62, 0.55], 10, LAVA, LAVA)
	# obsidian growing out of his back in two rows
	var rows := [[0.0, 9.0, -2.0, 2.5, 0.52], [-1.15, 8.75, -2.0, 1.9, 0.44], [1.2, 8.7, -2.05, 2.1, 0.44], [-0.55, 7.7, -2.65, 1.9, 0.42],
		[0.75, 7.5, -2.65, 1.6, 0.4], [-1.9, 7.6, -2.1, 1.5, 0.36], [2.0, 7.5, -2.1, 1.4, 0.36], [0.1, 6.4, -2.4, 1.5, 0.36]]
	for r in rows:
		var b := Vector3(r[0], r[1] - 0.5, r[2] + 0.35)
		var dir := Vector3(r[0] * 0.28, 0.95, -0.75).normalized()
		s.spike(b, b + dir * (r[3] + 0.6), r[4], 5, OBSIDIAN, OBSIDIAN_TIP)
	for sd in [-1.0, 1.0]:                                                             # shards round each crater
		for k in 5:
			var a := TAU * k / 5.0 + 0.4
			var b := Vector3(sd * 3.5 + cos(a) * 0.78, 8.55, -0.75 + sin(a) * 0.78)
			s.spike(b, b + Vector3(cos(a) * 0.5 + sd * 0.15, 0.95 + 0.3 * (k % 2), sin(a) * 0.5), 0.24, 5, OBSIDIAN, OBSIDIAN_TIP)
	return s

static func _head() -> Sculpt:
	var s := Sculpt.new()
	s.stone(Vector3(0, 0.12, -0.1), Vector3(0.95, 0.85, 0.95), ROCK, 0.2)               # skull
	s.stone(Vector3(0, -0.12, 0.6), Vector3(0.6, 0.34, 0.5), ROCK, 0.2)                 # muzzle / upper jaw
	for sd in [-1.0, 1.0]:
		s.limb(Vector3(sd * 0.1, 0.3, 1.0), Vector3(sd * 0.92, 0.62, 0.5), 0.17, 0.22, ROCK_DARK, 0.06)   # angry brow
		s.stone(Vector3(sd * 0.68, -0.12, 0.52), Vector3(0.3, 0.24, 0.36), CRUST, 0.1)  # cheekbone
		s.ball(Vector3(sd * 0.4, 0.17, 0.92), Vector3(0.25, 0.14, 0.26), LAVA, 0.03, Vector3(0, 0, sd * 0.3), true)      # eye socket
		s.ball(Vector3(sd * 0.13, -0.02, 1.08), Vector3(0.07, 0.1, 0.12), ROCK_DARK, 0.02, Vector3(0, 0, sd * -0.4), true)   # nostril
		s.limb(Vector3(sd * 0.72, -0.1, 0.0), Vector3(sd * 0.7, -0.55, 0.15), 0.26, 0.2, ROCK_DARK, 0.12)  # jaw hinge
	s.ball(Vector3(0, -0.42, 0.55), Vector3(0.42, 0.2, 0.5), LAVA, 0.05, Vector3.ZERO, true)   # roof of the mouth
	s.limb(Vector3(0, 0.75, 0.55), Vector3(0, 0.95, -0.5), 0.16, 0.24, CRUST, 0.12)    # crest
	s.bake(0.078, {crack = 1.1, crack_deep = 0.05, crack_wide = 0.09, crack_glow = 0.9, rough = 0.03, rough_f = 1.6, seed = 11})
	for sd in [-1.0, 1.0]:
		# eyes: slanted slivers of white-hot lava
		s.tube([Vector3(sd * 0.2, 0.09, 0.93), Vector3(sd * 0.4, 0.17, 0.95), Vector3(sd * 0.6, 0.29, 0.78)], [0.03, 0.105, 0.03], 6, LAVA, LAVA)
		# great bull horns: out, forward and up
		s.tube([Vector3(sd * 0.6, 0.55, -0.1), Vector3(sd * 1.15, 0.72, -0.1), Vector3(sd * 1.65, 0.95, 0.12), Vector3(sd * 1.95, 1.4, 0.45), Vector3(sd * 1.95, 1.95, 0.75)],
			[0.34, 0.31, 0.24, 0.15, 0.0], 8, OBSIDIAN, OBSIDIAN_TIP, true)
		s.spike(Vector3(sd * 0.75, 0.35, 0.1), Vector3(sd * 1.25, 0.2, -0.45), 0.15, 5, OBSIDIAN, OBSIDIAN_TIP)
		for k in 3:                                                                    # upper teeth
			var x: float = sd * (0.1 + k * 0.17)
			s.spike(Vector3(x, -0.28, 0.99 - k * 0.1), Vector3(x, -0.52 - (0.16 if k == 1 else 0.0), 1.0 - k * 0.1), 0.075, 5, TOOTH, TOOTH)
	return s

# the jaw turns on its own joint, at the hinge
static func _jaw() -> Sculpt:
	var s := Sculpt.new()
	for sd in [-1.0, 1.0]:
		s.limb(Vector3(sd * 0.6, 0.0, 0.05), Vector3(sd * 0.3, -0.16, 0.95), 0.2, 0.17, ROCK_DARK, 0.12)
	s.stone(Vector3(0, -0.2, 0.92), Vector3(0.36, 0.2, 0.24), CRUST, 0.12)
	s.ball(Vector3(0, -0.12, 0.5), Vector3(0.42, 0.08, 0.5), EMBER, 0.03)              # molten tongue
	s.bake(0.085, {crack = 1.1, crack_deep = 0.04, crack_wide = 0.08, crack_glow = 0.8, rough = 0.03, rough_f = 1.6})
	for sd in [-1.0, 1.0]:
		for k in 3:
			var x: float = sd * (0.12 + k * 0.15)
			var big := 0.2 if k == 2 else 0.0
			s.spike(Vector3(x, -0.05, 0.98 - k * 0.14), Vector3(x * 1.1, 0.2 + big, 1.02 - k * 0.14), 0.07 + big * 0.15, 5, TOOTH, TOOTH)
	s.spike(Vector3(0, -0.3, 0.95), Vector3(0, -0.72, 1.18), 0.16, 5, OBSIDIAN, OBSIDIAN_TIP)   # chin spike
	return s

# upper arm: hangs from the shoulder, elbow at (0.8, -2.9, 0.4)
static func _arm() -> Sculpt:
	var s := Sculpt.new()
	s.limb(Vector3(0.1, -0.3, 0), Vector3(0.75, -2.75, 0.35), 1.0, 0.68, ROCK_DARK, 0.3)
	s.stone(Vector3(0.6, -1.35, 0.15), Vector3(1.0, 1.15, 1.0), ROCK, 0.35, Vector3(0, 0, 0.2))
	s.stone(Vector3(0.95, -0.7, 0.05), Vector3(0.85, 0.75, 0.95), CRUST, 0.12, Vector3(0, 0, 0.35))   # shoulder guard
	s.bake(CELL, SKIN)
	s.spike(Vector3(1.4, -0.7, -0.1), Vector3(2.55, 0.15, -0.35), 0.34, 5, OBSIDIAN, OBSIDIAN_TIP)
	s.spike(Vector3(1.4, -1.35, 0.0), Vector3(2.25, -0.95, -0.25), 0.26, 5, OBSIDIAN, OBSIDIAN_TIP)
	return s

# forearm and fist: turns at the elbow. The core sits on the front of the fist at (0, -3.05, 1.6)
static func _fist() -> Sculpt:
	var s := Sculpt.new()
	s.ball(Vector3(0, 0, 0), Vector3(0.72, 0.72, 0.72), ROCK_DARK, 0.2)
	s.limb(Vector3(0, -0.3, 0.1), Vector3(0, -1.9, 0.4), 0.72, 1.0, ROCK, 0.3)
	s.stone(Vector3(0.45, -1.2, 0.15), Vector3(0.65, 1.0, 0.8), CRUST, 0.12, Vector3(0, 0, 0.1))      # forearm plate
	s.stone(Vector3(0, -2.7, 0.45), Vector3(1.25, 0.95, 1.05), ROCK_DARK, 0.2)                        # back of the hand
	for k in 4:                                                                                      # four fingers curled under it
		var x := -0.87 + k * 0.58
		s.stone(Vector3(x, -3.35, 1.12), Vector3(0.36, 0.36, 0.42), CRUST, 0.05, Vector3.ZERO, 12)      # knuckle
		s.limb(Vector3(x, -3.4, 1.05), Vector3(x, -3.75, 0.35), 0.29, 0.27, ROCK, 0.05)
	s.limb(Vector3(-1.2, -2.3, 0.5), Vector3(-1.05, -3.25, 0.95), 0.4, 0.32, CRUST, 0.06)            # thumb
	_core_seat(s, Vector3(0, -3.05, 1.6), 0.55)
	s.bake(CELL * 0.85, SKIN)
	_core_claws(s, Vector3(0, -3.05, 1.6), 0.55)
	for k in 4:                                                                                      # knuckle spikes
		var x := -0.87 + k * 0.58
		s.spike(Vector3(x, -3.42, 1.35), Vector3(x * 1.05, -3.5, 1.98), 0.17, 5, OBSIDIAN, OBSIDIAN_TIP)
	for k in 3:
		s.spike(Vector3(0.75, -0.7 - k * 0.6, 0.0), Vector3(1.75 - k * 0.12, -0.1 - k * 0.6, -0.45), 0.24, 5, OBSIDIAN, OBSIDIAN_TIP)
	return s

# leg: hangs from the hip, sole at y = -3.1
static func _leg() -> Sculpt:
	var s := Sculpt.new()
	s.limb(Vector3(0, -0.1, 0), Vector3(0.1, -1.5, 0.15), 0.98, 0.78, ROCK, 0.3)
	s.stone(Vector3(0.1, -1.45, 0.62), Vector3(0.6, 0.55, 0.45), CRUST, 0.1)                          # knee
	s.limb(Vector3(0.12, -1.6, 0.1), Vector3(0.18, -2.6, 0.1), 0.8, 0.95, ROCK_DARK, 0.25)
	s.stone(Vector3(0.2, -2.75, 0.35), Vector3(1.05, 0.42, 1.2), ROCK, 0.2)                           # foot
	for k in 3: s.stone(Vector3(-0.42 + k * 0.62, -2.82, 1.4), Vector3(0.34, 0.3, 0.45), CRUST, 0.06)  # toes
	s.ball(Vector3(0.2, -4.05, 0.4), Vector3(4, 0.95, 4), ROCK_DARK, 0.03, Vector3.ZERO, true)       # flat sole
	s.bake(CELL, SKIN)
	s.spike(Vector3(0.1, -1.35, 0.9), Vector3(0.1, -0.85, 1.6), 0.22, 5, OBSIDIAN, OBSIDIAN_TIP)
	for k in 3: s.spike(Vector3(-0.42 + k * 0.62, -2.8, 1.7), Vector3(-0.42 + k * 0.66, -3.02, 2.25), 0.16, 5, OBSIDIAN, OBSIDIAN_TIP)
	return s

# where each part goes when he is put together: [part, its place, true = mirrored]. The numbers match the joints in the game
static func pose() -> Array:
	var P := [["body", Transform3D()], ["head", Transform3D(Basis(), Vector3(0, 8.25, 0.55))], ["jaw", Transform3D(Basis(), Vector3(0, 7.75, 0.67))]]
	for sd in [-1.0, 1.0]:
		var B := Basis.from_scale(Vector3(sd, 1, 1))
		P.append(["arm", Transform3D(B, Vector3(sd * 3.4, 7.1, -0.3))]); P.append(["fist", Transform3D(B, Vector3(sd * 4.2, 4.2, 0.1))])
		P.append(["leg", Transform3D(B, Vector3(sd * 1.55, 3.1, -0.2))])
		P.append(["*core", Vector3(sd * 4.2, 1.15, 1.75), 0.34])          # the cores belong to the game: these are stand-ins
	for c in CORES: P.append(["*core", c + Vector3(0, 0, 0.1), 0.62])
	return P
