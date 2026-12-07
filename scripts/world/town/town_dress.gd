class_name TownDress
extends RefCounted
## The town dressed in its token (WP 13.8): what a QING's own name and symbol give its town. Chain: the QING's name and
## symbol (its asset token's, "<name> QING" / "q<symbol>"; 943 distinct, in 25+ scripts and emoji). Ours: what we read
## from them and where it hangs (TownBanners on the plaza's lamps, TownDress.blade on the shops). Pure; never upper-cases
## (LEARNINGS §66), never invents a mark: an unread or empty name gives {} and nothing is hung.
##
## of(record) → {title, mark, glyph, picture, script, rtl}:
##   title    the name without its " QING" suffix ("Heavenly Dragon")
##   mark     the symbol without its leading "q" ("天龍 🐉")
##   glyph    the town's one sign: the first picture (emoji or symbol) in the mark, else in the title; else the first
##            letter of a script that isn't Latin; else the title's initials (ASCII letters only, as written)
##   picture  true when the glyph is an emoji/symbol (drawn in its own colours, never tinted)
##   script   the writing the name uses beyond Latin ("Han", "Hebrew", "Javanese", …), "Latin", or "emoji" if only pictures
##   rtl      Hebrew, Arabic or Syriac

## First code point → script, by block (only what names use; anything else is "other"). [from, to, name]
const SCRIPTS := [
	[0x00C0, 0x024F, "Latin"], [0x0370, 0x03FF, "Greek"], [0x1F00, 0x1FFF, "Greek"], [0x2C80, 0x2CFF, "Coptic"],
	[0x0400, 0x052F, "Cyrillic"], [0x0530, 0x058F, "Armenian"], [0x0590, 0x05FF, "Hebrew"], [0x0600, 0x06FF, "Arabic"],
	[0x0700, 0x074F, "Syriac"], [0x0900, 0x097F, "Devanagari"], [0x0A00, 0x0A7F, "Gurmukhi"], [0x0E00, 0x0E7F, "Thai"],
	[0x0E80, 0x0EFF, "Lao"], [0x10A0, 0x10FF, "Georgian"], [0x1100, 0x11FF, "Hangul"], [0xAC00, 0xD7AF, "Hangul"],
	[0x3130, 0x318F, "Hangul"], [0x1200, 0x139F, "Ethiopic"], [0x13A0, 0x13FF, "Cherokee"], [0x1400, 0x167F, "Canadian syllabics"],
	[0x1780, 0x17FF, "Khmer"], [0x2C00, 0x2C5F, "Glagolitic"], [0x3040, 0x309F, "Hiragana"], [0x30A0, 0x30FF, "Katakana"],
	[0x3400, 0x4DBF, "Han"], [0x4E00, 0x9FFF, "Han"], [0xF900, 0xFAFF, "Han"], [0xA000, 0xA4CF, "Yi"],
	[0xA900, 0xA92F, "Kayah Li"], [0xA980, 0xA9DF, "Javanese"], [0x10400, 0x1044F, "Deseret"], [0x11000, 0x1107F, "Brahmi"],
	[0x12000, 0x1247F, "Cuneiform"], [0x20000, 0x2FA1F, "Han"],
]
const RTL := ["Hebrew", "Arabic", "Syriac"]


static func of(record: Dictionary) -> Dictionary:
	var name := String(record.get("name", "")).strip_edges()
	if name == "":
		return {}
	var title := name.trim_suffix(" QING").strip_edges() if name.ends_with(" QING") else name
	if title == "":
		title = name
	var sym := String(record.get("symbol", "")).strip_edges()
	var mark := sym.substr(1).strip_edges() if sym.begins_with("q") and sym.length() > 1 else sym
	var out := {"title": title, "mark": mark, "glyph": "", "picture": false, "script": script_of(title + " " + mark), "rtl": false}
	out["rtl"] = RTL.has(out["script"])
	for s in [mark, title]:
		for g in graphemes(s):
			if is_picture(g):
				out["glyph"] = g
				out["picture"] = true
				return out
	for s in [title, mark]:
		for g in graphemes(s):
			var c: int = g.unicode_at(0)
			if c > 0x24F and script_of_char(c) != "Latin" and not _punct(c):  # a letter of any other script, known or not
				out["glyph"] = g
				return out
	out["glyph"] = initials(title)
	if out["glyph"] == "":
		out["glyph"] = initials(mark)
	return out


