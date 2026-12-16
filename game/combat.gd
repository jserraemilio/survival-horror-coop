extends Node

@export var max_health := 100
@export var magazine_size := 6
@export var reserve_start := 18
@export var shot_delay := 0.6
@export var reload_time := 2.0
@export var shot_damage := 35
@export var range_pixels := 320.0
@export var aiming_speed := 0.55
@export_range(0.05, 0.5) var empty_click_delay := 0.22
var health := 100
var magazine := 6
var reserve := 18
var cooldown := 0.0
var reload_left := 0.0

func _ready() -> void:
	reset()

func reset() -> void:
	health = max_health
	magazine = magazine_size
	reserve = reserve_start
	cooldown = 0.0
	reload_left = 0.0

func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			var amount := mini(magazine_size - magazine, reserve)
			magazine += amount
			reserve -= amount

func reload() -> void:
	if reload_left <= 0.0 and magazine < magazine_size and reserve > 0 and health > 0:
		reload_left = reload_time

func can_fire() -> bool:
	return health > 0 and cooldown <= 0.0 and reload_left <= 0.0 and magazine > 0

func fire() -> bool:
	if not can_fire():
		return false
	magazine -= 1
	cooldown = shot_delay
	return true
