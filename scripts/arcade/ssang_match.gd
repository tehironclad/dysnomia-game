class_name SsangMatch
extends RefCounted
## Ssang for two (WP 23.3, LEARNINGS §145): her two keys, two people. Her Turtle answers D (32) and her Zorse's trap
## answers A (30) (vol. I, pp. 5–7; ssang.gd); at one keyboard one player takes each. A match is two legs over the SAME
## three throats (levels 1–3, the same seed), the roles swapped for the second, so each player pilots the same course once.
##
## Ours (the scoring; her poem has one catch and no score):
##   the pilot scores the water kept on each catch (mg ÷ 1,000, as the one-player game);
##   the keeper scores by opening the trap as LATE as still catches: KEEP_MAX less KEEP_PER_S a second it was held open
##   this level, never under KEEP_MIN. The open trap draws the Turtle in and calms it, so the pilot wants it open early
##   and the keeper late: partners in a catch, rivals over the match;
##   a shut trap at the Turtle's arrival is the keeper's fault: SHUT_COST off the keeper (and the water off the pilot,
##   as in the one-player game).
## A leg ends at its third catch or when the water is spent. The most points wins; equal = a draw. Pure: no nodes, no
## clock (open time is counted in fixed steps).

const LEGS := 2
const LEVELS := 3
const STEPS_S := 60       ## ArcadeGame's fixed steps a second
const KEEP_MAX := 250
const KEEP_PER_S := 100
const KEEP_MIN := 20
const SHUT_COST := 50
const NAMES := ["PLAYER 1", "PLAYER 2"]

var leg := 0           ## 0, 1; LEGS = over
var catches := 0       ## this leg
var pts := [0, 0]
var as_pilot := [0, 0]
var as_keeper := [0, 0]
var faults := [0, 0]   ## shut traps, as keeper
var log: Array = []    ## {leg, level, pilot, keeper, mg, open_steps, pilot_pts, keeper_pts}


## Who pilots and who keeps in `leg`: leg 0 = player 1 pilots, leg 1 = swapped.
static func pilot_of(l: int) -> int:
	return l % 2


static func keeper_of(l: int) -> int:
	return 1 - l % 2


static func pilot_points(mg: int) -> int:
	return maxi(0, mg) / 1000


## Points for a catch with the trap held open `open_steps` fixed steps this level.
static func keeper_points(open_steps: int) -> int:
	return clampi(KEEP_MAX - maxi(0, open_steps) * KEEP_PER_S / STEPS_S, KEEP_MIN, KEEP_MAX)


func pilot() -> int:
	return pilot_of(leg)


func keeper() -> int:
	return keeper_of(leg)


func over() -> bool:
	return leg >= LEGS


## A catch on `level` with `mg` kept: scores both, returns the log entry.
func catch(level: int, mg: int, open_steps: int) -> Dictionary:
	var p := pilot_points(mg)
	var k := keeper_points(open_steps)
	pts[pilot()] += p
	as_pilot[pilot()] += p
	pts[keeper()] += k
	as_keeper[keeper()] += k
	catches += 1
	var e := {"leg": leg, "level": level, "pilot": pilot(), "keeper": keeper(), "mg": mg, "open_steps": open_steps,
		"pilot_pts": p, "keeper_pts": k}
	log.append(e)
	return e


## The trap was shut as the Turtle arrived: the keeper's fault.
func shut() -> void:
	pts[keeper()] -= SHUT_COST
	as_keeper[keeper()] -= SHUT_COST
	faults[keeper()] += 1


func leg_done() -> bool:
	return catches >= LEVELS


## Ends this leg (its third catch, or the water spent). True when another leg follows.
func next_leg() -> bool:
	leg += 1
	catches = 0
	return not over()


## The winner's index, or -1 for a draw.
func winner() -> int:
	if pts[0] == pts[1]:
		return -1
	return 0 if pts[0] > pts[1] else 1


func verdict() -> String:
	var w := winner()
	if w < 0:
		return "A DRAW · %d EACH" % pts[0]
	return "%s WINS · %d TO %d" % [NAMES[w], pts[w], pts[1 - w]]


## The leg's opening line.
func leg_line() -> String:
	return "LEG %d · %s pilots (D) · %s keeps the trap (A)" % [leg + 1, NAMES[pilot()], NAMES[keeper()]]


## The pair's points together: what the cabinet's board keeps for a match.
func total() -> int:
	return pts[0] + pts[1]
