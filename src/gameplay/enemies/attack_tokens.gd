class_name AttackTokens
extends RefCounted
## Attack token pool (enemies.md Core Rule 5, F5): at most [member capacity]
## enemies may be in WINDUP or ATTACK at once. One pool per room; bosses do
## not take tokens, their summons share the pool.

var capacity: int = 3
var _holders: Array[int] = []


func _init(p_capacity: int = 3) -> void:
	capacity = maxi(1, p_capacity)


## Takes a token for [param holder]; true when granted (or already held).
func try_take(holder: int) -> bool:
	if _holders.has(holder):
		return true
	if _holders.size() >= capacity:
		return false
	_holders.append(holder)
	return true


## Returns the token of [param holder], if it holds one.
func release(holder: int) -> void:
	_holders.erase(holder)


## True when [param holder] holds a token.
func holds(holder: int) -> bool:
	return _holders.has(holder)


## Tokens in use.
func in_use() -> int:
	return _holders.size()
