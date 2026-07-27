extends Control

@onready var energy: TextureProgressBar = $profile/energy
@onready var health: TextureProgressBar = $profile/health
@onready var ammo_count: Label = $ammo/count
@onready var star_count: Label = $star/count
@onready var key_count: Label = $key/count
@onready var lives_count: Label = $lives/count
@onready var coin_count: Label = $coin/count
@onready var gems_count: Label = $gems/count
@onready var rings_count: Label = $rings/count
@onready var game_over: TextureRect = $game_over
@onready var game_over_text: RichTextLabel = $game_over/text

func _ready() -> void:
	Global.player_health_changed.connect(_on_player_health_changed)
	Global.player_energy_changed.connect(_on_player_energy_changed)
	Global.player_died.connect(_on_player_died)
	
	Global.ammo_changed.connect(_on_ammo_changed)
	Global.star_changed.connect(_on_star_changed)
	Global.key_changed.connect(_on_key_changed)
	Global.lives_changed.connect(_on_lives_changed)
	Global.coin_changed.connect(_on_coin_changed)
	Global.gems_changed.connect(_on_gems_changed)
	Global.rings_changed.connect(_on_rings_changed)
	
	if game_over:
		game_over.visible = false
		
	if Global.player:
		_on_player_health_changed(Global.player.current_health, Global.player.max_health)
	_on_player_energy_changed(Global.current_energy, Global.max_energy)
	
	_on_ammo_changed(Global.ammo)
	_on_star_changed(Global.stars)
	_on_key_changed(Global.keys)
	_on_lives_changed(Global.lives)
	_on_coin_changed(Global.coins)
	_on_gems_changed(Global.gems)
	_on_rings_changed(Global.rings)

func _on_player_health_changed(current_health: float, max_health: float) -> void:
	health.max_value = max_health
	health.value = current_health

func _on_player_energy_changed(current_energy: float, max_energy: float) -> void:
	energy.max_value = max_energy
	energy.value = current_energy

func _on_ammo_changed(count: int) -> void:
	ammo_count.text = str(count)

func _on_star_changed(count: int) -> void:
	star_count.text = str(count)

func _on_key_changed(count: int) -> void:
	key_count.text = str(count)

func _on_lives_changed(count: int) -> void:
	lives_count.text = str(count)

func _on_coin_changed(count: int) -> void:
	coin_count.text = str(count)

func _on_gems_changed(count: int) -> void:
	gems_count.text = str(count)

func _on_rings_changed(count: int) -> void:
	rings_count.text = str(count)

func _on_player_died() -> void:
	if Global.is_game_over:
		show_game_over()

func show_game_over() -> void:
	if game_over:
		game_over.visible = true
	if game_over_text:
		game_over_text.visible_characters = 0
		var total_chars = game_over_text.text.length()
		var tween = create_tween()
		tween.tween_property(game_over_text, "visible_characters", total_chars, 1.5).set_trans(Tween.TRANS_LINEAR)
