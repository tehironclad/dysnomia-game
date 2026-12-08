class_name WeatherForecast
extends RefCounted
## Weather from the chain (2026-11-29). Dysnomia has no air, so most of the time the
## sky is clear: stars, Eris, the sun. Every now and then something rolls through:
## an electrostatic dust storm (lofted regolith; lunar "horizon glow" scaled up) or
## a meteor shower; since 2026-12-06 also a solar storm (the sun's particles light
## curtains and throw static sparks), a methane frost (Eris's own ice, frozen out of
## the dark onto the regolith, sublimating after) or an eclipse (Eris's shadow over
## the sun). The new kinds were carved out of the clear share, so a window that was a
## storm or a shower before still is. Which, when and how hard is a real number: the chain's own
## block hashes, so every player at a territory sees the same weather at the same
## moment, and nobody (not the server, not this machine) picks it.
##
## - Time is cut into windows of WINDOW_BLOCKS blocks. The hash of the window's first
##   block, mixed with the territory's address (DeepField.mix, the Deep Field's own FNV +
##   murmur finaliser), decides the window: clear, a storm or a shower; where in the
##   window it starts, how many blocks it lasts, how strong, and from which direction.
##   One chain hash, 942 different skies.
## - Each new block hash may also throw a single shooting star (one block in SPARKLE_ONE_IN).
##
## Pure: no engine, no network; the live node (SkyWeather) reads the blocks and asks here.

const WINDOW_BLOCKS := 180        ## ~30 min at PulseChain's ~10 s blocks
const STORM_PCT := 18             ## windows with a dust storm
const METEORS_PCT := 28           ## windows with a meteor shower
const FLARE_PCT := 8              ## windows with a solar storm (2026-12-06; from the clear share)
const FROST_PCT := 7              ## windows with a methane frost
const ECLIPSE_PCT := 5            ## windows with Eris's shadow over the sun (the rest are clear)
const LEAD_MIN_BLOCKS := 12       ## an event never starts in the window's first 2 minutes…
const TAIL_KEEP_BLOCKS := 40      ## …and always ends before the window does
const STORM_MIN_BLOCKS := 14      ## ~2.5 min
const STORM_SPAN_BLOCKS := 12     ## up to ~4.5 min
const METEORS_MIN_BLOCKS := 9     ## ~1.5 min
const METEORS_SPAN_BLOCKS := 9    ## up to ~3 min
const FLARE_MIN_BLOCKS := 18      ## ~3 min
const FLARE_SPAN_BLOCKS := 12     ## up to ~5 min
const FROST_MIN_BLOCKS := 24      ## lies ~4 min…
const FROST_SPAN_BLOCKS := 16     ## …up to ~7 min, then sublimates by the window's end
const ECLIPSE_MIN_BLOCKS := 6     ## ~1 min of shadow
const ECLIPSE_SPAN_BLOCKS := 4    ## up to ~1.7 min
const SPARKLE_ONE_IN := 4         ## blocks that throw one shooting star

const KINDS := ["clear", "storm", "meteors", "flare", "frost", "eclipse"]
## Plain names: [long, short] (the HUD, the front door's board, the Inspector).
const NAMES := {"storm": ["dust storm", "storm"], "meteors": ["meteor shower", "shower"], "flare": ["solar storm", "solar storm"],
	"frost": ["methane frost", "frost"], "eclipse": ["eclipse (Eris's shadow)", "eclipse"]}
const SPANS := {"storm": [STORM_MIN_BLOCKS, STORM_SPAN_BLOCKS], "meteors": [METEORS_MIN_BLOCKS, METEORS_SPAN_BLOCKS],
	"flare": [FLARE_MIN_BLOCKS, FLARE_SPAN_BLOCKS], "frost": [FROST_MIN_BLOCKS, FROST_SPAN_BLOCKS],
	"eclipse": [ECLIPSE_MIN_BLOCKS, ECLIPSE_SPAN_BLOCKS]}


const COLORS := {"storm": Color("#e0c9a8"), "meteors": Color("#ffe9b0"), "flare": Color("#ff9ad5"), "frost": Color("#cfe6ff"),
	"eclipse": Color("#d8d4ff")}


static func name_of(kind: String, short: bool = false) -> String:
	return String(NAMES.get(kind, ["clear", "clear"])[1 if short else 0])


## The window a block belongs to and that window's first block.
static func window_of(block: int) -> int:
	return maxi(0, block) / WINDOW_BLOCKS


static func window_start(block: int) -> int:
	return window_of(block) * WINDOW_BLOCKS


## One 32-bit draw from the window's hash and the territory's address.
static func draw(hash_hex: String, address: String, salt: int) -> int:
	var h := BigInt.from_hex(hash_hex)
	var a := BigInt.from_hex(address)
	return (DeepField.mix(h, salt) ^ DeepField.mix(a, salt + 100)) & 0xFFFFFFFF


