class_name WorldLoot
extends RefCounted
## What WORLD's loot is good for (WP 28.3, LEARNINGS §170): ranks and vehicle unlocks read from what the chain holds,
## never a reward the chain didn't give. Pure; WorldLootRead reads the balances, LandRush the land.
##
## Why holdings prove play: Entropy World's eVITUS and eH2O keep their whole supply in their own contracts (2,012,909,580
## eVITUS and 1,074 eH2O at block 28,293,609) and nothing sells them (no market rate set: the deployer sent four
## transactions, the deploys and SetGwat). VITUS leaves only in a take (Dione, ~14 wei each), H2O only in a struck raid,
## or a player passes theirs on. If the owner ever sets a market rate, they can be bought, and these read the same.
## Amounts are dust (wei), so the rules read "any", not a count of tokens; land comes from the claims index (LandRush).
##
## Ranks (ours): Surveyor = VITUS in your wallet · Claimant = 3+ cells held · Landholder = land in 3+ towns ·
## Dowser = H2O in your wallet · Keeper = a keep you spawned (WP 28.4, KeepRead) · Land-crowned = the most land when a season
## closed (WP 30.2, LandRush.crowns). A rank whose input is unread is null ("—"),
## never false.

const CLAIMANT_CELLS := 3
const LANDHOLDER_TOWNS := 3
const RANKS := ["surveyor", "claimant", "landholder", "dowser", "keeper", "crowned"]
const NAMES := {"surveyor": "Surveyor", "claimant": "Claimant", "landholder": "Landholder", "dowser": "Dowser", "keeper": "Keeper",
	"crowned": "Land-crowned"}
const HOW := {
	"surveyor": "VITUS in your wallet: you have taken land",
	"claimant": "the last take on %d+ cells" % CLAIMANT_CELLS,
	"landholder": "land in %d+ towns" % LANDHOLDER_TOWNS,
	"dowser": "H2O in your wallet: you have struck a raid",
	"keeper": "a keep spawned from a raid's roll (GWAT)",
	"crowned": "the most land when a season closed (WP 30.2, the land crown)",
}


## Pure. f: {vitus, h2o: BigInt or null (unread), cells, towns, keeps: int or -1 (unread)}. → [{id, name, earned: true|false|null, how}].
static func ranks(f: Dictionary) -> Array:
	var out: Array = []
	for id in RANKS:
		out.append({"id": id, "name": NAMES[id], "earned": _earned(id, f), "how": HOW[id]})
	return out


static func _earned(id: String, f: Dictionary):
	match id:
		"surveyor":
			return null if f.get("vitus") == null else not BigInt.is_zero(BigInt.coerce(f["vitus"]))
		"dowser":
			return null if f.get("h2o") == null else not BigInt.is_zero(BigInt.coerce(f["h2o"]))
		"claimant":
			return null if int(f.get("cells", -1)) < 0 else int(f["cells"]) >= CLAIMANT_CELLS
		"landholder":
			return null if int(f.get("towns", -1)) < 0 else int(f["towns"]) >= LANDHOLDER_TOWNS
		"keeper":
			return null if int(f.get("keeps", -1)) < 0 else int(f["keeps"]) > 0
		"crowned":
			return null if int(f.get("crowns", -1)) < 0 else int(f["crowns"]) > 0
	return null


## Pure: the ranks in one line ("Surveyor · Claimant" or "none yet · next: Surveyor (VITUS in your wallet…)"; "—" unread).
static func line(rs: Array) -> String:
	var got: PackedStringArray = []
	var next := {}
	var unread := 0
	for r in rs:
		if r["earned"] == true:
			got.append(String(r["name"]))
		elif r["earned"] == null:
			unread += 1
		elif next.is_empty():
			next = r
	if got.is_empty() and unread == rs.size():
		return "—"
	var s := " · ".join(got) if not got.is_empty() else "none yet"
	if not next.is_empty():
		s += " · next: %s (%s)" % [String(next["name"]), String(next["how"])]
	return s


## Pure: the vehicle a piece of WORLD play opens beside its usual rule (VehicleUnlocks), or {} when none does.
## f: {land_here: int (cells held in this town) or -1, towns: int or -1, h2o: BigInt or null}.
static func vehicle(kind: String, f: Dictionary) -> Dictionary:
	match kind:
		"crawler":
			if int(f.get("land_here", -1)) > 0:
				return {"why": "you hold %d cell%s of WORLD land here (the last take, every QING's claims index)" % [int(f["land_here"]),
					"" if int(f["land_here"]) == 1 else "s"]}
		"hopper":
			if int(f.get("towns", -1)) >= LANDHOLDER_TOWNS:
				return {"why": "you hold WORLD land in %d towns" % int(f["towns"])}
		"skimmer":
			if f.get("h2o") != null and not BigInt.is_zero(BigInt.coerce(f["h2o"])):
				return {"why": "H2O in your wallet: a raid struck"}
	return {}
