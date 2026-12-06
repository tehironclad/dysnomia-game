class_name Scheuchzer
extends RefCounted
## Cardinal Scheuchzer keeps every write the game makes (the Ledger Quarter, 2026-12-06; docs/RESEARCH_UNIQUE_2026-12-06.md).
##
## Hers (The QFNs Book): vol I §IV, "Cardinal Scheuchzer Affective Safety Interlock Matrix", the threat table (Perkins
## Burst, Gurney Dryout, Armstrong Arc, Morey Implosion, Bain Spill, each with its "Scheuchzer Shift"); vol III, his calm
## state "VALENCE -> +1000, AROUSAL -> 0, DOMINANCE -> +1000", reached through four guardians in her order 0..3:
## 水位律動器 (arousal 300), 蒸気調圧弁 (200), 磁心再生機 (100), 憲法反射鏡 (0).
## Ours: his four guardians are the game's four steps for every write (simulate → sign → receipt verified → state re-read:
## CLAUDE.md "Every write goes"), and which of her threats a failed write is. Pure: no nodes, no chain.

const GUARDIANS := [
	{"step": "simulate", "jp": "水位律動器", "name": "Suii Ritsudō-ki", "gloss": "the water-level pulsator", "arousal": 300,
		"word": "SIMULATED", "says": "checked on the chain first: it would go through"},
	{"step": "sign", "jp": "蒸気調圧弁", "name": "Jōki Chōatsu-ben", "gloss": "the steam pressure valve", "arousal": 200,
		"word": "SIGNED", "says": "you signed it; it is on its way"},
	{"step": "receipt", "jp": "磁心再生機", "name": "Jishin Saisei-ki", "gloss": "the magnetic-core regenerator", "arousal": 100,
		"word": "RECEIPT", "says": "mined, and the mined transaction is the one asked for"},
	{"step": "reread", "jp": "憲法反射鏡", "name": "Kenpō Hansha-kyō", "gloss": "the constitution mirror", "arousal": 0,
		"word": "RE-READ", "says": "the chain read again: your wallet's count moved on"},
]
## Her threat table (vol I §IV): trigger, threshold, reflex, his shift.
const THREATS := {
	"perkins": {"name": "Perkins Burst", "her": "Pressure > 15 MPa · easement lever bypasses steam", "arousal": 950, "shift": "Retreat 20"},
	"gurney": {"name": "Gurney Dryout", "her": "Water < 200 mm · eductor trips; Appold make-up", "arousal": 750, "shift": "Clamped"},
	"armstrong": {"name": "Armstrong Arc", "her": "Potential > 25 kV · drop-arm grounds casing", "arousal": 850, "shift": "Standoff"},
	"morey": {"name": "Morey Implosion", "her": "Vacuum < −95 kPa · snifter equalizes vacuum", "arousal": 600, "shift": "Equalized"},
	"bain": {"name": "Bain Spill", "her": "Flume overflow trip · valve clamps; sponge captures", "arousal": 500, "shift": "Potential 0"},
}
## What each threat means for a write (ours, in plain words).
const MEANING := {
	"perkins": "The chain said it would fail, so nothing was sent.",
	"gurney": "No answer to work with (wallet, network or gas), so nothing was sent.",
	"armstrong": "The mined transaction could not be shown to be the one asked for. Check your wallet before you sign again.",
	"morey": "The wallet said no or closed. Nothing happened.",
	"bain": "It was mined but did not go through, or no receipt came.",
}
const CALM := {"valence": 1000, "arousal": 0, "dominance": 1000}


## Pure: which of her threats a failed write is (ours). `fail_stage`: Wallet's stage name; `reverted`: the simulation said so.
static func threat_of(fail_stage: String, reverted: bool = false) -> String:
	match fail_stage:
		"simulate":
			return "perkins" if reverted else "gurney"
		"chain", "precondition", "link", "funds", "gas":
			return "gurney"
		"sign":
			return "morey"
		"verify":
			return "armstrong"
		"receipt":
			return "bain"
	return "bain"


## Pure: how many of his lamps a write has lit (0..4), from its record (Ledger: stages seen, hash, block, re-read).
static func lamps_of(rec: Dictionary) -> int:
	var n := 0
	var st: Array = rec.get("stages", [])
	if st.has("sign") or st.has("pending") or st.has("confirmed"):
		n = 1  # the simulation passed: the wallet is asked to sign only after it
	if String(rec.get("hash", "")) != "":
		n = 2
	if bool(rec.get("ok", false)):
		n = 3
	if bool(rec.get("reread", false)):
		n = 4
	return n


## Pure: his mood for a record, her numbers: calm when all four are lit; each guardian reached lowers his arousal (her
## order 300, 200, 100, 0); a failure takes its threat's arousal. Valence and dominance outside her calm state are ours.
static func mood(rec: Dictionary) -> Dictionary:
	if rec.is_empty():
		return CALM.duplicate()
	if String(rec.get("threat", "")) != "":
		var t: Dictionary = THREATS.get(String(rec["threat"]), THREATS["bain"])
		return {"valence": -600, "arousal": int(t["arousal"]), "dominance": 200, "shift": String(t["shift"])}
	var lit := lamps_of(rec)
	if lit >= 4:
		return CALM.duplicate()
	var ar := 400 if lit == 0 else int(GUARDIANS[lit - 1]["arousal"])
	return {"valence": 200 + 200 * lit, "arousal": ar, "dominance": 400 + 150 * lit}


## Pure: the one line he says about a record.
static func line_of(rec: Dictionary) -> String:
	if rec.is_empty():
		return "Calm. No write in hand."
	var t := String(rec.get("threat", ""))
	if t != "":
		return "%s (%s): %s" % [THREATS[t]["name"], THREATS[t]["shift"], MEANING[t]]
	var lit := lamps_of(rec)
	if lit >= 4:
		return "Calm: all four guardians lit · block %d." % int(rec.get("block", -1))
	if lit == 0:
		return "Checking it on the chain before anything is sent…"
	return "%s · %s…" % [GUARDIANS[lit - 1]["word"], GUARDIANS[lit - 1]["says"]]