## The forecast for the window whose first block (`start`) has `hash_hex`, at `address`:
## {kind, start, end, strength, azimuth_deg, elevation_deg, window, hash}. `end` is
## exclusive; a clear window has start = end = -1. The same inputs always give the same
## forecast, on every machine.
static func decide(hash_hex: String, address: String, start: int) -> Dictionary:
	if not _is_hash(hash_hex):
		return _clear(hash_hex, start)
	return decide_mixed(hash_mix(hash_hex), address_mix(address), hash_hex, start)


## The draws `decide` takes from a window hash (salts 1…6) and from an address (salts 101…106), so a whole
## registry can be decided for one window (WeatherWeek, WeatherBoard) without mixing the same hash 942 times.
static func hash_mix(hash_hex: String) -> PackedInt64Array:
	var h := BigInt.from_hex(hash_hex)
	var out := PackedInt64Array()
	for salt in range(1, 7):
		out.append(DeepField.mix(h, salt))
	return out


static func address_mix(address: String) -> PackedInt64Array:
	var a := BigInt.from_hex(address)
	var out := PackedInt64Array()
	for salt in range(1, 7):
		out.append(DeepField.mix(a, salt + 100))
	return out


## `decide` from the mixes (hash_mix, address_mix): the same forecast, the same numbers, on every machine.
static func decide_mixed(hm: PackedInt64Array, am: PackedInt64Array, hash_hex: String, start: int) -> Dictionary:
	var out := _clear(hash_hex, start)
	if hm.size() < 6 or am.size() < 6:
		return out
	var d := func(salt: int) -> int: return (hm[salt - 1] ^ am[salt - 1]) & 0xFFFFFFFF
	var roll: int = d.call(1) % 100
	var edge := 0
	for k in [["storm", STORM_PCT], ["meteors", METEORS_PCT], ["flare", FLARE_PCT], ["frost", FROST_PCT], ["eclipse", ECLIPSE_PCT]]:
		edge += int(k[1])
		if roll < edge:
			out["kind"] = String(k[0])
			break
	if out["kind"] == "clear":
		return out
	var min_len: int = SPANS[out["kind"]][0]
	var span: int = SPANS[out["kind"]][1]
	var length: int = min_len + d.call(3) % (span + 1)
	var latest := WINDOW_BLOCKS - TAIL_KEEP_BLOCKS - length
	var offset: int = LEAD_MIN_BLOCKS + d.call(2) % maxi(1, latest - LEAD_MIN_BLOCKS)
	out["start"] = window_start(start) + offset
	out["end"] = out["start"] + length
	out["strength"] = 0.5 + float(d.call(4) % 101) / 200.0  # 0.5 … 1.0
	out["azimuth_deg"] = float(d.call(5) % 360)
	out["elevation_deg"] = 25.0 + float(d.call(6) % 41)      # a shower's radiant
	return out


static func _clear(hash_hex: String, start: int) -> Dictionary:
	return {"kind": "clear", "start": -1, "end": -1, "strength": 0.0, "azimuth_deg": 0.0,
		"elevation_deg": 0.0, "window": window_of(start), "hash": hash_hex.to_lower()}


## Where `head` stands against a forecast: {kind, phase: before|during|after|clear,
## blocks_until (before), blocks_left (during)}.
static func state_at(forecast: Dictionary, head: int) -> Dictionary:
	var kind := String(forecast.get("kind", "clear"))
	if kind == "clear" or int(forecast.get("start", -1)) < 0:
		return {"kind": "clear", "phase": "clear", "blocks_until": -1, "blocks_left": -1}
	var s := int(forecast["start"])
	var e := int(forecast["end"])
	if head < s:
		return {"kind": kind, "phase": "before", "blocks_until": s - head, "blocks_left": -1}
	if head < e:
		return {"kind": kind, "phase": "during", "blocks_until": 0, "blocks_left": e - head}
	return {"kind": kind, "phase": "after", "blocks_until": -1, "blocks_left": -1}


## A block's own shooting star: {} for most blocks, else {azimuth_deg, elevation_deg,
## length}. From the block's hash alone (the same star over every territory).
static func sparkle(hash_hex: String) -> Dictionary:
	if not _is_hash(hash_hex):
		return {}
	var h := BigInt.from_hex(hash_hex)
	if DeepField.mix(h, 9) % SPARKLE_ONE_IN != 0:
		return {}
	return {"azimuth_deg": float(DeepField.mix(h, 10) % 360), "elevation_deg": 20.0 + float(DeepField.mix(h, 11) % 50),
		"length": 0.6 + float(DeepField.mix(h, 12) % 100) / 100.0}


## A shower's strike points (Core-relative x, z, metres), the same on every machine: from the
## window's hash and the address, index by index. `n` points inside ±STRIKE_M.
const STRIKE_M := 230.0
const STRIKES := 12


