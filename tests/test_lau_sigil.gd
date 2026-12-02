extends TestCase
## The LAU sigil (Phase 9 WP 9.3): deterministic from the LAU's own addresses, three strokes the owner
## can tell apart, nothing drawn without a read. The addresses are a real LAU's, read 2026-12-01.

const LAU := "0xee487ee95961e24c0773d9c8241bc10546491d73"
const SHIO := "0x95b1c6b45b293739d3337575fcf1862d48ad3454"
const ROD := "0xc73754c0f36a4c28ac1dfe3392a92f759df4689a"
const CONE := "0x583515138d168f267e6806a3e81311fa201070b9"
## LAU.On() as returned by eth_call for that LAU.
const ON_HEX := "0x00000000000000000000000095b1c6b45b293739d3337575fcf1862d48ad3454000000000000000000000000c73754c0f36a4c28ac1dfe3392a92f759df4689a00000000000000000000000000000000000000000000000000003cecb0145146000000000000000000000000000000000000000000000000000000000000000000000000000000000000000095b1c6b45b293739d3337575fcf1862d48ad345400000000000000000000000000000000000000000000000000020a9f1e8692800000000000000000000000000000000000000000000000000000c0d1b46599d800000000000000000000000000000000000000000000000000019eaf6d61771a"
const RHO_HEX := "0x000000000000000000000000c73754c0f36a4c28ac1dfe3392a92f759df4689a000000000000000000000000583515138d168f267e6806a3e81311fa201070b900000000000000000000000000000000000000000000000000049c7a5dc7b1b0"


func test_decode_on_and_rho() -> void:
	var on = Multicall.value({"ok": true, "data": ON_HEX}, ["address", "address", "uint64", "uint64", "address", "uint64", "uint64", "uint64"])
	eq(String(on[4]), SHIO, "On().Shio")
	eq(String(on[0]), SHIO, "On().Phi is the same address")
	eq(String(on[1]), ROD, "On().Mu is the Rod")
	var rho = Multicall.value({"ok": true, "data": RHO_HEX}, ["address", "address", "uint256"])
	eq(String(rho[0]), ROD)
	eq(String(rho[1]), CONE)


func test_deterministic_and_in_range() -> void:
	var a := LauSigil.params(SHIO, ROD, CONE)
	var b := LauSigil.params(SHIO, ROD, CONE)
	eq(a, b, "same LAU, same sigil")
	for k in ["shio", "rod", "cone"]:
		var c: Dictionary = a[k]
		check(c["r"] >= 3 and c["r"] <= c["R"] - 2 and c["r"] * 2 != c["R"], k + " r in range, not a line")
		check(c["d"] >= 2 and c["d"] <= c["r"] + 3, k + " d in range")
	check(a["shio"]["R"] >= 13 and a["shio"]["R"] < 30, "the Shio is the large figure")
	check(a["rod"]["R"] < 16 and a["cone"]["R"] < 16, "the Sha are the small ones")
	var other := LauSigil.params(ROD, CONE, SHIO)
	check(other != a, "different addresses, a different sigil")


func test_three_strokes_tell_apart() -> void:
	var a := LauSigil.params(SHIO, ROD, CONE)
	var rod := LauSigil.points(a["rod"], 10.0)
	var cone := LauSigil.points(a["cone"], 10.0, 90, true)
	check(rod.size() > 10 and cone.size() > 10, "both Sha draw")
	check(rod[0].distance_to(rod[rod.size() - 1]) < 0.01, "the curve closes")
	# The Cone is drawn mirrored: a curve's mirror is its y negated.
	var plain := LauSigil.points(a["cone"], 10.0)
	check(plain[7].x == cone[7].x and is_equal_approx(plain[7].y, -cone[7].y), "c̄ is the mirror of c")
	# The outer radius is what was asked.
	var mx := 0.0
	for p in LauSigil.points(a["shio"], 50.0):
		mx = maxf(mx, p.length())
	check(mx <= 50.01 and mx > 30.0, "scaled to the asked radius")


func test_nothing_without_a_read() -> void:
	var e := LauSigil.params("", "", "")
	check(e["shio"].is_empty() and e["rod"].is_empty() and e["cone"].is_empty(), "no address, no curve")
	eq(LauSigil.points({}, 10.0).size(), 0)
	var v := LauSigilView.new()
	v.apply({"ok": false, "error": "LAU.On() could not be read"})
	check(v.tooltip_text.contains("—"), "a failed read says —")
	v.apply({"ok": true, "block": 1, "shio": SHIO, "rod": ROD, "cone": CONE})
	check(v.tooltip_text.contains(SHIO) and v.tooltip_text.contains(ROD) and v.tooltip_text.contains(CONE), "the legend names all three")
	v.free()


func test_the_two_sha_never_overlap() -> void:
	var lay := LauSigil.layout(100.0)
	var gap: float = (lay["cone"][0] as Vector2).distance_to(lay["rod"][0])
	check(gap >= float(lay["rod"][1]) + float(lay["cone"][1]) - 0.001, "Rod and Cone sit side by side")
	check(lay["cone"][2] and not lay["rod"][2], "the Cone is the mirrored one")
	var st := LauSigil.strokes(LauSigil.params(SHIO, ROD, CONE), 100.0)
	for k in ["shio", "rod", "cone"]:
		check(st[k].size() > 10, k + " drawn")
		for p in st[k]:
			if p.x < -0.01 or p.y < -0.01 or p.x > 100.01 or p.y > 100.01:
				check(false, k + " stays in the box")
				break
