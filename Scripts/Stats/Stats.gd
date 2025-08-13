extends Node

# Signals
signal health_changed(new_health)
signal mana_changed(new_mana)
signal died

# Core attributes
@export var max_health: int = 100
@export var max_mana: int = 50
@export var base_damage: int = 10
@export var move_speed: float = 5.0
@export var attack_range: float = 1.2
@export var detection_range: float = 10.0
@export var attack_speed: float = 1.0  # Attacks per second
@export var rest_time: float = 2.0  # Seconds to rest between actions

# Backing fields
var _health: int = 0
var _mana: int = 0

# Properties with clamping and change signals
var health: int:
	get:
		return _health
	set(value):
		var clamped_value: int = clamp(int(value), 0, max_health)
		if _health == clamped_value:
			return
		_health = clamped_value
		emit_signal("health_changed", _health)
		if _health == 0:
			emit_signal("died")

var mana: int:
	get:
		return _mana
	set(value):
		var clamped_value: int = clamp(int(value), 0, max_mana)
		if _mana == clamped_value:
			return
		_mana = clamped_value
		emit_signal("mana_changed", _mana)

func _ready() -> void:
	# Initialize current values to their maxima
	health = max_health
	mana = max_mana

func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	health -= amount

func heal(amount: int) -> void:
	if amount <= 0:
		return
	health += amount

func spend_mana(amount: int) -> bool:
	if amount <= 0:
		return true
	if amount > mana:
		return false
	mana -= amount
	return true

func restore_mana(amount: int) -> void:
	if amount <= 0:
		return
	mana += amount


