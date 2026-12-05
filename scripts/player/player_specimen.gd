class_name PlayerSpecimen
extends RefCounted
## What an avatar wears of her catalogue (Phase 11 "Qingdoms", docs/phase11/players.md): its owner's QFN-16
## package from the shared kernel, `Qingdom.player("", wallet)`, i.e. the WALLET's Aura (wallet mod P) picks the
## organism, and the wallet's own number feeds the banks. Pure and viewer-independent: every machine that knows a
## wallet draws the same specimen. The LAU's package (Qingdom.player(lau, wallet)) is the local player's own UI's
## business; avatars wear the wallet's, because the wallet is the one thing every viewer knows.
##
##   k, id, name     her organism (QfnPackage.PACKAGES; 0 = ORIGO, the bare die)
##   material        her laminate: gold, copper or platinum (copper-rose)
##   pads            sixteen levels in HER pin order (1…16), 0–3, or -1 for a bank with no number. A player has no
##                   Waat, so the north (GWAT, ❖ Plant) bank is always -1: drawn as unread outlines, never guessed
##   bank            per side (north, east, south, west): the mean pin level 0–3, or -1 for no number
##   forms           per side: the quarter's segment package name (hers), or "" for no number
##
## NPCs (crowds, the DJ, the pub's regulars, the Steward) have no wallet: `for_npc(seed)` feeds the same kernel three
## numbers hashed from their seed (ours), so a crowd shows the catalogue's spread. Not chain data, never shown as such.
## An avatar with neither (a guest, a player before they connect) wears no specimen: `{}`.

const SIDES := ["north", "east", "south", "west"]
## Her drawing (lib/qfn.js svg()): a 200-unit square, body B0…B1, pads PS square standing OUT beyond the edge,
## pitched 25.3 apart, the die paddle P0…P1, the pin-1 dot north-west.
const S := 200.0
const B0 := 34.0
const B1 := 166.0
const PS := 12.0
const OUT := 4.4
const PITCH := 25.3
const P0 := 68.0
const P1 := 132.0
const PIN1 := Vector2(41.5, 41.5)
## The organism's die motif is drawn round (100, 95) in her drawing (die()).
const DIE_C := Vector2(100.0, 95.0)
## The badge face covers this window of her drawing (the pads and a margin round them), in her units
## (qfn_plate.gdshaderinc QFN_FACE0 / QFN_FACE1).
const FACE0 := 26.0
const FACE1 := 174.0


## A wallet's specimen, or {} when `wallet` is not an address (a guest, nobody connected).
static func for_wallet(wallet: String) -> Dictionary:
	var w := wallet.strip_edges().to_lower()
	var k = Qingdom.player("", w)
	if k == null:
		return {}
	return _from(k, "wallet")


## An NPC's specimen from its seed: three 32-bit numbers hashed from it feed the kernel (east, south, west banks;
## no Waat, so north reads nothing, as for a player). Ours; stable for a seed on every machine.
static func for_npc(seed_value: int) -> Dictionary:
	var q := {
		"entropy": _h("npc:%d:e" % seed_value),
		"address": _h("npc:%d:s" % seed_value),
		"creator": _h("npc:%d:w" % seed_value),
	}
	return _from(Qingdom.of(q), "npc")


## A territory's own specimen, for the figures that stand for the land itself (the Steward at the Core): its
## qingdom (Qingdom.of: her organism, the four kingdoms with Waat ÷ Offset on the north bank). Territory state only.
static func for_territory(q: Dictionary) -> Dictionary:
	if String(q.get("entropy", "")) == "":
		return {}
	return _from(Qingdom.of(q), "territory")


static func _h(key: String) -> int:
	var h := 0x811c9dc5
	for b in key.to_utf8_buffer():
		h = ((h ^ b) * 0x01000193) & 0xffffffff
	return h


## Pure: her four kingdoms in a specimen, as its banks' pad levels (each pad 0–3, so 0–12 a bank), in her order north,
## east, south, west: "❖ Plant — · ◈ Machine 7 · ▲ Animal 3 · ✦ Fungal 10". A bank with no number (a player's north: no
## Waat) is "—". The same numbers light the chip creature's pins; reading them as qualities is ours.
static func qualities_line(spec: Dictionary) -> String:
	if spec.is_empty():
		return "—"
	var parts: PackedStringArray = []
	for side in ["north", "east", "south", "west"]:
		var kg: Dictionary = Qingdom.KINGDOMS[Qingdom.BANK_KINGDOM[side]]
		var m := float(spec.get("bank", {}).get(side, -1.0))
		parts.append("%s %s %s" % [kg.sigil, kg.name, "—" if m < 0.0 else str(roundi(m * 4.0))])
	return " · ".join(parts)


static func _from(k: Dictionary, source: String) -> Dictionary:
	var pkg: Dictionary = k.pkg
	var pads := PackedFloat32Array()
	pads.resize(16)
	pads.fill(-1.0)
	var bank := {}
	var forms := {}
	for side in SIDES:
		var qd := Qingdom.quarter(k, side)
		var lv = qd.get("levels")
		var b := QfnPackage.bank(side)
		if lv == null:
			bank[side] = -1.0
		else:
			var sum := 0
			for i in 4:
				pads[int(b.pins[i]) - 1] = float(lv[i])
				sum += int(lv[i])
			bank[side] = sum / 4.0
		var f = qd.get("form")
		forms[side] = String(f.name) if f != null else ""
	return {
		"source": source,
		"k": int(pkg.get("k", 0)),
		"id": String(k.id),
		"name": String(pkg.name),
		"what": String(pkg.what),
		"foil_side": String(pkg.get("side", "")) if pkg.get("foil", false) else "",
		"material": String(k.material),
		"pads": pads,
		"bank": bank,
		"forms": forms,
	}


