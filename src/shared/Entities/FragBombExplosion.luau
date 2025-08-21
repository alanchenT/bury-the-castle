local RunContext = require("@Shared/RunContext")
local Simulation = require("@Core/Simulation/Simulation")
local Globals = require("@Shared/Globals")
local Entity = require("@Core/Simulation/Entity")
local AssetManager = require("@Shared/Assets/AssetManager")
local RandomTables = require("@Utilities/RandomTables")
local ObjectCache = require("@Utilities/ObjectCache")
local QueryParams = require("@Core/QueryParams")
local DamageEvent = require("@Core/Game/DamageEvent")
local GameEventTracker = require("@Core/Game/GameEventTracker")
local BulletWhiz = require("@Shared/Effects/BulletWhiz")

local p = require("@Network/Protocol")

type DamageProperties = DamageEvent.DamageProperties
type KnockbackProperties = DamageEvent.KnockbackProperties
type DamageEventParams = DamageEvent.DamageEventParams
type ObjectCache = ObjectCache.ObjectCache
type BulletWhizParams = BulletWhiz.BulletWhizParams

type FragStatus = {
	CFrame: CFrame,
	Finished: boolean,
	WorldModel: PVInstance?,
}

export type FragBombExplosionDefinition = {
	Lifetime: number,
	Count: number,
	Velocity: number,
	Spread: number,
	DamageProperties: DamageProperties,
	KnockbackProperties: KnockbackProperties?,
	BaseDamageProperties: DamageProperties,
}

export type FragBombExplosionConstructorParams = {
	CFrame: CFrame,
	Definition: FragBombExplosionDefinition,
	Spawner: any,
}

local protocol = p.build(p.table({
	CFrame = p.cframe,
	RandomSeed = p.u16,
	Definition = p.table({
		Lifetime = p.f32,
		Count = p.u8,
		Velocity = p.f32,
		Spread = p.f32,
	}),
}))

local fragCache = ObjectCache.new("FragBombExplosionFrags", AssetManager.GetModel("Frag"))

local playbackSpeedGenerator = Random.new()
local bulletWhizParams: BulletWhizParams = {
	Sound = "effects/frag_whiz",
	MaxDistance = 20,
	SoundModifier = function(sound: Sound, distance: number)
		sound.Volume = 0.25
		sound.PlaybackSpeed = playbackSpeedGenerator:NextNumber(0.2, 1.8)
	end,
}

local FragBombExplosion = {
	ClassName = "FragBombExplosion",
	IsLocal = true,

	Protocol = protocol,
}
FragBombExplosion.__index = FragBombExplosion

type Fields = {
	Lifetime: number,
	CFrame: CFrame,
	RandomSeed: number,

	FragList: { FragStatus },
	FinishedFrags: number,

	Definition: FragBombExplosionDefinition,
	Spawner: any,
}

export type FragBombExplosion = setmetatable<Fields, { __index: typeof(FragBombExplosion) }>

local function dealDamage(self: FragBombExplosion, entity: any): ()
	local position = self.CFrame.Position
	local definition = self.Definition

	local isBase = entity.ClassName == "Base"

	local damageParams = {
		Target = entity,
		Inflictor = self.Spawner,
		Attacker = Simulation.FromId(self.Spawner.OwnerId() :: number),

		DamageOrigin = position,

		DamageProperties = if isBase then definition.BaseDamageProperties else definition.DamageProperties,
		KnockbackProperties = definition.KnockbackProperties,
	} :: DamageEventParams

	local damageEvent = DamageEvent.new(damageParams)
	damageEvent:DealDamage()

	GameEventTracker.Damage(damageEvent)
end

local function initFragWorldModel(part: BasePart, cFrame: CFrame): ()
	part.CollisionGroup = "Projectile"
	part.CFrame = cFrame
	part.Transparency = 0

	local trail = part:FindFirstChild("Trail") :: Trail?
	if trail then
		trail.Enabled = true
		trail.Lifetime = 0.1
	end
end

