extends Node

signal player_health_changed(current_health: float, max_health: float)
signal player_energy_changed(current_energy: float, max_energy: float)
signal player_died()

signal ammo_changed(count: int)
signal star_changed(count: int)
signal key_changed(count: int)
signal lives_changed(count: int)
signal coin_changed(count: int)
signal gems_changed(count: int)
signal rings_changed(count: int)

var player: Node2D = null

var max_energy: float = 100.0
var current_energy: float = 0.0:
	set(val):
		current_energy = clamp(val, 0.0, max_energy)
		player_energy_changed.emit(current_energy, max_energy)

var ammo: int = 1:
	set(val):
		ammo = val
		ammo_changed.emit(ammo)

var stars: int = 0:
	set(val):
		stars = val
		star_changed.emit(stars)

var keys: int = 0:
	set(val):
		keys = val
		key_changed.emit(keys)

var lives: int = 1:
	set(val):
		lives = val
		lives_changed.emit(lives)

var coins: int = 0:
	set(val):
		coins = val
		coin_changed.emit(coins)

var gems: int = 0:
	set(val):
		gems = val
		gems_changed.emit(gems)

var rings: int = 0:
	set(val):
		rings = val
		rings_changed.emit(rings)

var is_game_over: bool = false
