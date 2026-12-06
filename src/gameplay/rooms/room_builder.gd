class_name RoomBuilder
extends RefCounted
## Turns a [RoomLayout] into nodes (architecture section 7 stage 3, ADR-0007):
## [code]Solid[/code], [code]OneWay[/code] and [code]Decor[/code]
## [TileMapLayer]s sharing one biome [RoomTileset], hazards, doors, lights,
## water and spawn markers. Holds no layout of its own.
##
## [codeblock]
## var builder := RoomBuilder.new(tiles, hazard_section, act, elite, ctx)
## var built: Dictionary = builder.build(layout, $World)
## built["exit"].player_exited.connect(_on_exit)
## [/codeblock]

## Hazard id -> script, so rooms.json legend ids map to behaviour.
const HAZARDS: Dictionary = {
	"spikes": preload("res://src/gameplay/rooms/hazards/spike_trap.gd"),
	"barrel_rack": preload("res://src/gameplay/rooms/hazards/barrel_rack.gd"),
	"mould": preload("res://src/gameplay/rooms/hazards/mould_patch.gd"),
}
const LIGHT_SCRIPT: GDScript = preload("res://src/gameplay/rooms/room_light.gd")
const WATER_SCRIPT: GDScript = preload("res://src/gameplay/rooms/room_water.gd")

var _tiles: RoomTileset
var _hazards: Dictionary
var _act: int
var _elite: bool
var _ctx: HazardContext
## Hazard id substitutions (Ember Wedding: mould -> ember).
var hazard_swaps: Dictionary = {}
## balance.rooms.lights.
var light_params: Dictionary = {}
## Wading speed multiplier for water zones.
var water_speed_mult: float = 1.0
## Seconds between neighbouring spike traps' cycles.
var spike_phase_step: float = 0.0


func _init(tiles: RoomTileset, hazard_section: Dictionary, act: int, elite: bool, ctx: HazardContext) -> void:
	_tiles = tiles
	_hazards = hazard_section
	_act = act
	_elite = elite
	_ctx = ctx


## Builds the room under [param root]. Returns {"solid", "oneway", "decor":
## TileMapLayer, "entry", "exit": RoomDoor or null, "hazards": Array[RoomHazard],
## "markers": [{"pos": Vector2, "group", "kind"}], "lights": Array[Node2D]}.
func build(layout: RoomLayout, root: Node2D) -> Dictionary:
	_ctx.layout = layout
	_ctx.tiles = _tiles
	var solid: TileMapLayer = _layer(root, "Solid", 0)
	var oneway: TileMapLayer = _layer(root, "OneWay", 0)
	var decor: TileMapLayer = _layer(root, "Decor", 1)
	decor.collision_enabled = false
	_paint_tiles(layout, solid, oneway)
	_paint_decor(layout, decor)
	var water: Node2D = WATER_SCRIPT.new()
	water.name = "Water"
	root.add_child(water)
	water.call("setup", layout, water_speed_mult)
	_add_bounds(layout, root)
	var out: Dictionary = {"solid": solid, "oneway": oneway, "decor": decor, "entry": null, "exit": null,
		"hazards": [] as Array[RoomHazard], "markers": [] as Array[Dictionary], "lights": [] as Array[Node2D]}
	if not layout.entry_cells.is_empty():
		out["entry"] = _door(root, "EntryDoor", layout.entry_cells, false)
	if not layout.exit_cells.is_empty():
		out["exit"] = _door(root, "ExitDoor", layout.exit_cells, true)
	var hz_root := Node2D.new()
	hz_root.name = "Hazards"
	root.add_child(hz_root)
	var spike_index: int = 0
	for h: Dictionary in layout.hazards:
		var id: String = str(hazard_swaps.get(h["hazard_id"], h["hazard_id"]))
		var script_id: String = "mould" if id == "ember" else id
		if not HAZARDS.has(script_id):
			push_warning("RoomBuilder: unknown hazard '%s' in %s" % [id, layout.id])
			continue
		var node: RoomHazard = (HAZARDS[script_id] as GDScript).new()
		node.name = "%s_%d" % [id, hz_root.get_child_count()]
		if node is SpikeTrap:
			(node as SpikeTrap).phase_offset = spike_phase_step * spike_index
			spike_index += 1
		hz_root.add_child(node)
		var cells: Array[Vector2i] = []
		cells.assign(h["cells"])
		node.setup(HazardRules.new(_hazards, id, _act, _elite), _ctx, cells)
		(out["hazards"] as Array[RoomHazard]).append(node)
	var lights_root := Node2D.new()
	lights_root.name = "Lights"
	root.add_child(lights_root)
	for l: Dictionary in layout.lights:
		var light: Node2D = LIGHT_SCRIPT.new()
		lights_root.add_child(light)
		light.call("setup", _tiles.region(RoomTileset.DECOR["candle"]), layout.cell_px(l["cell"]), light_params.get(l["light_id"], {}), _ctx.cosmetic)
		(out["lights"] as Array[Node2D]).append(light)
	var spawns := Node2D.new()
	spawns.name = "Spawns"
	root.add_child(spawns)
	for m: Dictionary in layout.spawn_markers:
		var marker := Marker2D.new()
		marker.position = layout.feet_px(m["cell"])
		marker.set_meta(&"kind", m["kind"])
		marker.set_meta(&"group", m["group"])
		spawns.add_child(marker)
		(out["markers"] as Array[Dictionary]).append({"pos": marker.position, "group": m["group"], "kind": m["kind"]})
	return out


func _layer(root: Node2D, layer_name: String, z: int) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = layer_name
	l.tile_set = _tiles.tileset
	l.z_index = z
	root.add_child(l)
	return l


