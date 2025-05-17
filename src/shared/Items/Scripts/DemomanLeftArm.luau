local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local BaseItem = require("../BaseItem")
local Projectile = require("@Shared/Projectiles/Projectile")
local EffectVariants = require("@Shared/Effects/EffectVariants")

local VisualDebug = require("@Shared/Utilities/VisualDebug")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem
type Projectile = Projectile.Projectile

local effectsEvent = Network.Event("Effect")

local parryInterval = 1 / 20 -- The command rate
local parryHitboxes = 4
local parryHitboxSize = Vector3.new(10, 8, 12)

local function parry(self: BaseItem): ()
	if self.CharacterOwner == nil then
		return
	end

	-- TODO: We need to do something else for bots
	local playerRecord = Simulation.GetPlayerRecordFromCharacter(self.CharacterOwner)

	if playerRecord == nil then
		return
	end

	local hitEntities = {}

	for i = 1, parryHitboxes do
		if not self.IsActive then
			return
		end

		local lookVector = playerRecord:GetLookVector()
		local origin = playerRecord:GetPosition() + lookVector * (parryHitboxSize.Z / 2 + 1)

		local overlapParams = OverlapParams.new()

		-- Only parry projectiles, I guess
		local rewoundState = Simulation.Rewind(playerRecord.LatestCommand, function(entity: any)
			return entity.ClassName == "Projectile"
		end, playerRecord)

		if not rewoundState then
			continue
		end

		local models = Simulation.CreateRewoundModels(rewoundState) :: { Instance }
		overlapParams:AddToFilter(models)
		overlapParams.FilterType = Enum.RaycastFilterType.Include

		local results =
			workspace:GetPartBoundsInBox(CFrame.new(origin, origin + lookVector), parryHitboxSize, overlapParams)

		-- VisualDebug.Box(CFrame.new(origin, origin + lookVector), parryHitboxSize)

		for j, hitPart in results do
			local entityId = Simulation.GetEntityIdFromPart(hitPart)

			if not entityId or hitEntities[entityId] then
				continue
			end

			hitEntities[entityId] = true

			local entity = Simulation.FromId(entityId)

			if entity.ClassName == "Projectile" then
				local projectile = entity :: Projectile
				projectile:ApplyImpulse(lookVector, 100, true)

				effectsEvent:FireAll({
					Name = "Explosion",
					EffectData = {
						CFrame = CFrame.new(hitPart.Position, hitPart.Position + lookVector),
						EntityId = entityId,
						Variant = EffectVariants.Explosion.Parry,
					},
				})
			end
		end

		Simulation.EndRewind()

		task.wait(parryInterval)
	end
end

local function new(self: BaseItem): BaseItem
	local swingTimer = self:AddTimer("Swing", 0.8)

	self.OnSetActive:Connect(function(inputInfo: InputInfo, state: boolean)
		if state then
			self.IsActive = true
		else
			self.AnimationController:StopAll()
			self.IsActive = false
		end
	end)

	self.OnInput:Connect(function(inputInfo: InputInfo)
		if not self.IsActive then
			return
		end

		local input = inputInfo.Name
		if input == "MOUSE2" then
			local canSwing = swingTimer.IsActive
			if canSwing then
				return
			end

			swingTimer:Start()

			self.AnimationController:Play("Swing")

			if IS_SERVER then
				parry(self)
			end
		end
	end)

	return self
end

return {
	new = new,
}
