class_name CodexNotes
extends RefCounted
## Codex notes (Phase 9 WP 9.13, 9.14): short facts about contracts beside the core, each with how
## we know it. At this altitude only: audit findings go to the author privately, not into the game.

const NOTES := [
	{"title": "PKMinter", "address": Contracts.PKMINTER, "tag": "live",
		"text": "Mints PK tokens and keeps owning them, so a PK token's creator cannot Rename it (the author's own account, 2026-06-05).",
		"source": "code read 2026-12-01; the Rename point from the author"},
	{"title": "㊵ PKI Tester", "address": Contracts.PKI_TESTER, "tag": "live",
		"text": "A 40-signer test token whose 40 keys its author published. A public demo, never a store of value: the game never offers it in a trade, a wager or a card.",
		"source": "name() and symbol() read 2026-12-01"},
	{"title": "Time Stamp (TS)", "address": Contracts.TIME_STAMP, "tag": "live",
		"text": "Deployed 2026-01-22 per the author. owner() is 0x7a20…3414, the address her addresses.sol names atropa (it owns MATH too). Its supply is 15,511 TS, and 15,511 is a Motzkin prime.",
		"source": "eth_getCode, owner(), totalSupply() read at block 28,200,708 (2026-12-01); an AI-reported owner 0x217d… was wrong"},
]


static func text() -> String:
	const DIM := "#8e97a9"
	var t := ""
	for n in NOTES:
		t += "[b]%s[/b]  [color=%s][code]%s[/code] · %s[/color]\n%s\n[color=%s]%s[/color]\n\n" % [
			n["title"], DIM, n["address"], n["tag"], n["text"], DIM, n["source"]]
	return t
