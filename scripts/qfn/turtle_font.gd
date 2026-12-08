class_name TurtleFont
## The turtle's letters: one stroke skeleton a glyph, its key points on a grid as METAFONT draws them
## (`z1 -- z2 .. z3 .. z4`), for NameTurtle (WP 17.8). Ours (no font has her turtle's strokes): baseline y = 3,
## x-height 9, cap height 12, descenders to 0. A glyph is [width, "stroke|stroke…"]; a stroke is points "x,y" joined
## by `-` (METAFONT's `--`, straight) or `~` (METAFONT's `..`, tension 22/10); a trailing `c` closes it `.. cycle`;
## `E:cx,cy,rx,ry` is an ellipse (eight points, a cycle). A letter the font lacks is her die mark ◇ (a closed diamond),
## never a guess at the letter; ZWJ and variation selectors draw nothing.

const BASELINE := 3.0
const CAP := 12.0
const TOP := 13.0      ## the grid's height (descender 0 to above the cap)
const GAP := 2.0       ## between letters
const SPACE := 5.0
const UNKNOWN := [5, "0,7.5~2.5,10~5,7.5~2.5,5c"]
const SILENT := [0x200D, 0xFE0F, 0xFE0E, 0x200C]

const GLYPHS := {
	"A": [6, "0,3-3,12-6,3|1.2,6.5-4.8,6.5"],
	"B": [6, "0,3-0,12-3,12~5.5,10~3,8-0,8|3,8~6,5.5~3,3-0,3"],
	"C": [6, "6,10.5~3.2,12~0,7.5~3.2,3~6,4.5"],
	"D": [6, "0,3-0,12-2.5,12~6,7.5~2.5,3-0,3"],
	"E": [5, "5,12-0,12-0,3-5,3|0,7.5-4,7.5"],
	"F": [5, "5,12-0,12-0,3|0,7.5-4,7.5"],
	"G": [6, "6,10.5~3.2,12~0,7.5~3.2,3~6,5-6,7-3.5,7"],
	"H": [6, "0,3-0,12|6,3-6,12|0,7.5-6,7.5"],
	"I": [2, "1,3-1,12|0,12-2,12|0,3-2,3"],
	"J": [5, "5,12-5,6~2.5,3~0,5.5"],
	"K": [6, "0,3-0,12|6,12-0,6|2,8-6,3"],
	"L": [5, "0,12-0,3-5,3"],
	"M": [7, "0,3-0,12-3.5,6-7,12-7,3"],
	"N": [6, "0,3-0,12-6,3-6,12"],
	"O": [6, "E:3,7.5,3,4.5"],
	"P": [6, "0,3-0,12-3,12~6,10~3,8-0,8"],
	"Q": [6, "E:3,7.5,3,4.5|3.5,5.5-6.5,2"],
	"R": [6, "0,3-0,12-3,12~6,10~3,8-0,8|3,8-6,3"],
	"S": [6, "6,10.5~3,12~0.4,10~3,7.6~5.6,5~3,3~0,4.5"],
	"T": [6, "0,12-6,12|3,12-3,3"],
	"U": [6, "0,12-0,6~3,3~6,6-6,12"],
	"V": [6, "0,12-3,3-6,12"],
	"W": [8, "0,12-2,3-4,9-6,3-8,12"],
	"X": [6, "0,12-6,3|6,12-0,3"],
	"Y": [6, "0,12-3,7.5-6,12|3,7.5-3,3"],
	"Z": [6, "0,12-6,12-0,3-6,3"],
	"a": [5, "E:2.5,6,2.5,3|5,9-5,3"],
	"b": [5, "0,12-0,3|E:2.5,6,2.5,3"],
	"c": [5, "5,8~2.6,9~0,6~2.6,3~5,4"],
	"d": [5, "5,12-5,3|E:2.5,6,2.5,3"],
	"e": [5, "0,6-5,6~2.5,9~0,6~2.6,3~5,4"],
	"f": [4, "4,11.5~2.6,12~1.5,10.5-1.5,3|0,9-3.6,9"],
	"g": [5, "E:2.5,6,2.5,3|5,9-5,2~2.5,0~0,1.5"],
	"h": [5, "0,12-0,3|0,7~2.5,9~5,7-5,3"],
	"i": [1, "0.5,3-0.5,9|0.5,11-0.5,11.7"],
	"j": [3, "3,9-3,1.5~1.6,0~0,1|3,11-3,11.7"],
	"k": [5, "0,12-0,3|5,9-0,5|1.6,6.2-5,3"],
	"l": [2, "0,12-0,4.5~1,3~2,3.5"],
	"m": [8, "0,9-0,3|0,7~2,9~4,7-4,3|4,7~6,9~8,7-8,3"],
	"n": [5, "0,9-0,3|0,7~2.5,9~5,7-5,3"],
	"o": [5, "E:2.5,6,2.5,3"],
	"p": [5, "0,9-0,0|E:2.5,6,2.5,3"],
	"q": [5, "5,9-5,0|E:2.5,6,2.5,3"],
	"r": [4, "0,9-0,3|0,6.5~2,9~4,8.5"],
	"s": [5, "5,8~2.5,9~0.2,7.6~2.5,6~4.8,4.4~2.5,3~0,4"],
	"t": [4, "1.5,11-1.5,4.5~2.5,3~4,3.5|0,9-3.6,9"],
	"u": [5, "0,9-0,5~2.5,3~5,5|5,9-5,3"],
	"v": [5, "0,9-2.5,3-5,9"],
	"w": [8, "0,9-2,3-4,7.5-6,3-8,9"],
	"x": [5, "0,9-5,3|5,9-0,3"],
	"y": [5, "0,9-2.5,3|5,9-1.5,0"],
	"z": [5, "0,9-5,9-0,3-5,3"],
	"0": [5, "E:2.5,7.5,2.5,4.5|0.8,5-4.2,10"],
	"1": [4, "0.6,10.5-2.2,12-2.2,3|0.2,3-4,3"],
	"2": [5, "0,10~2.5,12~5,9.6~0,3-5,3"],
	"3": [5, "0,11~2.5,12~4.6,10~2,7.6|2,7.6~5,5.2~2.5,3~0,4.2"],
	"4": [5, "4,3-4,12-0,5.5-5,5.5"],
	"5": [5, "5,12-0.6,12-0.2,8~3,8.6~5,6~2.5,3~0,4"],
	"6": [5, "4.6,12~1,10~0,6~2.5,3~5,5.5~2.5,8~0,6"],
	"7": [5, "0,12-5,12-1.6,3"],
	"8": [5, "E:2.5,10,2,2|E:2.5,5.5,2.5,2.5"],
	"9": [5, "0.4,3~4,5~5,9~2.5,12~0,9.5~2.5,7~5,9.4"],
	".": [1, "0.5,3-0.5,3.7"],
	",": [1, "1,3.7-1,3~0,1.5"],
	":": [1, "0.5,8-0.5,8.7|0.5,3-0.5,3.7"],
	";": [1, "1,8-1,8.7|1,3.7-1,3~0,1.5"],
	"!": [1, "0.5,12-0.5,6|0.5,3-0.5,3.7"],
	"?": [5, "0,10~2.5,12~5,10~2.5,7.5-2.5,6|2.5,3-2.5,3.7"],
	"'": [1, "0.5,12-0.5,10"],
	"\"": [3, "0.5,12-0.5,10|2.5,12-2.5,10"],
	"-": [4, "0,7.5-4,7.5"],
	"_": [5, "0,1.5-5,1.5"],
	"+": [5, "2.5,5-2.5,10|0,7.5-5,7.5"],
	"=": [5, "0,6-5,6|0,9-5,9"],
	"/": [5, "0,2-5,13"],
	"\\": [5, "0,13-5,2"],
	"|": [1, "0.5,0-0.5,13"],
	"(": [2, "2,13~0,7.5~2,2"],
	")": [2, "0,13~2,7.5~0,2"],
	"[": [2, "2,13-0,13-0,2-2,2"],
	"]": [2, "0,13-2,13-2,2-0,2"],
	"<": [5, "5,10-0,7.5-5,5"],
	">": [5, "0,10-5,7.5-0,5"],
	"*": [5, "2.5,12-2.5,8|0.6,11-4.4,9|0.6,9-4.4,11"],
	"#": [6, "1.5,4-2.5,11|3.5,4-4.5,11|0,6-6,6|0,9-6,9"],
	"%": [6, "0,3-6,12|E:1.2,10.6,1.2,1.4|E:4.8,4.4,1.2,1.4"],
	"^": [5, "0,9-2.5,12-5,9"],
	"~": [6, "0,7~1.5,8.5~4.5,6.5~6,8"],
	"@": [8, "5.5,5-5.5,9|E:4,7,1.5,2|5.5,6~6.8,4.6~8,7.5~4,12~0,7.5~4,3~6.5,3.6"],
	"&": [6, "6,3-1.5,9~2.5,12~4,10~0,5.5~2.5,3~5,6"],
	"$": [6, "6,10.5~3,12~0.4,10~3,7.6~5.6,5~3,3~0,4.5|3,1.5-3,13.5"],
}


