extends Node
## Autoload `Bus` (3 of 8): cross-cutting signals only.
##
## This is the complete list from architecture section 3.1. Adding a signal
## needs lead-programmer sign-off. Everything else is a direct signal from a
## node or system to its owner. The Bus holds no state and has no methods.
##
## Usage:
## [codeblock]
## Bus.toast_requested.emit("Saved")
## Bus.run_ended.connect(_on_run_ended)
## [/codeblock]

## A run began. Emitted by RunFlow after the run start save.
signal run_started(run_id: int)
## A run finished. [param outcome] is &"death", &"victory" or &"abandon".
signal run_ended(outcome: StringName)
## The player entered a map node of [param node_type] (&"fight", &"event", ...).
signal node_entered(node_type: StringName)
## The player completed a map node of [param node_type].
signal node_completed(node_type: StringName)
## A story flag changed. Emitted by FlagStore.
signal flag_changed(flag: StringName, value: Variant)
## A setting changed. [param key] is the settings key, for example &"volume_music".
signal settings_changed(key: StringName)
## The active input device class changed: &"keyboard_mouse", &"gamepad" or &"touch".
signal input_scheme_changed(scheme: StringName)
## Combat asks for hit-stop. CombatClock listens; Engine.time_scale is never touched.
signal hit_stop_requested(duration_s: float)
## Combat asks for camera shake.
signal camera_shake_requested(amplitude: float, duration_s: float)
## A d20 roll is ready to show. [param result] is a RollResult (Feature layer
## class, typed loosely here so Foundation does not import Feature code).
signal roll_presented(result: RefCounted)
## Show a short toast message to the player.
signal toast_requested(text: String)
## A save write failed. [param reason] is a SaveStore failure id.
signal save_failed(reason: StringName)
## Debug hot reload swapped in new data. [param file] is the changed file name.
signal data_reloaded(file: String)
