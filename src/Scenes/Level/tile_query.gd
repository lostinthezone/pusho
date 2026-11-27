extends RefCounted

var layers: Array[TileMapLayer] = []


func at(point: Vector2) -> TileData:
	for layer in layers:
		var cell: Vector2i = layer.local_to_map(layer.to_local(point))
		var data: TileData = layer.get_cell_tile_data(cell)
		if data != null:
			return data
	return null


func blocks(point: Vector2, height: float) -> bool:
	var data: TileData = at(point)
	return data != null and float(data.get_custom_data("height")) > height


func hazardous(point: Vector2) -> bool:
	var data: TileData = at(point)
	return data != null and data.get_custom_data("hazard") == "pop"


func wind_at(point: Vector2) -> Vector2:
	var data: TileData = at(point)
	if data == null:
		return Vector2.ZERO
	return data.get_custom_data("wind")
