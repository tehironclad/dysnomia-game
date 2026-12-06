class_name HerGames
extends RefCounted
## Your bests in her mini-games (HerGamePanel), kept on this machine (user://her_games.cfg), per game and place.
## Never posted, never a chain fact.

const FILE := "user://her_games.cfg"
static var path := FILE


static func best(game: String, key: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return -1
	return int(cfg.get_value(game, key if key != "" else "_", -1))


## True when `score` beats the kept best (or is the first).
static func record(game: String, key: String, score: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var k := key if key != "" else "_"
	var was := int(cfg.get_value(game, k, -1))
	if was >= 0 and score <= was:
		return false
	cfg.set_value(game, k, score)
	cfg.save(path)
	return true
