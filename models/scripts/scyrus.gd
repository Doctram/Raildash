extends RefCounted
# SCYRUS, the Five-Headed Reaper: a starved, winged horror in a burning robe, with five dragon skulls on long necks.
# One head, one jaw and one neck bone are made here; the game uses them five times over.

const FLESH := Color(0.20, 0.10, 0.15, 0)
const FLESH_DARK := Color(0.10, 0.05, 0.085, 0)
const BONE := Color(0.62, 0.53, 0.42, 0)
const BONE_DARK := Color(0.34, 0.26, 0.21, 0)
const HORN := Color(0.10, 0.07, 0.08, 0)
const CLOTH := Color(0.10, 0.055, 0.15, 0)
const CLOTH_FOLD := Color(0.035, 0.02, 0.06, 0)
const BURNT := Color(0.9, 0.3, 0.05, 0.85)          # the smouldering edge of the robe and the wings
const SOUL := Color(1.0, 0.45, 0.10, 1)
const EYE := Color(1.0, 0.75, 0.15, 1)
const IRON := Color(0.10, 0.09, 0.11, 0)

static func build() -> Dictionary:
	return {torso = _torso, cloak = _cloak, rag = _rag, wing = _wing, neck = _neck, head = _head, jaw = _jaw,
		limb = _limb, elbow = _elbow, hand = _hand, shaft = _shaft, blade = _blade}

static func _torso() -> Sculpt:
	var s := Sculpt.new()
	s.limb(Vector3(0, 2.7, -0.25), Vector3(0, 4.9, -0.35), 0.34, 0.42, FLESH_DARK, 0.2)             # spine
	s.ball(Vector3(0, 4.5, -0.15), Vector3(0.95, 0.85, 0.55), FLESH_DARK, 0.25)                     # chest
	s.ball(Vector3(0, 4.15, 0.32), Vector3(0.62, 0.75, 0.55), Color(0.5, 0.15, 0.05, 0.25), 0.05, Vector3.ZERO, true)   # hollow behind the ribs
	s.limb(Vector3(0, 4.85, 0.42), Vector3(0, 4.0, 0.62), 0.13, 0.09, BONE, 0.06)                   # breastbone
	for sd in [-1.0, 1.0]:
		s.ball(Vector3(sd * 1.12, 4.95, -0.02), Vector3(0.52, 0.42, 0.5), FLESH, 0.2)                # shoulders
		s.limb(Vector3(sd * 0.1, 4.9, 0.4), Vector3(sd * 1.05, 5.12, 0.15), 0.11, 0.13, BONE, 0.08)  # collarbone
		s.limb(Vector3(sd * 0.85, 4.75, -0.35), Vector3(sd * 0.3, 3.3, -0.2), 0.32, 0.24, FLESH, 0.2)   # back muscle
		for k in 5:                                                                                  # ribs, curving round from the back
			var y := 4.72 - k * 0.27
			var w := 0.92 - k * 0.075
			var r := 0.082 - k * 0.005
			var a := Vector3(sd * 0.25, y + 0.14, -0.45)
			var b := Vector3(sd * w, y + 0.02, -0.02)
			var c := Vector3(sd * w * 0.78, y - 0.12, 0.45)
			var d := Vector3(sd * 0.08, y - 0.06 - k * 0.03, 0.62)
			s.limb(a, b, r, r, BONE_DARK, 0.04); s.limb(b, c, r, r, BONE, 0.04)
			if k < 4: s.limb(c, d, r, r * 0.8, BONE, 0.04)
	s.bake(0.072, {rough = 0.02, rough_f = 2.5})
	# the burning heart in the cage
	s.tube([Vector3(0, 3.8, 0.12), Vector3(0, 4.0, 0.14), Vector3(0, 4.25, 0.15), Vector3(0, 4.5, 0.12)], [0.0, 0.2, 0.27, 0.0], 8, SOUL, SOUL)
	for sd in [-1.0, 1.0]:                                                                           # shoulder spikes, sweeping back
		for k in 3:
			var b := Vector3(sd * (1.0 + k * 0.17), 5.22 - k * 0.07, 0.05)
			s.tube([b, b + Vector3(sd * 0.14, 0.34, -0.1), b + Vector3(sd * (0.36 + k * 0.12), 0.72 - k * 0.1, -0.42)], [0.12, 0.085, 0.0], 6, BONE_DARK, BONE, true)
	return s

