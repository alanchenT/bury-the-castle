local RunService = game:GetService("RunService")

local IS_CLIENT = RunService:IsClient()
local IS_SERVER = RunService:IsServer()

local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")
local BaseItem = require("./BaseItem")
local Bomb = require("@Shared/Bombs/Bomb")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem

local function parry(self: BaseItem)
	if self.CharacterOwner == nil then
		return
	end

	-- TODO: We need to do something else for bots
	local playerRecord = Simulation.GetPlayerRecordFromCharacter(self.CharacterOwner)

	if playerRecord == nil then
		return
	end

	local latestCommand = playerRecord.LatestCommand

	if latestCommand == nil then
		return
	end

	local pitch, yaw = latestCommand.Pitch, latestCommand.Yaw

	local lookVector = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0).LookVector

	local size = Vector3.new(5, 5, -10)

	local result =
		workspace:Blockcast(CFrame.new(self.CharacterOwner:GetPivot().Position + lookVector * 3), size, lookVector)

	print(result)
end

return function(self: BaseItem): BaseItem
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
		if input == "MOUSE2" and inputInfo.State == "BEGIN" then
			self.AnimationController:Play("Swing")

			if IS_SERVER then
				parry(self)
			end
		end
	end)

	return self
end
