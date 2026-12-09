class_name PrintedPlate
extends RefCounted
## Your printed plate (WP 17.6, LEARNINGS §107): Maria's 2 Dec idea ("money you could print … subtly unique because of
## the specific qfns you choose"), kept to the harmless half: a keepsake page of your LAU's specimen plate. It is never
## money, it holds no key and it makes no claim. Pure: what the page says, and the seal.
##
## The read: your LAU's reactor pair (QfnReader: LAU.On() → SHIO.Rho() → Rod and Cone View() + Dynamo()) and
## LAU.Username(), all at ONE block. `facts` writes it as one canonical text, a line per value, numbers in decimal:
##
##   dysnomia plate v1
##   chain 369
##   block <n>
##   lau <0x…> · shio · rod · cone        (addresses, lower case)
##   barn <decimal>
##   rod.Base … rod.Monopole, rod.Dynamo   (SHA.View()'s 13 words in QfnReactor.FA order, then Dynamo())
##   cone.Base … cone.Monopole, cone.Dynamo
##   username <text>                      (as read; "\" → "\\", a line break → "\n"; empty when it has none)
##
## each line ended by "\n" (UTF-8). The seal is the SHA-256 of that text: ours, and anyone can recompute it from the
## values printed on the page (or the .txt saved beside it), and re-read them at the block. Her colophon closes the
## page: the block, the checks passed of 8, the seal, "Qed." A value not read means no plate: the page is never
## drawn from a part read, and nothing is filled in.

const FORMAT := "dysnomia plate v1"
const CHAIN := 369
const KEEPSAKE := "A keepsake, never money: it holds no key and makes no claim."
## The page: A4 at 300 dpi, portrait (one page).
const PAGE := Vector2i(2480, 3508)


## The read → {ok, why, text, seal, lines, block, lau, shio, username}. `read` is QfnReader.read's answer;
## `username` the LAU's Username() read at the same block ("" none, null unread).
static func facts(read: Dictionary, username) -> Dictionary:
	var why := _missing(read, username)
	if why != "":
		return {"ok": false, "why": why}
	var lines := PackedStringArray([FORMAT, "chain %d" % CHAIN, "block %d" % int(read["block"])])
	for k in ["lau", "shio", "rod", "cone"]:
		lines.append("%s %s" % [k, String(read[k]).to_lower()])
	lines.append("barn %s" % _dec(read["barn"]))
	var dyn: Dictionary = read["dynamo"]
	for pole in ["rod", "cone"]:
		var words: Array = read["R"] if pole == "rod" else read["C"]
		for i in QfnReactor.FA.size():
			lines.append("%s.%s %s" % [pole, QfnReactor.FA[i], _dec(words[i])])
		lines.append("%s.Dynamo %s" % [pole, _dec(dyn[pole])])
	lines.append("username %s" % escape(String(username)))
	var text := "\n".join(lines) + "\n"
	return {"ok": true, "why": "", "text": text, "seal": text.sha256_text(), "lines": lines,
		"block": int(read["block"]), "lau": String(read["lau"]).to_lower(), "shio": String(read["shio"]).to_lower(),
		"username": String(username)}


## Why a read cannot be a plate ("" = it can).
static func _missing(read: Dictionary, username) -> String:
	if read.is_empty():
		return "not read yet"
	if String(read.get("error", "")) != "":
		return String(read["error"])
	if read.get("block") == null:
		return "no block"
	for k in ["lau", "shio", "rod", "cone"]:
		if not (read.get(k) is String) or not QfnReader.is_addr(String(read[k])):
			return "no %s address" % ("LAU" if k == "lau" else k.capitalize())
	if _dec(read.get("barn")) == "":
		return "SHIO.Rho()'s Barn not read"
	for pole in ["R", "C"]:
		var w = read.get(pole)
		if not (w is Array) or (w as Array).size() != QfnReactor.FA.size():
			return "the %s's View() not read" % ("Rod" if pole == "R" else "Cone")
		for x in w:
			if _dec(x) == "":
				return "the %s's View() not read" % ("Rod" if pole == "R" else "Cone")
	var dyn = read.get("dynamo")
	if not (dyn is Dictionary) or _dec(dyn.get("rod")) == "" or _dec(dyn.get("cone")) == "":
		return "Dynamo() not read"
	if username == null:
		return "your LAU's Username not read"
	return ""


