local Simulation = require("@Core/Simulation/Simulation")

local HealthBar = require("./HealthBar")
local BaseHealthBar = require("./BaseHealthBar")
local Inventory = require("./Inventory")
local KillFeed = require("./KillFeed")

local Vide = require("@Packages/vide")
local create = Vide.create

require("./BombFuseIndicators")
require("./EntityIndicators")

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

		BaseHealthBar({
			Position = UDim2.fromScale(0.75, 0.05),
			Size = UDim2.fromScale(0.2, 0.05),
			Team = "BLUE",
		}),

		BaseHealthBar({
			Position = UDim2.fromScale(0.25, 0.05),
			Size = UDim2.fromScale(0.2, 0.05),
			Team = "RED",
		}),

		KillFeed({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromScale(0.3, 0.4),
		}),
	})
end
