local Simulation = require("@Core/Simulation/Simulation")

local HealthBar = require("./HealthBar")
local Inventory = require("./Inventory")

local Vide = require("@Packages/vide")
local create = Vide.create

require("./BombFuseIndicators")

return function()
	return create("ScreenGui")({
		Name = "Hud",
		Enabled = true,

		HealthBar({
			Position = UDim2.fromScale(0.15, 0.9),
			Size = UDim2.fromScale(0.2, 0.1),
		}),
		Inventory({
			Position = UDim2.fromScale(0.5, 0.9),
			Size = UDim2.fromScale(0.5, 0.1),
		}),
	})
end
