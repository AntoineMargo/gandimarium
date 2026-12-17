extends Map
class_name Dimension

var portal_location: Vector4i = Vector4i(0, 0, 0, 0)

func find_ejection_spots(destination: Vector4i, amount: int) -> Array[Vector4i]:
	var result: Array[Vector4i] = []

	if amount <= 0:
		return result

	var pos: Vector4i = destination
	var direction: Vector4i = Vector4i(1, 0, 0, 0)
	var steps: int = 1

	while result.size() < amount:
		for _i in range(2):
			for _j in range(steps):
				pos += direction

				if not Global.world_manager.get_entity_at_pos(pos):
					result.append(pos)

					if result.size() >= amount:
						return result

			direction = Vector4i(-direction.y, direction.x, direction.z, 0)

		steps += 1

	return result

func destroy_self() -> void:
	var spots: Array[Vector4i] = find_ejection_spots(portal_location, creatures.size())
	for i in range(creatures.size() - 1, -1, -1):
		Global.world_manager.teleport(creatures[i], spots[i])
