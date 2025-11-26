local RunContext = require("@Shared/RunContext")
local Projectile = require("../Projectile")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local AreaOfEffect = require("@Core/AreaOfEffect")
local EffectVariants = require("@Shared/Effects/EffectVariants")
local Entity = require("@Core/Simulation/Entity")

local p = require("@Network/Protocol")

local effectEvent = Network.Event("Effect")

type Projectile = Projectile.Projectile

export type PrimerChargeDefinition = Projectile.ProjectileDefinition & {
	BlastRadius: number,
	Settings: { number },
}

local FUSE_PRIME_EFFECT_SCALE = 3

local FUSE_SETTINGS = {
	[1] = 5,
	[2] = 2,
	[3] = 0.2,
}

local protocol = p.build(p.table({
	Values = p.table({
		Mode = p.u8,
	}),
}))

local PrimerCharge = Entity.RegisterChildClass("Projectile", {
	ClassName = "PrimerCharge",
	Protocol = protocol,
})

local function primeFuse(self: Projectile, entity: any, distance: number, hitParts: { BasePart }): ()
	if not entity.Classes.Projectile then
		return
	end

	local values = entity.Values
	if not values.Fuse then
		return
	end

	-- Maybe? This one's fuse never ticks down, so I guess don't touch it?
	if values.Fuse == -1 then
		return
	end

	local definition = self.Definition :: PrimerChargeDefinition

	local mode = self.Values.Mode
	values.Fuse = definition.Settings[mode]

	effectEvent:FireAll({
		Name = "EntityWorldModelEffect",
		EffectData = {
			EntityId = entity.Id,
			Variant = EffectVariants.EntityWorldModelEffect.FusePrime,
			Scale = FUSE_PRIME_EFFECT_SCALE,
		},
	})
end

local function explode(self: Projectile): ()
	local position = self.CFrame.Position

	effectEvent:FireAll({
		Name = "Explosion",
		EffectData = {
			CFrame = CFrame.new(position, position + self:GetVelocity().Unit),
			Scale = 4,
			Variant = EffectVariants.Explosion.PrimerExplosion,
		},
	})

	local overlapParams = OverlapParams.new()
	overlapParams:AddToFilter(self.WorldModel)
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude

	local definition = self.Definition :: PrimerChargeDefinition

	AreaOfEffect.Sphere(
		position,
		definition.BlastRadius,
		overlapParams,
		function(entity: any, distance: number, hitParts: { BasePart })
			primeFuse(self, entity, distance, hitParts)
		end
	)

	Simulation.Remove(self)
end

local function touched(self: Projectile, part: BasePart): ()
	local entityId = Simulation.GetEntityIdFromPart(part)

	if not entityId then
		explode(self)
		return
	end

	local entity = Simulation.FromId(entityId)

	if entity.Classes.Character then
		-- Don't immediately explode on our creator
		if
			entity.PlayerId
			and self.PlayerId == entity.PlayerId
			and workspace:GetServerTimeNow() - self.CreationTime < 0.1
		then
			return
		end
	end

	-- Don't explode on this stuff
	if entity.Classes.Pickup then
		return
	end

	explode(self)
end

local function new(self: Projectile): Projectile
	self.Values.Mode = 3

	if RunContext.IsServer then
		self.Touched:Connect(function(part: BasePart)
			touched(self, part)
		end)
	end

	setmetatable(self, PrimerCharge)
	return self
end

return {
	new = new,

	FuseSettings = FUSE_SETTINGS,
}
