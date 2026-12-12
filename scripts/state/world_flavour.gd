class_name WorldFlavour
extends RefCounted
## Which WORLD is live, and what that changes (WP 14.7, LEARNINGS §167). Pure, but for `load_pin`.
##
## The launch kit (entropy-ai-pulse `contracts/world-launch/`, branch claude/world-launch-kit, 2026-12-12) found that
## Maria's published WORLD and WAR revert on deploy and her GWAT never spawns; Maria has said she will not launch them.
## Two launchable versions came out of it, and WORLD may arrive as either (or as one of Maria's own):
##   official  Type() "WORLD": Maria's WORLD, from the Dysnomia deployer (World watch's CREATE table finds it). As
##             published, VITUS and H2O are minted to the player's YUE; the kit's fixed copy mints them to the WALLET
##             (its fix 15). Land credit (Buzz) is keyed by the YUE in both.
##   entropy   Type() "EWORLD": the kit's own copy ("Entropy World", eWORLD/eVITUS/eWAR/eH2O/eGWAT), same rules on the
##             live CHEON/META/MAP, deployable by ANY wallet, so its address can't be predicted from the deployer's
##             nonces: it is pinned in assets/data/world_launch.json at launch, and believed only when its runtime code
##             is exactly the reviewed build (keccak256 = ENTROPY_RUNTIME) AND it is wired to the live system. Rewards
##             and land credit go to the player's WALLET (tx.origin). It is not Maria's WORLD: the game says so.
## So a take or a raid is proven by a mint to your wallet or your YUE (official), your wallet only (entropy); and the
## board reads your land credit under your YUE (official) or your wallet (entropy).
## WORLD's axes: WORLD.Code reads HECKE.Compliment's pair as (Latitude, Longitude), but HECKE names it (Longitude,
## Latitude), so WORLD's Latitude is MAP's longitude (the kit, not fixed). The war board draws WORLD's own cells; nothing
## here mixes the two grids.

const OFFICIAL := "official"
const ENTROPY := "entropy"
const TYPES := {"WORLD": OFFICIAL, "EWORLD": ENTROPY, "WAR": OFFICIAL, "EWAR": ENTROPY}
## keccak256 of each runtime code of the kit's build (deploy/artifacts.js "runtimeHash", built 2026-12-12T20:49:23Z,
## solc 0.8.24, runs 200, shanghai; commit a80c520). No immutables, so the deployed code hashes to exactly these.
const ENTROPY_RUNTIME := {
	"WORLD": "0x6cb71a7f6ed5682591353086dc9cf4d54456b248a12b3588d6df33ad0140e300",
	"WAR": "0xf00b024f6f187db5d1ec2620c1f6270bce24d015c22779e50f690ac4b60e1819",
	"GWAT": "0xc210be2e3ec0ab257b192089428a8bbec0ccae4d4556e08f051c05f97ad9b924",
}
const PIN_PATH := "res://assets/data/world_launch.json"


## Pure: the flavour a Type() string names ("" for anything else).
static func of_type(t: String) -> String:
	return String(TYPES.get(t.strip_edges(), ""))


## Pure: is `code_hex` (eth_getCode) exactly the kit's reviewed build of `kind` (WORLD | WAR | GWAT)?
static func code_ok(kind: String, code_hex: String) -> bool:
	if not ENTROPY_RUNTIME.has(kind) or code_hex.length() <= 2:
		return false
	var hex := code_hex.trim_prefix("0x")
	if hex.length() % 2 != 0 or not NetProto.is_hex(hex):
		return false
	return "0x" + Keccak.hash_hex(hex.hex_decode()).trim_prefix("0x") == String(ENTROPY_RUNTIME[kind])


## Pure: who a take's VITUS or a raid's H2O may be minted to, for it to be yours: official = your wallet or your YUE
## (published: the YUE; the kit's fixed copy: the wallet); entropy = your wallet. Lower-case, no blanks.
static func mint_targets(flavour: String, wallet: String, yue: String) -> Array:
	var out: Array = []
	if wallet != "":
		out.append(wallet.to_lower())
	if flavour != ENTROPY and yue != "":
		out.append(yue.to_lower())
	return out


## Pure: the coder WORLD keys your land credit by (Buzz, Tail's ladder): your YUE (official) or your wallet (entropy).
static func coder(flavour: String, wallet: String, yue: String) -> String:
	return wallet.to_lower() if flavour == ENTROPY else yue.to_lower()


## Pure: the purse's holders: where your VITUS and H2O can be (both, for the official WORLD; the wallet for ours).
static func holders(flavour: String, wallet: String, yue: String) -> Array:
	return mint_targets(flavour, wallet, yue)


## Pure: the flavour in a player's words.
static func label(flavour: String) -> String:
	match flavour:
		OFFICIAL:
			return "Maria's WORLD"
		ENTROPY:
			return "Entropy World (eWORLD): the launch kit's copy on the live system, not Maria's WORLD"
	return "—"


## Pure: a pin from the file, cleaned: {world, war, gwat, block, by, note}; addresses "" when absent or malformed.
static func clean_pin(d) -> Dictionary:
	var out := {"world": "", "war": "", "gwat": "", "block": -1, "by": "", "note": ""}
	if not (d is Dictionary):
		return out
	for k in ["world", "war", "gwat", "by"]:
		out[k] = NetProto.clean_wallet(NetProto.str_of(d.get(k, "")))
	out["block"] = NetProto.int_of(d.get("block", -1), -1)
	out["note"] = NetProto.clean_text(NetProto.str_of(d.get("note", "")), 200)
	return out


static func load_pin(path: String = PIN_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return clean_pin({})
	return clean_pin(JSON.parse_string(FileAccess.get_file_as_string(path)))
