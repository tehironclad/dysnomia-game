class_name CodexNotes
extends RefCounted
## Codex notes (Phase 9 WP 9.13, 9.14; groups 2026-12-12, LEARNINGS §158): short notes, each with how we know it.
## At this altitude only: audit findings go to the author privately, not into the game.
## A note's `tag` says what it is: "live" (a contract, read), "fact" (checked against an outside source), "Maria's reading"
## (shown only labelled as Maria's). `quote` = Maria's own words from the notes, quoted as such. Never add from Maria's notes what
## LEARNINGS §158 keeps out (`KEEP_OUT` is checked by a test).

const GROUPS := [
	{"title": "Contracts beside the core", "notes": [
		{"title": "PKMinter", "address": Contracts.PKMINTER, "tag": "live",
			"text": "Mints PK tokens and keeps owning them, so a PK token's creator cannot Rename it (the author's own account, 2026-06-05).",
			"source": "code read 2026-12-01; the Rename point from the author"},
		{"title": "㊵ PKI Tester", "address": Contracts.PKI_TESTER, "tag": "live",
			"text": "A 40-signer test token whose 40 keys its author published. A public demo, never a store of value: the game never offers it in a trade, a wager or a card.",
			"source": "name() and symbol() read 2026-12-01"},
		{"title": "Time Stamp (TS)", "address": Contracts.TIME_STAMP, "tag": "live",
			"text": "Deployed 2026-01-22 per the author. owner() is 0x7a20…3414, the address the addresses.sol names atropa (it owns MATH too). Its supply is 15,511 TS, and 15,511 is a Motzkin prime.",
			"source": "eth_getCode, owner(), totalSupply() read at block 28,200,708 (2026-12-01); an AI-reported owner 0x217d… was wrong"},
	]},
	{"title": "Chain ideas", "notes": [
		{"title": "One register, the whole chain", "key": "state_root", "tag": "fact",
			"text": "No register can hold a blockchain. One can commit to all of it: every block header carries a 32-byte stateRoot, the root of a Merkle tree that fixes every account's state at that block. Change one balance anywhere and the root changes.",
			"quote": "the fallacy is … to build the entire blockchain in a single register.",
			"source": "the Ethereum block header (PulseChain keeps it); the root shown is read from this chain"},
		{"title": "A contour is not a manifold", "tag": "fact",
			"text": "A contour line is a level set, f = c. It is a smooth curve only where the slope is not zero: at a peak it shrinks to a point, at a pit the same, and at a saddle two contours cross. The contours drawn on a land's plateaus here are level sets of its ground.",
			"quote": "the forceful assumption that a contouring and a manifold are the same property",
			"source": "the regular value theorem (Morse theory)"},
		{"title": "Bit fields", "tag": "fact",
			"text": "A machine word is cut into fixed-width fields: 6 + 2 + 5 = 13 bits might be an opcode, a mode and a register. Maria's reading: a machine with a 6-bit arm, a 2-bit arm and a 5-bit arm.",
			"source": "instruction formats, any computer-architecture text; the machine is Maria's (Dec 2026)"},
	]},
	{"title": "Computing history", "notes": [
		{"title": "CYCLADES", "tag": "fact",
			"text": "The French packet-switching network (IRIA, Louis Pouzin, 1971–81). It introduced datagrams and the end-to-end principle that TCP/IP later took up.",
			"source": "Pouzin's papers; the standard network histories"},
		{"title": "Interpress", "tag": "fact",
			"text": "Xerox PARC's page-description language of the early 1980s, the direct forerunner of PostScript. The Xerox Star (1981) could already show non-Latin scripts, and Xerox's multilingual work later fed into Unicode.",
			"source": "Xerox PARC's history; Unicode's history"},
		{"title": "IBM 602-A", "tag": "fact",
			"text": "A 1948 electromechanical punched-card calculator. It has no link to Interpress, as Maria checked on 10 Dec 2026.",
			"source": "IBM's product history"},
		{"title": "Engineering by machine, 1952", "tag": "fact",
			"text": "E. L. Harder (Westinghouse), \"Some engineering problems requiring automatic computation\", ACM national meeting, Pittsburgh, 1952, pp. 85–90. Maria's reading: problems such as turbine-disc vibration were among the first handed to automatic calculators.",
			"source": "doi 10.1145/609784.609792 (Crossref); the disc-vibration focus is Maria's"},
		{"title": "IBM 305 RAMAC", "tag": "fact",
			"text": "1956: the first computer sold with a moving-head hard disk, fifty 24-inch platters holding about 5 MB.",
			"source": "IBM's history"},
		{"title": "MONIAC", "tag": "fact",
			"text": "Bill Phillips' hydraulic computer of the UK economy, 1949: water stands for money. Its six chambers stand on the deck under the Void's Antikythera, where you can work its valves.",
			"source": "the Reserve Bank of New Zealand; the LSE"},
	]},
	{"title": "Specimens and places", "notes": [
		{"title": "Uvigerina peregrina", "tag": "fact",
			"text": "A real deep-sea foraminifer: one cell in a chambered limy shell. Ocean scientists read past oxygen levels from it. It is not one of the numbered organisms of the lands.",
			"source": "micropalaeontology literature"},
		{"title": "'Uvea (Wallis Island)", "tag": "fact",
			"text": "A volcanic Pacific island with crater lakes. Vao tapu there means \"sacred forest\".",
			"source": "geography of Wallis and Futuna"},
	]},
]

