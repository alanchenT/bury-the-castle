local Simulation = require("@Core/Simulation/Simulation")

local HealthBar = require("./HealthBar")

local Vide = require("@Packages/vide")
local create = Vide.create

require("./BombFuseIndicators")

local healthBarProperties = {
	Position = UDim2.fromScale(0.15, 0.9),
	Size = UDim2.fromScale(0.2, 0.1),
}

return function()
	return create("ScreenGui")({
		Name = "Hud",

		HealthBar(healthBarProperties),
	})
end
