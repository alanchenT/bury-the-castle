--!native

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")

local VisualDebug = require("@Utilities/VisualDebug")

type Entity = Types.Entity

export type HitEntities = {
	[number]: { BasePart },
}

export type HitCallback = (entity: Entity, distance: number, hitParts: { BasePart }) -> ()

local function isPointInPart(point: Vector3, part: BasePart)
	local p = part.CFrame:PointToObjectSpace(point)
	local s = part.Size / 2
	return (p.X >= -s.X and p.X <= s.X) and (p.Y >= -s.Y and p.Y <= s.Y) and (p.Z >= -s.Z and p.Z <= s.Z)
end

local function getHitEntities(parts: { BasePart }): HitEntities
	local hitEntities = {}

	for i, hitPart in parts do
		local entityId = Simulation.GetEntityIdFromPart(hitPart)

		if not entityId then
			continue
		end

		if not hitEntities[entityId] then
			hitEntities[entityId] = {}
		end

		table.insert(hitEntities[entityId], hitPart)
	end

	return hitEntities
end

-- A value of math.huge means the entity was not visible
local function createDistanceTable(hitEntities: HitEntities): { [number]: number }
	local distances = {}

	for entityId in hitEntities do
		distances[entityId] = math.huge
	end

	return distances
end

local function checkLineOfSightToEntity(
	entity: Entity,
	position: Vector3,
	length: number,
	targetPart: BasePart,
	raycastParams: RaycastParams,
	totalDistance: number?
): (RaycastResult?, number?)
	local worldModel = entity.WorldModel
	if not worldModel then
		return nil, nil
	end

	local direction = (targetPart.Position - position).Unit
	local raycastResult = workspace:Raycast(position, direction * length, raycastParams)

	if not raycastResult then -- It's not actually there?
		return nil, nil
	end

	local entityId = Simulation.GetEntityIdFromPart(raycastResult.Instance :: BasePart)
	if entityId == nil then -- Not an entity (i.e. map geometry)
		return nil, nil
	end

	local currentDistance = totalDistance or 0

	-- Not the right entity. For now, we will ignore them and keep casting
	if entityId ~= entity.Id then
		local hitEntity = Simulation.FromId(entityId)

		local newRaycastParams = RaycastParams.new()
		newRaycastParams.FilterDescendantsInstances = raycastParams.FilterDescendantsInstances
		if hitEntity.WorldModel then
			newRaycastParams:AddToFilter(hitEntity.WorldModel)
		end

		return checkLineOfSightToEntity(
			entity,
			raycastResult.Position,
			length - raycastResult.Distance,
			targetPart,
			newRaycastParams,
			currentDistance
		)
	end

	currentDistance += raycastResult.Distance

	return raycastResult, currentDistance
end

local AreaOfEffect = {}

function AreaOfEffect.Sphere(
	position: Vector3,
	radius: number,
	overlapParams: OverlapParams,
	callback: HitCallback?,
	debugMode: true?
): { [number]: number }
	local results = workspace:GetPartBoundsInRadius(position, radius, overlapParams)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = overlapParams.FilterDescendantsInstances

	local hitEntities = getHitEntities(results)
	local distances = createDistanceTable(hitEntities)

	-- Compute distances
	for entityId, parts in hitEntities do
		local entity = Simulation.FromId(entityId)

		if not entity then
			hitEntities[entityId] = nil -- Remove invalid entity
			distances[entityId] = nil
			continue
		end

		if not entity.WorldModel then
			break
		end

		for i, part in parts do
			if isPointInPart(position, part) then -- We're directly inside of the entity
				distances[entityId] = 0
				break
			end

			local raycastResult, distance = checkLineOfSightToEntity(entity, position, radius, part, raycastParams)

			if (raycastResult and distance) and distance < distances[entityId] then
				distances[entityId] = distance
			end
		end

		-- This means our entity is invalid!
		-- if distances[entityId] == math.huge then
		-- 	distances[entityId] = nil
		-- 	hitEntities[entityId] = nil
		-- end
	end

	if callback then
		for entityId in distances do
			callback(Simulation.FromId(entityId), distances[entityId], hitEntities[entityId])
		end
	end

	if debugMode then
		VisualDebug.Sphere(position, radius, 1)
	end

	return distances
end

return AreaOfEffect