function FragBombExplosion.Init(self: FragBombExplosion): ()
	self.Lifetime = self.Definition.Lifetime
	self.FragList = {}
	self.FinishedFrags = 0

	for i = 1, self.Definition.Count do
		local spreadDirection =
			CFrame.fromOrientation(0, 0, RandomTables.NextNumber("FragSpread", -math.pi / 2, math.pi / 2))

		local spreadAngle =
			CFrame.fromOrientation(RandomTables.NextNumber("SpreadAngle", 0, self.Definition.Spread), 0, 0)

		local lookVector = (self.CFrame * spreadDirection * spreadAngle).LookVector

		local fragStatus: FragStatus = {
			CFrame = CFrame.lookAt(self.CFrame.Position, self.CFrame.Position + lookVector),
			Finished = false,
		}

		if RunContext.IsClient then
			local worldModel = fragCache:Get()
			fragStatus.WorldModel = worldModel

			initFragWorldModel(worldModel, fragStatus.CFrame)

			BulletWhiz.Create(worldModel, bulletWhizParams)
		end

		table.insert(self.FragList, fragStatus)
	end
end

function FragBombExplosion.Update(self: FragBombExplosion): ()
	self.Lifetime -= Globals.DELTA_TIME

	if self.Lifetime <= 0 or self.FinishedFrags >= #self.FragList then
		Simulation.Remove(self)
		return
	end

	for i, fragStatus in self.FragList do
		if fragStatus.Finished then
			continue
		end

		local fragCFrame = fragStatus.CFrame
		local direction = fragCFrame.LookVector

		local velocity = direction * self.Definition.Velocity
		local result = workspace:Raycast(fragCFrame.Position, velocity, QueryParams.ProjectileRaycast)

		local worldModel = fragStatus.WorldModel :: BasePart

		if result ~= nil then
			fragStatus.CFrame = CFrame.lookAt(result.Position, result.Position + result.Normal)
			fragStatus.Finished = true :: false -- This is dumb

			if RunContext.IsClient then
				BulletWhiz.Update(worldModel, result.Position, result.Position + result.Normal)
				task.delay(0, BulletWhiz.Destroy, worldModel)

				worldModel:PivotTo(fragStatus.CFrame)
				worldModel.Transparency = 1
				-- ClientEffects.QueueEffect({
				-- 	Name = "CanisterShotImpact",
				-- 	EffectData = {
				-- 		CFrame = shotStatus.CFrame,
				-- 	},
				-- })
			end

			self.FinishedFrags += 1

			if RunContext.IsServer then
				local entityId = Simulation.GetEntityIdFromPart(result.Instance :: BasePart)
				if not entityId then
					continue
				end

				local entity = Simulation.FromId(entityId)
				dealDamage(self, entity)
			end

			continue
		end

		local nextPosition = fragCFrame.Position + velocity
		fragStatus.CFrame = CFrame.lookAt(nextPosition, nextPosition + velocity - Vector3.new(0, 0.1, 0))

		if RunContext.IsClient then
			BulletWhiz.Update(worldModel, fragCFrame.Position, nextPosition)
			worldModel:PivotTo(fragStatus.CFrame)
		end
	end
end

function FragBombExplosion.Destroy(self: FragBombExplosion): ()
	if RunContext.IsClient then
		for i, fragStatus in self.FragList do
			local part = fragStatus.WorldModel :: BasePart

			local trail = part:FindFirstChild("Trail") :: Trail?

			if not trail then
				fragCache:Return(part)
			else
				trail.Enabled = false
				task.delay(trail.Lifetime, function()
					fragCache:Return(part)
				end)
			end
		end
	end
end

Entity.RegisterClass(FragBombExplosion)

local function new(params: FragBombExplosionConstructorParams): FragBombExplosion
	local self = {
		CFrame = params.CFrame,

		RandomSeed = RandomTables.GetIndex("FragSpread"),
		Definition = params.Definition,

		Spawner = params.Spawner,
	} :: Fields
	setmetatable(self, FragBombExplosion)

	self:Init()

	return self
end

return {
	new = new,
}
