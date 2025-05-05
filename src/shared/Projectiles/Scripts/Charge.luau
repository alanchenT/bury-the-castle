local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Globals = require("@Shared/Globals")

local effectEvent = Network.Event("Effect")

type Projectile = Projectile.Projectile

return function(self: Projectile): Projectile
	local definition = self.Definition

	return self
end