## A number as read (int, "0x…" or decimal) → its decimal digits; "" if it is not a non-negative number.
static func _dec(v) -> String:
	if v is int:
		return str(v) if v >= 0 else ""
	if v is String:
		var s := (v as String).strip_edges()
		if s == "":
			return ""
		var hex := s.to_lower().begins_with("0x")
		if (hex and not s.substr(2).is_valid_hex_number(false)) or (not hex and not s.is_valid_int()):
			return ""
		if s.begins_with("-"):
			return ""
		return BigInt.to_decimal(BigInt.coerce(s))
	return ""


static func escape(s: String) -> String:
	return s.replace("\\", "\\\\").replace("\n", "\\n").replace("\r", "\\r")


static func unescape(s: String) -> String:
	var out := ""
	var i := 0
	while i < s.length():
		var c := s[i]
		if c == "\\" and i + 1 < s.length():
			var n := s[i + 1]
			out += {"n": "\n", "r": "\r", "\\": "\\"}.get(n, "\\" + n)
			i += 2
			continue
		out += c
		i += 1
	return out


## A plate's text → {key: value} (the username unescaped), or {} when it is not a v1 plate.
static func parse(text: String) -> Dictionary:
	var lines := text.split("\n")
	if lines.is_empty() or lines[0].strip_edges() != FORMAT:
		return {}
	var out := {}
	for i in range(1, lines.size()):
		var l: String = lines[i]
		if l == "":
			continue
		var sp := l.find(" ")
		var key := l if sp < 0 else l.left(sp)
		var val := "" if sp < 0 else l.substr(sp + 1)
		out[key] = unescape(val) if key == "username" else val
	return out


## The keys where two plates' texts differ (the ones a re-read changed), in the first text's order.
static func differ(a: String, b: String) -> PackedStringArray:
	var pa := parse(a)
	var pb := parse(b)
	var out := PackedStringArray()
	for k in pa:
		if String(pa[k]) != String(pb.get(k, "")):
			out.append(k)
	for k in pb:
		if not pa.has(k):
			out.append(k)
	return out


## The seal in four groups of 16 (for the page and the panel).
static func seal_lines(seal: String) -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(0, seal.length(), 16):
		out.append(seal.substr(i, 16))
	return out


## Her colophon (Talmud :126–127): the block, the checks passed of 8, the seal, "Qed." `d` = QfnReactor.build.
static func colophon(f: Dictionary, d: Dictionary) -> PackedStringArray:
	if not bool(f.get("ok", false)):
		return PackedStringArray(["—"])
	return PackedStringArray([
		"Drawn from block %s of PulseChain (chain %d)." % [TokenFormat.group(str(int(f["block"]))), CHAIN],
		"Checks passed: %d of %d." % [int(d.get("passed", 0)), QfnReactor.LANES.size()],
		"Seal: sha256 %s" % String(f["seal"]),
		"Qed.",
	])


## How to recompute the seal, in a sentence for the page.
static func recipe() -> String:
	return ("The seal is the SHA-256 of the read written as text: \"%s\", then \"chain %d\", \"block\", the LAU, Shio, Rod and Cone " +
		"addresses (lower case), \"barn\", the Rod's then the Cone's 13 View() words and Dynamo() in decimal, \"username\": " +
		"one value a line, each line ended by a line break. The .txt saved with the page is that text; sha256sum gives the seal.") % [FORMAT, CHAIN]


## The mark the page can be scanned by (WP 18.5, LEARNINGS §112): what a reader needs to check the plate, as text: the
## format, the chain, the block, the LAU and the seal, a line each (UTF-8, each ended by "\n"). Not the whole read (its
## 28 big numbers would need a mark too dense to print): with these, anyone re-reads the LAU's pair at the block, writes
## the text as `recipe()` says and compares its SHA-256 with the seal. "" when there is no plate.
static func mark_text(f: Dictionary) -> String:
	if not bool(f.get("ok", false)):
		return ""
	return "%s\nchain %d\nblock %d\nlau %s\nseal %s\n" % [FORMAT, CHAIN, int(f["block"]), String(f["lau"]).to_lower(), String(f["seal"])]


## A mark's text → {block, lau, seal} ({} when it is not a v1 plate's mark).
static func parse_mark(text: String) -> Dictionary:
	var ls := text.split("\n")
	if ls.size() < 5 or ls[0] != FORMAT or ls[1] != "chain %d" % CHAIN:
		return {}
	if not (ls[2].begins_with("block ") and ls[3].begins_with("lau ") and ls[4].begins_with("seal ")):
		return {}
	return {"block": int(ls[2].substr(6)), "lau": ls[3].substr(4), "seal": ls[4].substr(5)}


## "plate_0x1234abcd_28259696": the page's file name (no extension).
static func file_stem(f: Dictionary) -> String:
	return "plate_%s_%d" % [String(f.get("lau", "0x")).left(10), int(f.get("block", 0))]
