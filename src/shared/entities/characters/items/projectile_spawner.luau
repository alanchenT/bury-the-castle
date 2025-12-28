local character = require("../character")
local types = require("./types")

type Item = types.Identity

export type ProjectileSpawnResult = {
	position: Vector3,
	raycast_result: RaycastResult?,
	look_vector: Vector3,
}

local projectile_spawner = {}

function projectile_spawner.determine_spawn_position(self: Item, offset: Vector3?): ProjectileSpawnResult
	local result = {
		position = Vector3.zero,
		raycast_result = nil,
		look_vector = Vector3.xAxis,
	} :: ProjectileSpawnResult

	if self.owner == nil then
		return result
	end

	--local player_record = player_records.from_player_id(self.owner.owned_by)
	--local look_vector = player_record:look_vector()

	local look_vector = self.owner.look_vector
	result.look_vector = look_vector

	local character_position = self.owner.cframe.Position

	local spawn_offset = offset or Vector3.zero

	local bounding_box_z = 3
	local bounding_box = character.bounding_box(self.owner)
	if bounding_box then
		-- Add 1 to ensure the projectile center is a little in front of the bounding box
		bounding_box_z = (bounding_box.Size.Z / 2 + 1)

		if not offset then
			spawn_offset = Vector3.new(0, 0, -bounding_box_z)
		end
	end

	local character_cframe = CFrame.new(character_position, character_position + look_vector)
	local spawn_position = character_cframe * spawn_offset -- + velocity * velocityLatency

	local raycast_params = RaycastParams.new()
	raycast_params.CollisionGroup = "projectile"
	raycast_params:AddToFilter(self.owner.model.instance)

	local direction = (spawn_position + look_vector * 500 - character_position).Unit
	local raycast_result = workspace:Raycast(
		spawn_position - direction * 1.5 * bounding_box_z,
		direction * 2.5 * bounding_box_z,
		raycast_params
	)

	result.position = spawn_position
	result.raycast_result = raycast_result

	return result
end

return projectile_spawner
