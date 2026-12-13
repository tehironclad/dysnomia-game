class_name Edo22
extends RefCounted
## Her 22 shrutis as 22 equal steps to the octave (WP 12.7, 2026-12-05). Her notebook names 22-EDO and the 22 shrutis
## over and over (the HASP proof pairs YAU/SHRUTI with 22-EDO; basin 7's "22-Shruti stridulation"; folio 193's EDO-22
## ramp, which the game already reads as each territory's detent, Waat mod 22). The game's synthesised music (the
## territory's drone, the note per block, the arcade's rave) is tuned here, with the territory's detent as its tonic:
## every QING sounds in its own key of her 22. Pure.
##
## Where the just intervals fall in 22 equal steps (ours to choose, each within ~15 cents): 16/15 → 2, 9/8 → 4,
## 6/5 → 6, 5/4 → 7, 4/3 → 9, the tritone → 11, 3/2 → 13, 8/5 → 15, 5/3 → 16, 16/9 → 18, 15/8 → 20.

const STEPS := 22
## Her 22 shrutis by detent, 0 to 21, and the Ogham notch she gives each (TSVOS Vol. 6 §39.1, lines 350–355: "Tivra" at
## s = 0 … "Kshobhini", the 22nd, at s = 21; 20 Feda + 2 Forfeda). Hers; shown by NAME (no font has the Ogham letters).
const SHRUTI := ["Tivra", "Kumudvati", "Manda", "Chhandovati", "Dayavati", "Ranjani", "Ratika", "Raudri", "Krodha",
	"Vajrika", "Prasarini", "Priti", "Marjani", "Kshiti", "Rakta", "Sandipini", "Alapini", "Madanti", "Rohini", "Ramya",
	"Ugra", "Kshobhini"]
const NOTCH := ["Beith", "Luis", "Fearn", "Sail", "Nion", "Uath", "Duir", "Tinne", "Coll", "Ceirt", "Muin", "Gort",
	"nGéadal", "Straif", "Ruis", "Ailm", "Onn", "Ur", "Eadhadh", "Iodhadh", "Éabhadh", "Ór"]
const A1 := 55.0
## A 12-tone scale degree (0–11) → its just interval's place in 22 steps.
const FROM_SEMIS := [0, 2, 4, 6, 7, 9, 11, 13, 15, 16, 18, 20]
## The just major scale in 22 steps (Sa Re Ga Ma Pa Dha Ni: 1, 9/8, 5/4, 4/3, 3/2, 5/3, 15/8).
const MAJOR := [0, 4, 7, 9, 13, 16, 20]


## Her name for a detent ("Manda · Ogham Fearn"); "—" when unread or out of range.
static func shruti(detent) -> String:
	if detent == null or int(detent) < 0 or int(detent) >= STEPS:
		return "—"
	return "%s · Ogham %s" % [SHRUTI[int(detent)], NOTCH[int(detent)]]


## `tonic` raised `step` steps of 22 (any integer: 22 is an octave).
static func hz(tonic: float, step: int) -> float:
	return tonic * pow(2.0, float(step) / STEPS)


## A 12-tone degree (any integer: 12 is an octave) → steps of 22.
static func step_of_semis(semis: int) -> int:
	return FROM_SEMIS[posmod(semis, 12)] + STEPS * floori(semis / 12.0)


## The territory's tonic: A1 raised by its detent (Waat mod 22); no detent read: A1.
static func tonic(detent) -> float:
	return A1 if detent == null else hz(A1, posmod(int(detent), STEPS))


## A step's size in cents.
static func cents(step: int) -> float:
	return step * 1200.0 / STEPS
