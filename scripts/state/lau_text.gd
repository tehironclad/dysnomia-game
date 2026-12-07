class_name LauText
extends RefCounted
## What a LAU's name, symbol and username may hold, as the chain decides (2026-12-07, the owner: "its not letting me do
## symbols or emojis in my lau"). Simulated from a real wallet at block ~28,243,400 (eth_call, nothing sent):
## - LAUFactory.New(name, symbol) takes any text: "Teddy 🐻" / "🐻", "★ Kr0wZ ★" / "✨🐻", "Plush" / "Ⓐ$¥" all pass.
## - LAU.Username(name) reverts (0xf14029c2, with the text, its length and 12) over 12 BYTES of UTF-8, not characters:
##   "🐻🐻🐻" (12 bytes) passes; "🐻🐻🐻🐻" (16), "Teddy ✨🐻" (13), "éééééééééééé" (24) revert.
## Strings go on chain as UTF-8 (Abi.encode). Our own limits (a name of 32 characters, a symbol of 16) only keep the
## plates and tags legible; the game never changes the case or the characters a player typed.

const USERNAME_MAX_BYTES := 12  ## LAU.Username, the chain's
const NAME_MAX := 32            ## ours: LAUFactory.New took longer
const SYMBOL_MAX := 16          ## ours
## A few to tap in, for keyboards without an emoji picker: her bear, a crow, her kingdoms' sigils (ours), her Ⓐ.
const PICKS := ["🐻", "🐦", "✨", "🌙", "🔥", "⚙", "❖", "◈", "▲", "✦", "Ⓐ", "☾", "★", "♥"]


## Pure: UTF-8 bytes of a string (what the chain counts).
static func bytes_of(s: String) -> int:
	return s.to_utf8_buffer().size()


## Pure: why a forge name can't be minted, or "".
static func name_problem(nm: String) -> String:
	if nm.strip_edges() == "":
		return "Give your person a name."
	if _has_control(nm):
		return "A name can't hold invisible control characters."
	if nm.length() > NAME_MAX:
		return "A name of up to %d characters." % NAME_MAX
	return ""


## Pure: why a symbol can't be minted, or "". Letters, digits, symbols and emoji are all fine.
static func symbol_problem(sym: String) -> String:
	if sym.strip_edges() == "":
		return "Pick a symbol: a short ticker (MOTE), a sign (★) or an emoji (🐻)."
	if _has_control(sym):
		return "A symbol can't hold invisible control characters."
	if sym.length() > SYMBOL_MAX:
		return "A symbol of up to %d characters." % SYMBOL_MAX
	return ""


## Pure: why a username would revert on chain, or "".
static func username_problem(nm: String) -> String:
	if nm.strip_edges() == "":
		return "Enter a name first."
	if _has_control(nm):
		return "A username can't hold invisible control characters."
	var b := bytes_of(nm)
	if b > USERNAME_MAX_BYTES:
		return "\"%s\" is %d bytes; the chain takes %d (a letter is 1, an accented letter 2, a symbol like ★ 3, an emoji 4)." % [
			nm, b, USERNAME_MAX_BYTES]
	return ""


## Pure: the username counter's words: "9 / 12 bytes".
static func username_count(nm: String) -> String:
	return "%d / %d bytes" % [bytes_of(nm), USERNAME_MAX_BYTES]


static func _has_control(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 32 or c == 127:
			return true
	return false
