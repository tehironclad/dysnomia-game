extends TestCase
## The 528-skill Codex (Phase 9 WP 9.6): exactly φ(805) skills, each a CRT triple, each naming a
## real Act, earned only by that Act.


func test_528_skills() -> void:
	var all := SkillCodex.skills()
	eq(all.size(), 528, "φ(805) = 4 · 6 · 22")
	eq(SkillCodex.COUNT, 528)
	var ids := {}
	for s in all:
		check(SkillCodex.gcd(int(s["id"]), 805) == 1, "skill %d is coprime to 805" % s["id"])
		ids[s["id"]] = true
	eq(ids.size(), 528, "unique ids")
	check(not SkillCodex.is_skill(0) and not SkillCodex.is_skill(805) and not SkillCodex.is_skill(35) and not SkillCodex.is_skill(23), "0, 805 and multiples of 5, 7, 23 are not skills")
	check(SkillCodex.is_skill(1) and SkillCodex.is_skill(804), "1 and 804 are")


func test_crt_triples_are_unique() -> void:
	var seen := {}
	for s in SkillCodex.skills():
		var key := "%d/%d/%d" % [int(s["id"]) % 5, s["rank"], s["facet"]]
		check(not seen.has(key), "one skill per (role, rank, facet): " + key)
		seen[key] = true
		check(int(s["rank"]) >= 1 and int(s["rank"]) <= 6 and int(s["facet"]) >= 1 and int(s["facet"]) <= 22, "ranges")


func test_every_skill_names_a_real_act() -> void:
	var used := {}
	for s in SkillCodex.skills():
		var l := SkillCodex.act_of(s)
		check(not l.is_empty(), "skill %d names act %s, which exists" % [s["id"], s["act"]])
		used[s["act"]] = true
	for l in Acts.LEVELS:
		check(used.has(l["key"]), "act %s opens at least one skill" % l["key"])
	var per := {}
	for s in SkillCodex.skills():
		per[s["role"]] = int(per.get(s["role"], 0)) + 1
	for r in SkillCodex.ROLES:
		eq(per[r["key"]], 132, r["key"] + ": 6 ranks × 22 facets")


func test_earned_only_by_acts() -> void:
	eq(SkillCodex.earned({})["total"], 0, "nothing done, nothing earned")
	var all := {}
	for l in Acts.LEVELS:
		all[l["key"]] = true
	eq(SkillCodex.earned(all)["total"], 528)
	var one := SkillCodex.earned({"forge": true})
	check(one["total"] > 0 and one["total"] == one["by_role"]["guardians"][0], "Forge earns Guardian skills only")
	# The WORLD acts are hard-wired false in Acts.evaluate today, so Regimes · GWAT stay locked.
	var d := Acts.evaluate(null, null, {}, {"arrived": true, "door": true, "beat": true}, true)
	eq(SkillCodex.earned(d)["by_role"]["regimes"][0], 0, "GWAT skills stay latent")
	var text := SkillCodex.summary(d)
	check(text.contains("/ 528") and text.contains("latent"), "the Guide line")
