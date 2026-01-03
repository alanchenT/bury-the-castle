local types = require("./types")
local world = require("./world")
local world_model = require("./world_model")

type EntityId = types.EntityId
type Entity = types.Entity

export type HitCallback = (query_result: QueryResult) -> ()

export type QueryResult = {
	entity: Entity,
	distance: number,
	hit_parts: { BasePart },
}

export type QueryResults = {
	[EntityId]: QueryResult,
}

local function is_point_in_part(point: Vector3, part: BasePart)
	local p = part.CFrame:PointToObjectSpace(point)
	local s = part.Size / 2
	return (p.X >= -s.X and p.X <= s.X) and (p.Y >= -s.Y and p.Y <= s.Y) and (p.Z >= -s.Z and p.Z <= s.Z)
end

local function entity_id_from_part(part: BasePart): EntityId?
	local model_ancestor = part:FindFirstAncestorWhichIsA("Model")

	if not model_ancestor then
		return nil
	end

	return model_ancestor:GetAttribute("entity_id") :: EntityId?
end

-- A value of math.huge means the entity was not visible
local function create_query_results(parts: { BasePart }): QueryResults
	local results = {}

	for i, part in parts do
		local entity_id = entity_id_from_part(part)

		if not entity_id then
			continue
		end

		local entity = world.from_net_id(entity_id)

		if not entity then
			continue
		end

		if not results[entity_id] then
			results[entity_id] = {
				entity = entity,
				distance = math.huge,
				hit_parts = { part },
			}
		else
			table.insert(results[entity_id].hit_parts, part)
		end
	end

	return results
end

local function check_line_of_sight_to_entity(
	entity: any,
	position: Vector3,
	length: number,
	target_part: BasePart,
	raycast_params: RaycastParams,
	total_distance: number?
): (RaycastResult?, number?)
	local direction = (target_part.Position - position).Unit
	local raycast_result = workspace:Raycast(position, direction * length, raycast_params)

	if raycast_result == nil then -- It's not actually there?
		return nil, nil
	end

	local hit_entity_id = entity_id_from_part(raycast_result.Instance)
	if hit_entity_id == nil then -- Not an entity (i.e. map geometry)
		return nil, nil
	end

	local current_distance = total_distance or 0

	-- Not the right entity. For now, we will ignore them and keep casting
	if hit_entity_id ~= entity.id then
		local hit_entity = world.from_net_id(hit_entity_id)
		local model = world_model.get_model(hit_entity)

		if model then
			raycast_params:AddToFilter(model.instance)
		end

		return check_line_of_sight_to_entity(
			entity,
			raycast_result.Position,
			length - raycast_result.Distance,
			target_part,
			raycast_params,
			current_distance
		)
	end

	current_distance += raycast_result.Distance

	return raycast_result, current_distance
end

local query = {
	entity_id_from_part = entity_id_from_part,
}

function query.entity_from_part(part: BasePart): Entity?
	local id = entity_id_from_part(part)

	if id == nil then
		return nil
	end

	return world.from_net_id(id)
end

function query.sphere(params: {
	position: Vector3,
	radius: number,
	overlap_params: OverlapParams?,
	callback: HitCallback?,
}): QueryResults
	local results = workspace:GetPartBoundsInRadius(params.position, params.radius, params.overlap_params)

	local los_raycast_params = RaycastParams.new()
	los_raycast_params.FilterType = Enum.RaycastFilterType.Exclude

	los_raycast_params.FilterDescendantsInstances = if params.overlap_params
		then params.overlap_params.FilterDescendantsInstances
		else {}

	local query_results = create_query_results(results)

	for entity_id, result in query_results do
		for i, part in result.hit_parts do
			if is_point_in_part(params.position, part) then -- We're directly inside of the entity
				result.distance = 0
				break
			end

			local raycast_result, distance =
				check_line_of_sight_to_entity(result.entity, params.position, params.radius, part, los_raycast_params)

			-- We found a shorter distance
			if (raycast_result and distance) and distance < result.distance then
				result.distance = distance
			end
		end
	end

	if params.callback then
		for entity_id, result in query_results do
			params.callback(result)
		end
	end

	return query_results
end

function query.box(params: {
	cframe: CFrame,
	size: Vector3,
	los_position: Vector3?,
	los_max_distance: number?,
	overlap_params: OverlapParams?,
	callback: HitCallback?,
}): QueryResults
	local results = workspace:GetPartBoundsInBox(params.cframe, params.size, params.overlap_params)

	local los_raycast_params = RaycastParams.new()
	los_raycast_params.FilterType = Enum.RaycastFilterType.Exclude

	los_raycast_params.FilterDescendantsInstances = if params.overlap_params
		then params.overlap_params.FilterDescendantsInstances
		else {}

	local query_results = create_query_results(results)

	local center = params.los_position or params.cframe.Position
	local los_distance = params.los_max_distance or Vector3.max(params.size).X

	for entity_id, result in query_results do
		for i, part in result.hit_parts do
			if is_point_in_part(center, part) then -- We're directly inside of the entity
				result.distance = 0
				break
			end

			local raycast_result, distance =
				check_line_of_sight_to_entity(result.entity, center, los_distance, part, los_raycast_params)

			-- We found a shorter distance
			if (raycast_result and distance) and distance < result.distance then
				result.distance = distance
			end
		end
	end

	if params.callback then
		for entity_id, result in query_results do
			params.callback(result)
		end
	end

	return query_results
end

return query