# the robe: rings of cloth from the ribs to the floor, pulled in and out to make folds, with a burnt ragged hem
static func _cloak() -> Sculpt:
	var s := Sculpt.new()
	var round_n := 72
	var rows := 14
	var tear := FastNoiseLite.new(); tear.frequency = 0.9; tear.seed = 5
	for j in rows + 1:
		var v := float(j) / rows
		for i in round_n:
			var a := TAU * i / round_n
			var edge := tear.get_noise_2d(cos(a) * 3.0, sin(a) * 3.0) * 0.8 + 0.22 * sin(a * 9.0)     # how far down this strip reaches
			var y := lerpf(3.75, -0.05 + edge * 0.55, v)
			var fold := sin(a * 9.0 + v * 1.3) * 0.5 + sin(a * 17.0 + 1.0) * 0.22
			var r := lerpf(0.62, 1.72, pow(v, 0.8)) + fold * 0.2 * smoothstep(0.05, 0.8, v)
			s.verts.append(Vector3(cos(a) * r * 1.05, y, sin(a) * r * 0.92 - 0.1))
			var c := CLOTH_FOLD.lerp(CLOTH, clampf(fold * 0.8 + 0.55, 0.0, 1.0)) * lerpf(1.25, 0.8, v)
			c.a = 0.0
			if j >= rows - 1: c = c.lerp(BURNT, 1.0 if j == rows else 0.12)
			s.cols.append(c)
	for j in rows:
		for i in round_n:
			var a := j * round_n + i
			var b := j * round_n + (i + 1) % round_n
			s.idx.append_array([a, b, b + round_n, a, b + round_n, a + round_n])
	# a belt of skulls and iron at the waist
	s.ring(Vector3(0, 3.35, -0.12), Vector3.UP, 0.74, 0.085, 18, IRON)
	for k in 5:
		var a := PI * 0.5 + (k - 2) * 0.5
		_little_skull(s, Vector3(cos(a) * 0.82, 3.24, sin(a) * 0.82 - 0.12), 0.17, atan2(cos(a), sin(a)))
	return s

static func _little_skull(s: Sculpt, at: Vector3, size: float, turn: float) -> void:
	var k := Sculpt.new()
	k.ball(Vector3(0, 0.1, 0), Vector3(0.85, 0.85, 0.9), BONE, 0.1)
	k.box(Vector3(0, -0.6, 0.3), Vector3(0.45, 0.4, 0.4), 0.12, BONE, 0.3)
	for sd in [-1.0, 1.0]: k.ball(Vector3(sd * 0.36, 0.0, 0.78), Vector3(0.25, 0.24, 0.3), Color(0.8, 0.25, 0.05, 0.7), 0.05, Vector3.ZERO, true)
	k.bake(0.2)
	var B := Basis.from_euler(Vector3(0, turn, 0)).scaled(Vector3.ONE * size)
	var n := s.verts.size()
	for v in k.verts: s.verts.append(at + B * v)
	s.cols.append_array(k.cols)
	for i in k.idx: s.idx.append(n + i)

# one hanging strip of torn robe; twelve of these flap round the hem
static func _rag() -> Sculpt:
	var s := Sculpt.new()
	var rows := 6
	for j in rows + 1:
		var v := float(j) / rows
		var w := 0.3 * (1.0 - v * v * 0.95)
		var z := sin(v * 4.0) * 0.1
		for i in 3:
			s.verts.append(Vector3((i - 1) * w + sin(v * 5.0) * 0.05, 0.25 - v * 1.6, z + (0.06 if i == 1 else 0.0)))
			var c := CLOTH * (1.0 - v * 0.4); c.a = 0.0
			s.cols.append(c.lerp(BURNT, smoothstep(0.72, 1.0, v)))
	for j in rows:
		for i in 2:
			var a := j * 3 + i
			s.idx.append_array([a, a + 1, a + 4, a, a + 4, a + 3])
	return s

