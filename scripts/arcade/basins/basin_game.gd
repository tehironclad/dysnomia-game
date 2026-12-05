class_name BasinGame
extends ArcadeGame
## Her eight TAXON basins (WP 12.8, 2026-12-05; docs/STUDY_2026-12-05_AUNCIENT_QFN_TSFI.md item 1). Her tsfi/2 notebook
## (TSVOS_TYPE_TASK_DOUBLE_ARRAY_ARCHITECTURE §10, §15; the packaging book §4): a rotor picks a CLASS (her Akiko layers
## L4–L9) and then a TAXON basin, 6 × 8 = 48 variants, and the leaf's inventory item is #225 + basin. Each basin is a
## classic experiment of the mind, with a kingdom, an Ogham letter and a "BaryonMotion" (all hers). Here each is a short
## cabinet game on the ArcadeGame frame (pure, seeded, replayable); the rules of each game are ours, built on the
## experiment she names. Clearing a basin's mark keeps her item locally (BasinRecord).

const BASINS := [
	{"n": 0, "name": "MEMORY", "test": "Wason selection", "kingdom": "MACHINE", "ogham": "Beithe", "motion": "capillary pedal cling step"},
	{"n": 1, "name": "DECISION", "test": "Linda (conjunction)", "kingdom": "MACHINE", "ogham": "Saille", "motion": "peristaltic grapple pull"},
	{"n": 2, "name": "PERCEPTION", "test": "SCOUT framing", "kingdom": "ANIMAL", "ogham": "hUatha", "motion": "saccadic head sweep"},
	{"n": 3, "name": "INTENTION", "test": "Iowa gambling", "kingdom": "ANIMAL", "ogham": "Tinne", "motion": "septal valve closure"},
	{"n": 4, "name": "ACTION", "test": "Stroop", "kingdom": "PLANT", "ogham": "Muin", "motion": "Coriolis ballistic dash"},
	{"n": 5, "name": "REFLEX", "test": "mental rotation", "kingdom": "PLANT", "ogham": "Straif", "motion": "trabecular vault"},
	{"n": 6, "name": "EQUILIBRIUM", "test": "Tower of Hanoi", "kingdom": "FUNGAL", "ogham": "Ailm", "motion": "bipedal H-bridge stride"},
	{"n": 7, "name": "SEAL", "test": "Prisoner's Dilemma", "kingdom": "INSECT", "ogham": "Iodhadh", "motion": "bilateral pact anchor"},
]
## Her bank colours (QfnPackage.BANK_NEON), north east south west: the directions' colours in the basins.
const NORTH := Color("#eb389e")
const EAST := Color("#10b981")
const SOUTH := Color("#ffa500")
const WEST := Color("#4facfe")

var basin := 0


func info() -> Dictionary:
	return BASINS[basin]


## Her inventory item for this basin: #225 + basin.
func inventory_id() -> int:
	return 225 + basin


## The score that clears the basin (keeps her item); each game sets its own.
func mark() -> int:
	return 100


## The controls on the cabinet's screen, [[key, words]] (the dive's card and strip use them).
func controls() -> Array:
	return []


func _draw_hud() -> void:
	text(Vector2(6, 12), "%07d" % score, 11, INK)
	var b := info()
	text_centered(12, "BASIN %d · %s · %s" % [b.n, b.name, b.ogham.to_upper()], 8, MUTED)
	if uses_lives():
		for i in lives:
			_diamond(Vector2(SIZE.x - 10 - i * 12, 8), 4.0, ICE)


## Whether the HUD shows lives (the Prisoner's Dilemma has none: the run ends when the last opponent has played).
func uses_lives() -> bool:
	return true
