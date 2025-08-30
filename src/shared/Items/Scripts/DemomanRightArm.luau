local Types = require("@Types")
local RunContext = require("@Shared/RunContext")
local Simulation = require("@Core/Simulation/Simulation")
local BaseItem = require("../BaseItem")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local QueryParams = require("@Core/QueryParams")
local ItemUtilities = require("@Shared/Items/ItemUtilities")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem
type Character = Character.Character

local function trySpawnBomb(self: BaseItem): boolean
	local itemToThrow: BaseItem? = self.Values.ItemToThrow

	if not itemToThrow then
		return false
	end

	-- Run out of bombs
	if itemToThrow.Values.Count == 0 then
		return false
	end

	local timer = itemToThrow:GetTimer("Cooldown")

	itemToThrow.Values.Count -= 1

	local isActive = timer.IsActive
	if not isActive and itemToThrow.Values.Count < itemToThrow.Values.MaxCount then
		timer:Start()
	end

	return true
end

local function spawnBomb(self: BaseItem): ()
	if self.CharacterOwner == nil then
		return
	end

	local playerRecord = Simulation.GetPlayerRecordFromCharacter(self.CharacterOwner)

	if playerRecord == nil then
		return
	end

	if not trySpawnBomb(self) then
		return
	end

	local heldItem: BaseItem = self.Values.ItemToThrow

	self.AnimationController:Play("Underhand")

	if RunContext.IsClient then
		return
	end

	local lookVector = playerRecord:GetLookVector()

	local projectile = Projectile.new({
		Name = heldItem.Name,
		CreatorId = self.OwnerId,
	})

	-- Set initial values for projectile
	if heldItem.Values.Params then
		for paramName, value in heldItem.Values.Params do
			projectile.Values[paramName] = value
		end
	end

	local spawnPosition, raycastResult = ItemUtilities.DetermineProjectileSpawnPosition(self, playerRecord)

	Simulation.Insert(projectile)

	if raycastResult then -- Don't spawn things inside or through walls
		projectile:SetPosition(raycastResult.Position - projectile:GetSize().Z / 2 * lookVector) -- TODO: unsure if this offset does anything
		projectile:TriggerTouched(raycastResult.Instance)
	else
		projectile:SetPosition(spawnPosition)
		projectile:ApplyImpulse(
			lookVector,
			45 * heldItem.Values.ThrowVelocityMultiplier, -- + velocity.Magnitude * velocityLatency (VELOCITY INHERITANCE???)
			true
		)
	end
end

local function new(self: BaseItem): BaseItem
	local throwTimer = self:AddTimer("Throw", 0.3)

	self.OnSetActive:Connect(function(inputInfo: InputInfo, state: boolean)
		if state then
			self.AnimationController:Play("Idle")
			self.IsActive = true
		else
			self.AnimationController:StopAll()
			self.IsActive = false
		end
	end)

	self.OnOtherItemSetActive:Connect(function(otherItem: BaseItem, inputInfo: InputInfo, state: boolean)
		if otherItem.Definition.Tags.HeldItem and state then
			self.Values.ItemToThrow = otherItem
		end
	end)

	self.OnInput:Connect(function(inputInfo: InputInfo)
		if not self.IsActive then
			return
		end

		if not self.Values.ItemToThrow then
			return
		end

		local input = inputInfo.Name
		if input == "MOUSE1" then
			local canThrow = throwTimer.IsActive
			if canThrow then
				return
			end

			throwTimer:Start()

			spawnBomb(self)
		end
	end)

	return self
end

return {
	new = new,
}