## Words from Maria's notes of 9–12 Dec 2026 that never go into the game (LEARNINGS §158): the invented physics and history.
const KEEP_OUT := ["remelt", "dmea", "dmae", "honey volcano", "megacyclone", "pangaea", "antofagasta", "delaplace",
	"rugginnem", "ethiopian font", "black usa", "rabbits from hair", "beehive"]


## Every note, in order (the groups flattened).
static func notes() -> Array:
	var out: Array = []
	for g in GROUPS:
		out += g["notes"]
	return out


## The notes as BBCode. `root` = the head block's read for "state_root": {"block": int, "root": "0x…"} (a read), {"failed":
## true} ("—"), or {} (not read yet: "reading…").
static func text(root: Dictionary = {}) -> String:
	const DIM := "#8e97a9"
	const QUOTE := "#ffd27a"
	var t := ""
	for g in GROUPS:
		t += "[color=%s]%s[/color]\n\n" % [DIM, String(g["title"]).to_upper()]
		for n in g["notes"]:
			var head := "[b]%s[/b]  [color=%s]" % [n["title"], DIM]
			if n.has("address"):
				head += "[code]%s[/code] · " % n["address"]
			t += head + "%s[/color]\n%s\n" % [n["tag"], n["text"]]
			if n.has("quote"):
				t += "[color=%s]From Maria's notes (Dec 2026): \"%s\"[/color]\n" % [QUOTE, n["quote"]]
			if String(n.get("key", "")) == "state_root":
				t += "[color=%s]%s[/color]\n" % [DIM, root_line(root)]
			t += "[color=%s]%s[/color]\n\n" % [DIM, n["source"]]
	return t


static func root_line(root: Dictionary) -> String:
	if root.get("failed", false):
		return "This chain's stateRoot now: — (the read failed)"
	if not root.has("root"):
		return "This chain's stateRoot now: reading…"
	return "Block %s's stateRoot: %s" % [TokenFormat.group(str(int(root["block"]))), String(root["root"])]


## Pure: the root from an eth_getBlockByNumber answer ({"failed": true} if it isn't one).
static func root_of(r: Dictionary) -> Dictionary:
	var b = r.get("result") if r.get("ok", false) else null
	if not (b is Dictionary):
		return {"failed": true}
	var root := String(b.get("stateRoot", ""))
	var num := String(b.get("number", ""))
	if not (root.begins_with("0x") and root.length() == 66 and num.begins_with("0x")):
		return {"failed": true}
	return {"block": num.hex_to_int(), "root": root.to_lower()}