# a bat wing, joined to the back at (0, 0, 0) and reaching out along +x
static func _wing() -> Sculpt:
	var s := Sculpt.new()
	var wrist := Vector3(3.3, 3.1, -0.1)
	var tips := [Vector3(6.7, 3.0, -0.5), Vector3(6.2, 0.4, -0.35), Vector3(4.7, -0.9, -0.2), Vector3(2.9, -1.45, -0.1), Vector3(0.75, -1.0, 0.0)]
	var skin := Color(0.24, 0.045, 0.075, 0)
	var vein := Color(0.42, 0.09, 0.08, 0.05)
	var wear := FastNoiseLite.new(); wear.frequency = 0.8
	for f in tips.size():                                                 # stretch skin between each pair of fingers
		var A: Vector3 = tips[f]
		var B: Vector3 = tips[f + 1] if f < 4 else Vector3(0, 0, 0)
		var nu := 10
		var nv := 9
		var n := s.verts.size()
		for j in nv + 1:
			for i in nu + 1:
				var u := float(i) / nu
				var v := float(j) / nv
				var rim := 1.0 - (0.26 if f < 4 else 0.1) * sin(PI * u) - absf(wear.get_noise_2d(f * 31.0 + u * 9.0, 0.0)) * 0.16 * sin(PI * u)   # scalloped, tattered edge
				var p := wrist.lerp(A.lerp(B, u), v * rim)
				p.z -= sin(PI * u) * v * 0.42                                    # the skin bellies out like a sail
				s.verts.append(p)
				var c := skin.lerp(vein, pow(absf(sin(u * PI * 3.0 + v * 2.0)), 12.0) * 0.8) * lerpf(1.15, 0.7, v)
				c.a = 0.0
				s.cols.append(c.lerp(BURNT, 0.9 if j == nv else 0.0))
		for j in nv:
			for i in nu:
				var a := n + j * (nu + 1) + i
				s.idx.append_array([a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1])
	s.tube([Vector3(0, 0, 0), Vector3(1.5, 1.75, 0.12), wrist], [0.22, 0.17, 0.15], 8, FLESH, BONE_DARK)   # arm bone
	for f in 4:                                                           # finger bones, bowed a little
		var t: Vector3 = tips[f]
		s.tube([wrist, wrist.lerp(t, 0.5) + Vector3(0.12, 0.16, 0.06), t], [0.11, 0.075, 0.015], 6, BONE_DARK, BONE)
	s.tube([wrist, wrist + Vector3(0.05, 0.45, 0.15), wrist + Vector3(0.4, 0.85, 0.35)], [0.14, 0.1, 0.0], 6, BONE_DARK, BONE, true)      # thumb claw
	return s

# one neck bone, about 1 unit in radius; the game shrinks it and lines five up along each neck (y points up the neck)
static func _neck() -> Sculpt:
	var s := Sculpt.new()
	s.limb(Vector3(0, -0.75, 0), Vector3(0, 0.75, 0), 0.78, 0.7, FLESH, 0.2)
	s.ball(Vector3(0, 0.05, 0.1), Vector3(1.0, 0.5, 0.95), BONE_DARK, 0.25)
	s.bake(0.24, {rough = 0.05, rough_f = 1.0})
	s.spike(Vector3(0, 0.1, -0.6), Vector3(0, 0.95, -2.1), 0.36, 5, BONE_DARK, BONE)
	for sd in [-1.0, 1.0]: s.spike(Vector3(sd * 0.7, 0.05, -0.2), Vector3(sd * 1.6, 0.55, -0.75), 0.24, 5, BONE_DARK, BONE)
	return s

