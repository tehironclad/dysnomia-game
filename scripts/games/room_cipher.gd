class_name RoomCipher
extends RefCounted
## The room cipher (Phase 9 WP 9.12, LOCAL): a decode puzzle; it never promises privacy.
##
## After the author's design (2026 emails): one modpow and one XOR per 256-bit block. Block i's key is
## base^(exponent + i) mod the Motzkin prime (Pact Forge's exact BigInt powmod); its 32 keystream bytes
## are SHA-256 of that key's 8 little-endian bytes; the block is XORed with them. She says herself it
## is breakable, and it is: so it is a puzzle. Each room sets one: a line of lore, encoded with a base
## from the QING's address and an exponent from its Waat (the territory record's, shown with its source).
## Pick the right exponent from three and the line reads. Nothing is posted to the room or written on
## chain; room chat is public and permanent, so the game never auto-posts ciphertext.

const PF := "res://scripts/arcade/pact_forge.gd"
const LINES := [
	"Su adds this QING's Omega to your Hypobar here, the same for everyone.",
	"Range comes from holding the territory's own token, best on your YUE.",
	"META.Beat takes a Waat, not an address.",
	"No Fomalhaute on your LAU, and Charge is 0.",
	"Names are not unique: the Aura tells who is who.",
	"WORLD and WAR are not deployed yet.",
	"A line said in a room is on chain for good.",
]


static func _pf():
	return load(PF)


## Pure: the 32 keystream bytes of block i.
static func block_key(base: int, exponent: int, i: int) -> PackedByteArray:
	var k: int = _pf().powmod(base, exponent + i)
	var raw := PackedByteArray()
	raw.resize(8)
	raw.encode_s64(0, k)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(raw)
	return h.finish()


## Pure and symmetric: XOR with the keystream, block by block (one modpow each).
static func crypt(data: PackedByteArray, base: int, exponent: int) -> PackedByteArray:
	var out := data.duplicate()
	var blocks := (data.size() + 31) / 32
	for b in blocks:
		var key := block_key(base, exponent, b)
		for j in 32:
			var idx := b * 32 + j
			if idx >= out.size():
				break
			out[idx] = out[idx] ^ key[j]
	return out


## Pure: the room's puzzle from its territory record {address, waat}.
## {base, exponent, options: [3 ints], answer: index, cipher: hex, plain: String, source}.
static func puzzle_for(q: Dictionary) -> Dictionary:
	var addr := BigInt.from_hex(String(q.get("address", "0x0")))
	var base := 2 + BigInt.mod_int(addr, 9973)
	var exponent := 2 + BigInt.mod_int(BigInt.from_decimal(String(q.get("waat", "0"))), 997)
	var plain: String = LINES[BigInt.mod_int(addr, LINES.size())]
	var cipher := crypt(plain.to_utf8_buffer(), base, exponent)
	var answer := BigInt.mod_int(addr, 3)
	var options: Array = []
	for i in 3:
		options.append(exponent + (i - answer) * (11 + BigInt.mod_int(addr, 89)))
	return {"base": base, "exponent": exponent, "options": options, "answer": answer, "cipher": cipher.hex_encode(),
		"plain": plain, "source": "exponent = 2 + Waat mod 997 (the Waat from this territory's record)"}


## Pure: what a guessed exponent reads as (printable, or dots where the bytes aren't).
static func read_with(p: Dictionary, exponent: int) -> String:
	var bytes := crypt(String(p["cipher"]).hex_decode(), int(p["base"]), exponent)
	var s := ""
	for b in bytes:
		s += char(b) if b >= 32 and b < 127 else "·"
	return s
