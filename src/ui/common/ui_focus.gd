class_name UiFocus
extends RefCounted
## Focus wiring for keyboard and gamepad (control-manifest rule 28,
## input-and-controls.md rule 5: focus wraps within a list).
## [codeblock]
## UiFocus.chain([resume, settings, quit])
## resume.grab_focus()
## [/codeblock]


## Links [param controls] (visible ones only) as a list: up and down (or left
## and right when [param vertical] is false) move along it, wrapping at the
## ends; Tab and Shift+Tab follow the same order. Returns the linked list.
static func chain(controls: Array, vertical: bool = true, wrap: bool = true) -> Array[Control]:
	var list: Array[Control] = []
	for c: Variant in controls:
		if c is Control and (c as Control).visible:
			list.append(c)
	var n: int = list.size()
	for i: int in n:
		var c: Control = list[i]
		var prev_i: int = (i - 1 + n) % n if wrap else maxi(i - 1, 0)
		var next_i: int = (i + 1) % n if wrap else mini(i + 1, n - 1)
		var prev: NodePath = c.get_path_to(list[prev_i])
		var next: NodePath = c.get_path_to(list[next_i])
		if vertical:
			c.focus_neighbor_top = prev
			c.focus_neighbor_bottom = next
		else:
			c.focus_neighbor_left = prev
			c.focus_neighbor_right = next
		c.focus_previous = prev
		c.focus_next = next
	return list


## Sets the minimum height of every Control in [param controls] to
## [param h] px (touch targets, hud-and-menus.md Formula 2).
static func min_height(controls: Array, h: int) -> void:
	for c: Variant in controls:
		if c is Control:
			var ctl: Control = c
			ctl.custom_minimum_size.y = maxf(ctl.custom_minimum_size.y, h)
