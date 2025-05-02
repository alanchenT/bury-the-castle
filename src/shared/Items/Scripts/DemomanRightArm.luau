local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local BaseItem = require("../BaseItem")
local Projectile = require("@Shared/Projectiles/Projectile")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem

local function spawnBomb(self: BaseItem): ()
	if self.CharacterOwner == nil then
		return
	end

	-- TODO: We need to do something else for bots
	local playerRecord = Simulation.GetPlayerRecordFromCharacter(self.CharacterOwner)

	if playerRecord == nil then
		return
	end

	local lookVector = playerRecord:GetLookVector()

	local bomb = Projectile.new({
		Name = self.Values.BombToThrow :: any,
		PlayerId = playerRecord.PlayerId,
	})
	Simulation.Insert(bomb)
	bomb:SetPosition(playerRecord:GetPosition() + lookVector * 4)
	bomb:ApplyImpulse(lookVector, 75, true)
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
			self.Values.BombToThrow = otherItem.Name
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

			self.AnimationController:Play("Underhand")

			if IS_SERVER then
				spawnBomb(self)
			end
		end
	end)

	return self
end
