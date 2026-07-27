extends Node

signal player_health_changed(current_health: float, max_health: float)
signal player_died()

var player: Node2D = null
