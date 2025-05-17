local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Bomb = require("./Bomb")

type Projectile = Projectile.Projectile

export type ClusterBombDefinition = Bomb.BombDefinition & {
	ClusterBombContents: {
		{
			Name: string,
			Count: number,
		}
	},
}

local MAX_ATTEMPTS = 50
local SHOTGUN_VELOCITY_THRESHOLD = 20

local rng = Random.new()

-- Pick random point in sphere
local function getChildSpawnOffset(radius: number)
	local offset: Vector3

	local attempts = MAX_ATTEMPTS

	while attempts > 0 do
		offset = Vector3.new(
			rng:NextNumber(-radius, radius),
			rng:NextNumber(-radius, radius),
			rng:NextNumber(-radius, radius)
		)

		if offset.Magnitude <= 1 then
			return offset
		end

		attempts -= 1
	end

	-- couldn't find a solution, so let's just normalize the last one:
	return offset.Unit
end

local function spawnBombs(self: Projectile): ()
	local definition = self.Definition :: ClusterBombDefinition

	local children = definition.ClusterBombContents

	local velocity = self:GetVelocity()
	local spawnRadius = self.WorldModel:GetExtentsSize().Z / 2

	local shouldOffsetSpawn = self:IsAirborne() or velocity.Magnitude > SHOTGUN_VELOCITY_THRESHOLD

	local center = self.CFrame.Position
	if shouldOffsetSpawn then
		center += spawnRadius * velocity.Unit
	end

	for i, child in children do
		for j = 1, child.Count do
			local projectile = Projectile.new({
				Name = child.Name,
				CreatorId = self.CreatorId,
			})

			Simulation.Insert(projectile)
			projectile:SetPosition(center + getChildSpawnOffset(spawnRadius))
		end
	end
end

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
		spawnBombs(self)
	end
end

local function new(self: Projectile): Projectile
	Bomb.new(self)

	if IS_SERVER then
		self.OnPostUpdate:Connect(function()
			postUpdate(self)
		end)
	end

	return self
end

return {
	new = new,
}