# a dragon skull, about half a metre across, looking along +z
static func _head() -> Sculpt:
	var s := Sculpt.new()
	s.ball(Vector3(0, 0.05, -0.02), Vector3(0.38, 0.34, 0.44), BONE, 0.1)                            # brain case
	s.limb(Vector3(0, 0.03, 0.28), Vector3(0, -0.06, 0.88), 0.25, 0.15, BONE, 0.14)                  # snout
	s.ball(Vector3(0, 0.02, 0.9), Vector3(0.17, 0.12, 0.12), BONE_DARK, 0.06)                        # nose
	for sd in [-1.0, 1.0]:
		s.limb(Vector3(sd * 0.09, 0.2, 0.56), Vector3(sd * 0.38, 0.25, 0.12), 0.06, 0.09, BONE, 0.05)   # brow ridge
		s.limb(Vector3(sd * 0.2, -0.08, 0.55), Vector3(sd * 0.4, -0.02, 0.02), 0.07, 0.1, BONE_DARK, 0.06)   # cheekbone
		s.ball(Vector3(sd * 0.24, 0.1, 0.4), Vector3(0.12, 0.09, 0.14), Color(0.3, 0.05, 0.02, 0.35), 0.03, Vector3.ZERO, true)
		s.ball(Vector3(sd * 0.07, 0.07, 1.0), Vector3(0.035, 0.03, 0.06), HORN, 0.01, Vector3.ZERO, true)
	s.ball(Vector3(0, -0.24, 0.62), Vector3(0.13, 0.13, 0.42), Color(0.5, 0.1, 0.03, 0.5), 0.03, Vector3.ZERO, true)
	s.bake(0.045, {rough = 0.012, rough_f = 5.0})
	for sd in [-1.0, 1.0]:
		s.tube([Vector3(sd * 0.17, 0.08, 0.47), Vector3(sd * 0.25, 0.115, 0.44), Vector3(sd * 0.32, 0.15, 0.33)], [0.015, 0.062, 0.015], 6, EYE, EYE)
		s.tube([Vector3(sd * 0.2, 0.28, -0.05), Vector3(sd * 0.32, 0.55, -0.2), Vector3(sd * 0.42, 0.72, -0.5), Vector3(sd * 0.36, 0.85, -0.85)], [0.11, 0.09, 0.06, 0.0], 7, BONE_DARK, HORN, true)   # swept-back horns
		s.tube([Vector3(sd * 0.36, 0.0, -0.15), Vector3(sd * 0.56, -0.02, -0.35), Vector3(sd * 0.66, 0.1, -0.62)], [0.075, 0.055, 0.0], 6, BONE_DARK, HORN, true)      # cheek horns
		for k in 5:
			var big := 0.075 if k == 1 else 0.0
			s.spike(Vector3(sd * (0.075 + k * 0.024), -0.13, 0.94 - k * 0.11), Vector3(sd * (0.08 + k * 0.026), -0.24 - big, 0.95 - k * 0.11), 0.03 + big * 0.12, 4, BONE, BONE)
	return s

# the lower jaw, turning at (0, 0, 0)
static func _jaw() -> Sculpt:
	var s := Sculpt.new()
	for sd in [-1.0, 1.0]: s.limb(Vector3(sd * 0.27, 0.02, -0.05), Vector3(sd * 0.09, -0.06, 0.7), 0.075, 0.06, BONE_DARK, 0.05)
	s.ball(Vector3(0, -0.07, 0.72), Vector3(0.13, 0.07, 0.1), BONE, 0.05)
	s.ball(Vector3(0, -0.06, 0.4), Vector3(0.13, 0.03, 0.32), Color(0.5, 0.08, 0.05, 0.3), 0.02)       # tongue
	s.bake(0.045)
	for sd in [-1.0, 1.0]:
		for k in 5:
			var big := 0.06 if k == 0 else 0.0
			s.spike(Vector3(sd * (0.07 + k * 0.03), -0.02, 0.76 - k * 0.11), Vector3(sd * (0.08 + k * 0.03), 0.1 + big, 0.78 - k * 0.11), 0.028 + big * 0.12, 4, BONE, BONE)
	s.spike(Vector3(0, -0.1, 0.7), Vector3(0, -0.32, 0.62), 0.05, 5, BONE_DARK, HORN)
	return s

