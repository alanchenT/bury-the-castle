local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local DamageEvent = require("@Core/Game/DamageEvent")
local Bomb = require("./Bomb")
local FragBombExplosion = require("@Shared/Entities/FragBombExplosion")
local ReplicateLocalEntity = require("@Core/ReplicateLocalEntity")

type Projectile = Projectile.Projectile
type DamageProperties = DamageEvent.DamageProperties

export type FragBombDefinition = Bomb.BombDefinition & {
	Frags: FragBombExplosion.FragBombExplosionDefinition,
}

local function spawnFrags(self: Projectile): ()
	local definition = self.Definition :: FragBombDefinition

	local explosion = FragBombExplosion.new({
		Definition = definition.Frags,
		Spawner = self,
		CFrame = CFrame.new(self.CFrame.Position, self.CFrame.Position + self:GetVelocity()),
	})
	Simulation.Insert(explosion)

	ReplicateLocalEntity.SendAll(explosion)
end

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
		spawnFrags(self)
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
