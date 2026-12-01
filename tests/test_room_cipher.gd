extends TestCase
## The room cipher (Phase 9 WP 9.12): one modpow + one XOR per 256-bit block, a puzzle and never
## privacy, nothing posted or written on chain.

const Q := {"address": "0x1299bbac80f7038c19c20843f80608bd80c14a74", "waat": "350911462406123456789"}


func test_crypt_is_symmetric_and_blockwise() -> void:
	var msg := "A line said in a room is on chain for good, and this one is long enough for three blocks.".to_utf8_buffer()
	var c := RoomCipher.crypt(msg, 4242, 77)
	check(c != msg, "it changes the bytes")
	eq(RoomCipher.crypt(c, 4242, 77), msg, "the same key undoes it")
	check(RoomCipher.crypt(c, 4242, 78) != msg, "a wrong exponent doesn't")
	var k0 := RoomCipher.block_key(4242, 77, 0)
	var k1 := RoomCipher.block_key(4242, 77, 1)
	eq(k0.size(), 32, "256-bit blocks")
	check(k0 != k1, "a fresh modpow per block")
	eq(k1, RoomCipher.block_key(4242, 78, 0), "block i is keyed by base^(exponent + i)")


func test_puzzle_reads_only_with_the_answer() -> void:
	var p := RoomCipher.puzzle_for(Q)
	eq(p, RoomCipher.puzzle_for(Q), "the same room, the same puzzle")
	eq(p["options"].size(), 3)
	eq(int(p["options"][p["answer"]]), int(p["exponent"]))
	eq(RoomCipher.read_with(p, int(p["exponent"])), String(p["plain"]), "the right exponent reads")
	for i in 3:
		if i != int(p["answer"]):
			check(RoomCipher.read_with(p, int(p["options"][i])) != String(p["plain"]), "a wrong one is noise")
	check(String(p["source"]).contains("Waat"), "the clue names where its number comes from")


func test_never_privacy_never_posted() -> void:
	var panel := CipherPanel.new()
	panel.open_for(Q)
	check(panel.text().contains("not privacy") and panel.text().contains("Nothing here is posted"), "the screen says so")
	panel.guess(int(panel.puzzle["answer"]))
	check(panel.solved and panel.text().contains(String(panel.puzzle["plain"])), "solved")
	panel.free()
	for path in ["res://scripts/games/room_cipher.gd", "res://scripts/ui/cipher_panel.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for bad in ["Wallet.send", "ChatFeed", "chat_ctl", "\"Chat(", "private chat"]:
			check(not src.contains(bad), "%s never touches %s" % [path.get_file(), bad])