## The script a text uses beyond Latin (the commonest such letter's), "Latin" if letters are all Latin, "emoji" if it has
## only pictures, "" if neither.
static func script_of(text: String) -> String:
	var count := {}
	var latin := false
	var pics := false
	for i in text.length():
		var c := text.unicode_at(i)
		if (c >= 0x41 and c <= 0x5A) or (c >= 0x61 and c <= 0x7A):
			latin = true
			continue
		if is_picture_code(c):
			pics = true
			continue
		var sc := script_of_char(c)
		if sc == "Latin":
			latin = true
		elif sc != "":
			count[sc] = int(count.get(sc, 0)) + 1
		elif c > 0x24F and not _punct(c):
			count["other"] = int(count.get("other", 0)) + 1  # a script this table doesn't name
	var best := ""
	for sc in count:
		if best == "" or int(count[sc]) > int(count[best]):
			best = sc
	if best != "":
		return best
	return "Latin" if latin else ("emoji" if pics else "")


static func script_of_char(c: int) -> String:
	for r in SCRIPTS:
		if c >= int(r[0]) and c <= int(r[1]):
			return String(r[2])
	return ""


## Emoji, pictographs and the symbol blocks names use (☀ ❄ ㉾ ⑧ ™ 〽 …).
static func is_picture_code(c: int) -> bool:
	return c == 0x00A9 or c == 0x00AE or c == 0x2122 or c == 0x303D or c == 0x058F \
		or (c >= 0x2190 and c <= 0x2BFF) or (c >= 0x2460 and c <= 0x24FF) or (c >= 0x3200 and c <= 0x33FF) \
		or (c >= 0x1F000 and c <= 0x1FAFF)


static func is_picture(g: String) -> bool:
	return g != "" and is_picture_code(g.unicode_at(0))


## Grapheme clusters (what a reader sees as one character: 🕊️, 👨🏻‍⚕️, ꦧꦺꦴ's syllables), from the text server's breaks;
## spaces and invisible joiners dropped. Falls back to code points where the server gives none.
static func graphemes(s: String) -> Array:
	var out: Array = []
	if s == "":
		return out
	var ts := TextServerManager.get_primary_interface()
	var br := ts.string_get_character_breaks(s, "") if ts != null else PackedInt32Array()
	var starts := PackedInt32Array([0])
	if br.is_empty():
		for i in range(1, s.length()):
			starts.append(i)
	else:
		for b in br:
			if b < s.length():
				starts.append(b)
	for k in starts.size():
		var a := starts[k]
		var e := starts[k + 1] if k + 1 < starts.size() else s.length()
		if e <= a:
			continue
		var g := s.substr(a, e - a)
		var c := g.unicode_at(0)
		if c == 0x20 or c == 0x200B or c == 0x200C or c == 0x200D or c == 0xFE0F:
			continue
		out.append(g)
	return out


## Up to two initials from the title's words, as written (each word's first Latin letter or digit, past any leading
## punctuation; never upper-cased).
static func initials(title: String) -> String:
	var out := ""
	for w in title.split(" ", false):
		for i in w.length():
			var c := w.unicode_at(i)
			if (c >= 0x30 and c <= 0x39) or (c >= 0x41 and c <= 0x5A) or (c >= 0x61 and c <= 0x7A) or (c >= 0xC0 and c <= 0x24F and c != 0xD7 and c != 0xF7):
				out += w.substr(i, 1)
				break
		if out.length() == 2:
			break
	return out


## Punctuation, spaces, joiners and marks a sign is never made of (general punctuation, the variation selectors, …).
static func _punct(c: int) -> bool:
	return (c >= 0x2000 and c <= 0x206F) or (c >= 0xFE00 and c <= 0xFE0F) or (c >= 0x300 and c <= 0x36F) \
		or (c >= 0x3000 and c <= 0x303F and c != 0x303D) or (c >= 0xFF00 and c <= 0xFF0F)


## What the Inspector says about the dressing.
static func explain(d: Dictionary) -> String:
	if d.is_empty():
		return "The town's dressing: — (the QING's name is not read yet; nothing is hung)."
	return "The town is dressed in its token (chain: the QING's name and symbol; ours: where they hang). Title \"%s\", mark \"%s\", sign %s (%s), written in %s." % [
		d["title"], d["mark"], d["glyph"], "its picture" if d["picture"] else "a letter", String(d["script"]) if d["script"] != "" else "—"]
