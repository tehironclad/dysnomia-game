class_name QrCode
extends RefCounted
## A QR code, encoded here (WP 18.5, LEARNINGS §112): the mark the printed plate can be scanned by. Pure: bytes in, a
## square of modules out; and the way back (`decode`), so a page is only printed with a mark that reads back to its
## own text. ISO/IEC 18004 Model 2, byte mode, versions 1–10, error correction L/M/Q/H, the eight masks with the
## standard's penalty rules. Checked against an independent encoder and decoder (node's `qrcode` and `jsQR`,
## tests/golden/qr_*.json from tools/golden/qr.js).
##
## A matrix is {version, size, ecc, mask, modules: PackedByteArray (size × size, row-major, 1 = dark)}.

const ECC := ["L", "M", "Q", "H"]
const MAX_VERSION := 10
## Per version (1–10), per level L/M/Q/H: [EC codewords a block, blocks of group 1, data codewords each, blocks of
## group 2, data codewords each] (the standard's table 9).
const BLOCKS := [
	[[7, 1, 19, 0, 0], [10, 1, 16, 0, 0], [13, 1, 13, 0, 0], [17, 1, 9, 0, 0]],
	[[10, 1, 34, 0, 0], [16, 1, 28, 0, 0], [22, 1, 22, 0, 0], [28, 1, 16, 0, 0]],
	[[15, 1, 55, 0, 0], [26, 1, 44, 0, 0], [18, 2, 17, 0, 0], [22, 2, 13, 0, 0]],
	[[20, 1, 80, 0, 0], [18, 2, 32, 0, 0], [26, 2, 24, 0, 0], [16, 4, 9, 0, 0]],
	[[26, 1, 108, 0, 0], [24, 2, 43, 0, 0], [18, 2, 15, 2, 16], [22, 2, 11, 2, 12]],
	[[18, 2, 68, 0, 0], [16, 4, 27, 0, 0], [24, 4, 19, 0, 0], [28, 4, 15, 0, 0]],
	[[20, 2, 78, 0, 0], [18, 4, 31, 0, 0], [18, 2, 14, 4, 15], [26, 4, 13, 1, 14]],
	[[24, 2, 97, 0, 0], [22, 2, 38, 2, 39], [22, 4, 18, 2, 19], [26, 4, 14, 2, 15]],
	[[30, 2, 116, 0, 0], [22, 3, 36, 2, 37], [20, 4, 16, 4, 17], [24, 4, 12, 4, 13]],
	[[18, 2, 68, 2, 69], [26, 4, 43, 1, 44], [24, 6, 19, 2, 20], [28, 6, 15, 2, 16]],
]
## Alignment pattern centres per version (1–10).
const ALIGN := [[], [6, 18], [6, 22], [6, 26], [6, 30], [6, 34], [6, 22, 38], [6, 24, 42], [6, 26, 46], [6, 28, 50]]
## The format bits' level codes (L 01, M 00, Q 11, H 10).
const ECC_BITS := {"L": 1, "M": 0, "Q": 3, "H": 2}


static func size_of(version: int) -> int:
	return version * 4 + 17


## Data codewords a version holds at a level.
static func data_codewords(version: int, ecc: String) -> int:
	var b: Array = BLOCKS[version - 1][ECC.find(ecc)]
	return int(b[1]) * int(b[2]) + int(b[3]) * int(b[4])


## Bytes byte mode holds (mode 4 bits + count 8 or 16 bits).
static func capacity(version: int, ecc: String) -> int:
	return (data_codewords(version, ecc) * 8 - 4 - (8 if version <= 9 else 16)) / 8


## The smallest version (1–10) that holds `n` bytes at `ecc`; 0 when none does.
static func version_for(n: int, ecc: String) -> int:
	for v in range(1, MAX_VERSION + 1):
		if capacity(v, ecc) >= n:
			return v
	return 0


