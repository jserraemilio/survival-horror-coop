class_name PlayerCombat
extends Node

enum Life { ACTIVE, INCAPACITATED, DEAD }

const INVENTORY := preload("res://game/inventory/inventory_model.gd")

@export var max_health := 100
@export var magazine_size := 6
@export var reserve_start := 18
@export var shot_delay := 0.6
@export var reload_time := 2.0
@export var shot_damage := 35
@export var range_pixels := 320.0
@export var aiming_speed := 0.55
@export_range(0.05, 0.5) var empty_click_delay := 0.22
@export_range(4, 10) var inventory_columns := 6
@export_range(3, 6) var inventory_rows := 4
@export var medkit_heal := 40

var inventory := INVENTORY.new()
var health := 100
var life_state := Life.ACTIVE
var life_age := 2.0
var rescue_left := 0.0
var from_down := false
var cooldown := 0.0
var reload_left := 0.0
var magazine: int:
	get:
		return inventory.magazine()
var reserve: int:
	get:
		return inventory.count("ammo")

func _ready() -> void:
	reset()

func reset() -> void:
	health = max_health
	life_state = Life.ACTIVE
	life_age = 2.0
	rescue_left = 0.0
	from_down = false
	cooldown = 0.0
	reload_left = 0.0
	inventory = INVENTORY.new(Vector2i(inventory_columns, inventory_rows))
	inventory.add("pistol", 1, {"rounds": magazine_size})
	if not inventory.entries.is_empty():
		inventory.equip(inventory.entries[0].id)
	inventory.add("ammo", reserve_start)

func is_active() -> bool:
	return life_state == Life.ACTIVE and health > 0

func life_snapshot() -> PackedFloat32Array:
	return PackedFloat32Array([health, life_state, life_age, rescue_left, float(from_down)])

func apply_life_snapshot(data: PackedFloat32Array) -> void:
	health = int(data[0])
	life_state = int(data[1]) as Life
	life_age = data[2]
	rescue_left = data[3]
	from_down = data[4] > 0.5

func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left == 0.0 and inventory.equipped != 0 and is_active():
			var amount := inventory.consume("ammo", magazine_size - magazine)
			inventory.set_magazine(magazine + amount)

func reload() -> void:
	if inventory.equipped != 0 and reload_left <= 0.0 and magazine < magazine_size and reserve > 0 and is_active():
		reload_left = reload_time

func reload_progress() -> float:
	if reload_left <= 0.0:
		return -1.0
	return clampf(1.0 - reload_left / maxf(reload_time, 0.001), 0.0, 1.0)

func can_fire() -> bool:
	return is_active() and cooldown <= 0.0 and reload_left <= 0.0 and magazine > 0

func fire() -> bool:
	if not can_fire():
		return false
	inventory.set_magazine(magazine - 1)
	cooldown = shot_delay
	return true

func heal(id: int) -> bool:
	var entry := inventory.item(id)
	if entry.get("kind") != "medkit" or not is_active() or health >= max_health:
		return false
	inventory.remove(id, 1)
	health = mini(max_health, health + medkit_heal)
	return true
