local RunContext = require("@Shared/RunContext")
local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local AreaOfEffect = require("@Core/AreaOfEffect")
local Entity = require("@Core/Simulation/Entity")
local Network = require("@Network/Network")
local EffectVariants = require("@Shared/Effects/EffectVariants")
local Globals = require("@Shared/Globals")

local p = require("@Network/Protocol")

local effectEvent = Network.Event("Effect")

type Projectile = Projectile.Projectile

export type BalloonDefinition = Projectile.ProjectileDefinition & {
	MaxHealth: number,
	Length: number,
	Lifetime: number?,
}

local LIFETIME = 15

local protocol = p.build(p.table({
	Values = p.table({
		AttachedTo = p.u16,
	}),
}))

local Balloon = Entity.RegisterChildClass("Projectile", {
	ClassName = "Balloon",
	Protocol = protocol,
})

local function createRopeConstraint(projectile: Projectile, target: Projectile): RopeConstraint
	local definition = projectile.Definition :: BalloonDefinition

	local ropeConstraint = Instance.new("RopeConstraint")
	ropeConstraint.Attachment0 = projectile:GetMainAttachment()
	ropeConstraint.Attachment1 = target:GetMainAttachment()
	ropeConstraint.Length = definition.Length
	ropeConstraint.Restitution = 0.5
	ropeConstraint.Visible = true
	ropeConstraint.Name = tostring(target.Id)
	ropeConstraint.Parent = projectile.PrimaryPart

	return ropeConstraint
end

local function getLiftForce(self: Projectile, targetId: number): Vector3
	local projectile = Simulation.FromId(targetId) :: Projectile

	if not projectile then
		return Vector3.zero
	end

	local velocity = projectile:GetVelocity()
	local balloonVelocity = self:GetVelocity()

	return Vector3.new(
		(velocity.X + balloonVelocity.X) / 2,
		projectile.PrimaryPart.AssemblyMass * workspace.Gravity / 2,
		(velocity.Z + balloonVelocity.Z) / 2
	)
end

local function pop(self: Projectile): ()
	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = CFrame.new(self.CFrame.Position),
			Scale = 6, -- Yeah, it still looks terrible
			Variant = EffectVariants.Explosion.BalloonPop,
		},
	})
end

local function attachToProjectile(self: Projectile, other: Projectile): ()
	createRopeConstraint(self, other)

	other.WorldModel.Destroying:Connect(function()
		if self.Values.Health <= 0 then
			return
		end

		pop(self)
		Simulation.Remove(self)
	end)

	Projectile.SetVectorForce(self.PrimaryPart, "Lift", getLiftForce(self, other.Id))

	self.PrimaryPart.EnableFluidForces = true
	-- other.PrimaryPart.EnableFluidForces = true
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	-- Hit the ground, so begin dying
	if not entityId then
		self.Values.HealthDrainActive = true
		return
	end
end

local function clientUpdate(self: Projectile): ()
	-- Create rope visual
	if self.Values.AttachedTo ~= -1 and not self.PrimaryPart:FindFirstChild(tostring(self.Values.AttachedTo)) then
		local targetEntity = Simulation.FromId(self.Values.AttachedTo :: number)

		if not targetEntity then
			return
		end

		createRopeConstraint(self, targetEntity :: Projectile)
	end
end

local function update(self: Projectile): ()
	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude

	if self.Values.AttachedTo ~= -1 then
		Projectile.SetVectorForce(self.PrimaryPart, "Lift", getLiftForce(self, self.Values.AttachedTo :: number))
		return
	end

	local definition = self.Definition :: BalloonDefinition

	AreaOfEffect.Sphere(
		self.CFrame.Position,
		definition.Length,
		overlapParams,
		function(entity: any, distance: number, hitParts: { BasePart })
			if self.Values.AttachedTo ~= -1 then
				return
			end

			if not entity.Classes.Projectile then
				return
			end

			local projectile = entity :: Projectile

			if entity.Name == "Balloon" then
				return
			end

			attachToProjectile(self, projectile)

			self.Values.AttachedTo = entity.Id
			self.Values.HealthDrainActive = true
		end
	)
end

local function postUpdate(self: Projectile): ()
	if self.Values.HealthDrainActive then
		self.Values.Health -= (self.Values.MaxHealth / LIFETIME) * Globals.DELTA_TIME
	end

	if self.Values.Health <= 0 then
		pop(self)
		Simulation.Remove(self)
	end
end

local function new(self: Projectile): Projectile
	local definition = self.Definition :: BalloonDefinition

	self.Values.Health = definition.MaxHealth
	self.Values.MaxHealth = definition.MaxHealth

	self.Values.HealthDrainActive = false
	self.Values.AttachedTo = -1

	if RunContext.IsServer then
		self.OnUpdate:Connect(function()
			update(self)
		end)

		self.OnPostUpdate:Connect(function()
			postUpdate(self)
		end)

		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)
	end

	self.ClientUpdate = clientUpdate

	setmetatable(self, Balloon)
	return self
end

return {
	new = new,
}
