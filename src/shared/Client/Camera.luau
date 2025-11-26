local RunService = game:GetService("RunService")

local Client = require("@Core/Simulation/Client")
local Character = require("@Shared/Character/Character")

type Character = Character.Character

local camera = workspace.CurrentCamera

RunService.PreRender:Connect(function()
	local characterEntity = Client.GetOwnedEntityOfClass("Character") :: Character?
	if not characterEntity then
		return
	end

	local isDead = characterEntity:IsDead()
	if isDead then -- TODO: Follow ragdolls and stuff
		local worldModel = characterEntity.WorldModel :: Model?

		if not worldModel then
			return
		end

		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.new(worldModel:GetPivot().Position) * camera.CFrame.Rotation
	else
		camera.CameraType = Enum.CameraType.Custom
	end
end)

return nil
