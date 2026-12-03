class_name TokenAlias
extends RefCounted
## Personal token aliases (Phase 9 WP 9.15, LOCAL): after the author's Transactional Filing idea that
## you see your own name for a token. A player may call any token what they like, for themselves, on
## this machine only. The alias never replaces the on-chain name: every label shows both, the chain's
## last. Nothing is sent anywhere or written on chain.

const PATH := "user://token_aliases.cfg"
const MAX_LEN := 24

static var path := PATH  ## tests point this at a scratch file


static func _load() -> ConfigFile:
	var cf := ConfigFile.new()
	cf.load(path)
	return cf


static func get_alias(address: String) -> String:
	return String(_load().get_value("alias", address.to_lower(), ""))


## Sets (or, with an empty name, clears) this machine's alias for a token. Returns the stored alias.
static func set_alias(address: String, alias_name: String) -> String:
	var a := clean(alias_name)
	var cf := _load()
	if a == "":
		if cf.has_section_key("alias", address.to_lower()):
			cf.erase_section_key("alias", address.to_lower())
	else:
		cf.set_value("alias", address.to_lower(), a)
	cf.save(path)
	return a


## Pure: an alias as stored: one line, trimmed, at most MAX_LEN characters, no BBCode brackets.
static func clean(s: String) -> String:
	var t := s.replace("\n", " ").replace("[", "(").replace("]", ")").strip_edges()
	return t.left(MAX_LEN)


## Pure: the label to show. With an alias: “alias” (yours) · CHAIN NAME. Without: the chain name.
static func label(alias_name: String, chain_name: String) -> String:
	if alias_name == "":
		return chain_name
	return "“%s” (your name, this machine) · %s" % [alias_name, chain_name]
