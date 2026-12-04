class_name Emotes
extends Node
## Emotes (IDEAS 2026-11-29 §4): wave, dance, sit, talk, on the number keys
## 5–8. A wave is a one-shot (the rig's "Interact" clip); dance, sit and talk are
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

var player: CharacterBody3D
var model: Node3D
var current := ""      ## the held emote's action name, "" = none
var _one_shot_t := 0.0 ## seconds left of a wave


func _ready() -> void:
	player = get_parent() as CharacterBody3D
	model = player.get_node_or_null("PlayerModel") if player else null


## The NetProto.ANIMS index to send now (0 = follow movement).
func anim_index() -> int:
	var clip := ""
	if current != "":
		clip = String(KINDS[current]["anim"])
	elif _one_shot_t > 0.0:
		clip = String(KINDS["emote_wave"]["anim"])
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


func trigger(action: String) -> void:
	var k: Dictionary = KINDS.get(action, {})
	if k.is_empty() or model == null:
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
