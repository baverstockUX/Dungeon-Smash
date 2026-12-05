class_name PlayerParams
extends RefCounted
## Every player-controller number (player-controller.md Tuning Knobs) from
## [code]balance.player[/code] plus the input buffers from
## [code]balance.input.buffer_s[/code]. Built once per setup and rebuilt on
## [code]Bus.data_reloaded[/code]; the motor never reads data itself.
##
## Usage:
## [codeblock]
## var p: PlayerParams = PlayerParams.from_db(db)
## var errors: PackedStringArray = p.check()   # F4 guard
## [/codeblock]

var run_speed: float = 300.0
var ground_accel: float = 2800.0
var ground_friction: float = 3200.0
var air_accel: float = 2000.0
var air_friction: float = 1000.0
var gravity: float = 1900.0
var fall_gravity_mult: float = 1.35
var max_fall: float = 840.0
var jump_velocity: float = -660.0
var double_jump_velocity: float = -580.0
var air_jumps: int = 1
var jump_cut: float = 0.45
var coyote_time: float = 0.10
var jump_buffer: float = 0.12
var drop_through_time: float = 0.22
var drop_nudge_px: float = 4.0
var floor_snap_px: float = 8.0
var body_size: Vector2 = Vector2(24, 48)
var roll_speed: float = 540.0
var roll_time: float = 0.28
var air_dash_speed: float = 760.0
var air_dash_time: float = 0.14
var dash_cooldown: float = 0.35
var dash_min_vulnerable_s: float = 0.07
var dash_finesse_step: float = 0.04
var dash_light_feet_step: float = 0.12
var dash_mult_min: float = 0.96
var dash_mult_max: float = 1.40
var air_dash_iframes_base: float = 0.10
var air_dash_iframes_per_finesse: float = 0.01
var attack_move_factor: float = 0.2
var attack_friction_factor: float = 0.6
var hurt_invuln: float = 0.8
var hurt_stun: float = 0.25
var hurt_knock: Vector2 = Vector2(360, -320)
var hurt_stun_friction: float = 1000.0
var hurt_blink_s: float = 0.06
var death_delay: float = 1.5
var base_max_hp: int = 100
var landing_dust_fall_px: float = 80.0
var pit_damage_pct: float = 0.10
var pit_safe_hold_s: float = 0.5
var pit_invuln: float = 0.8
## Input buffers (input-and-controls.md rule 7), seconds.
var heavy_buffer: float = 0.15
var dash_buffer: float = 0.15
var cast_buffer: float = 0.15

## Derived from stats by [method apply_stats]: F2 and F3.
var dash_speed_mult: float = 1.0
var air_dash_iframes: float = 0.10


## Reads [code]balance.player[/code] and [code]balance.input[/code] from [param db].
static func from_db(db: GameDb) -> PlayerParams:
	var p := PlayerParams.new()
	p.load_dict(db.balance("player"), db.balance("input"))
	return p


## Fills the fields from raw balance dictionaries; missing keys keep defaults.
func load_dict(player: Dictionary, input: Dictionary = {}) -> void:
	for key: String in player:
		if key.begins_with("_"):
			continue
		match key:
			"body_size":
				body_size = _vec(player[key], body_size)
			"hurt_knock":
				hurt_knock = _vec(player[key], hurt_knock)
			"air_dash_iframes":
				air_dash_iframes_base = float(player[key])
			"air_jumps", "base_max_hp":
				set(key, int(player[key]))
			_:
				if key in self:
					set(key, float(player[key]))
	var buffers: Dictionary = input.get("buffer_s", {})
	jump_buffer = float(buffers.get("jump", jump_buffer))
	heavy_buffer = float(buffers.get("heavy", heavy_buffer))
	dash_buffer = float(buffers.get("dash", dash_buffer))
	cast_buffer = float(buffers.get("cast", cast_buffer))
	air_dash_iframes = air_dash_iframes_base


## F2 and F3 from stats: [param finesse] modifier, [param light_feet] stacks,
## [param relic_bonus] dash speed bonus.
func apply_stats(finesse: int, light_feet: int = 0, relic_bonus: float = 0.0) -> void:
	dash_speed_mult = compute_dash_mult(finesse, light_feet, relic_bonus)
	air_dash_iframes = compute_air_iframes(finesse)


## F2: clamp(1 + 0.04 x F + 0.12 x s + r, 0.96, 1.40).
func compute_dash_mult(finesse: int, light_feet: int, relic_bonus: float) -> float:
	return clampf(1.0 + dash_finesse_step * finesse + dash_light_feet_step * light_feet + relic_bonus, dash_mult_min, dash_mult_max)


## F3: min(air dash time, 0.10 + 0.01 x max(F, 0)).
func compute_air_iframes(finesse: int) -> float:
	return minf(air_dash_time, air_dash_iframes_base + air_dash_iframes_per_finesse * maxi(finesse, 0))


## R9 guard: the cooldown actually used, never below roll_time + 0.07.
func effective_dash_cooldown() -> float:
	return maxf(dash_cooldown, roll_time + dash_min_vulnerable_s)


## F4 iframe share: roll_time / max(dash_cooldown, roll_time + 0.07).
func iframe_share() -> float:
	return roll_time / maxf(dash_cooldown, roll_time + dash_min_vulnerable_s)


## Load-time guards (player-controller.md F4, acceptance 12). Returns
## DATA ERROR lines; empty when the knobs are valid.
func check() -> PackedStringArray:
	var out: PackedStringArray = []
	if dash_cooldown < roll_time + dash_min_vulnerable_s - 0.000001:
		out.append("DATA ERROR [balance/player.json] player dash_cooldown: %.2f is below roll_time + %.2f (%.2f); rolls would chain into permanent invulnerability" % [dash_cooldown, dash_min_vulnerable_s, roll_time + dash_min_vulnerable_s])
	if run_speed <= 0.0 or gravity <= 0.0 or max_fall <= 0.0:
		out.append("DATA ERROR [balance/player.json] player: run_speed, gravity and max_fall must be positive")
	if jump_velocity >= 0.0 or double_jump_velocity >= 0.0:
		out.append("DATA ERROR [balance/player.json] player: jump velocities must be negative (up)")
	return out


## Acceptance 13: the retired world_scale knob must not come back.
static func check_raw(player: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	if player.has("world_scale"):
		out.append("DATA ERROR [balance/player.json] player: unknown key world_scale (retired by player-controller.md R15)")
	return out


static func _vec(v: Variant, fallback: Vector2) -> Vector2:
	if v is Array and (v as Array).size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback
