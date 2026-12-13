extends TestCase
## Phase 9 WP 9.13–9.15: Codex notes, the ㊵ exclusion, the Time Stamp contract, personal aliases.


func test_codex_notes() -> void:
	var t := CodexNotes.text()
	check(t.contains(Contracts.PKMINTER) and t.contains("cannot Rename"), "PKMinter: creators can't Rename")
	check(t.contains(Contracts.PKI_TESTER) and t.contains("never offers it"), "㊵: a public demo, never offered")
	check(t.contains(Contracts.TIME_STAMP) and t.contains("28,200,708"), "Time Stamp, with the block it was read at")
	check(not t.to_lower().contains("private key"), "no keys")
	check(not t.contains("0x217d") or t.contains("0x217d… was wrong"), "the AI-reported owner only as a correction")
	check(Contracts.NEVER_TRADE.has(Contracts.PKI_TESTER), "㊵ is on the never-trade list")



## 2026-12-12 (LEARNINGS §158): the codex's groups from Maria's notes of 9–12 Dec, checked facts only.
func test_codex_groups_from_her_notes() -> void:
	var t := CodexNotes.text()
	for title in ["CONTRACTS BESIDE THE CORE", "CHAIN IDEAS", "COMPUTING HISTORY", "SPECIMENS AND PLACES"]:
		check(t.contains(title), title)
	for n in CodexNotes.notes():
		check(String(n.get("source", "")) != "" and String(n.get("tag", "")) in ["live", "fact"], "%s: a tag and its source" % n["title"])
		if n.has("quote"):
			check(t.contains("From Maria's notes (Dec 2026): \"%s\"" % n["quote"]), "Maria's words quoted as such")
	check(t.contains("10.1145/609784.609792") and t.contains("no link to Interpress"), "the citation and her own check")
	check(t.contains("Maria's reading"), "Maria's readings are labelled as such")
	check(not t.contains("Her "), "no 'Her …' labels")
	var lower := t.to_lower() + " " + str(VoiceLines.STEWARD).to_lower() + " " + str(VoiceLines.SUNNY).to_lower()
	for w in CodexNotes.KEEP_OUT:
		check(not lower.contains(w), "kept out: " + w)
	check(t.contains("stateRoot now: reading…"), "unread: reading…")
	check(CodexNotes.text({"failed": true}).contains("stateRoot now: — "), "a failed read: —")
	var root := "0x" + "ab".repeat(32)
	var r := CodexNotes.root_of({"ok": true, "result": {"number": "0x1af8f7c", "stateRoot": root.to_upper().replace("0X", "0x")}})
	eq(r, {"block": 28282748, "root": root})
	check(CodexNotes.text(r).contains("Block 28,282,748's stateRoot: " + root), "the root with its block")
	check(CodexNotes.root_of({"ok": true, "result": {"number": "0x1", "stateRoot": "0x12"}}).get("failed", false), "a short root is no read")
	check(CodexNotes.root_of({"ok": false}).get("failed", false), "an error is no read")


func test_aliases_never_replace_the_chain_name() -> void:
	TokenAlias.path = "user://test_token_aliases.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TokenAlias.path))
	var a := "0x" + "ab".repeat(20)
	eq(TokenAlias.get_alias(a), "")
	eq(TokenAlias.set_alias(a.to_upper().replace("0X", "0x"), "  my [b]coin[/b]\\n  "), "my (b)coin(/b)\\n", "cleaned, and stored by lower-case address")
	eq(TokenAlias.get_alias(a), "my (b)coin(/b)\\n")
	var lab := TokenAlias.label(TokenAlias.get_alias(a), "Real Name")
	check(lab.contains("Real Name") and lab.contains("this machine"), "the chain's name stays: " + lab)
	eq(TokenAlias.label("", "Real Name"), "Real Name")
	eq(TokenAlias.set_alias(a, ""), "")
	eq(TokenAlias.get_alias(a), "", "cleared")
	eq(TokenAlias.clean("x".repeat(40)).length(), TokenAlias.MAX_LEN)
	var board := {"block": 1, "pls": null, "tokens": [{"name": "Real Name", "address": a, "symbol": "RN", "decimals": 18, "pools": {}, "best": "", "balance": null}]}
	var card: String = load("res://scripts/ui/swap_panel.gd").token_card(board, 0, "", "mine")
	check(card.begins_with("“mine”") and card.contains("Real Name") and card.contains("symbol() RN"), "the swap card shows both")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TokenAlias.path))
	TokenAlias.path = TokenAlias.PATH