## Solid cells: with a blob terrain set every cell takes the tile of its
## 8-neighbour mask; otherwise a lit top variant where open above, a fill
## elsewhere, and the row 3 edge pieces when the atlas has them. Row -1 and
## rows H and H + 1 repeat the stone so the 8 px camera band and the bottom of
## water channels read as stone (cells outside the grid count as solid, so
## they meet the room without a seam). One-way runs get end caps.
func _paint_tiles(layout: RoomLayout, solid: TileMapLayer, oneway: TileMapLayer) -> void:
	for cell: Vector2i in layout.cells:
		match layout.cells[cell]:
			RoomLayout.TILE_SOLID:
				solid.set_cell(cell, RoomTileset.SOURCE_ID, solid_coords(layout, cell, _tiles.has_edges, _tiles.blob))
			RoomLayout.TILE_ONEWAY:
				var left: bool = not layout.is_oneway(cell + Vector2i.LEFT)
				var right: bool = not layout.is_oneway(cell + Vector2i.RIGHT)
				var coords: Vector2i = RoomTileset.ONEWAY_MID
				if left and not right:
					coords = RoomTileset.ONEWAY_LEFT
				elif right and not left:
					coords = RoomTileset.ONEWAY_RIGHT
				oneway.set_cell(cell, RoomTileset.SOURCE_ID, coords)
	for x: int in range(-1, layout.width + 1):
		for y: int in [-1, layout.height, layout.height + 1]:
			solid.set_cell(Vector2i(x, y), RoomTileset.SOURCE_ID, band_coords(layout, Vector2i(x, y), _tiles.blob))


## Atlas coordinates for a stone cell outside the grid (the camera band above
## row 0 and the bedrock below the last row). With [param blob] it follows the
## room's openings (a gap in the ceiling row shows an underside above it);
## without, a fill variant.
static func band_coords(layout: RoomLayout, cell: Vector2i, blob: BlobTerrain = null) -> Vector2i:
	var v: int = RoomPalette.hash3(cell.x, 99, 3) % RoomTileset.COLS
	if cell.y > layout.height:
		v = (v + 3) % RoomTileset.COLS
	if blob == null:
		return Vector2i(v, RoomTileset.ROW_FILL)
	return blob.lookup(BlobTerrain.mask_at(cell, layout.is_solid), v)


## Atlas coordinates for the solid [param cell]. With [param blob] (the biome
## ships the 47-tile set) the tile is looked up by the cell's reduced
## 8-neighbour mask. Otherwise a lit top variant where open above, a fill
## variant elsewhere, and with [param edges] (the atlas has row 3) the exposed
## ends of a ledge get caps, open side faces get a shadowed face and open
## undersides get the ceiling pieces. Cells outside the grid count as solid,
## so the room's outer walls never show an edge to the void.
static func solid_coords(layout: RoomLayout, cell: Vector2i, edges: bool, blob: BlobTerrain = null) -> Vector2i:
	var v: int = RoomPalette.hash3(cell.x, cell.y, 1) % RoomTileset.COLS
	if blob != null:
		return blob.lookup(BlobTerrain.mask_at(cell, layout.is_solid), v)
	var top: bool = not layout.is_solid(cell + Vector2i.UP) and cell.y > 0
	var plain := Vector2i(v, RoomTileset.ROW_TOP if top else RoomTileset.ROW_FILL)
	if not edges:
		return plain
	var open_l: bool = not layout.is_solid(cell + Vector2i.LEFT)
	var open_r: bool = not layout.is_solid(cell + Vector2i.RIGHT)
	if top:
		if open_l and open_r:
			return RoomTileset.EDGE_TOP_SINGLE
		if open_l:
			return RoomTileset.EDGE_TOP_LEFT
		if open_r:
			return RoomTileset.EDGE_TOP_RIGHT
		return plain
	var open_below: bool = not layout.is_solid(cell + Vector2i.DOWN)
	if open_below:
		if open_l and not open_r:
			return RoomTileset.EDGE_CEILING_LEFT
		if open_r and not open_l:
			return RoomTileset.EDGE_CEILING_RIGHT
		return RoomTileset.EDGE_CEILING
	if open_l:
		return RoomTileset.EDGE_FACE_LEFT
	if open_r:
		return RoomTileset.EDGE_FACE_RIGHT
	return plain


func _paint_decor(layout: RoomLayout, decor: TileMapLayer) -> void:
	for d: Dictionary in layout.decor:
		var id: String = d["decor_id"]
		if RoomTileset.DECOR.has(id):
			decor.set_cell(d["cell"], RoomTileset.SOURCE_ID, RoomTileset.DECOR[id])


## Solid walls beyond both ends of the grid, so nothing leaves the room even
## through an open door before the exit trigger fires.
func _add_bounds(layout: RoomLayout, root: Node2D) -> void:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = PhysicsLayers.WORLD_SOLID
	body.collision_mask = 0
	var h: float = float((layout.height + 4) * RoomLayout.TILE_PX)
	for x: float in [-RoomLayout.TILE_PX * 2.0, float((layout.width + 2) * RoomLayout.TILE_PX)]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(RoomLayout.TILE_PX * 2.0, h)
		shape.shape = box
		shape.position = Vector2(x, h * 0.5 - RoomLayout.TILE_PX * 2.0)
		body.add_child(shape)
	root.add_child(body)


func _door(root: Node2D, door_name: String, cells: Array[Vector2i], exit: bool) -> RoomDoor:
	var door := RoomDoor.new()
	door.name = door_name
	door.z_index = -1
	root.add_child(door)
	door.setup(cells, exit, -1 if cells[0].x == 0 else 1)
	return door