## The sixteen pads in her pin order, as her drawing places them: north 1–4 west→east, east 5–8 north→south,
## south 9–12 east→west, west 13–16 south→north. Each: {pin, side, i, at: centre in her 200-unit drawing (y down)}.
static func pad_layout() -> Array:
	var out := []
	for b in QfnPackage.BANKS:
		var side: String = b.side
		for i in 4:
			var t := 100.0 + PITCH * (i - 1.5)
			var at: Vector2
			match side:
				"north": at = Vector2(t, B0 - OUT + PS * 0.5)
				"east": at = Vector2(B1 + OUT - PS * 0.5, t)
				"south": at = Vector2(S - t, B1 + OUT - PS * 0.5)
				_: at = Vector2(B0 - OUT + PS * 0.5, S - t)
			out.append({"pin": int(b.pins[i]), "side": side, "i": i, "at": at})
	return out


## Pad centres in pin order (index = pin − 1), for the shaders.
static func pad_centres() -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(16)
	for p in pad_layout():
		out[int(p.pin) - 1] = p.at
	return out


## The laminate's colour for the metal trim: her foil sweep's middle stop (gold #c9962b, copper-rose #f09c8b,
## platinum #bfcce3). No specimen: "" → the outfit's own metal.
static func metal_color(material: String) -> Color:
	var f: Array = QfnPackage.FOIL.get(material, [])
	return f[2] if f.size() > 2 else Color(0.6, 0.6, 0.62)


## Her foil sweep for the die (three stops: dark, light, mid), for the shaders.
static func foil_stops(material: String) -> Array:
	var f: Array = QfnPackage.FOIL.get(material, QfnPackage.FOIL["gold"])
	return [f[0], f[1], f[2]]


## The four bank colours (her neon), north east south west.
static func bank_colors() -> PackedColorArray:
	var out := PackedColorArray()
	for side in SIDES:
		out.append(QfnPackage.BANK_NEON[side])
	return out


## Mean pin level per bank, north east south west (-1 = no number), for the shaders.
static func bank_levels(spec: Dictionary) -> Vector4:
	if spec.is_empty():
		return Vector4(-1, -1, -1, -1)
	var b: Dictionary = spec.bank
	return Vector4(b.north, b.east, b.south, b.west)


## lib/qfn.js neon theme colours the plate uses that QfnPackage does not name: pinDim, tie, die (her ink).
const PIN_DIM := Color("#73668f")
const TIE := Color("#c28f29")
const DIE_INK := Color("#242438")


## Every uniform the plate (qfn_plate.gdshaderinc) and the outfit's prints read, for `spec` ({} = none: the badge
## shows an unread package, no prints). Pure; the motif atlas texture is set beside these (SpecimenMotif.atlas()).
## `col_metal` (the laminate) is only present with a specimen: without one the outfit keeps its own metal.
static func shader_params(spec: Dictionary) -> Dictionary:
	var on := not spec.is_empty()
	var none := PackedFloat32Array()
	none.resize(16)
	none.fill(-1.0)
	var material := String(spec.material) if on else "gold"
	var foil := foil_stops(material)
	var p := {
		"spec_on": on,
		"organism": int(spec.k) if on else -1,
		"pad_lv": (spec.pads as PackedFloat32Array) if on else none,
		"pad_at": pad_centres(),
		"foil_bank": SIDES.find(String(spec.foil_side)) if on and String(spec.foil_side) != "" else -1,
		"bank_lv": bank_levels(spec),
		"bank_n": QfnPackage.BANK_NEON.north,
		"bank_e": QfnPackage.BANK_NEON.east,
		"bank_s": QfnPackage.BANK_NEON.south,
		"bank_w": QfnPackage.BANK_NEON.west,
		"foil_0": foil[0],
		"foil_1": foil[1],
		"foil_2": foil[2],
		"qfn_body0": QfnPackage.BODY[0],
		"qfn_body1": QfnPackage.BODY[1],
		"qfn_edge": QfnPackage.EDGE,
		"qfn_pin1": QfnPackage.PIN1,
		"qfn_dim": PIN_DIM,
		"qfn_pad": QfnPackage.PAD_BASE,
		"qfn_tie": TIE,
		"qfn_ink": DIE_INK,
		"qfn_ruby": QfnPackage.RUBY,
	}
	if on:
		p["col_metal"] = metal_color(material)
	return p


## The kingdom sigils, north east south west: ❖ ◈ ▲ ✦ (hers).
static func sigils() -> String:
	var s := ""
	for side in SIDES:
		s += String(Qingdom.KINGDOMS[Qingdom.BANK_KINGDOM[side]].sigil)
	return s


## The package's title: "QFN-07 Chironex", "ORIGO" for the bare die, "" with no specimen.
static func title(spec: Dictionary) -> String:
	if spec.is_empty():
		return ""
	return String(spec.id) if int(spec.k) == 0 else "%s %s" % [spec.id, spec.name]


## The name tag's specimen line: "QFN-07 Chironex  ❖◈▲✦" ("ORIGO  ❖◈▲✦" for the bare die), or "" with no specimen.
static func tag_line(spec: Dictionary) -> String:
	if spec.is_empty():
		return ""
	return "%s  %s" % [title(spec), sigils()]


## The colour the tag's specimen line is written in: the laminate, lifted for night reading.
static func tag_color(spec: Dictionary) -> Color:
	if spec.is_empty():
		return Color(0.7, 0.74, 0.8)
	return metal_color(String(spec.material)).lerp(Color.WHITE, 0.35)