# an arm bone wrapped in sinew, exactly 1 long (y from -0.5 to 0.5); the game stretches it to fit
static func _limb() -> Sculpt:
	var s := Sculpt.new()
	s.limb(Vector3(0, -0.5, 0), Vector3(0, 0.5, 0), 0.15, 0.12, BONE_DARK, 0.05)
	s.ball(Vector3(0.07, -0.18, 0), Vector3(0.18, 0.34, 0.19), FLESH, 0.08)
	s.ball(Vector3(-0.08, 0.1, 0.03), Vector3(0.14, 0.3, 0.15), FLESH_DARK, 0.06)
	s.bake(0.055)
	return s

static func _elbow() -> Sculpt:
	var s := Sculpt.new()
	s.ball(Vector3.ZERO, Vector3(0.85, 0.85, 0.85), BONE_DARK, 0.1)
	s.bake(0.24)
	s.spike(Vector3(0, 0, -0.4), Vector3(0, -0.5, -2.3), 0.45, 5, BONE_DARK, BONE)
	return s

# a clawed fist closed round a handle that runs along y
static func _hand() -> Sculpt:
	var s := Sculpt.new()
	s.ball(Vector3(0, 0, -0.55), Vector3(0.75, 0.95, 0.5), FLESH, 0.2)
	for k in 4:
		var y := 0.72 - k * 0.48
		s.limb(Vector3(0.62, y, -0.45), Vector3(0.68, y, 0.3), 0.23, 0.2, FLESH, 0.05)
		s.limb(Vector3(0.68, y, 0.3), Vector3(-0.1, y, 0.66), 0.2, 0.17, BONE_DARK, 0.05)
	s.limb(Vector3(-0.6, 0.5, -0.4), Vector3(-0.55, 0.45, 0.45), 0.25, 0.19, FLESH, 0.06)
	s.bake(0.13)
	for k in 4:
		var y := 0.72 - k * 0.48
		s.spike(Vector3(-0.05, y, 0.68), Vector3(-0.75, y - 0.1, 0.62), 0.14, 5, BONE, BONE)
	return s

# the scythe's handle, y from -1.5 to 5.6: bone and black iron, with a horned skull biting the blade
static func _shaft() -> Sculpt:
	var s := Sculpt.new()
	var pts := []
	var rad := []
	for i in 15:                                                          # a slight wobble so it looks grown, not turned
		var y := -1.5 + i * 0.5
		pts.append(Vector3(sin(i * 1.3) * 0.025, y, cos(i * 1.7) * 0.025)); rad.append(0.095 + 0.022 * (i % 2))
	s.tube(pts, rad, 7, IRON, IRON.lightened(0.08), true)
	s.spike(Vector3(0, -1.4, 0), Vector3(0, -2.05, 0), 0.12, 5, IRON, BONE)
	for y in [-0.9, 0.35, 1.5, 2.4, 3.3, 4.3]: s.ring(Vector3(0, y, 0), Vector3.UP, 0.12, 0.04, 8, BONE_DARK)
	for sd in [-1.0, 1.0]: _little_skull(s, Vector3(0.02, 5.2, sd * 0.1), 0.25, 0.0 if sd > 0 else PI)
	s.tube([Vector3(0.12, 5.4, 0), Vector3(0.5, 5.65, 0), Vector3(0.72, 6.1, 0)], [0.12, 0.08, 0.0], 6, BONE_DARK, BONE, true)     # horn at the back of the blade
	s.tube([Vector3(0.12, 5.05, 0), Vector3(0.45, 5.0, 0), Vector3(0.8, 5.2, 0)], [0.09, 0.06, 0.0], 6, BONE_DARK, BONE, true)
	return s