## Encode bytes. mask -1 = the standard's choice (lowest penalty); version 0 = the smallest that holds them.
## → the matrix, or {} when the bytes don't fit version 10.
static func encode(data: PackedByteArray, ecc: String = "M", mask: int = -1, version: int = 0) -> Dictionary:
	if not ecc in ECC:
		return {}
	var v := version if version > 0 else version_for(data.size(), ecc)
	if v <= 0 or v > MAX_VERSION or capacity(v, ecc) < data.size():
		return {}
	var cw := _codewords(data, v, ecc)
	var all := _interleave(cw, v, ecc)
	var size := size_of(v)
	var base := PackedByteArray()
	base.resize(size * size)
	var fn := PackedByteArray()
	fn.resize(size * size)
	_function_patterns(base, fn, v)
	_place(base, fn, size, all)
	var best := mask
	if best < 0:
		var best_p := 1 << 30
		for m in 8:
			var t := _masked(base, fn, size, m, ecc, v)
			var p := penalty(t, size)
			if p < best_p:
				best_p = p
				best = m
	return {"version": v, "size": size, "ecc": ecc, "mask": best, "modules": _masked(base, fn, size, best, ecc, v)}


static func encode_text(text: String, ecc: String = "M", mask: int = -1) -> Dictionary:
	return encode(text.to_utf8_buffer(), ecc, mask)


static func dark(m: Dictionary, x: int, y: int) -> bool:
	return (m["modules"] as PackedByteArray)[y * int(m["size"]) + x] == 1


