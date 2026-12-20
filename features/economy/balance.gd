class_name EconomyBalance
extends Resource

@export_range(1, 100000) var lamp_cost: int
@export_range(1, 10000) var lamp_per_second: int
@export_range(1, 100000) var spoon_cost: int
@export_range(1, 10000) var spoon_per_second: int
@export_range(1, 100000) var bulb_cost: int
@export_range(1, 10000) var bulb_per_second: int
@export_range(1, 100000) var workshop_cost: int
@export_range(1, 100000) var radio_cost: int
@export_range(1, 10000) var radio_per_second: int
@export_range(1, 10000) var impulse_interval_ms: int
@export_range(1, 86400000) var letter_delay_ms: int
@export var reel_costs: PackedInt32Array
@export var reel_gains: PackedInt32Array
