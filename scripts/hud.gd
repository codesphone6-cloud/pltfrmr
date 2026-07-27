extends Control

@onready var energy: TextureProgressBar = $profile/energy
@onready var health: TextureProgressBar = $profile/health

func _ready() -> void:
	Global.player_health_changed.connect(_on_player_health_changed)
	if Global.player:
		_on_player_health_changed(Global.player.current_health, Global.player.max_health)

func _on_player_health_changed(current_health: float, max_health: float) -> void:
	health.max_value = max_health
	health.value = current_health
