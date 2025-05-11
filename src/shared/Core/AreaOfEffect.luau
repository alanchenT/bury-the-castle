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
	raycastParams: RaycastParams
): RaycastResult?
	if not entity.WorldModel then
		return nil
	end

	local direction = (entity.WorldModel:GetPivot().Position - position).Unit
	local raycastResult = workspace:Raycast(position, direction * length, raycastParams)

	if not raycastResult then -- It's not actually there?
		return nil
	end

	-- Not an entity / wrong entity
	if Simulation.GetEntityIdFromPart(raycastResult.Instance :: BasePart) ~= entity.Id then
		return nil
	end

	return raycastResult
end

local AreaOfEffect = {}

function AreaOfEffect.Sphere(
	position: Vector3,
	radius: number,
	overlapParams: OverlapParams,
	callback: HitCallback?
): ()
	local results = workspace:GetPartBoundsInRadius(position, radius, overlapParams)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = overlapParams.FilterDescendantsInstances

	local hitEntities = getHitEntities(results)
	local distances = createDistanceTable(hitEntities)

	-- Compute distances
	for entityId, parts in hitEntities do
		local entity = Simulation.FromId(entityId)

		for i, part in parts do
			if isPointInPart(position, part) then -- We're directly inside of the entity
				distances[entityId] = 0
				break
			end

			if not entity.WorldModel then
				break
			end

			local raycastResult = checkLineOfSightToEntity(entity, position, radius, raycastParams)

			if raycastResult and raycastResult.Distance < distances[entityId] then
				distances[entityId] = raycastResult.Distance
			end
		end

		-- This means our entity is invalid!
		if distances[entityId] == math.huge then
			distances[entityId] = nil
			hitEntities[entityId] = nil
		end
	end

	if callback then
		for entityId in distances do
			callback(Simulation.FromId(entityId), distances[entityId], hitEntities[entityId])
		end
	end

	VisualDebug.Sphere(position, radius)
end

return AreaOfEffect
