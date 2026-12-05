extends Node
## Autoload `Rng` (2 of 8): owns the run's [RngStreams].
##
## Only composition roots read this autoload; they pass [member streams] into
## systems. RunFlow calls [code]Rng.streams.begin_run(seed)[/code] at run start
## and [code]Rng.streams.set_state(RunState.data.rng)[/code] on resume.
##
## Usage:
## [codeblock]
## var dice := D20.new(Rng.streams, GameData.db)
## [/codeblock]

## The live streams. Replaced only by [method reset].
var streams: RngStreams = RngStreams.new()


## Drops the current streams (between runs and in tests of composition roots).
func reset() -> void:
	streams = RngStreams.new()
