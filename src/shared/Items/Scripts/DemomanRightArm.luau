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
	local bombToThrow: BaseItem? = self.Values.BombToThrow

	if not bombToThrow then
		return false
	end

	-- Run out of bombs
	if bombToThrow.Values.Count == 0 then
		return false
	end

	local timer = bombToThrow:GetTimer("Cooldown")

	bombToThrow.Values.Count -= 1

	local isActive = timer.IsActive
	if not isActive and bombToThrow.Values.Count < bombToThrow.Values.MaxCount then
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

	local heldBomb: BaseItem = self.Values.BombToThrow

	if IS_CLIENT then
		self.AnimationController:Play("Underhand")
		return
	end

	local lookVector = playerRecord:GetLookVector()

	local bomb = Projectile.new({
		Name = heldBomb.Name,
		CreatorId = self.OwnerId,
	})

	Simulation.Insert(bomb)
	bomb:SetPosition(playerRecord:GetPosition() + lookVector * 4)
	bomb:ApplyImpulse(lookVector, 75 * heldBomb.Values.ThrowVelocityMultiplier, true)
end

return function(self: BaseItem): BaseItem
	local throwTimer = self:AddTimer("Throw", 0.35)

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
			self.Values.BombToThrow = otherItem
		end
	end)

	self.OnInput:Connect(function(inputInfo: InputInfo)
		if not self.IsActive then
			return
		end

		if not self.Values.BombToThrow then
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
