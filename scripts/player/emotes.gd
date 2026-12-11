class_name Emotes
extends Node
## Emotes (IDEAS 2026-11-29 §4): wave, dance, sit, talk, on the number keys
## 5–8. A wave is a one-shot (the rig's "Interact" clip); facing a player right in front of you (BearWake.PAT_M) the
## same key pats them instead (WP 20.4), and `/pat` pats them or your own sewn heart; dance, sit and talk are
## held until you move, jump or fly. Others online see them: the held clip goes
## out as the state's anim byte (NetProto.ANIMS; NetPresence asks `anim_index`).
## Nothing here touches the chain.

const KINDS := {
	"emote_wave": {"clip": "Interact", "hold": false, "anim": "Interact", "name": "wave"},
	"emote_dance": {"clip": "Dance", "hold": true, "anim": "Dance", "name": "dance"},
	"emote_sit": {"clip": "Sitting_Idle", "hold": true, "anim": "Sitting_Idle", "name": "sit"},
	"emote_talk": {"clip": "Idle_Talking", "hold": true, "anim": "Idle_Talking", "name": "talk"},
}
const ONE_SHOT_S := 1.6
## Her basins' BaryonMotions (BasinGame.BASINS; hers), each played as a clip of the rig's library (which clip is ours).
## Key 9 (`emote_motion`) plays the motions of the basins you have cleared (BasinRecord), the next one each press.
const MOTIONS := [
	{"basin": 0, "name": "capillary pedal cling step", "clip": "Fixing_Kneeling", "hold": true},
	{"basin": 1, "name": "peristaltic grapple pull", "clip": "Push", "hold": false},
	{"basin": 2, "name": "saccadic head sweep", "clip": "Idle_Torch", "hold": true},
	{"basin": 3, "name": "septal valve closure", "clip": "Spell_Simple_Idle", "hold": true},
	{"basin": 4, "name": "Coriolis ballistic dash", "clip": "Roll", "hold": false},
	{"basin": 5, "name": "trabecular vault", "clip": "Jump_Start", "hold": false},
	{"basin": 6, "name": "bipedal H-bridge stride", "clip": "Walk_Formal", "hold": true},
	{"basin": 7, "name": "bilateral pact anchor", "clip": "Spell_Simple_Shoot", "hold": false},
]

var player: CharacterBody3D
var model: Node3D
var current := ""      ## the held emote's action name, "" = none
var _one_shot_t := 0.0 ## seconds left of a wave
var _one_shot_clip := ""
var _motion_i := -1


func _ready() -> void:
	player = get_parent() as CharacterBody3D
	model = player.get_node_or_null("PlayerModel") if player else null


## The NetProto.ANIMS index to send now (0 = follow movement).
func anim_index() -> int:
	var clip := ""
	if current.begins_with("motion:"):
		clip = String(MOTIONS[int(current.substr(7))]["clip"])
	elif current != "":
		clip = String(KINDS[current]["anim"])
	elif _one_shot_t > 0.0:
		clip = _one_shot_clip if _one_shot_clip != "" else String(KINDS["emote_wave"]["anim"])
	return maxi(0, NetProto.ANIMS.find(clip))


## Pure: the clip an action plays and whether it is held.
static func spec(action: String) -> Dictionary:
	return KINDS.get(action, {})


func _unhandled_input(event: InputEvent) -> void:
	if player == null or model == null or ChatInputGuard.is_suspended():
		return
	if bool(player.get("auto_walking")) or not player.is_physics_processing():
		return
	for a in KINDS:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			trigger(a)
			return
	if event.is_action_pressed("emote_motion"):
		get_viewport().set_input_as_handled()
		motion()


## Pure: the motions a set of kept basins teaches, in her order.
static func motions_for(kept: Dictionary) -> Array:
	var out: Array = []
	for m in MOTIONS:
		if kept.has(int(m["basin"])):
			out.append(m)
	return out


## Plays the next motion you have learned (a basin cleared on a paid run: BasinRecord).
func motion() -> void:
	var learned := motions_for(BasinRecord.kept(Session.wallet))
	if learned.is_empty():
		get_tree().call_group("hud", "show_prompt", "%s  the motions: clear a basin at the arcade to learn one" % ControlsHelp.key_of("emote_motion"))
		return
	_motion_i = (_motion_i + 1) % learned.size()
	var m: Dictionary = learned[_motion_i]
	var idx: int = MOTIONS.find(m)
	if bool(m["hold"]):
		current = "motion:%d" % idx
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		model.set("hold_clip", String(m["clip"]))
	else:
		if current != "":
			stop()
		_one_shot_t = ONE_SHOT_S
		_one_shot_clip = String(m["clip"])
		if model.has_method("react"):
			model.react(String(m["clip"]))


## WP 20.4: a pat, on the player in front (BearWake.pat_for) or on your own sewn heart. Returns what it patted.
func pat() -> String:
	if model == null or not model.has_method("pat"):
		return ""
	var kind := String(BearWake.pat_for(_xz(player.global_position), _facing(), _others()).get("kind", BearWake.PAT_HEART))
	if current != "":
		stop()
	if model.has_method("react"):
		model.react("")
	_one_shot_t = BearWake.PAT_S
	_one_shot_clip = kind
	model.pat(kind)
	return kind


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _facing() -> Vector2:
	var f := model.global_basis.z if model else -player.global_basis.z  # the model's +Z is its front
	return Vector2(f.x, f.z)


func _others() -> Array:
	var out: Array = []
	for r in get_tree().get_nodes_in_group("remote_player"):
		if r is Node3D and (r as Node3D).visible:
			out.append(_xz((r as Node3D).global_position))
	return out


func trigger(action: String) -> void:
	var k: Dictionary = KINDS.get(action, {})
	if k.is_empty() or model == null:
		return
	if action == "emote_wave" and model.has_method("pat") and \
			String(BearWake.pat_for(_xz(player.global_position), _facing(), _others()).get("kind", "")) == BearWake.PAT_BEAR:
		pat()
		return
	if bool(k["hold"]):
		if current == action:
			stop()
		else:
			current = action
			player.velocity.x = 0.0
			player.velocity.z = 0.0
			model.set("hold_clip", String(k["clip"]))
	else:
		if current != "":
			stop()
		_one_shot_t = ONE_SHOT_S
		_one_shot_clip = String(k["anim"])
		if model.has_method("react"):
			model.react(String(k["clip"]))


func stop() -> void:
	if current != "":
		current = ""
		model.set("hold_clip", "")


func _physics_process(delta: float) -> void:
	if _one_shot_t > 0.0:
		_one_shot_t -= delta
		if _one_shot_t <= 0.0 and model and model.has_method("react"):
			model.react("")
	if current == "" or player == null:
		return
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.6
	var wants := Input.get_vector("move_left", "move_right", "move_back", "move_forward").length() > 0.2 \
		or Input.is_action_pressed("jump") or bool(player.get("is_flying")) or not player.is_on_floor()
	if moving or wants:
		stop()
