class_name ToastQueue
extends RefCounted
## Timing and stacking rules for toasts (Bus.toast_requested): each toast
## lives [member life_s]; at most [member max_visible] show at once (older
## ones leave early); a repeat of a toast already showing refreshes it instead
## of stacking. Pure state; [ToastLayer] draws it. Unit-tested.
## [codeblock]
## var q := ToastQueue.new(2.5, 3)
## q.push("Saved")
## q.tick(delta)
## [/codeblock]

## Seconds each toast stays.
var life_s: float = 2.5
## Toasts shown at once.
var max_visible: int = 3
## Showing toasts, oldest first: [{"text": String, "left": float, "id": int}].
var items: Array[Dictionary] = []

var _next_id: int = 1


func _init(p_life_s: float = 2.5, p_max_visible: int = 3) -> void:
	life_s = maxf(p_life_s, 0.1)
	max_visible = maxi(p_max_visible, 1)


## Adds [param text] (ignored when empty). Returns the toast id; a repeat of
## a showing toast returns that toast's id after refreshing its time.
func push(text: String) -> int:
	if text.strip_edges().is_empty():
		return 0
	for item: Dictionary in items:
		if item["text"] == text:
			item["left"] = life_s
			return item["id"]
	var id: int = _next_id
	_next_id += 1
	items.append({"text": text, "left": life_s, "id": id})
	while items.size() > max_visible:
		items.remove_at(0)
	return id


## Advances time; returns the ids that expired.
func tick(dt: float) -> PackedInt32Array:
	var gone := PackedInt32Array()
	for i: int in range(items.size() - 1, -1, -1):
		items[i]["left"] = float(items[i]["left"]) - dt
		if float(items[i]["left"]) <= 0.0:
			gone.append(items[i]["id"])
			items.remove_at(i)
	return gone


## True when the toast with [param id] is showing.
func has(id: int) -> bool:
	for item: Dictionary in items:
		if item["id"] == id:
			return true
	return false