## The rows as text ("#" dark, "." light): the goldens' form.
static func rows(m: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var size := int(m["size"])
	var mods: PackedByteArray = m["modules"]
	for y in size:
		var r := ""
		for x in size:
			r += "#" if mods[y * size + x] == 1 else "."
		out.append(r)
	return out


# --- The codewords -----------------------------------------------------------------------------------------------

static func _codewords(data: PackedByteArray, v: int, ecc: String) -> PackedByteArray:
	var bits: Array = []
	_push(bits, 4, 4)  # byte mode 0100
	_push(bits, data.size(), 8 if v <= 9 else 16)
	for b in data:
		_push(bits, b, 8)
	var cap := data_codewords(v, ecc) * 8
	_push(bits, 0, mini(4, cap - bits.size()))  # the terminator
	while bits.size() % 8 != 0:
		bits.append(0)
	var out := PackedByteArray()
	for i in range(0, bits.size(), 8):
		var b := 0
		for k in 8:
			b = (b << 1) | int(bits[i + k])
		out.append(b)
	var pad := 0
	while out.size() < data_codewords(v, ecc):
		out.append(0xEC if pad % 2 == 0 else 0x11)
		pad += 1
	return out


static func _push(bits: Array, val: int, n: int) -> void:
	for i in range(n - 1, -1, -1):
		bits.append((val >> i) & 1)


## Split into blocks, add each block's Reed-Solomon codewords, interleave.
static func _interleave(cw: PackedByteArray, v: int, ecc: String) -> PackedByteArray:
	var b: Array = BLOCKS[v - 1][ECC.find(ecc)]
	var ec_n := int(b[0])
	var gen := rs_divisor(ec_n)
	var blocks: Array = []
	var at := 0
	for g in 2:
		for k in int(b[1 + g * 2]):
			var d := cw.slice(at, at + int(b[2 + g * 2]))
			at += d.size()
			blocks.append([d, rs_remainder(d, gen)])
	var out := PackedByteArray()
	var longest := 0
	for bl in blocks:
		longest = maxi(longest, (bl[0] as PackedByteArray).size())
	for i in longest:
		for bl in blocks:
			if i < (bl[0] as PackedByteArray).size():
				out.append(bl[0][i])
	for i in ec_n:
		for bl in blocks:
			out.append(bl[1][i])
	return out


static func gf_mul(x: int, y: int) -> int:
	var z := 0
	for i in range(7, -1, -1):
		z = (z << 1) ^ ((z >> 7) * 0x11D)
		z ^= ((y >> i) & 1) * x
	return z & 0xFF


## The generator polynomial of degree n (coefficients past the leading 1).
static func rs_divisor(n: int) -> PackedByteArray:
	var r := PackedByteArray()
	r.resize(n)
	r[n - 1] = 1
	var root := 1
	for i in n:
		for j in n:
			r[j] = gf_mul(r[j], root)
			if j + 1 < n:
				r[j] ^= r[j + 1]
		root = gf_mul(root, 0x02)
	return r


static func rs_remainder(data: PackedByteArray, div: PackedByteArray) -> PackedByteArray:
	var r := PackedByteArray()
	r.resize(div.size())
	for b in data:
		var f := b ^ r[0]
		for i in r.size() - 1:
			r[i] = r[i + 1]
		r[r.size() - 1] = 0
		for i in r.size():
			r[i] ^= gf_mul(div[i], f)
	return r


# --- The matrix ------------------------------------------------------------------------------------------------------

static func _put(mods: PackedByteArray, fn: PackedByteArray, size: int, x: int, y: int, d: bool) -> void:
	mods[y * size + x] = 1 if d else 0
	fn[y * size + x] = 1


static func _function_patterns(mods: PackedByteArray, fn: PackedByteArray, v: int) -> void:
	var size := size_of(v)
	for i in size:  # timing
		_put(mods, fn, size, 6, i, i % 2 == 0)
		_put(mods, fn, size, i, 6, i % 2 == 0)
	for c in [[3, 3], [size - 4, 3], [3, size - 4]]:  # finders with their separators
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var x: int = c[0] + dx
				var y: int = c[1] + dy
				if x >= 0 and x < size and y >= 0 and y < size:
					var dist := maxi(absi(dx), absi(dy))
					_put(mods, fn, size, x, y, dist != 2 and dist != 4)
	var al: Array = ALIGN[v - 1]
	for i in al.size():
		for j in al.size():
			if (i == 0 and j == 0) or (i == 0 and j == al.size() - 1) or (i == al.size() - 1 and j == 0):
				continue
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					_put(mods, fn, size, int(al[i]) + dx, int(al[j]) + dy, maxi(absi(dx), absi(dy)) != 1)
	_format(mods, fn, size, "M", 0)  # reserved now; written with the mask
	if v >= 7:
		var rem := v
		for i in 12:
			rem = (rem << 1) ^ ((rem >> 11) * 0x1F25)
		var bits := (v << 12) | rem
		for i in 18:
			var d := ((bits >> i) & 1) == 1
			var a := size - 11 + i % 3
			var b := i / 3
			_put(mods, fn, size, a, b, d)
			_put(mods, fn, size, b, a, d)


static func format_bits(ecc: String, mask: int) -> int:
	var data := (int(ECC_BITS[ecc]) << 3) | mask
	var rem := data
	for i in 10:
		rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	return ((data << 10) | rem) ^ 0x5412


static func _format(mods: PackedByteArray, fn: PackedByteArray, size: int, ecc: String, mask: int) -> void:
	var bits := format_bits(ecc, mask)
	for i in 6:
		_put(mods, fn, size, 8, i, ((bits >> i) & 1) == 1)
	_put(mods, fn, size, 8, 7, ((bits >> 6) & 1) == 1)
	_put(mods, fn, size, 8, 8, ((bits >> 7) & 1) == 1)
	_put(mods, fn, size, 7, 8, ((bits >> 8) & 1) == 1)
	for i in range(9, 15):
		_put(mods, fn, size, 14 - i, 8, ((bits >> i) & 1) == 1)
	for i in 8:
		_put(mods, fn, size, size - 1 - i, 8, ((bits >> i) & 1) == 1)
	for i in range(8, 15):
		_put(mods, fn, size, 8, size - 15 + i, ((bits >> i) & 1) == 1)
	_put(mods, fn, size, 8, size - 8, true)  # the dark module


## The zigzag through the non-function modules: [[x, y], …] in the order the bits go.
static func _zigzag(fn: PackedByteArray, size: int) -> Array:
	var out: Array = []
	var right := size - 1
	while right >= 1:
		if right == 6:
			right = 5
		for vert in size:
			for j in 2:
				var x := right - j
				var up := ((right + 1) & 2) == 0
				var y := size - 1 - vert if up else vert
				if fn[y * size + x] == 0:
					out.append([x, y])
		right -= 2
	return out


static func _place(mods: PackedByteArray, fn: PackedByteArray, size: int, data: PackedByteArray) -> void:
	var i := 0
	for p in _zigzag(fn, size):
		if i < data.size() * 8:
			mods[int(p[1]) * size + int(p[0])] = (data[i >> 3] >> (7 - (i & 7))) & 1
		i += 1  # the remainder bits stay light


static func mask_bit(m: int, x: int, y: int) -> bool:
	match m:
		0: return (x + y) % 2 == 0
		1: return y % 2 == 0
		2: return x % 3 == 0
		3: return (x + y) % 3 == 0
		4: return (x / 3 + y / 2) % 2 == 0
		5: return x * y % 2 + x * y % 3 == 0
		6: return (x * y % 2 + x * y % 3) % 2 == 0
		7: return ((x + y) % 2 + x * y % 3) % 2 == 0
	return false


static func _masked(base: PackedByteArray, fn: PackedByteArray, size: int, m: int, ecc: String, _v: int) -> PackedByteArray:
	var out := base.duplicate()
	var f2 := fn.duplicate()
	for y in size:
		for x in size:
			if fn[y * size + x] == 0 and mask_bit(m, x, y):
				out[y * size + x] ^= 1
	_format(out, f2, size, ecc, m)
	return out


## The standard's penalty (N1 3, N2 3, N3 40, N4 10): runs, 2×2 blocks, finder-like runs, balance. Lowest wins.
static func penalty(mods: PackedByteArray, size: int) -> int:
	var p := 0
	for pass_i in 2:  # rows, then columns
		for a in size:
			var run := 0
			var prev := -1
			var line := PackedByteArray()
			line.resize(size)
			for b in size:
				var c := mods[a * size + b] if pass_i == 0 else mods[b * size + a]
				line[b] = c
				if c == prev:
					run += 1
					if run == 5:
						p += 3
					elif run > 5:
						p += 1
				else:
					run = 1
					prev = c
			p += 40 * _finder_like(line)
	for y in size - 1:
		for x in size - 1:
			var c := mods[y * size + x]
			if c == mods[y * size + x + 1] and c == mods[(y + 1) * size + x] and c == mods[(y + 1) * size + x + 1]:
				p += 3
	var darks := 0
	for c in mods:
		darks += c
	var total := size * size
	var k := (absi(darks * 20 - total * 10) + total - 1) / total - 1
	return p + maxi(k, 0) * 10


## 1:1:3:1:1 (dark light dark×3 light dark) with four light modules on one side (outside the symbol counts as light).
static func _finder_like(line: PackedByteArray) -> int:
	var n := 0
	var size := line.size()
	var pat := [1, 0, 1, 1, 1, 0, 1]
	for s in range(0, size - 6):
		var ok := true
		for k in 7:
			if line[s + k] != pat[k]:
				ok = false
				break
		if not ok:
			continue
		var before := true
		for k in range(s - 4, s):
			if k >= 0 and line[k] == 1:
				before = false
		var after := true
		for k in range(s + 7, s + 11):
			if k < size and line[k] == 1:
				after = false
		n += int(before) + int(after)
	return n


# --- The way back ----------------------------------------------------------------------------------------------------

## A matrix → {ok, text, bytes, version, ecc, mask, why}. Reads the format bits (both copies must agree), unmasks,
## de-interleaves, checks every block's Reed-Solomon codewords (no correction: a printed mark we made must read clean)
## and reads byte mode.
static func decode(m: Dictionary) -> Dictionary:
	var size := int(m.get("size", 0))
	var mods: PackedByteArray = m.get("modules", PackedByteArray())
	var v := (size - 17) / 4
	if v < 1 or v > MAX_VERSION or size_of(v) != size or mods.size() != size * size:
		return {"ok": false, "why": "not a version 1–10 symbol"}
	var f1 := 0
	var f2 := 0
	var order1 := []
	for i in 6:
		order1.append([8, i])
	order1 += [[8, 7], [8, 8], [7, 8]]
	for i in range(9, 15):
		order1.append([14 - i, 8])
	for i in 15:
		f1 |= mods[int(order1[i][1]) * size + int(order1[i][0])] << i
	for i in 8:
		f2 |= mods[8 * size + size - 1 - i] << i
	for i in range(8, 15):
		f2 |= mods[(size - 15 + i) * size + 8] << i
	if f1 != f2:
		return {"ok": false, "why": "the two format copies differ"}
	var ecc := ""
	var mask := -1
	for e in ECC:
		for k in 8:
			if format_bits(e, k) == f1:
				ecc = e
				mask = k
	if ecc == "":
		return {"ok": false, "why": "no format matches"}
	var fn := PackedByteArray()
	fn.resize(size * size)
	var scratch := PackedByteArray()
	scratch.resize(size * size)
	_function_patterns(scratch, fn, v)
	var bits: Array = []
	for p in _zigzag(fn, size):
		var x := int(p[0])
		var y := int(p[1])
		bits.append(mods[y * size + x] ^ (1 if mask_bit(mask, x, y) else 0))
	var b: Array = BLOCKS[v - 1][ECC.find(ecc)]
	var ec_n := int(b[0])
	var lens: Array = []
	for g in 2:
		for k in int(b[1 + g * 2]):
			lens.append(int(b[2 + g * 2]))
	var total := 0
	for l in lens:
		total += int(l) + ec_n
	var raw := PackedByteArray()
	for i in total:
		var byte := 0
		for k in 8:
			byte = (byte << 1) | int(bits[i * 8 + k])
		raw.append(byte)
	var datas: Array = []
	var ecs: Array = []
	for l in lens:
		datas.append(PackedByteArray())
		ecs.append(PackedByteArray())
	var at := 0
	var longest: int = lens.max()
	for i in longest:
		for k in lens.size():
			if i < int(lens[k]):
				datas[k].append(raw[at])
				at += 1
	for i in ec_n:
		for k in lens.size():
			ecs[k].append(raw[at])
			at += 1
	var gen := rs_divisor(ec_n)
	var data := PackedByteArray()
	for k in lens.size():
		if rs_remainder(datas[k], gen) != ecs[k]:
			return {"ok": false, "why": "block %d's error correction doesn't match" % (k + 1)}
		data.append_array(datas[k])
	var pos := 0
	var mode := _read(data, pos, 4)
	pos += 4
	if mode != 4:
		return {"ok": false, "why": "not byte mode"}
	var n := _read(data, pos, 8 if v <= 9 else 16)
	pos += 8 if v <= 9 else 16
	if pos + n * 8 > data.size() * 8:
		return {"ok": false, "why": "the count runs past the data"}
	var out := PackedByteArray()
	for i in n:
		out.append(_read(data, pos, 8))
		pos += 8
	return {"ok": true, "bytes": out, "text": out.get_string_from_utf8(), "version": v, "ecc": ecc, "mask": mask, "why": ""}


static func _read(data: PackedByteArray, pos: int, n: int) -> int:
	var v := 0
	for i in n:
		var p := pos + i
		v = (v << 1) | ((data[p >> 3] >> (7 - (p & 7))) & 1)
	return v
