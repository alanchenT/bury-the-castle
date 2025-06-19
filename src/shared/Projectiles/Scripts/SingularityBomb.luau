local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local DamageEvent = require("@Core/Game/DamageEvent")
local Bomb = require("./Bomb")
local Singularity = require("@Shared/Entities/Singularity")

type Projectile = Projectile.Projectile
type DamageProperties = DamageEvent.DamageProperties

export type SingularityBombDefinition = Bomb.BombDefinition & {
	Singularity: {
		PullStrength: number,
		PullRadius: number,
		Lifetime: number,
	},
}

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
		local definition = self.Definition :: SingularityBombDefinition

		local singularity = Singularity.new({
			Definition = definition.Singularity,
			Spawner = self,
			CFrame = CFrame.new(self.CFrame.Position, self.CFrame.Position + self:GetVelocity()),
		})
		Simulation.Insert(singularity)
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