static func strikes(forecast: Dictionary, address: String, n: int = STRIKES) -> Array:
	var out: Array = []
	var h := String(forecast.get("hash", ""))
	if not _is_hash(h) or String(forecast.get("kind", "")) != "meteors":
		return out
	for i in n:
		var x := float(draw(h, address, 200 + i * 2) % 100000) / 100000.0 * 2.0 - 1.0
		var z := float(draw(h, address, 201 + i * 2) % 100000) / 100000.0 * 2.0 - 1.0
		out.append(Vector2(x * STRIKE_M, z * STRIKE_M))
	return out


## How many of a shower's strikes have landed by `head`: all once it has passed, a share by elapsed
## blocks while it rains, none before. Craters are drawn for these.
static func crater_count(forecast: Dictionary, head: int, n: int = STRIKES) -> int:
	if String(forecast.get("kind", "")) != "meteors" or int(forecast.get("start", -1)) < 0:
		return 0
	var s := int(forecast["start"])
	var e := int(forecast["end"])
	if head < s:
		return 0
	if head >= e:
		return n
	return clampi(int(floor(float(n) * float(head - s + 1) / float(e - s))), 0, n)


## How much of a storm's dust still lies on the ground at `head`: none before or while it blows, its
## strength as it ends, fading to nothing by the window's end (every machine the same).
static func dust_at(forecast: Dictionary, head: int) -> float:
	if String(forecast.get("kind", "")) != "storm" or int(forecast.get("start", -1)) < 0:
		return 0.0
	var e := int(forecast["end"])
	if head < e:
		return 0.0
	var window_end := (int(forecast.get("window", 0)) + 1) * WINDOW_BLOCKS
	if head >= window_end or window_end <= e:
		return 0.0
	return float(forecast.get("strength", 0.0)) * (1.0 - float(head - e) / float(window_end - e))


## How much frost lies on the ground at `head` (0..1): it forms over the first blocks of the event, lies while it lasts and
## sublimates after, gone by the window's end (every machine the same).
static func frost_at(forecast: Dictionary, head: int) -> float:
	if String(forecast.get("kind", "")) != "frost" or int(forecast.get("start", -1)) < 0:
		return 0.0
	var s := int(forecast["start"])
	var e := int(forecast["end"])
	var st := float(forecast.get("strength", 0.0))
	if head < s:
		return 0.0
	if head < e:
		return st * clampf(float(head - s + 1) / 4.0, 0.0, 1.0)
	var window_end := (int(forecast.get("window", 0)) + 1) * WINDOW_BLOCKS
	if head >= window_end or window_end <= e:
		return 0.0
	return st * (1.0 - float(head - e) / float(window_end - e))


## Plain words for the HUD and the Inspector.
static func describe(forecast: Dictionary, head: int) -> String:
	var kind := String(forecast.get("kind", "clear"))
	var st := state_at(forecast, head)
	var decided := "decided by block %d's hash" % (int(forecast.get("window", 0)) * WINDOW_BLOCKS)
	if kind == "clear":
		return "Clear until block %d (%s)." % [(int(forecast.get("window", 0)) + 1) * WINDOW_BLOCKS, decided]
	var what := what_of(forecast)
	var strength := "strength %d %%" % int(round(float(forecast.get("strength", 0.0)) * 100.0))
	match String(st["phase"]):
		"before":
			return "Next: %s at block %d (~%s away), %s; %s." % [what, int(forecast["start"]), minutes(int(st["blocks_until"])), strength, decided]
		"during":
			return "Now: %s, until block %d (~%s left), %s; %s." % [what, int(forecast["end"]), minutes(int(st["blocks_left"])), strength, decided]
	return "Passed: %s, blocks %d–%d; clear now (%s)." % [what, int(forecast["start"]), int(forecast["end"]) - 1, decided]


## "a dust storm from the SW", "a meteor shower, radiant NE 40° up", "a solar storm", "a methane frost", "an eclipse…".
static func what_of(forecast: Dictionary) -> String:
	var az := compass(float(forecast.get("azimuth_deg", 0.0)))
	match String(forecast.get("kind", "clear")):
		"storm":
			return "a dust storm from the %s" % az
		"meteors":
			return "a meteor shower, radiant %s %d° up" % [az, int(forecast.get("elevation_deg", 0.0))]
		"flare":
			return "a solar storm (high curtains, static sparks)"
		"frost":
			return "a methane frost (the regolith rimed, sublimating after)"
		"eclipse":
			return "an eclipse: Eris's shadow over the sun"
	return "clear"


static func minutes(blocks: int) -> String:
	var s := blocks * 10  # ~10 s a block
	return "%d s" % s if s < 90 else "%d min" % int(round(s / 60.0))


static func compass(azimuth_deg: float) -> String:
	var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return names[int(round(fposmod(azimuth_deg, 360.0) / 45.0)) % 8]


static func _is_hash(s: String) -> bool:
	return s.length() == 66 and s.begins_with("0x") and s.substr(2).is_valid_hex_number()
