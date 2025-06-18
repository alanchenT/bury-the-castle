local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local DamageEvent = require("@Core/Game/DamageEvent")
local AreaOfEffect = require("@Core/AreaOfEffect")
local Bomb = require("./Bomb")

type Projectile = Projectile.Projectile
type DamageProperties = DamageEvent.DamageProperties

export type SingularityBombDefinition = Bomb.BombDefinition & {
	PullStrength: number,
	PullRadius: number,
}

local function postUpdate(self: Projectile): ()
	if self.Values.Fuse == 0 then
	end
end

local function new(self: Projectile): Projectile
	Bomb.new(self)

	self.Values.Targets = {}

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
