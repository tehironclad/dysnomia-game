extends TestCase
## Her moon's stones (RockField, LEARNINGS §59): the same field for everyone, clear of the Core's package, the border and
## whatever `clear` keeps clear.

const ILLINOIS := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"


func test_same_address_same_field() -> void:
	var all := func(_x, _z): return true
	var a := RockField.plan(ILLINOIS, all, 0.2)
	var b := RockField.plan(ILLINOIS, all, 0.2)
	eq(a.size(), b.size(), "same count")
	eq(str(a.slice(0, 20)), str(b.slice(0, 20)), "same stones")
	var c := RockField.plan("0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b", all, 0.2)
	check(str(a.slice(0, 5)) != str(c.slice(0, 5)), "another territory, another field")


func test_keeps_clear() -> void:
	var keep := func(x, z): return Vector2(x, z).distance_to(Vector2(150, 150)) > 40.0
	var stones := RockField.plan(ILLINOIS, keep, 0.3)
	check(stones.size() > 1500, "a field, not a sprinkle (%d)" % stones.size())
	var half := JuliaHeightfield.SIZE_M * 0.5
	var big := 0
	for st in stones:
		var at: Vector3 = st["at"]
		check(Vector2(at.x, at.z).length() >= RockField.CORE_KEEP, "off the Core's package")
		check(absf(at.x) <= half - RockField.BORDER_KEEP and absf(at.z) <= half - RockField.BORDER_KEEP, "off the border")
		check(Vector2(at.x, at.z).distance_to(Vector2(150, 150)) > 40.0, "off a kept place")
		if st["kind"] == "boulder":
			big += 1
	check(big > 5 and big < 40, "a few boulders (%d)" % big)


func test_road_distance_reads_the_field() -> void:
	var tex := TerritoryRoads.TEX
	var f := PackedByteArray()
	f.resize(tex * tex)
	f.fill(255)
	var k := tex / 2
	f[k * tex + k] = 0
	near(RockField.road_distance(f, 0.5, 0.5), 0.0, 1e-6, "on a road's centre line at the middle")
	near(RockField.road_distance(f, 100.0, 100.0), TerritoryRoads.FIELD_M, 1e-6, "far from any road")
	near(RockField.road_distance(PackedByteArray(), 0.0, 0.0), TerritoryRoads.FIELD_M, 1e-6, "no field: no road")
