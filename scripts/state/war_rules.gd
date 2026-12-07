class_name WarRules
extends RefCounted
## WAR and GWAT as her source listing reads (Phase 14.1, LEARNINGS §81). Pure. NOT deployed (deployer nonce 712).
## Source: entropy-ai-pulse dysnomia-knowledge.js "warContract" / "gwatContract"; WORLD_LAUNCH_REVIEW §5.
##
## WAR.Faa(Caude, Position) → Waat, the raid:
##   1–2. Buzz = WORLD.Tail(Caude, Position): no creator at that ladder position → returns 0 (no revert, gas spent).
##   4.   (Phoebe, Iota, Chao, Charge) = RING.Eta(): the whole cascade runs (and panics without the four holdings).
##   5.   Waat = modExp(Phoebe, Charge, Meridians(89)): the raid's roll.
##   6.   Waat > _taan[Caude][Position]: Iota H2O minted to your YUE, CO2 += Chao (one counter for everyone).
##   7.   returns Waat (GWAT spawns from it).
##   OPEN: the listing compares with _taan but shows no store into it. If nothing stores, every raid on a position with a
##   creator and a roll > 0 strikes; if it stores, only a roll above the last strike does. The launch kit reads it.
## GWAT.Gwat(Qing, Lin), the keep:
##   one per QING per YUE (YourGwatAlreadyExists), not for a forbidden asset (ForbiddenToken), Luo = Faa(Qing, Lin);
##   Luo % MAP.Offset() == 0 or a Waat already taken → SpawningFailure (so no creator at Lin → Luo 0 → it fails);
##   else a new QING "<Username>'s <AssetName> GWAT", symbol "骨<SYMBOL>", GWAT = true: drain-locked forever.


static func _b(v) -> PackedInt64Array:
	if v is PackedInt64Array:
		return v
	if v == null:
		return PackedInt64Array()
	return BigInt.coerce(v)


## Pure: one raid. buzz = Tail at the position, waat = your roll, taan = the position's mark (0 at launch),
## iota/chao = Eta's (H2O per strike, CO2 added). → {result: no-creator|dry|struck, why, h2o, co2}
static func faa(buzz, waat, taan, iota := PackedInt64Array(), chao := PackedInt64Array()) -> Dictionary:
	if BigInt.is_zero(_b(buzz)):
		return {"result": "no-creator", "why": "nobody has coded at that place on the ladder: Faa returns 0, gas spent",
			"h2o": PackedInt64Array(), "co2": PackedInt64Array()}
	if BigInt.cmp(_b(waat), _b(taan)) <= 0:
		return {"result": "dry", "why": "your roll does not beat the mark there: nothing minted",
			"h2o": PackedInt64Array(), "co2": PackedInt64Array()}
	return {"result": "struck", "why": "your roll beats the mark: H2O to your YUE, CO2 rises",
		"h2o": _b(iota), "co2": _b(chao)}


## Pure: a GWAT's name and symbol, as GWAT.Gwat renames it. The name as written (never upper-cased, LEARNINGS §66).
static func gwat_name(username: String, asset_name: String) -> String:
	return "%s's %s GWAT" % [username, asset_name]


static func gwat_symbol(symbol: String) -> String:
	return "骨" + symbol


## Pure: GWAT.Gwat's checks in her order. inp: {exists: bool, forbidden: bool, luo, offset, taken: bool}.
## → {result: spawned|revert, why}
static func gwat(inp: Dictionary) -> Dictionary:
	if bool(inp.get("exists", false)):
		return {"result": "revert", "why": "YourGwatAlreadyExists: one keep per QING per YUE"}
	if bool(inp.get("forbidden", false)):
		return {"result": "revert", "why": "ForbiddenToken: this QING's asset is on MAP's forbidden list"}
	var luo := _b(inp.get("luo"))
	var off := _b(inp.get("offset"))
	if BigInt.is_zero(off):
		return {"result": "revert", "why": "— (MAP.Offset unread)"}
	if BigInt.is_zero(BigInt.divmod(luo, off)[1]):
		return {"result": "revert", "why": "SpawningFailure: the raid's Waat is a multiple of MAP.Offset (0 when nobody coded there)"}
	if bool(inp.get("taken", false)):
		return {"result": "revert", "why": "SpawningFailure: that Waat is already a QING"}
	return {"result": "spawned", "why": "a new drain-locked QING at the raid's Waat"}
