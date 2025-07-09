local Types = require("@Types")

type Team = Types.Team

export type SpawnRegionConstructorParams = {
	WorldModel: Model, -- A model containing a rectangular prism
	Team: Team,
	MinimumDistanceBetweenSpawns: number?,
}

local DEFAULT_RADIUS = 4
local MAX_SAMPLES = 30

local SpawnRegion = {}
SpawnRegion.__index = SpawnRegion

type Fields = {
	Team: Team,
	WorldModel: Model,
	Bounds: Vector3,
	MinimumDistanceBetweenSpawns: number,
	CellSize: number,

	RandomSpawnPositions: { Vector3 },
	OccupiedSpawnPositions: { [number]: thread },
}

export type SpawnRegion = setmetatable<Fields, { __index: typeof(SpawnRegion) }>

function SpawnRegion.IsRandomPositionValid(
	self: SpawnRegion,
	candidate: Vector3,
	grid: { { number } },
	points: { Vector3 }
): boolean
	-- Out of bounds check
	if candidate.X < 0 or candidate.X > self.Bounds.X or candidate.Z < 0 or candidate.Z > self.Bounds.Z then
		return false
	end

	local cellX = math.floor(candidate.X / self.CellSize)
	local cellZ = math.floor(candidate.Z / self.CellSize)

	local searchStartX = math.max(1, cellX - 2)
	local searchEndX = math.min(cellX + 2, #grid)
	local searchStartZ = math.max(1, cellZ - 2)
	local searchEndZ = math.min(cellZ + 2, #grid[1])

	for z = searchStartZ, searchEndZ do
		for x = searchStartX, searchEndX do
			local pointIndex = grid[x][z]
			if pointIndex then
				local diff = candidate - points[pointIndex]
				local magnitude = diff.X * diff.X + diff.Z * diff.Z

				if magnitude < self.MinimumDistanceBetweenSpawns * self.MinimumDistanceBetweenSpawns then
					return false
				end
			end
		end
	end

	return true
end

function SpawnRegion.SamplePositions(self: SpawnRegion): ()
	local grid = {}
	local sizeZ = math.ceil(self.Bounds.Z / self.CellSize)
	local sizeX = math.ceil(self.Bounds.X / self.CellSize)

	for i = 1, sizeX do
		table.insert(grid, table.create(sizeZ, 0))
	end

	local points: { Vector3 } = {}
	local spawnPoints: { Vector3 } = {}

	table.insert(spawnPoints, self.Bounds / 2)

	while #spawnPoints > 0 do
		local spawnIndex = math.random(1, #spawnPoints)
		local spawnCenter = spawnPoints[spawnIndex]
		local candidateAccepted = false

		for i = 1, MAX_SAMPLES do
			local angle = math.random() * math.pi * 2
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))

			local candidate = spawnCenter
				+ direction * math.random(self.MinimumDistanceBetweenSpawns, 2 * self.MinimumDistanceBetweenSpawns)

			if self:IsRandomPositionValid(candidate, grid, points) then
				table.insert(points, candidate)
				table.insert(spawnPoints, candidate)

				local cellX = math.floor(candidate.X / self.CellSize)
				local cellZ = math.floor(candidate.Z / self.CellSize)
				grid[cellX][cellZ] = #points

				candidateAccepted = true
				break
			end
		end

		if not candidateAccepted then
			table.remove(spawnPoints, spawnIndex)
		end
	end

	self.RandomSpawnPositions = points
end

function SpawnRegion.SetBounds(self: SpawnRegion, bounds: Vector3): ()
	self.Bounds = bounds
	self.CellSize = self.MinimumDistanceBetweenSpawns / math.sqrt(2)
end

function SpawnRegion.GetRandomSpawnPosition(self: SpawnRegion, model: Model): Vector3
	local position = self.RandomSpawnPositions[#self.RandomSpawnPositions] or self.Bounds / 2

	local modelBounds = model:GetExtentsSize()
	local sizeY = modelBounds.Y / 2

	return Vector3.new(position.X, sizeY, position.Z)
end

local function new(params: SpawnRegionConstructorParams)
	local self = {
		Team = params.Team,
		WorldModel = params.WorldModel,
		MinimumDistanceBetweenSpawns = params.MinimumDistanceBetweenSpawns or DEFAULT_RADIUS,
		RandomSpawnPositions = {},
		OccupiedSpawnPositions = {},
	} :: Fields
	setmetatable(self, SpawnRegion)

	self:SetBounds(params.WorldModel:GetExtentsSize())

	return self
end

return {
	new = new,
}