## The glyph for one character: [width, strokes] where strokes is an Array of METAFONT curves (PackedVector2Array of
## cubics on the grid). A space is [SPACE, []]; a silent joiner [0, []]; a letter the font lacks her die mark ◇.
static func glyph(ch: String) -> Array:
	if ch == " ":
		return [SPACE, []]
	if ch.length() == 1 and ch.unicode_at(0) in SILENT:
		return [0.0, []]
	var g: Array = GLYPHS.get(ch, UNKNOWN)
	return [float(g[0]), strokes_of(String(g[1]))]


static func known(ch: String) -> bool:
	return ch == " " or GLYPHS.has(ch) or (ch.length() == 1 and ch.unicode_at(0) in SILENT)


## Parses "stroke|stroke": each stroke becomes one curve (cubics), its `-` pieces straight, its `~` runs METAFONT paths.
static func strokes_of(spec: String) -> Array:
	var out: Array = []
	for s in spec.split("|", false):
		var st := String(s).strip_edges()
		if st.begins_with("E:"):
			var e := st.substr(2).split(",")
			out.append(MfPath.curve(ellipse(Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[3])), true))
			continue
		var cyclic := st.ends_with("c")
		if cyclic:
			st = st.left(st.length() - 1)
		var pts := PackedVector2Array()
		var joins := ""  # joins[i] between pts[i] and pts[i+1]: "-" or "~"
		var cur := ""
		for i in st.length():
			var c := st[i]
			if c == "-" or c == "~":
				pts.append(_pt(cur))
				joins += c
				cur = ""
			else:
				cur += c
		pts.append(_pt(cur))
		if cyclic:
			out.append(MfPath.curve(pts, true))
			continue
		var curve := PackedVector2Array()
		var i0 := 0
		while i0 < pts.size() - 1:
			if joins[i0] == "-":
				curve.append_array(MfPath.line(pts[i0], pts[i0 + 1]))
				i0 += 1
				continue
			var run := PackedVector2Array([pts[i0]])
			var j := i0
			while j < joins.length() and joins[j] == "~":
				run.append(pts[j + 1])
				j += 1
			curve.append_array(MfPath.curve(run, false))
			i0 = j
		out.append(curve)
	return out


static func _pt(s: String) -> Vector2:
	var p := s.split(",")
	return Vector2(float(p[0]), float(p[1]))


## Eight points round an ellipse, counter-clockwise from the right.
static func ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out
