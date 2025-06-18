local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local DamageEvent = require("@Core/Game/DamageEvent")
local AreaOfEffect = require("@Core/AreaOfEffect")
local Bomb = require("./Bomb")

type Projectile = Projectile.Projectile
type DamageProperties = DamageEvent.DamageProperties

export type MagneticBombDefinition = Bomb.BombDefinition & {
	MaxDistance: number,
}

local function createMagneticForce(self: Projectile, other: Projectile, repulsive: true?): ()
	local lineForce = Instance.new("LineForce")
	lineForce.Attachment1 = self:GetMainAttachment()
	lineForce.Attachment0 = other:GetMainAttachment()
	lineForce.ApplyAtCenterOfMass = true
	-- lineForce.InverseSquareLaw = true
	lineForce.MaxForce = 1000000
	-- lineForce.ReactionForceEnabled = true
	lineForce.Magnitude = other.PrimaryPart.AssemblyMass * workspace.Gravity

	if repulsive then
		lineForce.Magnitude *= -1
	end

	lineForce.Parent = self.PrimaryPart

	other.PrimaryPart.Destroying:Connect(function()
		self.Values.Targets[other.Id] = nil
		lineForce:Destroy()
	end)

	self.Values.Targets[other.Id] = lineForce
end

local function update(self: Projectile): ()
	local definition = self.Definition :: MagneticBombDefinition

	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)

	local entitiesInRange = AreaOfEffect.Sphere(self.CFrame.Position, definition.MaxDistance, overlapParams)

	for entityId in entitiesInRange do
		local entity = Simulation.FromId(entityId)
		if not entity.Classes.Projectile then
			continue
		end

		if self.Values.Targets[entityId] then
			continue
		end

		local projectile = entity :: Projectile

		-- Magnetic bombs repel each other
		if projectile.Name == "MagneticBomb" then
			createMagneticForce(self, projectile :: any, true)
			return
		end

		createMagneticForce(self, projectile :: any)
	end

	-- Remove things out of range
	for entityId in self.Values.Targets do
		if not entitiesInRange[entityId] then
			local lineForce = self.Values.Targets[entityId]
			lineForce:Destroy()
			self.Values.Targets[entityId] = nil
		end
	end
end

local function new(self: Projectile): Projectile
	Bomb.new(self)

	self.Values.Targets = {}

	if IS_SERVER then
		self.OnUpdate:Connect(function()
			update(self)
		end)
	end

	return self
end

return {
	new = new,
}
