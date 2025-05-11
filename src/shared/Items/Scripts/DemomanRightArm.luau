local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local BaseItem = require("../BaseItem")
local Projectile = require("@Shared/Projectiles/Projectile")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem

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

	-- TODO: We need to do something else for bots
	local playerRecord = Simulation.GetPlayerRecordFromCharacter(self.CharacterOwner)

	if playerRecord == nil then
		return
	end

	if not trySpawnBomb(self) then
		return
	end

	local heldItem: BaseItem = self.Values.ItemToThrow

	if IS_CLIENT then
		self.AnimationController:Play("Underhand")
		return
	end

	local lookVector = playerRecord:GetLookVector()

	local bomb = Projectile.new({
		Name = heldItem.Name,
		CreatorId = self.OwnerId,
	})

	Simulation.Insert(bomb)
	bomb:SetPosition(playerRecord:GetPosition() + lookVector * 3.5)
	bomb:ApplyImpulse(lookVector, 45 * heldItem.Values.ThrowVelocityMultiplier, true)
end

return function(self: BaseItem): BaseItem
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
		if otherItem.Definition.Module == "HeldItem" and state then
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
