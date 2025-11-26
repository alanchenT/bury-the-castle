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

	local cellX = math.ceil(candidate.X / self.CellSize)
	local cellZ = math.ceil(candidate.Z / self.CellSize)

	local searchStartX = math.max(1, cellX - 2)
	local searchEndX = math.min(cellX + 2, #grid)
	local searchStartZ = math.max(1, cellZ - 2)
	local searchEndZ = math.min(cellZ + 2, #grid[1])

	for z = searchStartZ, searchEndZ do
		for x = searchStartX, searchEndX do
			local pointIndex = grid[x][z]

			if pointIndex > 0 then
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

-- Poisson disc sampling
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

				local cellX = math.ceil(candidate.X / self.CellSize)
				local cellZ = math.ceil(candidate.Z / self.CellSize)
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

function SpawnRegion.GetRandomSpawnCFrame(self: SpawnRegion, model: Model): CFrame
	local position = if #self.RandomSpawnPositions > 0
		then self.RandomSpawnPositions[math.random(1, #self.RandomSpawnPositions)]
		else self.Bounds / 2

	local modelBounds = model:GetExtentsSize()
	local sizeY = modelBounds.Y / 2

	local worldCFrame = self.WorldModel:GetPivot()
	local offsetCFrame = worldCFrame * CFrame.new(-self.Bounds.X / 2, 0, -self.Bounds.Z / 2)
	return offsetCFrame * CFrame.new(position.X, sizeY, position.Z)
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
	self:SamplePositions()

	return self
end

return {
	new = new,
}
