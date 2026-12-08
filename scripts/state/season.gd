class_name Season
extends RefCounted
## Seasons (IDEAS 2026-11-29 §8 #35, the calendar half): every SEASON_BLOCKS
## blocks (~11.6 days at ~10 s a block) is a season, named from its first
## block's hash. Nothing resets and nothing is awarded here: a season is a
## shared name for a stretch of the chain, so players can say "back in Quiet
## Lattice" and mean the same blocks. The HUD clock shows it; H explains it.

const SEASON_BLOCKS := 100000
const FIRST := ["Quiet", "Bright", "Long", "Hollow", "Still", "Gilded", "Far", "Iron", "Pale", "Deep",
	"Low", "High", "Thin", "Slow", "Wide", "Blue", "Ashen", "Keen", "Grey", "Loud"]
const SECOND := ["Lattice", "Filament", "Orbit", "Tide", "Ember", "Prime", "Crater", "Beacon", "Cycle", "Ridge",
	"Signal", "Harbour", "Terrace", "Compass", "Meridian", "Furnace", "Plinth", "Column", "Window", "Shoal"]

static var names := {}  ## season index → its name, once a reader (SkyWeather) has read its first block's hash


static func index(block: int) -> int:
	return maxi(0, block) / SEASON_BLOCKS


static func start(block: int) -> int:
	return index(block) * SEASON_BLOCKS


## Pure: the season's two-word name from its first block's hash (the Deep Field mix); "" for a bad hash.
static func name_of(hash_hex: String) -> String:
	if hash_hex.length() != 66 or not hash_hex.begins_with("0x") or not hash_hex.substr(2).is_valid_hex_number():
		return ""
	var h := BigInt.from_hex(hash_hex)
	return "%s %s" % [FIRST[DeepField.mix(h, 31) % FIRST.size()], SECOND[DeepField.mix(h, 32) % SECOND.size()]]


## "season 281 · Quiet Lattice" (or "season 281" while the hash is unread).
static func label(block: int, hash_hex: String) -> String:
	var nm := name_of(hash_hex)
	return "season %d%s" % [index(block), (" · " + nm) if nm != "" else ""]


## Blocks until the next season.
static func blocks_left(block: int) -> int:
	return (index(block) + 1) * SEASON_BLOCKS - maxi(0, block)


## "season 281 · Quiet Lattice" when that season's name has been read this session, else "season 281".
static func label_known(block: int) -> String:
	var i := index(block)
	return "season %d%s" % [i, (" · " + String(names[i])) if names.has(i) else ""]