# the blade, same reach as the old one: thick at the back, thin on the inside edge, barbs along the back
static func _blade() -> Sculpt:
	var s := Sculpt.new()
	var n := 22
	var steel := Color(0.5, 0.5, 0.56, 0)
	var rows := []
	for i in n + 1:
		var t := float(i) / n
		var back := _bend(Vector2(0.1, 5.72), Vector2(-2.0, 6.95), Vector2(-3.9, 4.6), t)
		var cut := _bend(Vector2(0.1, 4.9), Vector2(-2.0, 5.55), Vector2(-3.9, 4.6), t)
		var mid := back.lerp(cut, 0.4)
		var w := 0.09 * (1.0 - t * 0.6)
		rows.append([Vector3(back.x, back.y, w * 0.75), Vector3(mid.x, mid.y, w), Vector3(cut.x, cut.y, w * 0.45), Vector3(cut.x, cut.y, -w * 0.45), Vector3(mid.x, mid.y, -w), Vector3(back.x, back.y, -w * 0.75)])
	for i in n:
		for k in 6:
			var k2 := (k + 1) % 6
			s.quad(rows[i][k], rows[i][k2], rows[i + 1][k2], rows[i + 1][k], steel)
	for i in [4, 8, 12, 16]:                                              # barbs
		var b: Vector3 = (rows[i][0] + rows[i][5]) * 0.5
		s.spike(b + Vector3(0, -0.08, 0), b + Vector3(0.24, 0.3 - i * 0.006, 0), 0.085, 4, steel, steel)
	return s

static func _bend(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)

static func _along(a: Vector3, b: Vector3) -> Basis:      # a turn that points y from a to b
	return Basis(Quaternion(Vector3.UP, (b - a).normalized()))

# where each part goes when he is put together. The numbers match the joints in the game
static func pose() -> Array:
	var P := [["torso", Transform3D()], ["cloak", Transform3D()]]
	for sd in [-1.0, 1.0]: P.append(["wing", Transform3D(Basis.from_euler(Vector3(0, sd * 0.35, 0)) * Basis.from_scale(Vector3(sd, 1, 1)), Vector3(sd * 0.6, 4.9, -0.5))])
	for i in 12:
		var a := i / 12.0 * TAU
		P.append(["rag", Transform3D(Basis.from_euler(Vector3(0, -a, 0)), Vector3(cos(a) * 1.55, 0.15, sin(a) * 1.55))])
	for i in range(-2, 3):
		var up := 2 - absi(i)
		var A := Vector3(i * 0.42, 4.95, -0.05)
		var H := Vector3(i * 1.3, 6.3 + up * 0.5, 0.35 + up * 0.15)
		var C := Vector3(i * 0.85, 7.0 + up * 0.3, -0.3)
		var q := []
		for k in range(1, 6): q.append(A.lerp(C, k / 6.0).lerp(C.lerp(H, k / 6.0), k / 6.0))
		q.append(H)
		for k in 5: P.append(["neck", Transform3D(_along(q[maxi(k - 1, 0)], q[k + 1]).scaled_local(Vector3.ONE * (0.315 - k * 0.025)), q[k])])
		P.append(["head", Transform3D(Basis(), H)]); P.append(["jaw", Transform3D(Basis.from_euler(Vector3(0.25, 0, 0)), H + Vector3(0, -0.16, 0.1))])
	for arm in [[Vector3(1.15, 4.8, 0), Vector3(1.35, 3.7, 0.55), Vector3(0.4, 3.1, 1.0)], [Vector3(-1.15, 4.8, 0), Vector3(-0.9, 3.9, 0.8), Vector3(0.15, 3.75, 0.95)]]:
		for k in 2: P.append(["limb", Transform3D(_along(arm[k], arm[k + 1]).scaled_local(Vector3(1, arm[k].distance_to(arm[k + 1]), 1)), (arm[k] + arm[k + 1]) * 0.5)])
		P.append(["elbow", Transform3D(Basis.from_scale(Vector3.ONE * 0.3), arm[1])]); P.append(["hand", Transform3D(Basis.from_scale(Vector3.ONE * 0.26), arm[2])])
	var S := Transform3D(Basis.from_euler(Vector3(0.2, -0.25, 0)), Vector3(0.4, 3.1, 1.0))
	P.append(["shaft", S]); P.append(["blade", S])
	return P
