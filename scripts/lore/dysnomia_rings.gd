class_name DysnomiaRings
extends RefCounted
## Rings I–V (Phase 9 WP 9.9): the author's map of the contracts above YAU, from her handbook Vol. 5
## ("VOID as the Kronecker point", 2026 emails). VOID sits at the centre; five rings go outward.
## Lore and orientation only: each name is shown lit when it is deployed, and unlit, "not deployed",
## when it is one of the latent contracts (Contracts.WORLD_ADDRESSES) still empty. Nothing here
## guesses an address: a latent name lights only when its verified address is filled in.

const RINGS := [
	{"n": "I", "title": "the Kronecker point and its envelope", "names": ["VOID", "YANG", "SIU", "ReactionsLib"]},
	{"n": "II", "title": "identity and venue", "names": ["LAU", "CHO", "HECKE", "MAP", "QING"]},
	{"n": "III", "title": "the soeng chain", "names": ["QI", "MAI", "XIA", "XIE", "ZI", "PANG", "GWAT"]},
	{"n": "IV", "title": "sky, tang and the YUE vault", "names": ["CHAN", "SEI", "YUE", "CHOA", "CHEON", "RING", "META"]},
	{"n": "V", "title": "the outer canopy", "names": ["WORLD", "WAR", "VITUS", "H2O"]},
]
const SOURCE := "after the author's TSVOS handbook, Vol. 5 (her ring table; read, not verified as structure)"


## Pure: "live" | "latent" for a name. Latent = one of WORLD_ADDRESSES with no verified address yet.
static func state(name: String, world_addresses: Dictionary = Contracts.WORLD_ADDRESSES) -> String:
	if world_addresses.has(name) and String(world_addresses[name]).is_empty():
		return "latent"
	return "live"


## Pure: whether a whole ring is dark (every name latent).
static func ring_latent(ring: Dictionary, world_addresses: Dictionary = Contracts.WORLD_ADDRESSES) -> bool:
	for nm in ring["names"]:
		if state(nm, world_addresses) == "live":
			return false
	return true
