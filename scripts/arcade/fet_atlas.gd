class_name FetAtlas
extends RefCounted
## Her ATLAS of 5,790 Pure Water Basic Steam FET cards (Maria's The QFNs Book, vols I–III), as printed: the data file
## assets/data/fet_atlas.json is read from the book by tools/fet_atlas.py (every field hers; none guessed). Each card: its
## number and id, its title, its kingdom (❖ plant, ◈ machine, ▲ animal, ✦ fungal; her badges: 837 / 1,091 / 2,911 / 951),
## its role, her package layer (L0 FET16 … L9 GEEZ7) and charge (0 or 512 μC), its YI hexagram (#0–63, her name) and two
## trigrams, its EDO-22 step (0–21), its Work (μJ), its Rec triple and its guardian's tube.
## Her ATLAS also hands the cards round the 18 organisms: card n → organism (n − 1) mod 18 + 1 (a second rule of hers,
## separate from the badges). Pure: no nodes, no chain.

const PATH := "res://assets/data/fet_atlas.json"
const GLYPH := {"plant": "❖", "machine": "◈", "animal": "▲", "fungal": "✦"}

static var _rows: Array = []
static var _fields: Array = []


static func _load() -> void:
	if not _rows.is_empty():
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var j = JSON.parse_string(f.get_as_text())
	if j is Dictionary:
		_fields = j.get("fields", [])
		_rows = j.get("cards", [])


static func count() -> int:
	_load()
	return _rows.size()


## Card n (1…5,790) as a Dictionary of her fields, plus `organism` (her ATLAS rule) and `glyph`; {} outside the ATLAS.
static func card(n: int) -> Dictionary:
	_load()
	if n < 1 or n > _rows.size():
		return {}
	var row: Array = _rows[n - 1]
	var out := {}
	for i in _fields.size():
		out[_fields[i]] = row[i]
	for k in ["n", "uc", "yi", "edo", "work"]:
		if out.get(k) != null:
			out[k] = int(out[k])  # JSON numbers arrive as floats
	if out.get("rec") is Array:
		out["rec"] = (out["rec"] as Array).map(func(v): return int(v))
	out["organism"] = organism(n)
	out["glyph"] = GLYPH.get(String(out.get("kingdom", "")), "·")
	return out


## Pure: her ATLAS rule, card n → organism k (1…18).
static func organism(n: int) -> int:
	return posmod(n - 1, 18) + 1


static func organism_name(n: int) -> String:
	return String(QfnPackage.PACKAGES[organism(n) - 1]["name"])


## Pure: her Rec triple as one number that compares figure by figure (a, then b, then c).
static func rec_key(rec: Array) -> int:
	return int(rec[0]) * 100 + int(rec[1]) * 10 + int(rec[2])


static func rec_text(rec: Array) -> String:
	return "%d·%d·%d" % [int(rec[0]), int(rec[1]), int(rec[2])]


## Her YI hexagram's name without its gloss ("Chien(Modesty)" → "Chien"), and the gloss ("Modesty").
static func yi_parts(yi_name: String) -> Array:
	var i := yi_name.find("(")
	if i < 0:
		return [yi_name, ""]
	return [yi_name.left(i), yi_name.substr(i + 1).trim_suffix(")")]


static var _by_yi := {}


## Her cards whose YI hexagram is `yi` (0–63), as card numbers in order; [] outside 0–63. Every hexagram has 9–174.
static func of_yi(yi: int) -> Array:
	_load()
	if _by_yi.is_empty() and not _rows.is_empty():
		var at := _fields.find("yi")
		for r in _rows:
			var k := int(r[at])
			if not _by_yi.has(k):
				_by_yi[k] = []
			_by_yi[k].append(int(r[0]))
	return _by_yi.get(yi, [])


## A territory's local cards (WP 13.9): its hexagram (her YI rule: Entropy mod 64, QfnPackage.of) deals her cards of
## that hexagram. {yi, name, gloss, cards}; {} while the Entropy is unread (never a guessed hexagram).
static func local(record: Dictionary) -> Dictionary:
	var yi = QfnPackage.of(record).get("hexagram") if not record.is_empty() else null
	if yi == null:
		return {}
	var cards := of_yi(int(yi))
	if cards.is_empty():
		return {}
	var parts := yi_parts(String(card(int(cards[0])).get("yi_name", "")))
	return {"yi": int(yi), "name": String(parts[0]).strip_edges(), "gloss": String(parts[1]).strip_edges(), "cards": cards}
