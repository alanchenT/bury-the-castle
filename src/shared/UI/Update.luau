local RunService = game:GetService("RunService")

local Signal = require("@Utilities/Signal")

local uiUpdateSignal = Signal.new()

RunService.PostSimulation:Connect(function(deltaTime: number)
	uiUpdateSignal:Fire()
end)

return {
	UpdateSignal = uiUpdateSignal,
}
