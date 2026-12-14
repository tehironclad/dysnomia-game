extends TestCase
## WP 33.1 (LEARNINGS §187): houses, the sides players make. Wallets made up.

const A := "0xaaaa00000000000000000000000000000000000a"
const B := "0xbbbb00000000000000000000000000000000000b"
const C := "0xcccc00000000000000000000000000000000000c"
const D := "0xdddd00000000000000000000000000000000000d"


func _l(w: String, block: int, text: String, li: int = 0) -> Dictionary:
	return {"wallet": w, "block": block, "log_index": li, "text": text}


func test_parsing_lines() -> void:
	eq(Houses.parse("⚑ house Night Owls")["op"], "house")
	eq(Houses.parse("⚑ house   Night    Owls ")["name"], "Night Owls", "spaces collapsed")
	eq(Houses.parse("⚑ JOIN raven")["key"], "raven")
	eq(Houses.parse("⚑ leave"), {"op": "leave", "name": "", "key": ""})
	eq(Houses.parse("⚑ leave now"), {}, "leave takes no name")
	eq(Houses.parse("⚑ house"), {}, "a house needs a name")
	eq(Houses.parse("hello ⚑ house X"), {}, "only a line that starts with the flag")
	eq(Houses.parse("⚑ house " + "x".repeat(25)), {}, "at most 24 bytes")
	eq(Houses.parse("⚑ throne X"), {})
	eq(Houses.key_of("Rаven"), "raven", "a Cyrillic а reads as Raven")
	eq(Houses.line_for("house", " Night  Owls "), "⚑ house Night Owls")
	eq(Houses.line_for("leave"), "⚑ leave")


func test_founding_joining_and_standing() -> void:
	var r := Houses.replay([_l(A, 10, "⚑ house Night Owls"), _l(B, 11, "⚑ join night owls"), _l(C, 12, "⚑ house NIGHT OWLS")])
	var k := Houses.key_of("Night Owls")
	eq(String(r["houses"][k]["name"]), "Night Owls", "the founder's spelling stays")
	eq(String(r["houses"][k]["founder"]), A)
	eq((r["houses"][k]["members"] as Array).size(), 3, "a second 'house' line for the same name joins it")
	check(Houses.stands(r, k))
	eq(Houses.side_of(r, B, "eagle"), Houses.PREFIX + k, "a standing house beats the bars")
	var r2 := Houses.replay([_l(A, 10, "⚑ house Night Owls"), _l(B, 11, "⚑ join night owls")])
	check(not Houses.stands(r2, k))
	eq(Houses.side_of(r2, B, "eagle"), "eagle", "until it stands, the bars choose")
	check(Houses.you_line(r2, B).contains("2 of 3 members to stand"))


func test_the_latest_line_wins_and_joins_need_a_house() -> void:
	var r := Houses.replay([_l(D, 5, "⚑ join Ghosts"), _l(A, 10, "⚑ house Owls"), _l(A, 20, "⚑ join raven"), _l(B, 20, "⚑ house Owls", 1),
		_l(B, 21, "⚑ leave"), _l(C, 9, "⚑ join eagle")])
	eq(String(r["member"].get(D, "")), "", "a join to a house nobody founded is ignored")
	eq(String(r["member"][A]), "raven", "the latest line: Raven on purpose")
	eq(Houses.side_of(r, A, "eagle"), "raven", "a moiety chosen beats the bars")
	eq(String(r["member"].get(B, "")), "", "left")
	eq(Houses.side_of(r, B, "eagle"), "eagle", "after leaving, the bars choose")
	eq(Houses.side_of(r, C, ""), "eagle")
	eq((r["houses"][Houses.key_of("Owls")]["members"] as Array).size(), 0, "a house can empty")
	var late := Houses.replay([_l(A, 10, "⚑ house X", 2), _l(A, 10, "⚑ house Y", 1)])
	eq(String(late["member"][A]), Houses.key_of("X"), "same block: the later log index wins")


func test_raven_and_eagle_cannot_be_founded() -> void:
	var r := Houses.replay([_l(A, 1, "⚑ house Raven"), _l(B, 2, "⚑ house EAGLE")])
	check(r["houses"].is_empty())
	eq(String(r["member"][A]), "raven")
	eq(String(r["member"][B]), "eagle")


func test_rows_and_colours() -> void:
	var r := Houses.replay([_l(A, 1, "⚑ house Owls"), _l(B, 2, "⚑ join owls"), _l(C, 3, "⚑ join owls"), _l(D, 4, "⚑ house Moths")])
	var rows := Houses.rows(r)
	eq(rows[0]["name"], "Owls")
	check(rows[0]["stands"])
	eq(rows[1]["name"], "Moths")
	eq(int(rows[1]["members"]), 1)
	check(Houses.color_of_key("owls").is_equal_approx(Houses.color_of_key("owls")), "the same for everyone")
	check(not Houses.color_of_key("owls").is_equal_approx(LandTiles.SIDE["eagle"]))


func test_hues_match_the_site() -> void:
	# goldens from the site's lib/houses.js (api/tests/houses.test.js holds the same numbers)
	near(Houses.hue_of_key(Houses.key_of("Night Owls")), 0.2900, 0.0001)
	near(Houses.hue_of_key(Houses.key_of("Moth Choir")), 0.4497, 0.0001)
