extends Node
## Autoload `Profile` (5 of 8): owns the persistent [ProfileData].
##
## SaveService fills [member data] at boot and writes it on request. Only
## composition roots read this autoload; they pass [member data] to systems.
##
## Usage:
## [codeblock]
## Profile.data.add_embers(RunState.data.embers_pending)   # RunFlow, at run end
## [/codeblock]

## The live profile model.
var data: ProfileData = ProfileData.new()
