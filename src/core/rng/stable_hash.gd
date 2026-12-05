class_name StableHash
extends RefCounted
## Platform independent FNV-1a 64-bit hash (ADR-0004, d20 F6).
##
## Never use [method String.hash] or [code]hash()[/code] for anything saved or
## seeded: their output may change between engine versions. GDScript integers
## are signed 64-bit and multiplication wraps, so the result is the unsigned
## FNV-1a value reinterpreted as a signed [int]. Use [method to_hex] to print it.
##
## Usage:
## [codeblock]
## var seed: int = StableHash.fnv1a64("4815162342:attack")
## print(StableHash.to_hex(StableHash.fnv1a64("a")))  # af63dc4c8601ec8c
## [/codeblock]

## FNV-1a 64 offset basis 0xcbf29ce484222325, written as a signed int64.
const OFFSET_BASIS: int = -3750763034362895579
## FNV-1a 64 prime 0x100000001b3.
const PRIME: int = 1099511628211


## Returns the FNV-1a 64 hash of [param text] encoded as UTF-8.
## [codeblock]
## StableHash.fnv1a64("")  # == StableHash.OFFSET_BASIS
## [/codeblock]
static func fnv1a64(text: String) -> int:
	return fnv1a64_bytes(text.to_utf8_buffer())


## Returns the FNV-1a 64 hash of raw [param bytes].
## [codeblock]
## var h: int = StableHash.fnv1a64_bytes(PackedByteArray([97]))
## [/codeblock]
static func fnv1a64_bytes(bytes: PackedByteArray) -> int:
	var h: int = OFFSET_BASIS
	for b: int in bytes:
		h = h ^ b
		h = h * PRIME
	return h


## Formats [param value] as 16 lower-case hex digits of its unsigned 64-bit form.
## [codeblock]
## StableHash.to_hex(-1)  # "ffffffffffffffff"
## [/codeblock]
static func to_hex(value: int) -> String:
	return String.num_uint64(value, 16).lpad(16, "0")
